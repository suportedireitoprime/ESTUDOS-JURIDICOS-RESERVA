import 'dart:convert';
import 'dart:io';

import 'package:estudos_juridicos_flutter/conteudo_remoto.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart';
import 'package:estudos_juridicos_flutter/estudo.dart' show TelaResumos;
import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:estudos_juridicos_flutter/resumos.dart';
import 'package:estudos_juridicos_flutter/resumos_catalogo_prime.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'apoio_leis_disco.dart';
import 'apoio_mapas_piloto.dart';

/// Mapas quebrados em partes da mesma biblioteca na regra
/// 598: conferir a biblioteca inteira, nao so a casca.
String _fonteMapasPrime() => [
      'lib/mapas_mentais_prime.dart',
      'lib/mapas_mentais_prime_dados.dart',
      'lib/mapas_mentais_prime_funcoes.dart',
      'lib/mapas_mentais_prime_componentes.dart',
      'lib/mapas_mentais_prime_tela.dart',
      'lib/mapas_mentais_prime_visualizador.dart',
      'lib/mapas_mentais_prime_folha_pdf.dart',
      'lib/mapas_mentais_prime_diagrama.dart',
    ].map((f) => File(f).readAsStringSync()).join();

Future<void> _bombear(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 350));
}

/// Catalogo reserva (asset) e favoritos/recentes (SharedPreferences)
/// chegam pelo relogio real: so pump de relogio falso nunca entrega,
/// a tela fica com favoritos vazios e 0 areas e o dragUntilVisible
/// morre com Bad state No element. Esperar em runAsync intercalado
/// com pump ate o alvo nascer, com teto para nao travar a suite.
/// O pump precisa de duracao, regra 185 de 2026-12-21: os pilotos
/// decodificam em lotes com respiro Future.delayed(Duration.zero)
/// entre lotes, e pump() sem duracao nao avanca o relogio falso,
/// entao o respiro nunca dispara e a tela fica eternamente sem
/// leis e sem a quantidade da capa, mesmo com o asset ja lido.
Future<void> _esperarReal(WidgetTester tester, Finder alvo) async {
  for (var i = 0; i < 300 && alvo.evaluate().isEmpty; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(alvo, findsWidgets, reason: 'dado real carregou antes de conferir');
}

/// Pilotos embutidos sao 24 MB em 9 assets, decodificados em
/// lotes com respiro Future.delayed(Duration.zero), e a tela so
/// monta leis e quantidade depois que eles terminam, porque o
/// _carregar espera os prontos junto do catalogo. No relogio
/// falso do testWidgets cada lote so anda num pump, disputando
/// quadro com a capa animada sob concorrencia da suite: a
/// espera de 300 voltas estourava sem a contagem da categoria
/// nascer (build 165.3, artigos e alternancia). Precarregar no
/// relogio real, igual aos testes de piloto, enche o cache da
/// lib antes de montar a tela. Erro de asset continua tratado
/// pela propria tela, como no aplicativo, por isso o catch
/// aqui nao esconde assert nenhum: quem confere e a tela.
Future<void> _precarregarPilotos(WidgetTester tester) async {
  await tester.runAsync(() async {
    try {
      await carregarMapasPilotoDoDisco();
      await semearCacheCatalogoMapasDoDisco();
      await semearCacheLeisDoDisco(['cp']);
    } catch (_) {}
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('capa mapas: quantidade conta mapa principal distinto', () {
    VisualMapaPrime visual(String tipo, String chave, [bool vazio = false]) =>
        VisualMapaPrime(
          id: '$tipo-$chave',
          tipo: tipo,
          categoria: 'teste',
          itemKey: chave,
          label: chave,
          titulo: chave,
          conteudo: vazio ? const {} : const {'titulo': 'Mapa'},
        );
    expect(
      contarMapasMentaisDisponiveisMapaPrime([
        visual('mapa_mental', 'lei:cp#art-121'),
        visual('mapa_mental', 'lei:cp#art-121'),
        visual('infografico', 'lei:cp#art-121'),
        visual('fluxograma', 'lei:cp#art-121'),
        visual('diagrama', 'lei:cp#art-121'),
        visual('mapa_mental', 'lei:eoab#art-7'),
        visual('mapa_mental', 'lei:ei#art-39', true),
        visual('mapa_mental', ''),
      ]),
      2,
    );
  });

  test('PDF exportado sai nomeado lei artigo formato, sem codigo', () {
    VisualMapaPrime visual({
      required String label,
      required String titulo,
      String tipo = 'mapa_mental',
    }) => VisualMapaPrime(
      id: 'teste-$titulo-$tipo',
      tipo: tipo,
      categoria: 'teste',
      itemKey: 'teste',
      label: label,
      titulo: titulo,
      conteudo: const {'titulo': 'Mapa'},
    );

    expect(
      nomeArquivoPdfMapaPrime(
        visual(label: 'Código Penal · Art. 121', titulo: 'Art. 121'),
        'Mapa Mental',
      ),
      'Código Penal - Art. 121 - Mapa Mental.pdf',
    );
    expect(
      nomeArquivoPdfMapaPrime(
        visual(label: 'Código Civil · Art. 1.035', titulo: 'Art. 1.035'),
        'infografico',
      ),
      'Código Civil - Art. 1.035 - Infográfico.pdf',
    );
    expect(
      nomeArquivoPdfMapaPrime(
        visual(
          label: 'Código Penal · Art. 359-M-A',
          titulo: 'Art. 359-M-A',
          tipo: 'fluxograma',
        ),
        'Fluxograma',
      ),
      'Código Penal - Art. 359-M-A - Fluxograma.pdf',
    );
    expect(
      nomeArquivoPdfMapaPrime(
        visual(
          label:
              'Direito Penal · Crimes Contra a Vida · 7. Infanticídio',
          titulo: '7. Infanticídio',
          tipo: 'diagrama',
        ),
        'Diagrama',
      ),
      'Direito Penal - Crimes Contra a Vida - 7. Infanticídio - Diagrama.pdf',
    );
    final fonte = _fonteMapasPrime();
    expect(fonte, contains('fileNameOverrides: [nome]'));
    expect(
      fonte,
      isNot(contains("'\${slugCatalogoPrime(caminho)}-\${visual.tipo}.pdf'")),
    );
  });

  test(
    'catalogo reserva real tem 22 areas, 421 temas e 3341 topicos',
    () async {
      final catalogo = await carregarCatalogoResumosPrime();
      expect(catalogo, hasLength(22));
      expect(
        catalogo.fold<int>(0, (total, area) => total + area.temas.length),
        421,
      );
      expect(catalogo.fold<int>(0, (total, area) => total + area.total), 3341);
      expect(
        buscarCatalogoResumosPrime(
          catalogo,
          'posse',
        ).any((resultado) => resultado.subtema != null),
        isTrue,
      );
    },
  );

  test('resumos R2: slug das 22 materias e busca pelo id oficial', () {
    const esperado = {
      'Direito Penal': 'direito-penal',
      'Direito Civil': 'direito-civil',
      'Direito Processual Civil': 'direito-processual-civil',
      'Direito Tributario': 'direito-tributario',
      'Direito Constitucional': 'direito-constitucional',
      'Direito Do Trabalho': 'direito-do-trabalho',
      'Direito Administrativo': 'direito-administrativo',
      'Direito Processual Penal': 'direito-processual-penal',
      'Teoria E Filosofia Do Direito': 'teoria-e-filosofia-do-direito',
      'Direito Empresarial': 'direito-empresarial',
      'Lei Penal Especial': 'lei-penal-especial',
      'Direito Financeiro': 'direito-financeiro',
      'DIREITO PREVIDENCIARIO': 'direito-previdenciario',
      'Politicas Publicas': 'politicas-publicas',
      'FORMACAO COMPLEMENTAR': 'formacao-complementar',
      'Direito Processual Do Trabalho': 'direito-processual-do-trabalho',
      'Direitos Humanos': 'direitos-humanos',
      'Direito Urbanistico': 'direito-urbanistico',
      'Direito Ambiental': 'direito-ambiental',
      'Português': 'portugues',
      'Direito Desportivo': 'direito-desportivo',
      'Direito Internacional Privado': 'direito-internacional-privado',
    };
    expect(esperado, hasLength(22));
    for (final item in esperado.entries) {
      expect(slugMateriaResumosR2(item.key), item.value, reason: item.key);
    }
    final materia = interpretarMateriaResumosR2({
      'area': 'Direito Penal',
      'total': 1,
      'temas': [
        {
          'tema': 'Funcoes da Pena',
          'total': 1,
          'subtemas': [
            {
              'id': 'direito-penal_funcoes-da-pena_cap1',
              'subtema': '01. Introducao',
              'ordem': 1,
              'markdown': '# Pena',
              'audio_url': 'https://exemplo.invalid/pena.mp3',
              'imageUrl': 'https://exemplo.invalid/pena.png',
            },
          ],
        },
      ],
    });
    expect(materia, isNotNull);
    final achado = encontrarSubtemaResumosR2(
      materia!,
      id: 'direito-penal_funcoes-da-pena_cap1',
      tema: 'Outro tema',
    );
    expect(achado?.markdown, '# Pena');
    expect(achado?.audioUrl, contains('pena.mp3'));
  });

  testWidgets('resumos: clicar tema e topico sem markdown abre pelo R2',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => carregarCatalogoResumosPrime());
    var chamadasR2 = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelaResumosJuridicos(
            carregarAreas: () async => const [
              AreaResumo(area: 'Direito Penal', total: 467),
            ],
            carregarTemas: (area) async => const [
              TemaResumo(tema: 'Funcoes da Pena', total: 4),
            ],
            carregarSubtemas: (area, tema) async => const [
              ResumoJuridico(
                id: 'direito-penal_funcoes-da-pena_cap1',
                area: 'Direito Penal',
                tema: 'Funcoes da Pena',
                subtema: '01. Introducao',
              ),
            ],
            carregarConteudoR2: ({
              required area,
              required tema,
              required id,
              subtema,
            }) async {
              chamadasR2++;
              expect(area, 'Direito Penal');
              expect(id, 'direito-penal_funcoes-da-pena_cap1');
              return const SubtemaCatalogoPrime(
                id: 'direito-penal_funcoes-da-pena_cap1',
                subtema: '01. Introducao',
                markdown: '<!-- audio: segredo.mp3 -->\n'
                    '# 01. Introducao\n'
                    '*Finalidade da pena*\n'
                    '> [!WARNING]\n'
                    '> **Atencao na prova.**\n'
                    '1. Primeiro ponto\n'
                    '| Item | Valor |\n'
                    '| --- | --- |\n'
                    '| Pena | Justa |',
              );
            },
            carregarMetodologias: (id) async => const MetodologiasResumo(),
          ),
        ),
      ),
    );
    await _bombear(tester);
    await tester.dragUntilVisible(
      find.byKey(const Key('resumos-area-carrossel-direito-penal')),
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    await tester.tap(find.byKey(const Key('resumos-area-carrossel-direito-penal')));
    await _bombear(tester);
    await tester.tap(find.byKey(const Key('resumos-tema-funcoes-da-pena')));
    await _bombear(tester);
    // Folha de subtemas na estrutura generica: busca, Todos,
    // Concluidos e Favoritos, barra e marca do metodo.
    expect(find.byKey(const Key('estrutura-busca')), findsOneWidget);
    expect(find.byKey(const Key('estrutura-filtro-todos')), findsOneWidget);
    expect(
        find.byKey(const Key('estrutura-filtro-concluidos')), findsOneWidget);
    expect(
        find.byKey(const Key('estrutura-filtro-favoritos')), findsOneWidget);
    expect(find.byKey(const Key('estrutura-geral-barra')), findsOneWidget);
    final chaveTopico = chaveEstruturaResumo(const ResumoJuridico(
      id: 'direito-penal_funcoes-da-pena_cap1',
      area: 'Direito Penal',
      tema: 'Funcoes da Pena',
      subtema: '01. Introducao',
    ));
    expect(find.byKey(Key('estrutura-item-$chaveTopico')), findsOneWidget);
    await tester.tap(find.byKey(Key('estrutura-item-$chaveTopico')));
    await _bombear(tester);
    expect(chamadasR2, 1);
    expect(find.byType(LeitorResumoJuridico), findsOneWidget);
    expect(find.textContaining('segredo.mp3'), findsNothing);
    expect(find.textContaining('[!WARNING]'), findsNothing);
    expect(find.byKey(const Key('resumos-alerta-prova')), findsOneWidget);
    expect(find.textContaining('Atencao na prova'), findsWidgets);
    expect(find.text('1.'), findsOneWidget);
    expect(find.byType(Table), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('mapas: categorias, chave, busca e artigo real', () {
    expect(
      categoriasMapaPrime.keys,
      containsAll([
        'materias',
        'codigos',
        'estatutos',
        'leis_especiais',
        'sumulas',
      ]),
    );
    const item = ItemMapaPrime(
      key: 'lei:cp',
      label: 'Código Penal',
      categoria: 'codigos',
      sub: 'CP · Decreto-Lei nº 2.848/1940',
    );
    expect(chaveMapaPrime(item, '121', 'artigo'), 'lei:cp#art-121');
    expect(limparNomeMapaPrime('Direito Processual Civil'), 'Processo Civil');
    expect(filtrarItensMapaPrime([item], 'penal'), hasLength(1));
    expect(
      artigoRealMapaPrime(const ArtigoMapaPrime(id: '1', numero: '121')),
      isTrue,
    );
    expect(
      artigoRealMapaPrime(const ArtigoMapaPrime(id: '2', numero: 'Capítulo I')),
      isFalse,
    );
  });

  testWidgets('resumos: painel e busca do Inicio, acoes Flashcards, areas e capas em codigo', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'resumos:favoritos': '[{"id":"r1","area":"Direito Civil","tema":"Direitos Reais","subtema":"Posse"}]',
      'resumos:recentes': '[{"id":"r1","area":"Direito Civil","tema":"Direitos Reais","subtema":"Posse"}]',
    });
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => carregarCatalogoResumosPrime());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelaResumosJuridicos(
            carregarAreas: () async => const [
              AreaResumo(area: 'Direito Civil', total: 380),
              AreaResumo(area: 'Direito Penal', total: 467),
            ],
            carregarTemas: (area) async => const [
              TemaResumo(tema: 'Direitos Reais', total: 1),
            ],
            carregarSubtemas: (area, tema) async => const [
              ResumoJuridico(
                id: 'r1',
                area: 'Direito Civil',
                tema: 'Direitos Reais',
                subtema: 'Posse',
                markdown: '## Posse\n\nConteudo real.',
              ),
            ],
            carregarMetodologias: (id) async => const MetodologiasResumo(),
          ),
        ),
      ),
    );
    await _bombear(tester);
    // Recentes carregados viram o titulo do Continuar Estudando.
    await _esperarReal(tester, find.text('Posse'));

    expect(find.text('Método'), findsOneWidget);
    // Painel do metodo padrao: Metodo Conceitual, regras 521 e 525.
    expect(find.text('Conceitual'), findsOneWidget);
    expect(find.text('CONTINUAR ESTUDANDO'), findsOneWidget);
    expect(find.text('Matérias de Resumos'), findsNothing);
    expect(find.byKey(const Key('resumos-areas-ver-todos')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('resumos-painel-padrao-aulas'))).height,
      258,
    );
    expect(find.byKey(const Key('resumos-busca-preta-padrao')), findsOneWidget);
    expect(find.byType(BrilhoAmbiente), findsWidgets);
    expect(
      tester.getTopLeft(find.text('Favoritos')).dy,
      greaterThan(
          tester.getBottomLeft(find.byKey(const Key('resumos-busca-preta-padrao'))).dy),
    );
    expect(find.byKey(const Key('resumos-chip-todas')), findsNothing);
    expect(find.byKey(const Key('resumos-chip-penal')), findsNothing);
    expect(
        find.byKey(const Key('resumos-capa-materia-codigo')), findsWidgets);
    expect(
      find.byWidgetPredicate((widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage)
              .assetName
              .contains('resumos-areas')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);

    // Favoritos abre a tela dedicada do atalho, sem aba
    // Materias: voltar dela devolve a tela de areas e a busca
    // do painel continua sendo a unica busca da tela.
    await tester.tap(find.text('Favoritos'));
    await _bombear(tester);
    expect(find.byKey(const Key('tela-atalho-resumos-favoritos')),
        findsOneWidget);
    expect(find.text('Posse'), findsWidgets);
    await tester.tap(find.byKey(const Key('resumos-atalho-voltar-favoritos')));
    await _bombear(tester);
    expect(find.byKey(const Key('tela-atalho-resumos-favoritos')),
        findsNothing);
    await tester.enterText(find.byType(TextField).first, 'posse');
    await _bombear(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await _bombear(tester);
    expect(find.textContaining('resultado'), findsOneWidget);
    expect(find.textContaining('Tópico'), findsWidgets);
  });

  testWidgets('resumos desktop: entrada antiga abre tela completa com reserva',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => carregarCatalogoResumosPrime());

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TelaResumos())),
    );
    await _bombear(tester);
    // Reserva embutida populando as areas no lugar do erro da base.
    await _esperarReal(tester, find.text('Direito Penal'));

    expect(find.byType(TelaResumosJuridicos), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('resumos-painel-padrao-aulas'))).height,
      225,
    );
    expect(find.text('Matérias de Resumos'), findsNothing);
    expect(find.byKey(const Key('resumos-areas-ver-todos')), findsOneWidget);
    await tester.dragUntilVisible(find.text('Direito Penal').first,
        find.byType(ListView).first, const Offset(0, -300));
    await _bombear(tester);
    expect(find.text('Direito Penal'), findsWidgets);
    expect(find.textContaining('Catálogo salvo neste aparelho'), findsNothing);
    expect(find.text('Buscar resumo'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mapas prime: hero, categorias, detalhe e formato', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    // Altura para as duas secoes Areas do Direito, carrossel e
    // lista depois do Explorar Catalogo, nascerem na mesma
    // arvore: em 1000 a segunda secao fica abaixo da cache da
    // CustomScrollView, o sliver nao monta e a contagem da 1
    // em vez de 2 (build 165.3). Largura de celular igual.
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const catalogo = [
      AreaCatalogoPrime(
        area: 'Direito Penal',
        total: 2,
        temas: [
          TemaCatalogoPrime(
            tema: 'Classificacao e Especie das Infracoes Penais',
            total: 2,
            subtemas: [
              SubtemaCatalogoPrime(id: 's1', subtema: 'Homicídio'),
              SubtemaCatalogoPrime(id: 's2', subtema: 'Feminicídio'),
            ],
          ),
        ],
      ),
    ];
    const leis = [
      ItemMapaPrime(
        key: 'lei:cp',
        label: 'Código Penal',
        sub: 'CP · Decreto-Lei nº 2.848/1940',
        categoria: 'codigos',
        slug: 'cp',
      ),
      ItemMapaPrime(
        key: 'lei:eca',
        label: 'Estatuto da Criança e do Adolescente',
        sub: 'ECA · Lei nº 8.069/1990',
        categoria: 'estatutos',
        slug: 'eca',
      ),
    ];

    await _precarregarPilotos(tester);
    await tester.pumpWidget(
      MaterialApp(
        // Mesmo tema de botao do main.dart: largura minima finita.
        // Com Size.fromHeight o Gerar da Row espremia o subtema a
        // um caractere por linha e sumia da tela.
        theme: ThemeData(
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
          ),
        ),
        home: Scaffold(
          body: TelaMapasMentaisPrime(
            carregarCatalogo: () async => catalogo,
            carregarLeis: () async => leis,
            carregarProntos: () async => const [],
            carregarArtigos: (item) async => const [
              ArtigoMapaPrime(
                id: 'a121',
                numero: '121',
                epigrafe: 'Homicídio simples',
                texto: 'Matar alguem.',
              ),
            ],
            podeGerar: true,
            gerarVisual:
                ({
                  required tipo,
                  required categoria,
                  required itemKey,
                  required itemLabel,
                  required contexto,
                }) async => VisualMapaPrime(
                  id: 'v1',
                  tipo: tipo,
                  categoria: categoria,
                  itemKey: itemKey,
                  label: itemLabel,
                  titulo: 'Homicídio',
                  conteudo: const {
                    'titulo': 'Homicídio',
                    'central': 'Homicídio',
                    'ramos': [
                      {
                        'titulo': 'Conduta',
                        'itens': ['Matar alguém', 'Dolo ou culpa'],
                      },
                      {
                        'titulo': 'Pena',
                        'itens': ['Reclusão', 'Seis a vinte anos'],
                      },
                      {
                        'titulo': 'Qualificadoras',
                        'itens': ['Motivo torpe', 'Meio cruel'],
                      },
                    ],
                    'fonte': 'Código Penal, art. 121',
                  },
                  fonte: 'Código Penal, art. 121',
                ),
          ),
        ),
      ),
    );
    await _bombear(tester);

    expect(find.text('Mapas'), findsOneWidget);
    expect(find.text('Mentais'), findsOneWidget);
    // Capa no mesmo tamanho do Início e atalhos fora dela.
    final capa = find.byKey(const ValueKey('mapas-capa'));
    final atalhos = find.byKey(const ValueKey('mapas-atalhos-fora-capa'));
    await _esperarReal(
      tester,
      find.textContaining('mapas mentais disponíveis'),
    );
    // Precarregamento dos artigos do CP em segundo plano: se o
    // teste termina com a leitura pendente no relogio falso, o
    // futuro compartilhado nunca completa e o teste puro
    // seguinte espera ate o timeout (build 160/161).
    const itemCp = ItemMapaPrime(
      key: 'lei:cp',
      label: 'Código Penal',
      sub: 'CP',
      categoria: 'codigos',
      slug: 'cp',
    );
    for (
      var i = 0;
      i < 300 && artigosMapaPrimeEmCache(itemCp) == null;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      // Com duracao pelo mesmo motivo do _esperarReal: respiro
      // de lote da regra 185 so dispara avancando o relogio falso.
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Capa de 250 de altura, painel padrao do Inicio da regra
    // 472, sem margem inferior: a margem de 4 saiu para a faixa
    // da busca encaixar na base do painel. A espera do cache
    // acima vem antes desta conferencia para uma falha aqui nao
    // deixar o futuro compartilhado pendente e travar o teste
    // puro do Codigo Penal embutido no timeout.
    expect(tester.getSize(capa).height, 250);
    final quantidadeCapa = find.byKey(
      const ValueKey('mapas-capa-quantidade'),
    );
    expect(
      find.descendant(of: capa, matching: quantidadeCapa),
      findsOneWidget,
    );
    final textoQuantidadeCapa = tester
        .widget<Text>(
          find.descendant(of: quantidadeCapa, matching: find.byType(Text)),
        )
        .data!;
    expect(
      RegExp(r'^[0-9.]+ mapas mentais disponíveis$')
          .hasMatch(textoQuantidadeCapa),
      isTrue,
      reason: textoQuantidadeCapa,
    );
    expect(
      tester.getTopLeft(atalhos).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(capa).dy),
    );
    // Busca antes das funcoes Favoritos, Recentes, Sugeridos e
    // Sobre. Pilula preta arredondada nas pontas igual ao
    // Inicio, correcao de Mason em 2026-12-19, fundo preto
    // 0xFF09090B e raio 999, nunca pilula branca.
    final buscaMapas = find.byKey(
      const ValueKey('mapas-busca-padrao-preta-inicio'),
    );
    expect(buscaMapas, findsOneWidget);
    expect(
      tester.getBottomLeft(buscaMapas).dy,
      lessThanOrEqualTo(tester.getTopLeft(atalhos).dy),
    );
    final caixaBusca = tester.widget<Container>(buscaMapas);
    final decoracaoBusca = caixaBusca.decoration! as BoxDecoration;
    expect(decoracaoBusca.color, const Color(0xFF09090B));
    expect(decoracaoBusca.borderRadius, BorderRadius.circular(999));
    expect(tester.getSize(buscaMapas).height, 60);
    // Fundo atras da barra igual ao Inicio: bloco grafite com
    // brilho prata e elementos juridicos subindo, pilula preta
    // por cima, nunca solta no preto da tela.
    final fundoBusca = find.byKey(
      const ValueKey('mapas-busca-fundo-brilho-inicio'),
    );
    expect(fundoBusca, findsOneWidget);
    expect(
      find.descendant(of: fundoBusca, matching: find.byType(BrilhoAmbiente)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: fundoBusca, matching: buscaMapas),
      findsOneWidget,
    );
    // Uma barra so: a faixa atras da pilula segue o painel
    // padrao do Inicio da regra 472, raio inferior de 32 no
    // celular encaixando nos cantos da capa, nunca reta como
    // era antes da padronizacao de 2026-12-23.
    final caixaFundoBusca = tester.widget<Container>(fundoBusca);
    final decoracaoFundoBusca =
        caixaFundoBusca.decoration! as BoxDecoration;
    expect(
      decoracaoFundoBusca.borderRadius,
      const BorderRadius.vertical(bottom: Radius.circular(32)),
    );
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Mapas, em segundos'), findsOneWidget);
    expect(find.text('FAVORITOS'), findsOneWidget);
    expect(find.text('RECENTES'), findsOneWidget);
    expect(find.text('SUGERIDOS'), findsOneWidget);
    expect(find.text('SOBRE'), findsOneWidget);
    // Layout do Vade Mecum: carrossel de Áreas, Explorar Catálogo
    // e Áreas do Direito de novo embaixo, sem chips de categoria.
    expect(find.text('ÁREAS DO DIREITO'), findsNWidgets(2));
    expect(find.text('EXPLORAR CATÁLOGO'), findsOneWidget);
    expect(find.text('Constituições'), findsWidgets);
    expect(find.text('Códigos'), findsOneWidget);
    expect(find.text('Estatutos'), findsOneWidget);
    expect(find.text('Leis Penais'), findsOneWidget);
    expect(find.text('Leis Especiais'), findsOneWidget);
    expect(find.text('Súmulas'), findsOneWidget);
    // 11 categorias do Vade Mecum com contagem da lista de teste:
    // 1 codigo e 1 estatuto, nunca tudo em Leis Especiais.
    expect(find.text('OAB'), findsOneWidget);
    expect(find.text('Ordinárias'), findsOneWidget);
    expect(find.text('Complementares'), findsOneWidget);
    expect(find.text('Decretos'), findsOneWidget);
    expect(find.text('Decretos-Leis'), findsOneWidget);
    expect(find.text('1 lei'), findsNWidgets(2));
    expect(find.text('8 temas'), findsOneWidget);
    // Nenhuma categoria nasce selecionada, correcao de Mason
    // em 2026-12-19: Constituicoes vinha verde selecionada.
    // Card neutro igual aos outros, sem fundo nem borda verde.
    final cardConstituicoes = tester.widget<Container>(
      find.descendant(
        of: find.byKey(const Key('mapas-explorar-constituicoes')),
        matching: find.byType(Container),
      ),
    );
    final decoracaoConstituicoes =
        cardConstituicoes.decoration! as BoxDecoration;
    expect(decoracaoConstituicoes.color, const Color(0xFF2E3036));
    expect(
      (decoracaoConstituicoes.border! as Border).top.color,
      Colors.white.withValues(alpha: 0.10),
    );
    // Clicar em Codigos abre a lista subindo de baixo para cima.
    await tester.dragUntilVisible(
      find.byKey(const Key('mapas-explorar-codigos')),
      find.byType(CustomScrollView),
      const Offset(0, -300),
    );
    await _bombear(tester);
    await tester.tap(find.byKey(const Key('mapas-explorar-codigos')));
    await _bombear(tester);
    expect(find.text('1 lei no catálogo'), findsOneWidget);
    expect(find.text('Código Penal'), findsOneWidget);
    // Folha abre de baixo para cima ate 90 por cento e os
    // icones tem cor propria sem fundo de cor atras, ordem
    // de Mason em 2026-12-19.
    final folhaCatalogo = tester.widget<DraggableScrollableSheet>(
      find.byType(DraggableScrollableSheet),
    );
    expect(folhaCatalogo.initialChildSize, 0.90);
    expect(folhaCatalogo.maxChildSize, 0.90);
    final iconeCabecalho = tester.widget<Icon>(
      find.byKey(const Key('mapas-explorar-cabecalho-icone')),
    );
    expect(iconeCabecalho.color, const Color(0xFF3B82F6));
    expect(iconeCabecalho.size, 28);
    final iconeLei = tester.widget<Icon>(
      find.byKey(const Key('mapas-explorar-icone-lei:cp')),
    );
    expect(iconeLei.color, const Color(0xFFA855F7));
    expect(iconeLei.size, 27);
    await tester.tap(find.byKey(const Key('mapas-explorar-fechar')));
    await _bombear(tester);
    expect(find.text('1 lei no catálogo'), findsNothing);
    expect(find.text('Penal'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Penal').first);
    await _bombear(tester);
    await tester.tap(find.text('Penal').first);
    await _bombear(tester);
    const nomeTemaLongo = 'Classificacao e Especie das Infracoes Penais';
    expect(find.text(nomeTemaLongo), findsOneWidget);
    // Temas em lista simples como era antes, correcao de Mason
    // em 2026-12-19: sem trilha ziguezague, sem rota e sem capa
    // alternando de lado.
    expect(find.text('Trilha de Penal'), findsNothing);
    expect(find.byKey(const Key('mapas-lista-tema-0')), findsOneWidget);
    // Nome inteiro sem abreviar, ordem de Mason em 2026-12-19:
    // quebra em duas linhas ou mais, card cresce na altura
    // natural e titulo sem negrito.
    final tituloTema = tester.widget<Text>(find.text(nomeTemaLongo));
    expect(tituloTema.maxLines, isNull);
    expect(tituloTema.overflow, isNot(TextOverflow.ellipsis));
    expect(tituloTema.softWrap, isTrue);
    expect(tituloTema.style?.fontWeight, FontWeight.w400);
    expect(tester.getSize(find.text(nomeTemaLongo)).height, greaterThan(30));
    expect(
      tester.getSize(find.byKey(const Key('mapas-lista-tema-0'))).height,
      greaterThan(82),
    );

    await tester.tap(find.text(nomeTemaLongo));
    await _bombear(tester);
    expect(find.text('Homicídio'), findsOneWidget);
    final tituloSubtema = tester.widget<Text>(find.text('Homicídio'));
    expect(tituloSubtema.maxLines, isNull);
    expect(tituloSubtema.overflow, isNot(TextOverflow.ellipsis));
    expect(tituloSubtema.style?.fontWeight, FontWeight.w400);
    // Regressao do print: subtema horizontal, nao letra por letra,
    // e todo botao Gerar visivel dentro da largura da tela.
    expect(tester.getSize(find.text('Homicídio')).width, greaterThan(50));
    for (final elemento in find.text('Gerar').evaluate()) {
      final botao = find.ancestor(
        of: find.byWidget(elemento.widget),
        matching: find.byType(FilledButton),
      );
      final retangulo = tester.getRect(botao);
      expect(retangulo.right, lessThanOrEqualTo(412));
      expect(retangulo.width, lessThan(160));
    }

    await tester.tap(find.text('Gerar').last);
    await _bombear(tester);
    expect(find.text('Escolha o Formato Visual'), findsOneWidget);
    // Titulo so, sem rota embaixo, e Mapa Mental principal em
    // destaque com os outros tres menores, ordem de 2026-12-19.
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.textContaining('·'),
      ),
      findsNothing,
    );
    // Sem selo PRINCIPAL e sem check amarelo, correcao de Mason
    // em 2026-12-19: nome inteiro e botao Acessar amarelo nos
    // quatro formatos, com reflexo uma vez em cascata.
    expect(find.text('PRINCIPAL'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byIcon(Icons.check),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Acessar'),
      ),
      findsNWidgets(4),
    );
    for (final formato in [
      'mapa_mental',
      'infografico',
      'fluxograma',
      'diagrama',
    ]) {
      expect(find.byKey(Key('mapas-acessar-$formato')), findsOneWidget);
    }
    final tituloMapa = tester.widget<Text>(find.text('Mapa Mental'));
    expect(tituloMapa.overflow, isNot(TextOverflow.ellipsis));
    expect(tester.getSize(find.text('Mapa Mental')).width, greaterThan(90));
    expect(find.text('Outros formatos'), findsOneWidget);
    // Termos juridicos subindo atras do conteudo do card grande
    // roxo, ordem de Mason em 2026-12-19: uma camada so, dentro
    // do card principal, nunca nos outros formatos.
    expect(
      find.byKey(const Key('mapas-termos-juridicos-subindo')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('mapas-formato-mapa_mental')),
        matching: find.byKey(const Key('mapas-termos-juridicos-subindo')),
      ),
      findsOneWidget,
    );
    for (final termo in ['JUSTIÇA', 'JURISPRUDÊNCIA', 'CONSTITUIÇÃO']) {
      expect(find.text(termo), findsOneWidget);
    }
    final alturaPrincipal = tester
        .getSize(find.byKey(const Key('mapas-formato-mapa_mental')))
        .height;
    // Overflow de 1,2 pixel do print de Mason em 2026-12-19:
    // principal com altura minima e natural, nunca 148 fixos
    // estourando. Outros formatos mais altos, 96 de minimo,
    // para a descricao completa original aparecer inteira,
    // correcao de Mason em 2026-12-19: nunca encurtar o
    // texto nem encolher a fonte para caber em uma linha.
    expect(alturaPrincipal, greaterThanOrEqualTo(148));
    expect(tester.takeException(), isNull);
    for (final outro in ['infografico', 'fluxograma', 'diagrama']) {
      final alturaOutro = tester
          .getSize(find.byKey(Key('mapas-formato-$outro')))
          .height;
      expect(alturaPrincipal, greaterThan(alturaOutro));
      expect(alturaOutro, greaterThanOrEqualTo(96));
    }
    for (final descricao in [
      'Para memorizar números, prazos e destaques',
      'Para decidir passo a passo com Sim ou Não',
      'Para organizar do gênero às espécies',
    ]) {
      final textoDescricao = tester.widget<Text>(find.text(descricao));
      expect(textoDescricao.maxLines, 3);
      expect(textoDescricao.softWrap, isTrue);
      expect(textoDescricao.overflow, TextOverflow.visible);
      expect(textoDescricao.style?.fontSize, 12.5);
      expect(tester.getSize(find.text(descricao)).height, greaterThan(20));
    }
    expect(find.text('Mapa Mental'), findsOneWidget);
    expect(find.text('Infográfico'), findsOneWidget);
    expect(find.text('Fluxograma'), findsOneWidget);
    expect(find.text('Diagrama'), findsOneWidget);

    await tester.tap(find.text('Mapa Mental'));
    await _bombear(tester);
    expect(find.text('Conduta'), findsOneWidget);
    // Ramo compacto mostra o resumo do primeiro item como frase
    // fechada, com ponto final (resumoRamoMapaPrime). O item
    // exato, sem ponto, mora no detalhe ao tocar no ramo.
    expect(find.text('Matar alguém.'), findsOneWidget);
    await tester.ensureVisible(find.text('Conduta'));
    await _bombear(tester);
    await tester.tap(find.text('Conduta'));
    await _bombear(tester);
    expect(find.text('Matar alguém'), findsOneWidget);
    expect(find.text('Dolo ou culpa'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('explorar mapas: contagem por categoria igual ao Vade Mecum',
      () async {
    // Mesma regra do Vade Mecum (categoriaCatalogoLei) e das
    // Pilulas: quem decide e o tipo, nunca o nome comecando com
    // Codigo. Codigo de Etica do Servidor e Decreto e os Codigos
    // de Etica da OAB sao OAB, nao Códigos.
    expect(
      categoriaLeiMapaPrime(
        id: 'ces',
        nome: 'Código de Ética do Servidor Público',
        descricao: 'Decreto nº 1.171/1994',
        tipo: 'lei-especial',
      ),
      'decretos',
    );
    expect(
      categoriaLeiMapaPrime(
        id: 'ced2015',
        nome: 'Código de Ética e Disciplina da OAB',
        descricao: 'Código de Ética e Disciplina (Resolução 02/2015)',
        tipo: 'oab',
      ),
      'oab',
    );
    await semearCacheCatalogoMapasDoDisco();
    final leis = await carregarLeisMapaPrime();
    final contagem = <String, int>{};
    for (final lei in leis) {
      contagem[lei.categoria] = (contagem[lei.categoria] ?? 0) + 1;
    }
    expect(leis, hasLength(138));
    expect(contagem, {
      'constituicoes': 8,
      'codigos': 17,
      'estatutos': 19,
      'leis_penais': 23,
      'oab': 9,
      'ordinarias': 23,
      'complementares': 8,
      'decretos': 1,
      'decretos_leis': 2,
      'leis_especiais': 28,
    });
  });

  test('tema de botao do main tem largura minima finita', () {
    // Trava da causa raiz: Size.fromHeight no tema tem largura
    // infinita e quebra qualquer botao dentro de Row no aplicativo
    // todo. Largura total vem do Column stretch, nao do tema.
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('minimumSize: const Size(0, 56)'));
    expect(main, contains('minimumSize: const Size(0, 48)'));
    expect(main, isNot(contains('minimumSize: const Size.fromHeight')));
  });

  test('mapas: Codigo Penal embutido instantaneo com descricao', () async {
    const item = ItemMapaPrime(
      key: 'lei:cp',
      label: 'Código Penal',
      sub: 'CP',
      categoria: 'codigos',
      slug: 'cp',
    );
    // Cache de artigos mudou para a chave v2: semear a v2 com
    // o original do disco, igual ao aparelho depois da busca.
    final dadosCp = jsonDecode(
        await File('assets/leis/cp.json').readAsString()) as Map;
    final registrosCp = dadosCp['artigos'] as List;
    await CacheConteudoRemoto.gravarJsonCache('vade_mecum_artigos_v2/cp', [
      for (var i = 0; i < registrosCp.length; i++)
        if (registrosCp[i] is List && (registrosCp[i] as List).length >= 3)
          <String, dynamic>{
            'id': 'cp-$i',
            'numero': '${(registrosCp[i] as List)[0]}',
            'epigrafe': '${(registrosCp[i] as List)[1]}',
            'texto': '${(registrosCp[i] as List)[2]}',
            'ordem': i,
            'capitulo': '',
          },
    ]);
    final artigos = await carregarArtigosMapaPrime(item);
    // Mesma base embutida do Vade Mecum, sem esperar o banco:
    // 429 artigos com epigrafe e texto para a descricao da lista.
    expect(artigos, hasLength(429));
    expect(artigos.first.numero, '1');
    expect(artigos.first.epigrafe, 'Anterioridade da Lei');
    expect(
      trechoArtigoMapaPrime(artigos.first.texto),
      startsWith('Não há crime sem lei anterior'),
    );
    // Ordinal duplicado da base nao sobra antes da descricao,
    // print do Codigo Civil arts. 1 a 5 em 2026-12-19: o texto
    // gravado e "Art. 1º. º Toda pessoa..." e a descricao tem
    // que comecar direto na palavra, sem caractere especial.
    expect(
      trechoArtigoMapaPrime(
        'Art. 1º. º Toda pessoa é capaz de direitos e deveres '
        'na ordem civil.',
      ),
      startsWith('Toda pessoa é capaz'),
    );
    expect(
      trechoArtigoMapaPrime('Art. 2º. ºA personalidade civil'),
      startsWith('A personalidade civil'),
    );
    // Nota editorial entre parenteses sai da descricao quando
    // ha texto do artigo, comportamento novo da lib: a descricao
    // comeca direto no texto, sem a nota de revogacao.
    expect(
      trechoArtigoMapaPrime(
        'Art. 155. Subtrair coisa alheia móvel. '
        '(Revogado pela Lei nº 11.106)',
      ),
      'Subtrair coisa alheia móvel.',
    );
    // Artigo que e so a nota de revogado continua aparecendo
    // inteiro: sem isso a descricao nasce vazia e a pessoa nao
    // sabe que o artigo foi revogado.
    expect(
      trechoArtigoMapaPrime('Art. 240. (Revogado pela Lei nº 11.106)'),
      startsWith('(Revogado'),
    );
    expect(identical(artigos, artigosMapaPrimeEmCache(item)), isTrue);
    final fonte = _fonteMapasPrime();
    expect(fonte, contains('buscarArtigosLeiRemota'));
    expect(fonte, contains('take(_limiteArtigosMapa)'));
    expect(fonte, contains('mapas-artigos-mostrar-mais'));
    expect(fonte, contains('SliverList.builder'));
    expect(fonte, isNot(contains('Ver Mapa')));
  });

  testWidgets('mapas: artigos da lei todos com a mesma altura', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _precarregarPilotos(tester);
    await tester.pumpWidget(
      MaterialApp(
        // Mesma fonte do aplicativo: medir o titulo sem o estilo
        // herdado estourava 11 pixels no art. 15.
        theme: ThemeData(fontFamily: 'Barlow'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.3),
          ),
          child: child!,
        ),
        home: Scaffold(
          body: TelaMapasMentaisPrime(
            carregarCatalogo: () async => const [
              AreaCatalogoPrime(area: 'Direito Penal', total: 1, temas: []),
            ],
            carregarLeis: () async => const [
              ItemMapaPrime(
                key: 'lei:cp',
                label: 'Código Penal',
                sub: 'CP',
                categoria: 'codigos',
                slug: 'cp',
              ),
            ],
            carregarProntos: () async => const [
              VisualMapaPrime(
                id: 'v8',
                tipo: 'mapa_mental',
                categoria: 'codigos',
                itemKey: 'lei:cp#art-8',
                label: 'Código Penal',
                titulo: 'Art. 8',
                conteudo: {'resumo': 'pronto'},
              ),
            ],
            carregarArtigos: (item) async => const [
              ArtigoMapaPrime(
                id: 'a8',
                numero: '8',
                texto: 'A pena cumprida no estrangeiro atenua a pena imposta.',
              ),
              ArtigoMapaPrime(
                id: 'a9',
                numero: '9',
                epigrafe: 'Eficácia de sentença estrangeira',
                texto: 'A sentença estrangeira, quando a aplicação da lei brasileira produz as mesmas consequências.',
              ),
              ArtigoMapaPrime(
                id: 'a10',
                numero: '10',
                epigrafe: 'Contagem de prazo',
              ),
              ArtigoMapaPrime(
                id: 'a11',
                numero: '11',
                epigrafe: 'Frações não computáveis da pena',
                texto: 'Desprezam-se, nas penas privativas de liberdade e nas restritivas de direitos, as frações de dia.',
              ),
              // Art. 15 do print de Mason: titulo em duas linhas
              // com descricao em duas, overflow de 11 pixels.
              ArtigoMapaPrime(
                id: 'a15',
                numero: '15',
                epigrafe: 'Desistência voluntária e arrependimento eficaz',
                texto: 'O agente que, voluntariamente, desiste de prosseguir na execução ou impede que o resultado se produza, só responde pelos atos já praticados.',
              ),
            ],
            podeGerar: true,
          ),
        ),
      ),
    );
    // A tela so monta as leis depois que os pilotos terminam:
    // esperar a quantidade da capa, que so nasce no mesmo
    // setState das leis, em vez da contagem da categoria, que
    // mora no Explorar Catalogo abaixo da dobra e pode nem
    // estar na arvore ainda (build 165.3). Depois rolar ate a
    // categoria e conferir a contagem dela na tela.
    await _esperarReal(
      tester,
      find.byKey(const ValueKey('mapas-capa-quantidade')),
    );
    await tester.dragUntilVisible(
      find.byKey(const Key('mapas-explorar-codigos')),
      find.byType(CustomScrollView),
      const Offset(0, -300),
    );
    await _bombear(tester);
    expect(find.text('1 lei'), findsOneWidget);
    await tester.tap(find.byKey(const Key('mapas-explorar-codigos')));
    await _bombear(tester);
    await tester.tap(find.text('Código Penal'));
    await _bombear(tester);
    final alturas = <double>[];
    for (final numero in ['8', '9', '10', '11', '15']) {
      await tester.dragUntilVisible(
        find.byKey(ValueKey('mapas-artigo-card-$numero')),
        find.byType(CustomScrollView),
        const Offset(0, -300),
      );
      await _bombear(tester);
      alturas.add(
        tester.getSize(find.byKey(ValueKey('mapas-artigo-card-$numero'))).height,
      );
    }
    // Mesmo tamanho para todos, mesmo com epigrafe longa, sem
    // epigrafe e sem trecho, com fonte ampliada e sem overflow.
    expect(alturas.toSet(), hasLength(1));
    expect(alturas.first, greaterThan(76));
    expect(find.textContaining('Eficácia de sentença estrangeira'), findsOneWidget);
    // Descricao de volta na lista e botao so Ver, sem o rotulo antigo.
    expect(
      find.textContaining('A pena cumprida no estrangeiro'),
      findsOneWidget,
    );
    // Botao pelo estado: art. 8 pronto mostra Ver, os outros
    // mostram Gerar, nunca o rotulo antigo.
    for (final numero in ['8', '9', '10', '11', '15']) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey('mapas-artigo-card-$numero')),
          matching: find.text(numero == '8' ? 'Ver' : 'Gerar'),
        ),
        findsOneWidget,
        reason: 'card do art. $numero com botao pelo estado',
      );
    }
    expect(find.text('Ver'), findsOneWidget);
    expect(find.text('Gerar'), findsNWidgets(4));
    expect(find.text('Ver Mapa'), findsNothing);
    expect(
      find.textContaining('Desistência voluntária e arrependimento eficaz'),
      findsOneWidget,
    );
    // Medida com o estilo herdado e altura de linha explicita
    // igual na medida e no card, trava do overflow do art. 15.
    final fonte = _fonteMapasPrime();
    // Ver com fundo roxo solido e sem verde, ordem de Mason em
    // 2026-12-19, nos dois lugares: subtemas e artigos.
    expect(fonte, isNot(contains('0xFF059669')));
    expect(': const Color(0xFF9333EA),'.allMatches(fonte).length, 2);
    expect(fonte, contains('style: DefaultTextStyle.of(context).style'));
    expect('height: 1.43'.allMatches(fonte).length, greaterThanOrEqualTo(4));
    expect(tester.takeException(), isNull);
  });

  test('capitulos da lei nascem dos titulos estruturais da base', () {
    // Estatuto da OAB do print de Mason em 2026-12-19: titulo e
    // capitulo gravados na base marcam os artigos seguintes, sem
    // virar card e sem faixa inventada.
    final artigos = atribuirCapitulosMapaPrime(const [
      ArtigoMapaPrime(
        id: 't1',
        numero: 'TÍTULO I',
        texto: 'TÍTULO I\nDa Advocacia',
      ),
      ArtigoMapaPrime(
        id: 'c1',
        numero: 'CAPÍTULO I',
        texto: 'CAPÍTULO I\nDa Atividade de Advocacia',
      ),
      ArtigoMapaPrime(id: 'a1', numero: '1', texto: 'Art. 1. Sao atividades.'),
      ArtigoMapaPrime(
        id: 'c2',
        numero: 'CAPÍTULO II',
        texto: 'CAPÍTULO II\nDOS DIREITOS DO ADVOGADO',
      ),
      ArtigoMapaPrime(id: 'a7', numero: '7', texto: 'Art. 7. Sao direitos.'),
      ArtigoMapaPrime(
        id: 't4',
        numero: 'TÍTULO IV',
        texto: 'TÍTULO IV\nDas Disposicoes Gerais e Transitorias',
      ),
      ArtigoMapaPrime(id: 'a87', numero: '87', texto: 'Art. 87. Vigencia.'),
    ]);
    expect(artigos, hasLength(3));
    expect(
      artigos[0].capitulo,
      'Título I · Da Advocacia › Capítulo I · Da Atividade de Advocacia',
    );
    expect(
      artigos[1].capitulo,
      'Título I · Da Advocacia › Capítulo II · Dos Direitos do Advogado',
    );
    // Titulo novo apaga o capitulo do titulo anterior.
    expect(
      artigos[2].capitulo,
      'Título IV · Das Disposicoes Gerais e Transitorias',
    );
  });

  testWidgets(
    'mapas: alternancia todos capitulos favoritos depois da busca',
    (tester) async {
      // Favorito salvo na reserva local, mesma chave da tabela
      // mapas_favoritos da conta: lei:eoab#art-2.
      SharedPreferences.setMockInitialValues({
        'vj:favoritos': '["lei:eoab#art-2"]',
      });
      tester.view.physicalSize = const Size(360, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _precarregarPilotos(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Barlow'),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: TelaMapasMentaisPrime(
              carregarCatalogo: () async => const [
                AreaCatalogoPrime(area: 'Direito Penal', total: 1, temas: []),
              ],
              carregarLeis: () async => const [
                ItemMapaPrime(
                  key: 'lei:eoab',
                  label: 'Estatuto da OAB',
                  sub: 'EOAB · 96 artigos',
                  categoria: 'estatutos',
                  slug: 'eoab',
                ),
              ],
              carregarProntos: () async => const [],
              carregarArtigos: (item) async => atribuirCapitulosMapaPrime(
                const [
                  ArtigoMapaPrime(
                    id: 't1',
                    numero: 'TÍTULO I',
                    texto: 'TÍTULO I\nDa Advocacia',
                  ),
                  ArtigoMapaPrime(
                    id: 'c1',
                    numero: 'CAPÍTULO I',
                    texto: 'CAPÍTULO I\nDa Atividade de Advocacia',
                  ),
                  ArtigoMapaPrime(
                    id: 'a1',
                    numero: '1',
                    texto: 'Sao atividades privativas de advocacia.',
                  ),
                  ArtigoMapaPrime(
                    id: 'a2',
                    numero: '2',
                    texto: 'O advogado e indispensavel a administracao.',
                  ),
                  ArtigoMapaPrime(
                    id: 'c2',
                    numero: 'CAPÍTULO II',
                    texto: 'CAPÍTULO II\nDos Direitos do Advogado',
                  ),
                  ArtigoMapaPrime(
                    id: 'a7',
                    numero: '7',
                    texto: 'Sao direitos do advogado.',
                  ),
                ],
              ),
              podeGerar: true,
            ),
          ),
        ),
      );
      // Leis so montam depois que os pilotos terminam: esperar
      // a quantidade da capa, que so nasce no mesmo setState
      // das leis, em vez da contagem da categoria abaixo da
      // dobra (build 165.3). Depois rolar ate a categoria e
      // conferir a contagem dela na tela.
      await _esperarReal(
        tester,
        find.textContaining('mapas mentais disponíveis'),
      );
      await tester.dragUntilVisible(
        find.byKey(const Key('mapas-explorar-estatutos')),
        find.byType(CustomScrollView),
        const Offset(0, -300),
      );
      await _bombear(tester);
      expect(find.text('1 lei'), findsOneWidget);
      await tester.tap(find.byKey(const Key('mapas-explorar-estatutos')));
      await _bombear(tester);
      await tester.tap(find.text('Estatuto da OAB'));
      await _bombear(tester);
      // Alternancia logo depois da busca, com contagem real.
      expect(find.byKey(const Key('mapas-aba-artigos-todos')), findsOneWidget);
      expect(
        find.byKey(const Key('mapas-aba-artigos-capitulos')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('mapas-aba-artigos-favoritos')),
        findsOneWidget,
      );
      expect(find.text('3 artigos'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('mapas-artigo-card-1')),
        findsOneWidget,
      );
      // Capitulos separa pelo capitulo da lei, com cabecalho.
      await tester.tap(find.byKey(const Key('mapas-aba-artigos-capitulos')));
      await _bombear(tester);
      expect(find.text('3 artigos em 2 capítulos'), findsOneWidget);
      expect(
        find.textContaining('Capítulo I · Da Atividade de Advocacia'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Capítulo II · Dos Direitos do Advogado'),
        findsOneWidget,
      );
      // Favoritos mostra so o favoritado desta lei.
      await tester.tap(find.byKey(const Key('mapas-aba-artigos-favoritos')));
      await _bombear(tester);
      expect(find.text('1 favorito nesta lei'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('mapas-artigo-card-2')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('mapas-artigo-card-1')), findsNothing);
      expect(find.byKey(const ValueKey('mapas-artigo-card-7')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
