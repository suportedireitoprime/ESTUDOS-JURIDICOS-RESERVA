// SQ3R e Tabelas Comparativas, Codigo Penal artigos 1 a 5,
// ordem de Wesley em 2026-12-23: folha escura na tela e PDF branco direto
// no aplicativo, secao na tela do metodo e Exportar PDF.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/resumos_sq3r_comparativas_cp.dart';

void main() {
  test('SQ3R completo nos artigos 1 a 5', () {
    expect(artigosSq3rCodigoPenal.length, 5);
    expect(artigosSq3rCodigoPenal.map((a) => a.numero).toList(),
        [1, 2, 3, 4, 5]);
    for (final artigo in artigosSq3rCodigoPenal) {
      expect(artigo.textoLei, isNotEmpty);
      expect(artigo.explorar, isNotEmpty);
      expect(artigo.perguntas.length, 4);
      expect(artigo.leitura.length, greaterThanOrEqualTo(4));
      expect(artigo.recitar.length, 3);
      expect(artigo.revisar.length, 3);
      expect(artigo.pegadinhas.length, 3);
      expect(artigo.fraseGuardar, isNotEmpty);
    }
  });

  test('Comparativas completas nos artigos 1 a 5', () {
    expect(artigosComparativasCodigoPenal.length, 5);
    expect(artigosComparativasCodigoPenal.map((a) => a.numero).toList(),
        [1, 2, 3, 4, 5]);
    for (final artigo in artigosComparativasCodigoPenal) {
      expect(artigo.textoLei, isNotEmpty);
      expect(artigo.primeiraColuna, isNotEmpty);
      expect(artigo.segundaColuna, isNotEmpty);
      expect(artigo.linhas.length, 5);
      for (final linha in artigo.linhas) {
        expect(linha.criterio, isNotEmpty);
        expect(linha.primeira, isNotEmpty);
        expect(linha.segunda, isNotEmpty);
      }
      expect(artigo.conclusao, isNotEmpty);
      expect(artigo.pegadinhas.length, 3);
      expect(artigo.fraseGuardar, isNotEmpty);
    }
  });

  test('PDF branco gerado dos 5 e de um artigo nos dois metodos', () {
    final sq3rTodos = gerarPdfSq3rCp(artigosSq3rCodigoPenal);
    expect(latin1.decode(sq3rTodos.take(8).toList()), startsWith('%PDF-1.4'));
    expect(sq3rTodos.length, greaterThan(8000));
    final sq3rUm = gerarPdfSq3rCp([artigosSq3rCodigoPenal.first]);
    expect(sq3rUm.length, greaterThan(2000));
    expect(sq3rUm.length, lessThan(sq3rTodos.length));

    final compTodos = gerarPdfComparativasCp(artigosComparativasCodigoPenal);
    expect(latin1.decode(compTodos.take(8).toList()), startsWith('%PDF-1.4'));
    expect(compTodos.length, greaterThan(8000));
    final compUm =
        gerarPdfComparativasCp([artigosComparativasCodigoPenal.first]);
    expect(compUm.length, greaterThan(2000));
    expect(compUm.length, lessThan(compTodos.length));
  });

  testWidgets('secoes listam os 5 e folhas abrem escuras com Exportar PDF',
      (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Column(children: [
            SecaoSq3rCodigoPenal(),
            SecaoComparativasCodigoPenal(),
          ]),
        ),
      ),
    ));
    expect(find.byKey(const Key('sq3r-cp-exportar-pdf-todos')), findsOneWidget);
    expect(find.byKey(const Key('comparativas-cp-exportar-pdf-todos')),
        findsOneWidget);
    for (var numero = 1; numero <= 5; numero++) {
      expect(find.byKey(Key('sq3r-cp-artigo-$numero')), findsOneWidget);
      expect(
          find.byKey(Key('comparativas-cp-artigo-$numero')), findsOneWidget);
    }

    await tester.ensureVisible(find.byKey(const Key('sq3r-cp-artigo-5')));
    await tester.tap(find.byKey(const Key('sq3r-cp-artigo-5')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sq3r-cp-folha-5')), findsOneWidget);
    expect(find.byKey(const Key('sq3r-cp-exportar-pdf-5')), findsOneWidget);
    expect(find.textContaining('Territorialidade'), findsWidgets);
    expect(find.textContaining('1. EXPLORAR'), findsOneWidget);
    // Voltar padrao unico de Wesley: circulo com tooltip
    // Voltar, sem botao Cupertino para o pageBack achar.
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();

    await tester
        .ensureVisible(find.byKey(const Key('comparativas-cp-artigo-5')));
    await tester.tap(find.byKey(const Key('comparativas-cp-artigo-5')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('comparativas-cp-folha-5')), findsOneWidget);
    expect(find.byKey(const Key('comparativas-cp-tabela-5')), findsOneWidget);
    expect(find.byKey(const Key('comparativas-cp-exportar-pdf-5')),
        findsOneWidget);
    expect(find.text('Brasileira pública'), findsOneWidget);
    expect(find.text('Brasileira privada'), findsOneWidget);
  });
}
