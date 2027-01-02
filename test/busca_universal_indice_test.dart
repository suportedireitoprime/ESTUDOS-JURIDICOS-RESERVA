import 'dart:io';

import 'package:estudos_juridicos_flutter/busca_universal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('indice sincrono tem slug e destino para funcao e lei', () {
    final indice = indiceFuncoesLeisBuscaUniversal();
    final funcoes = indice.where((i) => i.tipo == 'Função').toList();
    final leis = indice.where((i) => i.tipo == 'Lei').toList();
    expect(funcoes, hasLength(51));
    expect(leis.length, greaterThanOrEqualTo(100));
    expect(funcoes.every((i) => i.slug.startsWith('funcao/')), isTrue);
    expect(leis.every((i) => i.slug.startsWith('lei/')), isTrue);
    expect(indice.every((i) => i.destino.isNotEmpty), isTrue);
    expect(slugBuscaUniversal('Princípios Penais'), 'principios-penais');
    expect(funcoes.map((i) => i.slug).toSet(), hasLength(51));
    expect(funcoes.map((i) => i.slug), contains('funcao/tutoriais'));
    expect(funcoes.map((i) => i.slug), contains('funcao/questoes'));
    expect(funcoes.map((i) => i.slug), contains('funcao/flashcards'));
  });

  test('casa por palavras sem acento e em qualquer ordem', () {
    expect(casaBuscaUniversal('Princípios do Direito Penal', 'penais principios'),
        isFalse);
    expect(casaBuscaUniversal('resumo principios penais', 'princípios penais'),
        isTrue);
    expect(casaBuscaUniversal('Constituição Federal', 'constituicao'), isTrue);
  });

  test('toda funcao da busca tem rota real ou destino no Inicio', () {
    final fonteMain = File('lib/main.dart').readAsStringSync();
    final fonteBusca = File('lib/busca_universal.dart').readAsStringSync();
    final indice = indiceFuncoesLeisBuscaUniversal()
        .where((i) => i.tipo == 'Função');
    for (final item in indice) {
      final id = item.slug.replaceFirst('funcao/', '');
      final temCallback = fonteMain.contains("case '$id':");
      final temRota = fonteBusca.contains("id: '$id',") &&
          fonteBusca.contains("rota: '/");
      expect(temCallback || temRota, isTrue,
          reason: 'funcao $id sem rota nem redirecionamento');
    }
    expect(fonteBusca, contains("rota: '/tutoriais'"));
    expect(fonteBusca, contains("rota: '/estudos/questoes'"));
    expect(fonteBusca, contains("rota: '/estudos/flashcards'"));
  });

  testWidgets('tela toda sem sugestoes e cada aba so o seu tipo',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? aberta;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => abrirBuscaUniversalEstudos(context,
                onAbrirFuncao: (id) => aberta = id),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('abrir'));
    // Sem pumpAndSettle: o buraco negro discreto do cabecalho
    // anima enquanto a busca esta visivel.
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('busca-universal-tela-toda')),
        findsOneWidget);
    expect(
        tester.getSize(find.byKey(const Key('busca-universal-tela-toda'))),
        const Size(390, 844));
    expect(find.byKey(const Key('busca-universal-buraco-negro')),
        findsOneWidget);
    expect(find.byKey(const Key('busca-universal-campo')), findsOneWidget);
    expect(find.text('Encontre sem perder o rumo'), findsOneWidget);
    expect(find.text('SUGESTÕES RÁPIDAS'), findsNothing);
    expect(find.text('Princípios penais'), findsNothing);
    // Abertura limpa, regra 528: sem menu de alternancia, sem
    // lista de leis nem de funcoes, so o convite para digitar.
    expect(find.byKey(const Key('busca-universal-inicial')),
        findsOneWidget);
    expect(find.byKey(const Key('busca-universal-abas')), findsNothing);
    expect(find.text('Tudo'), findsNothing);
    expect(find.text('FUNÇÕES'), findsNothing);
    expect(find.text('Funções'), findsNothing);
    expect(find.text('LEIS'), findsNothing);
    expect(find.text('Vade Mecum'), findsNothing);
    expect(find.text('Constituição Federal de 1988'), findsNothing);

    // Digitar mostra a alternancia de categorias reais. Sem
    // rede no teste a RPC nao responde, entao nenhuma categoria
    // generica pode aparecer e o vazio e honesto.
    await tester.enterText(
        find.byKey(const Key('busca-universal-campo')), 'constituicao');
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('busca-universal-inicial')), findsNothing);
    expect(find.byKey(const Key('busca-universal-abas')), findsOneWidget);
    expect(find.text('Funções'), findsNothing);
    expect(find.text('Conteúdos'), findsNothing);
    expect(find.text('Vade Mecum'), findsNothing);

    // Nome exato de funcao aparece na categoria real dela.
    await tester.enterText(
        find.byKey(const Key('busca-universal-campo')), 'tutoriais');
    await tester.pump(const Duration(milliseconds: 2500));
    expect(find.text('Tutoriais'), findsWidgets);
    expect(find.textContaining('Nome exato'), findsWidgets);

    // Tema nomeado citando o termo, sem funcao generica.
    await tester.enterText(
        find.byKey(const Key('busca-universal-campo')), 'principios penais');
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    expect(find.text('Resumos Jurídicos'), findsNothing);
    expect(find.text('Videoaulas'), findsNothing);
    // Limpar volta ao estado inicial limpo, sem menu nem lista.
    await tester.enterText(
        find.byKey(const Key('busca-universal-campo')), '');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('busca-universal-inicial')),
        findsOneWidget);
    expect(find.byKey(const Key('busca-universal-abas')), findsNothing);
    expect(find.text('Vade Mecum'), findsNothing);
    await tester.enterText(
        find.byKey(const Key('busca-universal-campo')), 'vade mecum');
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.tap(find.textContaining('Nome exato').first);
    await tester.pump(const Duration(milliseconds: 350));
    expect(aberta, 'vade-mecum');
  });

  test('busca universal tela toda sem sugestoes e icone sem fundo', () {
    final fonte = File('lib/busca_universal.dart').readAsStringSync();
    expect(fonte, contains('BuracoNegroBuscaVacatio(compacto: true)'));
    expect(fonte, contains('busca-universal-icone-sem-fundo'));
    expect(fonte, contains('busca-universal-tela-toda'));
    expect(fonte, contains('busca-universal-inicial'));
    expect(fonte, contains('_pesquisando'));
    expect(fonte, contains('busca_universal_estudos'));
    expect(fonte, contains('_cacheRpc'));
    expect(fonte, contains('busca-universal-mostrar-mais'));
    expect(fonte, isNot(contains('LeisEmbutidas.carregarTodas')));
    expect(fonte, isNot(contains('catalogoInicial.take(8)')));
    expect(fonte, contains('_trocarCategoria'));
    // Regra 605: categorias reais, motivo e trecho citando o
    // termo, sem lista generica de Funcoes nem palavra-chave
    // generica trazendo funcao para tema de estudo.
    expect(fonte, contains('rotulosCategoriaBuscaUniversal'));
    expect(fonte, contains('CategoriaBuscaUniversal.videoaulas'));
    expect(fonte, contains('CategoriaBuscaUniversal.flashcards'));
    expect(fonte, contains('CategoriaBuscaUniversal.sumulas'));
    expect(fonte, contains('_funcoesExatas'));
    expect(fonte, contains('_textoDestacado'));
    expect(fonte, contains('motivo'));
    expect(fonte, isNot(contains('principios penais constitucional')));
    expect(fonte, isNot(contains('curso principios penais')));
    expect(fonte, isNot(contains("'FUNÇÕES DO APP'")));
    expect(fonte, isNot(contains("'Conteúdos'")));
    // Erro da RPC tratado na categoria, nunca relancado sem
    // ouvinte pelo cache, regra 594.
    expect(fonte, isNot(contains('throw erro;')));
    expect(fonte, isNot(contains('SUGESTÕES RÁPIDAS')));
    expect(fonte, isNot(contains('_sugestoesRapidas')));
    expect(fonte, isNot(contains('_sugestaoRapida')));
    expect(fonte, isNot(contains('color: f.cor.withValues(alpha: 0.16)')));
    expect(
        fonte, isNot(contains('color: item.cor.withValues(alpha: 0.16)')));
  });
}
