import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/notificacoes_central.dart';
import 'package:estudos_juridicos_flutter/notificacoes_conta.dart';

void main() {
  final agora = DateTime(2026, 12, 19, 12);
  final itens = [
    ItemNotificacaoEstudos(
      id: 'noticia:1',
      tipo: 'noticia',
      titulo: 'STF decide tema jurídico do dia',
      subtitulo: 'Resumo da notícia que chegou',
      dataIso: DateTime(2026, 12, 19, 11, 30).toIso8601String(),
      destinoId: '1',
      fonteLabel: 'Migalhas',
    ),
    ItemNotificacaoEstudos(
      id: 'boletim:2',
      tipo: 'boletim',
      titulo: 'Boletim jurídico de hoje',
      subtitulo: 'Normas novas em áudio',
      dataIso: DateTime(2026, 12, 19, 7).toIso8601String(),
      destinoId: '2',
      fonteLabel: 'Boletim jurídico',
      variante: 'juridico',
    ),
  ];

  testWidgets(
      'central abre tela toda da esquerda, lista noticia e boletim e abre item regra 620',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    ItemNotificacaoEstudos? aberto;

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: IconButton(
              key: const Key('sino'),
              icon: const Icon(Icons.notifications_none),
              onPressed: () => abrirCentralNotificacoesEstudos(
                context,
                onAbrirItem: (_, item) => aberto = item,
                carregarItens: () async => itens,
              ),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.byKey(const Key('sino')));
    // Avanca um trecho da transicao de 320 ms: no primeiro quadro
    // a pagina nova ainda pode nao ter entrado na arvore visivel
    // do finder, e no fim o deslocamento ja e zero.
    await tester.pump(const Duration(milliseconds: 80));
    // No meio da transicao a pagina ainda esta deslocada para a
    // esquerda, provando a entrada da esquerda para a direita.
    final deslocamento = tester
        .widgetList<SlideTransition>(
            find.byType(SlideTransition, skipOffstage: false))
        .map((e) => e.position.value.dx)
        .where((dx) => dx < 0)
        .toList();
    expect(deslocamento, isNotEmpty);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('central-notificacoes')), findsOneWidget);
    final tamanho =
        tester.getSize(find.byKey(const Key('central-notificacoes')));
    expect(tamanho.width, 390);
    expect(tamanho.height, 844);
    expect(find.text('Notificações'), findsOneWidget);
    expect(find.text('STF decide tema jurídico do dia'), findsOneWidget);
    await tester.tap(find.byKey(const Key('notificacao-noticia:1')));
    await tester.pumpAndSettle();
    expect(aberto?.destinoId, '1');
  });

  testWidgets('cada noticia e boletim e uma notificacao propria com filtro',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ItemNotificacaoEstudos? aberto;
    await tester.pumpWidget(MaterialApp(
      home: TelaCentralNotificacoes(
        agora: agora,
        carregarItens: () async => itens,
        onAbrirItem: (_, item) => aberto = item,
      ),
    ));
    // A carga le SharedPreferences pelo relogio real: esperar o
    // item nascer em runAsync intercalado com pump, em vez de
    // confiar so no pumpAndSettle, que pode voltar com a lista
    // ainda carregando sob carga da suite.
    for (var i = 0;
        i < 50 &&
            find.text('STF decide tema jurídico do dia').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('HOJE'), findsOneWidget);
    expect(find.text('STF decide tema jurídico do dia'), findsOneWidget);
    expect(find.text('Boletim jurídico de hoje'), findsOneWidget);
    expect(find.text('Todas · 2'), findsOneWidget);
    expect(find.text('Notícias · 1'), findsOneWidget);
    expect(find.text('Boletins · 1'), findsOneWidget);
    expect(find.textContaining('2 não lidas'), findsOneWidget);

    // O chip Boletins nasce fora da largura de 390, depois de
    // Todas e Noticias: rolar a fileira ate ele entrar antes
    // de tocar, senao o toque cai fora da tela e nao filtra.
    await tester.ensureVisible(
        find.byKey(const Key('notificacoes-filtro-boletins')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notificacoes-filtro-boletins')));
    await tester.pumpAndSettle();
    // Filtro Boletins mostra so boletim: a noticia sai da lista,
    // cada item continua sendo uma notificacao propria.
    expect(find.text('STF decide tema jurídico do dia'), findsNothing);
    expect(find.text('Boletim jurídico de hoje'), findsOneWidget);

    await tester.tap(find.byKey(const Key('notificacao-boletim:2')));
    await tester.pumpAndSettle();
    expect(aberto?.destinoId, '2');
    expect(find.textContaining('2 não lidas'), findsOneWidget);
  });

  test('sino usa central tela toda e nao folha placeholder', () {
    final main = File('lib/main.dart').readAsStringSync();
    final central = File('lib/notificacoes_central.dart').readAsStringSync();
    expect(main, contains('abrirCentralNotificacoesEstudosDeferred('));
    expect(main, contains('TelaFeed('));
    expect(main, contains('TelaBoletins('));
    expect(main, isNot(contains('Push de verdade depende')));
    expect(central, contains("settings: const RouteSettings(name: '/notificacoes')"));
    // Regra 620: central entra da esquerda para a direita.
    expect(central, contains('begin: const Offset(-1.0, 0.0)'));
    expect(central, contains(".from('noticias_juridicas')"));
    expect(central, contains(".from('boletins_juridicos')"));
    expect(central, contains('onPostgresChanges'));
    expect(central, contains('Timer.periodic'));
    expect(central, contains("'Ver todas'"));
    expect(central, contains("'Limpar'"));
    final conta = File('lib/notificacoes_conta.dart').readAsStringSync();
    expect(conta, contains("from('notificacoes_estado')"));
    expect(conta, contains('quantidadeNotificacoesNaoLidasEstudos'));
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    expect(design, contains(r"listaAcoes[i].$2 == 'Notificações'"));
  });

  testWidgets(
      'regra 535: sem contorno, capa presente e ordem recente primeiro',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Entrada embaralhada de proposito, igual a geracao em lote
    // 20, 22, 21 e 23: a tela ordena 23, 22, 21 e 20.
    final embaralhados = [
      for (final dia in [20, 22, 21, 23])
        ItemNotificacaoEstudos(
          id: 'boletim:$dia',
          tipo: 'boletim',
          titulo: 'Boletim de Concursos de $dia de dezembro',
          subtitulo: 'Manchete e resumo de cada concurso',
          dataIso: DateTime(2026, 12, dia).toIso8601String(),
          destinoId: '$dia',
          imagemUrl: 'https://exemplo.com/capa-$dia.jpg',
          fonteLabel: 'Boletim de Concursos',
          variante: 'concursos',
        ),
    ];
    await tester.pumpWidget(MaterialApp(
      home: TelaCentralNotificacoes(
        agora: DateTime(2026, 12, 23, 21, 30),
        carregarItens: () async => embaralhados,
      ),
    ));
    for (var i = 0;
        i < 50 &&
            find
                .text('Boletim de Concursos de 23 de dezembro')
                .evaluate()
                .isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }
    await tester.pump();

    final posicoes = [
      for (final dia in [23, 22, 21, 20])
        tester
            .getTopLeft(find.text('Boletim de Concursos de $dia de dezembro'))
            .dy,
    ];
    expect(posicoes, orderedEquals([...posicoes]..sort()));
    // Capa real em cada card, nunca icone generico com imagem.
    expect(find.byType(Image), findsNWidgets(4));
    // Nenhum card com contorno, nem o laranja de nao lida.
    // A trava olha so os containers dentro dos cards, divisoria
    // de cabecalho da tela nao e contorno de card.
    for (final dia in [23, 22, 21, 20]) {
      final card = find.byKey(Key('notificacao-boletim:$dia'));
      expect(card, findsOneWidget);
      for (final container in tester.widgetList<Container>(
          find.descendant(of: card, matching: find.byType(Container)))) {
        final decoracao = container.decoration;
        if (decoracao is BoxDecoration) {
          expect(decoracao.border, isNull);
        }
      }
    }
  });

  test('regra 535: capa da noticia e do conteudo, sem contorno no codigo',
      () {
    expect(
      capaNotificacaoDeLinha({
        'imagem_url': '',
        'conteudo_md':
            '<img width="450" src="https://blog.grancursosonline.com.br/capa.webp"> texto',
      }),
      'https://blog.grancursosonline.com.br/capa.webp',
    );
    expect(
      capaNotificacaoDeLinha({'imagem_url': 'http://exemplo.com/a.jpg'}),
      'https://exemplo.com/a.jpg',
    );
    expect(capaNotificacaoDeLinha({'imagem_url': ''}), isNull);
    final central = File('lib/notificacoes_central.dart').readAsStringSync();
    expect(central, isNot(contains('Border.all')));
    expect(central, contains('WebHtmlElementStrategy.fallback'));
    expect(central, contains('dataRef.isNotEmpty ? dataRef : criado'));
  });

  test('vigia 2026-12-25: item lido e apagado entra uma vez, como apagado',
      () {
    final linhas = linhasEstadoNotificacoesEstudos(
      usuarioId: 'usuario-1',
      lidas: {'noticia:1', 'noticia:2'},
      apagadas: {'noticia:1'},
    );
    expect(linhas, hasLength(2));
    expect(
      linhas.singleWhere((l) => l['item_id'] == 'noticia:1')['estado'],
      'apagada',
    );
    expect(
      linhas.singleWhere((l) => l['item_id'] == 'noticia:2')['estado'],
      'lida',
    );
  });
}
