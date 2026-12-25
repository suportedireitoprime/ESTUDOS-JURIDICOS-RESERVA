// Trava da estrutura de Licoes, regra 468: trilhas de leis e
// sumulas, etapas fixas, progresso percentual, sequencia de
// dias, painel com busca propria e atalhos, folha da trilha
// com Todos, Concluidos e Favoritos. Conteudo em massa nao e
// inventado, etapa sem conteudo diz aguardando.
import 'dart:io';

import 'package:estudos_juridicos_flutter/licoes_estrutura.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Fonte real do aplicativo: sem ela o teste mede na fonte
  // quadrada de teste, bem mais larga que a Barlow da tela, e
  // o cartao do desafio e os decks estouram so na metrica.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final peso in [400, 500, 600, 700, 800]) {
      final fonte = FontLoader('Barlow')
        ..addFont(rootBundle.load('assets/fonts/barlow-$peso.ttf'));
      await fonte.load();
    }
    final playfair = FontLoader('PlayfairDisplay')
      ..addFont(rootBundle.load('assets/fonts/playfair.ttf'))
      ..addFont(rootBundle.load('assets/fonts/playfair-italic.ttf'));
    await playfair.load();
  });

  test('etapas fixas da licao na ordem', () {
    expect(etapasLicaoEstudos.map((e) => e.$1).toList(), [
      'texto',
      'audio',
      'questoes',
      'flashcards',
      'revisao',
      'conclusao',
    ]);
  });

  test('percentual e conclusao pelas 6 etapas', () {
    const p = ProgressoLicao(chave: 'lei:cp:1');
    final metade = p.copyWith(etapasFeitas: {'texto', 'audio', 'questoes'});
    expect(metade.percentual, 50);
    expect(metade.concluida, isFalse);
    final tudo = p.copyWith(
      etapasFeitas: {
        'texto',
        'audio',
        'questoes',
        'flashcards',
        'revisao',
        'conclusao',
      },
    );
    expect(tudo.percentual, 100);
    expect(tudo.concluida, isTrue);
  });

  test('sequencia de dias seguidos', () {
    final hoje = DateTime(2026, 12, 23);
    expect(
      sequenciaDiasLicoes({
        hoje,
        DateTime(2026, 12, 22),
        DateTime(2026, 12, 21),
      }, hoje),
      3,
    );
    expect(sequenciaDiasLicoes({DateTime(2026, 12, 20)}, hoje), 0);
    expect(sequenciaDiasLicoes({DateTime(2026, 12, 22)}, hoje), 1);
  });

  test('piloto CP 1 a 5 reconhecido, resto estrutura', () {
    LicaoCatalogo item(String numero) => LicaoCatalogo(
      chave: 'lei:cp:$numero',
      tipo: 'lei',
      trilhaSlug: 'lei:cp',
      trilhaNome: 'Código Penal',
      titulo: 'Art. $numero',
      subtitulo: '',
      ordem: int.parse(numero),
      status: 'publicada',
      etapasProntas: const {'texto'},
      leiSlug: 'cp',
      artigoNumero: numero,
    );
    expect(item('1').artigoCpPiloto, 1);
    expect(item('5').artigoCpPiloto, 5);
    expect(item('6').artigoCpPiloto, isNull);
  });

  test('sql da estrutura com catalogo, conta, rls e em alta', () {
    final sql = File('docs/sql/licoes_estrutura_2026_12_23.sql')
        .readAsStringSync();
    for (final trecho in [
      'licoes_catalogo',
      'licoes_progresso_conta',
      'licoes_atividade_diaria',
      'licoes_registrar_etapa',
      'licoes_registrar_abertura',
      'licoes_em_alta',
      'licoes_trilhas_resumo',
      'enable row level security',
      'lei_seca_licoes_bkp_20261223_estrutura',
      "artigo_numero !~ '^[0-9]'",
    ]) {
      expect(sql, contains(trecho), reason: trecho);
    }
  });

  testWidgets('tela mostra painel, atalhos, dia a dia e sumulas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Barlow'),
        home: const TelaLicoesEstrutura(
          trilhasIniciais: [
            TrilhaLicoes(
              slug: 'lei:cp',
              nome: 'Código Penal',
              tipo: 'lei',
              total: 427,
              publicadas: 5,
            ),
            TrilhaLicoes(
              slug: 'sumula:STF',
              nome: 'Súmulas STF',
              tipo: 'sumula',
              total: 800,
            ),
          ],
          progressoInicial: {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('licoes-painel-padrao-aulas')), findsOneWidget);
    expect(find.byKey(const Key('licoes-busca-preta-padrao')), findsOneWidget);
    for (final rotulo in ['Desempenho', 'Favoritos', 'Recentes', 'Em Alta']) {
      expect(find.text(rotulo), findsOneWidget, reason: rotulo);
    }
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pump(const Duration(milliseconds: 300));
    // Secoes novas: decks por categoria e leis mais cobradas,
    // titulo renderizado em caixa alta.
    expect(find.text('DECKS POR CATEGORIA'), findsOneWidget);
    expect(find.text('LEIS MAIS COBRADAS'), findsOneWidget);
    expect(find.text('Código Penal'), findsWidgets);
    expect(find.textContaining('427 lições'), findsWidgets);
  });

  testWidgets('folha da trilha com barra e filtros', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Barlow'),
        home: const TelaLicoesEstrutura(
          trilhasIniciais: [
            TrilhaLicoes(
              slug: 'lei:cp',
              nome: 'Código Penal',
              tipo: 'lei',
              total: 427,
              publicadas: 5,
            ),
          ],
          progressoInicial: {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Código Penal').last);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('licoes-trilha-lei:cp')), findsOneWidget);
    expect(
      find.text('0 de 427 lições concluídas nesta trilha'),
      findsOneWidget,
    );
    // Favoritos tambem e atalho do painel atras da folha.
    for (final rotulo in ['Todos', 'Concluídos', 'Favoritos']) {
      expect(find.text(rotulo), findsWidgets, reason: rotulo);
    }
    expect(find.byKey(const Key('licoes-filtro-concluidos')), findsOneWidget);
    expect(find.byKey(const Key('licoes-filtro-favoritos')), findsOneWidget);
  });

  test('atalhos de licoes tocaveis pela chave', () {
    final fonte = File('lib/licoes_estrutura.dart').readAsStringSync();
    expect(fonte, contains('_abrirLicaoPorChave(p.chave)'));
    expect(fonte, contains('_abrirLicaoPorChave(item.chave)'));
    expect(fonte, contains("() => _abrirAtalho('favoritos')"));
  });

  test('regra 542 cor indigo, sem negrito, desafio, zigzag e topo', () {
    final fonte = File('lib/licoes_estrutura.dart').readAsStringSync();
    final tema = File('lib/tema_estudos.dart').readAsStringSync();
    expect(tema, contains('corLicoesEstudos = Color(0xFF4338CA)'));
    expect(fonte, contains('assets/images/licoes-painel.webp'));
    expect(fonte, isNot(contains('FontWeight.w900')));
    expect(fonte, isNot(contains('FontWeight.w800')));
    expect(fonte, isNot(contains('0xFF22C55E')));
    for (final trecho in [
      'Desafio diário',
      'licoes-desafio-continuar',
      'licoes-capitulos',
      'licoes-voltar-topo',
      'licoes-fechar-trilha',
      'licoes-faixa-capitulo',
      'licoes-trilha-continuar',
      'licoes-fechar-etapas',
    ]) {
      expect(fonte, contains(trecho), reason: trecho);
    }
    expect(estrelasLicoes(0), 0);
    expect(estrelasLicoes(.5), 1);
    expect(estrelasLicoes(.8), 2);
    expect(estrelasLicoes(1), 3);
    LicaoCatalogo item(int ordem, String sub) => LicaoCatalogo(
      chave: 'lei:cf:$ordem',
      tipo: 'lei',
      trilhaSlug: 'lei:cf',
      trilhaNome: 'Constituição Federal',
      titulo: 'Art. $ordem',
      subtitulo: sub,
      ordem: ordem,
      status: 'estrutura',
      etapasProntas: const {},
    );
    expect(
      grupoCapituloLicao(item(1, 'Capítulo I dos princípios')),
      contains('Capítulo I'),
    );
    expect(grupoCapituloLicao(item(25, '')), 'Artigos 21 a 30');
    // Regra 568: capitulo real do banco manda no grupo.
    expect(grupoCapituloLicao(item(40, '')), 'Artigos 31 a 40');
  });

  testWidgets('desafio diario aparece com meta honesta zero', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Barlow'),
        home: const TelaLicoesEstrutura(
          trilhasIniciais: [
            TrilhaLicoes(
              slug: 'lei:cf',
              nome: 'Constituição Federal',
              tipo: 'lei',
              total: 293,
            ),
          ],
          progressoInicial: {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Desafio diário'), findsOneWidget);
    expect(find.textContaining('Você fez 0 de 6'), findsOneWidget);
  });
}
