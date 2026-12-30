// Trava da estrutura de Licoes, regra 468: trilhas de leis e
// sumulas, etapas fixas, progresso percentual, sequencia de
// dias, painel com busca propria e atalhos, lei em tela
// inteira com titulos em alternancia regra 650. Conteudo nao e
// inventado, etapa sem conteudo diz aguardando.
import 'dart:io';

import 'package:estudos_juridicos_flutter/licoes_estrutura.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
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
      const MaterialApp(
        home: TelaLicoesEstrutura(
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
    // Decks por categoria: Constituicao, Codigos e Sumulas em
    // cards, lei especifica so na tela de escolha do deck.
    expect(find.byKey(const Key('licoes-deck-codigos')), findsOneWidget);
    expect(find.text('Códigos'), findsWidgets);
    expect(find.textContaining('427 lições'), findsWidgets);
  });

  testWidgets('lei em tela inteira com barra e titulos regra 650', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: TelaLicoesEstrutura(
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
    // Deck Codigos abre a escolha da lei, lei abre a trilha.
    await tester.tap(find.byKey(const Key('licoes-deck-codigos')));
    await tester.pump(const Duration(milliseconds: 300));
    // Mesma linha existe na tela de baixo; a da escolha e a
    // ultima, na rota empurrada por cima.
    final linhaCp =
        find.byKey(const Key('licoes-trilha-linha-lei:cp')).last;
    await tester.ensureVisible(linhaCp);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(linhaCp);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('licoes-trilha-lei:cp')), findsOneWidget);
    expect(
      find.text('0 de 427 lições concluídas nesta trilha'),
      findsOneWidget,
    );
    // Regra 650: sem tags Todos, Concluidos e Favoritos na
    // lei aberta, menu de titulos igual ao das Pilulas.
    expect(find.byKey(const Key('licoes-filtro-concluidos')), findsNothing);
    expect(find.byKey(const Key('licoes-filtro-favoritos')), findsNothing);
    expect(find.byKey(const Key('licoes-titulos')), findsOneWidget);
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
      'licoes-titulos',
      'licoes-voltar-topo',
      'TitulosCapitulosAudioEstudos',
      'licoes-titulo-',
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

  testWidgets('regra 681 sem desafio diario na tela', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: TelaLicoesEstrutura(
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
    await tester.scrollUntilVisible(find.text('Desafio diário'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Desafio diário'), findsNothing); // regra 681
    expect(find.textContaining('Você fez 0 de 6'), findsNothing); // regra 681
  });
}
