// Estrutura dos Resumos por metodo, ordem de Wesley em
// 2026-12-23: progresso, favorito e concluido separados em
// resumo_<metodo>, folha de subtemas com busca, Todos,
// Concluidos e Favoritos, barra e marca, piloto Conceituais
// do Codigo Penal 1 a 5 com conteudo real e Mapas concluindo
// pela mesma estrutura.
import 'dart:convert';
import 'dart:io';

import 'package:estudos_juridicos_flutter/estrutura_progresso.dart';
import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:estudos_juridicos_flutter/resumos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoio_mapas_piloto.dart';

Future<void> _bombear(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const resumo = ResumoJuridico(
    id: 'r-estrutura',
    area: 'Direito Penal',
    tema: 'Crimes contra o patrimônio',
    subtema: 'Furto',
    markdown: '# Conceito\nSubtrair coisa alheia móvel.',
  );

  test('funcao por metodo e chave ida e volta', () {
    expect(funcaoEstruturaResumo(null), 'resumo_conceituais');
    expect(funcaoEstruturaResumo('conceitos'), 'resumo_conceituais');
    expect(funcaoEstruturaResumo('cornell'), 'resumo_cornell');
    expect(funcaoEstruturaResumo('feynman'), 'resumo_feynman');
    expect(funcaoEstruturaResumo('sq3r'), 'resumo_sq3r');
    expect(funcaoEstruturaResumo('comparativas'), 'resumo_comparativas');
    expect(funcaoEstruturaResumo('fluxograma'), 'resumo_fluxograma');
    expect(funcaoEstruturaMapas, 'resumo_mapas');
    final volta = resumoDaChaveEstruturaResumo(chaveEstruturaResumo(resumo));
    expect(volta?.id, resumo.id);
    expect(volta?.area, resumo.area);
    expect(volta?.tema, resumo.tema);
    expect(volta?.subtema, resumo.subtema);
    expect(resumoDaChaveEstruturaResumo('sem-partes'), isNull);
  });

  test('piloto Conceituais CP 1 a 5 com conteudo real', () {
    final titulos = <String>[];
    for (var numero = 1; numero <= 5; numero++) {
      final artigo = resumoConceitualCpResumo(numero);
      expect(artigo, isNotNull, reason: 'art $numero');
      expect(artigo!.markdown, contains('Ideia central'),
          reason: 'art $numero');
      expect(artigo.markdown!.length, greaterThan(300),
          reason: 'art $numero');
      titulos.add(artigo.titulo);
    }
    expect(titulos.first, contains('Anterioridade'));
    expect(titulos.toSet(), hasLength(5));
    expect(resumoConceitualCpResumo(6), isNull);
    expect(resumoConceitualCpResumo(0), isNull);
  });

  testWidgets('leitor conclui e favorita so no metodo aberto',
      (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: LeitorResumoJuridico(
        resumo: resumo,
        metodoInicial: 'cornell',
        carregarMetodologias: (id) async =>
            MetodologiasResumo.deLinhas([
          {
            'metodo': 'cornell',
            'conteudo': {
              'palavras_chave': ['furto'],
              'perguntas': [],
              'anotacoes': [],
              'resumo_geral': 'Furto e subtrair coisa alheia movel.',
            },
          },
        ]),
      ),
    ));
    await _bombear(tester);
    expect(find.byKey(const Key('resumo-concluir')), findsOneWidget);
    expect(find.text('Concluir'), findsOneWidget);

    await tester.tap(find.byKey(const Key('resumo-concluir')));
    await _bombear(tester);
    expect(find.text('Concluído'), findsOneWidget);
    var cornell = await ServicoEstruturaProgressoEstudos.ler('resumo_cornell');
    expect(cornell[chaveEstruturaResumo(resumo)]?.concluida, isTrue);
    expect(cornell[chaveEstruturaResumo(resumo)]?.percentual, 100);
    expect(cornell[chaveEstruturaResumo(resumo)]?.aberturas, 1);
    var conceituais =
        await ServicoEstruturaProgressoEstudos.ler('resumo_conceituais');
    expect(conceituais[chaveEstruturaResumo(resumo)]?.concluida,
        isNot(isTrue));

    // Sem alternancia dentro, regra 703: Conceituais abre a
    // sua propria tela e nao mostra o concluido do Cornell.
    expect(find.byKey(const Key('resumo-metodo-conceitos')), findsNothing);
    await tester.pumpWidget(MaterialApp(
      home: LeitorResumoJuridico(
        key: UniqueKey(),
        resumo: resumo,
        metodoInicial: 'conceituais',
        carregarMetodologias: (id) async => const MetodologiasResumo(),
      ),
    ));
    await _bombear(tester);
    expect(find.text('Concluir'), findsOneWidget);
    expect(find.text('Concluído'), findsNothing);

    // Favorito nos Conceituais nao vaza para o Cornell.
    await tester.tap(find.byIcon(Icons.favorite_border));
    await _bombear(tester);
    conceituais =
        await ServicoEstruturaProgressoEstudos.ler('resumo_conceituais');
    expect(conceituais[chaveEstruturaResumo(resumo)]?.favorito, isTrue);
    cornell = await ServicoEstruturaProgressoEstudos.ler('resumo_cornell');
    expect(cornell[chaveEstruturaResumo(resumo)]?.favorito, isNot(isTrue));
    expect(tester.takeException(), isNull);
  });

  testWidgets('folha de subtemas com busca, abas, barra e marca',
      (tester) async {
    const feito = ResumoJuridico(
      id: 'sub-feito',
      area: 'Direito Penal',
      tema: 'Teoria do Crime',
      subtema: 'Tipicidade',
      markdown: 'Texto da tipicidade.',
    );
    const amado = ResumoJuridico(
      id: 'sub-amado',
      area: 'Direito Penal',
      tema: 'Teoria do Crime',
      subtema: 'Ilicitude',
      markdown: 'Texto da ilicitude.',
    );
    SharedPreferences.setMockInitialValues({
      'estruturas_progresso_resumo_cornell': jsonEncode({
        chaveEstruturaResumo(feito): {
          'percentual': 100,
          'concluida': true,
          'favorito': false,
          'aberturas': 2,
        },
        chaveEstruturaResumo(amado): {
          'percentual': 0,
          'concluida': false,
          'favorito': true,
          'aberturas': 1,
        },
      }),
    });
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelaResumosJuridicos(
            metodoInicial: 'cornell',
            carregarAreas: () async => const [
              AreaResumo(area: 'Direito Penal', total: 2),
            ],
            carregarTemas: (area) async => const [
              TemaResumo(tema: 'Teoria do Crime', total: 2),
            ],
            carregarSubtemas: (area, tema) async => const [feito, amado],
            carregarMetodologias: (id) async => const MetodologiasResumo(),
          ),
        ),
      ),
    );
    await _bombear(tester);
    // Acao Concluidos ao lado de Favoritos, so deste metodo.
    expect(find.text('Concluídos'), findsOneWidget);
    await tester.dragUntilVisible(
      find.byKey(const Key('resumos-area-carrossel-direito-penal')),
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    await tester.tap(
        find.byKey(const Key('resumos-area-carrossel-direito-penal')));
    await _bombear(tester);
    await tester.tap(find.byKey(const Key('resumos-tema-teoria-do-crime')));
    await _bombear(tester);

    expect(find.byKey(const Key('estrutura-busca')), findsOneWidget);
    expect(find.byKey(const Key('estrutura-geral-barra')), findsOneWidget);
    expect(find.text('1 de 2 concluídos'), findsOneWidget);
    expect(find.text('Tipicidade'), findsOneWidget);
    expect(find.text('Ilicitude'), findsOneWidget);

    await tester.tap(find.byKey(const Key('estrutura-filtro-concluidos')));
    await _bombear(tester);
    expect(find.text('Tipicidade'), findsOneWidget);
    expect(find.text('Ilicitude'), findsNothing);

    await tester.tap(find.byKey(const Key('estrutura-filtro-favoritos')));
    await _bombear(tester);
    expect(find.text('Ilicitude'), findsOneWidget);
    expect(find.text('Tipicidade'), findsNothing);

    await tester.tap(find.byKey(const Key('estrutura-filtro-todos')));
    await _bombear(tester);
    await tester.enterText(
        find.byKey(const Key('estrutura-busca')), 'ilicitude');
    await _bombear(tester);
    expect(find.text('Ilicitude'), findsOneWidget);
    expect(find.text('Tipicidade'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('secao Conceituais CP abre o artigo 1 real', (tester) async {
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelaResumosJuridicos(
            carregarAreas: () async => const [
              AreaResumo(area: 'Direito Penal', total: 467),
            ],
            carregarTemas: (area) async => const [],
            carregarSubtemas: (area, tema) async => const [],
            carregarMetodologias: (id) async => const MetodologiasResumo(),
          ),
        ),
      ),
    );
    await _bombear(tester);
    expect(find.byKey(const Key('conceituais-codigo-penal-secao')),
        findsOneWidget);
    expect(find.byKey(const Key('conceituais-cp-barra')), findsOneWidget);
    for (var numero = 1; numero <= 5; numero++) {
      expect(
        find.byKey(Key('conceituais-cp-artigo-$numero'),
            skipOffstage: false),
        findsOneWidget,
        reason: 'art $numero',
      );
    }
    // A secao nasce construida dentro da coluna da lista, fora
    // da tela: dragUntilVisible ve o item ja construido e nao
    // rola, o toque caia fora da viewport. ensureVisible rola
    // a lista principal ate o artigo 1 aparecer de verdade.
    await tester
        .ensureVisible(find.byKey(const Key('conceituais-cp-artigo-1')));
    await _bombear(tester);
    await tester.tap(find.byKey(const Key('conceituais-cp-artigo-1')));
    await _bombear(tester);
    expect(find.byType(LeitorResumoJuridico), findsOneWidget);
    expect(find.textContaining('Anterioridade'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('mapas: aba concluidos, barra da lei e concluir no visualizador',
      () {
    final fonte = [
      'lib/mapas_mentais_prime_dados.dart',
      'lib/mapas_mentais_prime_tela.dart',
      'lib/mapas_mentais_prime_visualizador.dart',
    ].map((a) => File(a).readAsStringSync()).join('\n');
    expect(fonte, contains("const funcaoEstruturaMapas = 'resumo_mapas'"));
    expect(fonte, contains("'concluidos',"));
    expect(fonte, contains('mapas-lei-progresso-barra'));
    expect(fonte, contains("Key('mapas-concluir')"));
    expect(fonte, contains('ServicoEstruturaProgressoEstudos.registrar'));
  });

  testWidgets('visualizador do mapa conclui na estrutura', (tester) async {
    final prontos = await tester.runAsync(carregarMapasPilotoDoDisco);
    final visual = prontos!.firstWhere(
      (v) => v.tipo == 'mapa_mental' && v.itemKey == 'lei:cp#art-121',
    );
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: VisualizadorMapaPrime(visual: visual)),
    );
    await _bombear(tester);
    expect(find.byKey(const Key('mapas-concluir')), findsOneWidget);
    await tester.tap(find.byKey(const Key('mapas-concluir')));
    await _bombear(tester);
    final progresso =
        await ServicoEstruturaProgressoEstudos.ler(funcaoEstruturaMapas);
    expect(progresso['lei:cp#art-121']?.concluida, isTrue);
    expect(progresso['lei:cp#art-121']?.percentual, 100);
    expect(tester.takeException(), isNull);
  });
}
