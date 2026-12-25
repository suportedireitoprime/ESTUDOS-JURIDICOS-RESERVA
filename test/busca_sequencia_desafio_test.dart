// Trava regra 570: busca funcional e sequencia do desafio
// com dias seguidos, recorde, semana, risco e quebra.
import 'dart:io';

import 'package:estudos_juridicos_flutter/praticar_padrao_estudos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final hoje = DateTime(2026, 12, 23); // quarta-feira
  DateTime dia(int deslocamento) =>
      hoje.add(Duration(days: deslocamento));

  test('sequencia viva em risco quando hoje pendente', () {
    final s = calcularSequenciaDesafioEstudos(
        {dia(-3), dia(-2), dia(-1)}, hoje);
    expect(s.atual, 3);
    expect(s.recorde, 3);
    expect(s.hojeFeito, isFalse);
    expect(s.emRisco, isTrue);
    expect(s.aviso, contains('meia-noite'));
    expect(s.semana, [true, true, false, false, false, false, false]);
  });

  test('hoje feito mantem e soma na sequencia', () {
    final s = calcularSequenciaDesafioEstudos({dia(-1), dia(0)}, hoje);
    expect(s.atual, 2);
    expect(s.hojeFeito, isTrue);
    expect(s.emRisco, isFalse);
    expect(s.aviso, contains('mantida'));
  });

  test('um dia sem fazer quebra e zera, recorde fica', () {
    final s = calcularSequenciaDesafioEstudos(
        {dia(-6), dia(-5), dia(-4), dia(-3)}, hoje);
    expect(s.atual, 0);
    expect(s.recorde, 4);
    expect(s.quebrou, isTrue);
    expect(s.aviso, contains('quebrou'));
  });

  test('sem nenhum dia comeca hoje', () {
    final s = calcularSequenciaDesafioEstudos({}, hoje);
    expect(s.atual, 0);
    expect(s.quebrou, isFalse);
    expect(s.aviso, contains('Comece hoje'));
  });

  testWidgets('card mostra dias seguidos, recorde e aviso',
      (tester) async {
    // Largura maior so neste teste de conteudo: a fonte de
    // teste sem a Plus Jakarta estoura a altura fixa do card
    // em 360; layout estreito e coberto em desafio_carrossel.
    tester.view.physicalSize = const Size(560, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          DesafioHojePraticarEstudos(
            cor: Colors.blue,
            meta: 20,
            feitoHoje: 5,
            unidade: 'cards',
            // Dias relativos a hoje de verdade: usar a data fixa
            // dos testes unitarios quebrava no dia seguinte, a
            // sequencia virava quebrou e o aviso sumia.
            sequencia: calcularSequenciaDesafioEstudos({
              DateTime.now().subtract(const Duration(days: 2)),
              DateTime.now().subtract(const Duration(days: 1)),
            }, DateTime.now()),
            onComecar: () {},
            onVerTodos: () {},
          ),
        ]),
      ),
    ));
    await tester.pump();
    expect(find.byKey(const Key('desafio-sequencia')), findsOneWidget);
    expect(find.textContaining('dias seguidos'), findsOneWidget);
    expect(find.textContaining('meia-noite'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('busca licoes por capitulo artigo e lei, tres telas ligadas', () {
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    expect(licoes, contains('capitulo.ilike'));
    expect(licoes, contains('artigo_numero.eq'));
    expect(licoes, contains('_buscando'));
    expect(licoes, contains('calcularSequenciaDesafioEstudos'));
    for (final arquivo in [
      'lib/flashcards_prime_pagina.dart',
      'lib/questoes_prime_pagina_tela.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      expect(fonte, contains('sequencia: calcularSequenciaDesafioEstudos'),
          reason: arquivo);
    }
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    expect(design, contains('TextInputAction.search'));
    expect(design, contains('minHeight: DesignVacatioTokens.alturaBusca'));
  });
}
