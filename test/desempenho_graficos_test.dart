import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:estudos_juridicos_flutter/praticar_padrao_estudos.dart';

void main() {
  test('regra 561 desempenho graficos nas tres telas sem grade fixa', () {
    final padrao = File('lib/praticar_padrao_estudos.dart').readAsStringSync();
    // Regra 598: pagina de Questoes quebrada em partes.
    final questoes = Directory('lib')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.contains('questoes_prime_pagina'))
        .map((f) => f.readAsStringSync())
        .join('\n');
    final flash = File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    expect(padrao, contains('DesempenhoGraficosEstudos'));
    expect(padrao, contains('_DonutDesempenho'));
    expect(padrao, contains('_AnelDesempenho'));
    expect(questoes, contains('DesempenhoGraficosEstudos('));
    expect(flash, contains('DesempenhoGraficosEstudos('));
    expect(licoes, contains('_TelaDesempenhoLicoes'));
    // Grade de altura fixa que estourava 5.5 pixels nao volta.
    expect(questoes, isNot(contains('childAspectRatio: 1.55')));
  });

  testWidgets('regra 561 graficos sem overflow estreito fonte ampliada',
      (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DesempenhoGraficosEstudos(
                  cor: const Color(0xFFDC2626),
                  pct: 50,
                  resumo: '5 acertos em 10 questões respondidas.',
                  metricas: const [
                    MetricaDesempenhoEstudos(
                        'Respondidas', '10', Icons.gps_fixed),
                    MetricaDesempenhoEstudos(
                        'Acertos', '5', Icons.check_circle_outline),
                    MetricaDesempenhoEstudos(
                        'Sequência', '2 dias', Icons.local_fire_department),
                    MetricaDesempenhoEstudos(
                        'Simulados', '3', Icons.timer_outlined),
                  ],
                  evolucao: List<int>.generate(30, (i) => i % 5),
                  rotuloEvolucao: 'Questões por dia',
                  tituloBarras: 'Por área',
                  barras: const [
                    BarraDesempenhoEstudos(
                        'Direito Penal', .5, '5 de 10 corretas'),
                  ],
                  certo: 5,
                  errado: 5,
                  metaHojeFeito: 3,
                  metaHojeTotal: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    // Regra 638: abre em lista, graficos a direita na alternancia.
    expect(find.text('Estatísticas'), findsOneWidget);
    await tester.tap(find.byKey(const Key('desempenho-alternancia-graficos')));
    await tester.pumpAndSettle();
    expect(find.text('7 dias'), findsOneWidget);
    await tester.ensureVisible(find.text('30 dias'));
    await tester.pump();
    await tester.tap(find.text('30 dias'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
