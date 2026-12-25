// Cornell Codigo Penal artigos 1 a 5, ordem de Mason em
// 2026-12-23: folha escura na tela e PDF branco direto no
// aplicativo, com botao Exportar PDF.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/resumos_cornell_cp.dart';

void main() {
  test('cinco artigos completos do Codigo Penal', () {
    expect(artigosCornellCodigoPenal.length, 5);
    expect(
        artigosCornellCodigoPenal.map((a) => a.numero).toList(), [1, 2, 3, 4, 5]);
    for (final artigo in artigosCornellCodigoPenal) {
      expect(artigo.textoLei, isNotEmpty);
      expect(artigo.perguntas.length, greaterThanOrEqualTo(5));
      expect(artigo.anotacoes.length, greaterThanOrEqualTo(6));
      expect(artigo.pegadinhas.length, 3);
      expect(artigo.sintese, isNotEmpty);
      expect(artigo.fraseGuardar, isNotEmpty);
    }
  });

  test('PDF branco gerado dos 5 e de um artigo', () {
    final todos = gerarPdfCornellCp(artigosCornellCodigoPenal);
    expect(latin1.decode(todos.take(8).toList()), startsWith('%PDF-1.4'));
    expect(todos.length, greaterThan(8000));
    final um = gerarPdfCornellCp([artigosCornellCodigoPenal.first]);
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
        body: SingleChildScrollView(child: SecaoCornellCodigoPenal()),
      ),
    ));
    expect(find.byKey(const Key('cornell-cp-exportar-pdf-todos')), findsOneWidget);
    for (var numero = 1; numero <= 5; numero++) {
      expect(find.byKey(Key('cornell-cp-artigo-$numero')), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('cornell-cp-artigo-5')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cornell-cp-folha-5')), findsOneWidget);
    expect(find.byKey(const Key('cornell-cp-exportar-pdf-5')), findsOneWidget);
    expect(find.text('Exportar PDF'), findsOneWidget);
    expect(find.textContaining('Territorialidade'), findsWidgets);
  });
}
