import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:estudos_juridicos_flutter/desempenho_inicio.dart';
import 'package:estudos_juridicos_flutter/estudos_dados.dart'
    show SessaoEstudoVacatio;
import 'package:estudos_juridicos_flutter/praticar_padrao_estudos.dart';

void main() {
  test('regra 638 alternancia unica nas tres telas de desempenho', () {
    final tema = File('lib/tema_estudos.dart').readAsStringSync();
    expect(tema, contains('AlternanciaDesempenhoEstudos'));
    expect(tema, contains('LinhaDesempenhoEstudos'));
    expect(tema, contains("Key('desempenho-alternancia-lista')"));
    expect(tema, contains("Key('desempenho-alternancia-graficos')"));
    for (final arquivo in [
      'lib/estatisticas_pessoa.dart',
      'lib/desempenho_inicio.dart',
      'lib/praticar_padrao_estudos.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      expect(fonte, contains('AlternanciaDesempenhoEstudos('),
          reason: arquivo);
      expect(fonte, contains('LinhaDesempenhoEstudos('), reason: arquivo);
      expect(fonte, contains('ModoDesempenhoEstudos.lista'),
          reason: arquivo);
    }
  });

  testWidgets('regra 638 desempenho abre em lista e alterna para graficos',
      (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final agora = DateTime(2026, 12, 25, 18);
    await tester.pumpWidget(MaterialApp(
      home: TelaDesempenhoInicio(
        sessoes: [
          SessaoEstudoVacatio(
            tabelaNome: 'Direito Penal',
            artigoNumero: '1',
            mode: 'questoes',
            total: 10,
            correct: 8,
            createdAt: agora,
          ),
        ],
        agora: agora,
        atividadesHoje: 3,
        metaDiaria: 10,
        sequencia: 2,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('desempenho-alternancia')), findsOneWidget);
    expect(find.text('Estatísticas'), findsOneWidget);
    expect(find.text('Gráficos'), findsOneWidget);
    // Lista primeiro: funcoes em lista, sem radar.
    expect(find.text('Questões'), findsOneWidget);
    expect(find.text('10 respondidas'), findsOneWidget);
    expect(find.text('Radar de desempenho'), findsNothing);
    await tester.tap(find.byKey(const Key('desempenho-alternancia-graficos')));
    await tester.pumpAndSettle();
    expect(find.text('Radar de desempenho'), findsOneWidget);
    await tester.tap(find.byKey(const Key('desempenho-alternancia-lista')));
    await tester.pumpAndSettle();
    expect(find.text('Radar de desempenho'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('regra 638 desempenho do praticar em lista e graficos',
      (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: DesempenhoGraficosEstudos(
              cor: Color(0xFFDC2626),
              pct: 50,
              resumo: '5 acertos em 10 questões respondidas.',
              metricas: [
                MetricaDesempenhoEstudos(
                    'Respondidas', '10', Icons.gps_fixed),
              ],
              evolucao: [1, 2, 3],
              rotuloEvolucao: 'Questões por dia',
              tituloBarras: 'Por área',
              barras: [
                BarraDesempenhoEstudos(
                    'Direito Penal', .5, '5 de 10 corretas'),
              ],
              certo: 5,
              errado: 5,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aproveitamento'), findsOneWidget);
    expect(find.text('Respondidas'), findsOneWidget);
    expect(find.text('7 dias'), findsNothing);
    await tester.tap(find.byKey(const Key('desempenho-alternancia-graficos')));
    await tester.pumpAndSettle();
    expect(find.text('7 dias'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
