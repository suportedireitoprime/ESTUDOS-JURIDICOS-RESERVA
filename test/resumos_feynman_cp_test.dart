// Feynman Codigo Penal artigos 1 a 5, ordem de Mason em
// 2026-12-23 pelo print da tela do Metodo Feynman: folha
// branca estilosa como PDF direto no aplicativo, faixa ambar
// do painel, com botao Exportar PDF.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/resumos_feynman_cp.dart';

void main() {
  test('cinco artigos completos do Codigo Penal', () {
    expect(artigosFeynmanCodigoPenal.length, 5);
    expect(
        artigosFeynmanCodigoPenal.map((a) => a.numero).toList(), [1, 2, 3, 4, 5]);
    for (final artigo in artigosFeynmanCodigoPenal) {
      expect(artigo.textoLei, isNotEmpty);
      expect(artigo.expliqueSimples, isNotEmpty);
      expect(artigo.analogia, isNotEmpty);
      expect(artigo.exemplo, isNotEmpty);
      expect(artigo.lacunas.length, greaterThanOrEqualTo(4));
      expect(artigo.ensineDeVolta.length, greaterThanOrEqualTo(4));
      expect(artigo.pegadinhas.length, 3);
      expect(artigo.fraseGuardar, isNotEmpty);
    }
  });

  test('PDF branco gerado dos 5 e de um artigo', () {
    final todos = gerarPdfFeynmanCp(artigosFeynmanCodigoPenal);
    expect(latin1.decode(todos.take(8).toList()), startsWith('%PDF-1.4'));
    expect(todos.length, greaterThan(8000));
    final um = gerarPdfFeynmanCp([artigosFeynmanCodigoPenal.first]);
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
        body: SingleChildScrollView(child: SecaoFeynmanCodigoPenal()),
      ),
    ));
    expect(find.byKey(const Key('feynman-cp-exportar-pdf-todos')),
        findsOneWidget);
    for (var numero = 1; numero <= 5; numero++) {
      expect(find.byKey(Key('feynman-cp-artigo-$numero')), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('feynman-cp-artigo-5')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('feynman-cp-folha-5')), findsOneWidget);
    expect(find.byKey(const Key('feynman-cp-exportar-pdf-5')), findsOneWidget);
    expect(find.text('Exportar PDF'), findsOneWidget);
    expect(find.textContaining('Territorialidade'), findsWidgets);
  });
}
