// Fluxograma Codigo Penal artigos 1 a 5, ordens de Wesley em
// 2026-12-23: folha escura na paleta do aplicativo, sem texto
// da lei repetido e sem caixa de inicio, decisao SIM e NAO
// direto, botoes flutuantes voltar e pesquisar ao rolar e
// Exportar PDF branco para leitura e impressao.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/resumos_fluxograma_cp.dart';

void main() {
  test('cinco artigos completos do Codigo Penal', () {
    expect(artigosFluxogramaCodigoPenal.length, 5);
    expect(artigosFluxogramaCodigoPenal.map((a) => a.numero).toList(),
        [1, 2, 3, 4, 5]);
    for (final artigo in artigosFluxogramaCodigoPenal) {
      expect(artigo.textoLei, isNotEmpty);
      expect(artigo.inicio, isNotEmpty);
      expect(artigo.passos.length, greaterThanOrEqualTo(2));
      for (final passo in artigo.passos) {
        expect(passo.pergunta, isNotEmpty);
        expect(passo.sim, isNotEmpty);
        expect(passo.nao, isNotEmpty);
      }
      // Todo fluxo termina: ultimo passo tem resultado dos
      // dois lados.
      expect(artigo.passos.last.resultadoSim, isNotNull);
      expect(artigo.passos.last.resultadoNao, isNotNull);
      expect(artigo.exemplo, isNotEmpty);
      expect(artigo.pegadinhas.length, 3);
      expect(artigo.fraseGuardar, isNotEmpty);
    }
  });

  test('PDF branco gerado dos 5 e de um artigo, sem repetir lei nem inicio',
      () {
    final todos = gerarPdfFluxogramaCp(artigosFluxogramaCodigoPenal);
    expect(latin1.decode(todos.take(8).toList()), startsWith('%PDF-1.4'));
    expect(todos.length, greaterThan(8000));
    final textoPdf = latin1.decode(todos);
    expect(textoPdf, isNot(contains('Texto da lei')));
    expect(textoPdf, isNot(contains('INICIO')));
    expect(textoPdf, contains('Fluxo de decisao'));
    final um = gerarPdfFluxogramaCp([artigosFluxogramaCodigoPenal.first]);
    expect(um.length, greaterThan(2000));
    expect(um.length, lessThan(todos.length));
  });

  testWidgets('secao lista os 5 e folha abre escura com Exportar PDF',
      (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: SecaoFluxogramaCodigoPenal()),
      ),
    ));
    expect(find.byKey(const Key('fluxograma-cp-exportar-pdf-todos')),
        findsOneWidget);
    for (var numero = 1; numero <= 5; numero++) {
      expect(find.byKey(Key('fluxograma-cp-artigo-$numero')), findsOneWidget);
    }
    await tester.ensureVisible(find.byKey(const Key('fluxograma-cp-artigo-5')));
    await tester.tap(find.byKey(const Key('fluxograma-cp-artigo-5')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fluxograma-cp-folha-5')), findsOneWidget);
    expect(
        find.byKey(const Key('fluxograma-cp-exportar-pdf-5')), findsOneWidget);
    expect(find.text('Exportar PDF'), findsOneWidget);
    expect(find.textContaining('Territorialidade'), findsWidgets);
    // Sem texto da lei repetido e sem caixa de inicio: comeca
    // direto na primeira pergunta da decisao.
    expect(find.text('TEXTO DA LEI'), findsNothing);
    expect(find.textContaining('INÍCIO:'), findsNothing);
    expect(find.textContaining('Aplica-se a lei brasileira, sem prejuízo'),
        findsNothing);
    expect(find.textContaining('Foi no território nacional'), findsWidgets);
    // Folha escura na paleta do aplicativo.
    final folha = tester.widget<Container>(
        find.byKey(const Key('fluxograma-cp-folha-5')));
    expect((folha.decoration! as BoxDecoration).color,
        const Color(0xFF22242A));
    // Flutuantes escondidos no topo, aparecem ao rolar para
    // baixo: voltar e, abaixo dele, pesquisar.
    expect(find.byKey(const Key('fluxograma-cp-voltar-flutuante')),
        findsOneWidget);
    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();
    final voltar = tester
        .getTopLeft(find.byKey(const Key('fluxograma-cp-voltar-flutuante')));
    final pesquisar = tester.getTopLeft(
        find.byKey(const Key('fluxograma-cp-pesquisar-flutuante')));
    expect(pesquisar.dy, greaterThan(voltar.dy));
    expect(pesquisar.dx, voltar.dx);
    // Pesquisar abre a busca propria dos fluxogramas.
    await tester.tap(
        find.byKey(const Key('fluxograma-cp-pesquisar-flutuante')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fluxograma-cp-busca-campo')),
        findsOneWidget);
    expect(find.byKey(const Key('fluxograma-cp-busca-artigo-1')),
        findsOneWidget);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(0, 1400));
    await tester.pumpAndSettle();
    // Percorre a decisao: NAO, NAO, SIM chega no resultado.
    await tester.ensureVisible(find.byKey(const Key('fluxograma-cp-nao')));
    await tester.tap(find.byKey(const Key('fluxograma-cp-nao')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('fluxograma-cp-nao')));
    await tester.tap(find.byKey(const Key('fluxograma-cp-nao')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('fluxograma-cp-sim')));
    await tester.tap(find.byKey(const Key('fluxograma-cp-sim')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fluxograma-cp-resultado')), findsOneWidget);
  });
}
