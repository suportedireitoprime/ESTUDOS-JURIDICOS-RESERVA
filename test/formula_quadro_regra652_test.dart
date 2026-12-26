import 'dart:io';

import 'package:estudos_juridicos_flutter/formula_artefato.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// Regra 652, print de Wesley em 2026-12-26: Formula como
// quadro de equacao de verdade, termos com letra, sinais
// grandes, leitura A + B + C = conclusao e resultado em
// destaque, igual em sumulas, Lei Seca e Vade Mecum pelo
// componente unico.
void main() {
  testWidgets('sumula do print vira quadro A mais B mais C', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FormulaArtefatoEstudos(
              selo: 'Súmula',
              titulo: 'Equação da Súmula',
              frase:
                  'Ato jurídico perfeito + Caso concreto + '
                  'Termo de adesão = Acordo da lei complementar, '
                  'só cai com exame concreto.',
              explicacao:
                  'Decisão que contraria súmula vinculante pode ser '
                  'atacada pelos recursos cabíveis no processo.',
              passos: [
                'Ato jurídico perfeito',
                'Caso concreto',
                'Termo de adesão',
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('formula-selo-sigma')), findsOneWidget);
    expect(
      find.text('Some as condições. O resultado é a conclusão.'),
      findsOneWidget,
    );
    expect(find.text('CONDIÇÕES'), findsOneWidget);
    expect(find.text('RESULTADO'), findsOneWidget);
    expect(find.byKey(const Key('formula-letra-A')), findsOneWidget);
    expect(find.byKey(const Key('formula-letra-B')), findsOneWidget);
    expect(find.byKey(const Key('formula-letra-C')), findsOneWidget);
    expect(find.byKey(const Key('formula-leitura')), findsOneWidget);
    expect(find.text('A + B + C = conclusão'), findsOneWidget);
    // Termo impar final centrado com largura de um termo,
    // nunca esticado de ponta a ponta como no print.
    final primeiro = tester.getSize(
      find.byKey(const Key('formula-condicao-Ato jurídico perfeito')),
    );
    final terceiro = tester.getSize(
      find.byKey(const Key('formula-condicao-Termo de adesão')),
    );
    expect(terceiro.width, closeTo(primeiro.width, 1));
    final centroQuadro = tester
        .getCenter(find.byKey(const Key('formula-matematica')))
        .dx;
    final centroTerceiro = tester
        .getCenter(find.byKey(const Key('formula-condicao-Termo de adesão')))
        .dx;
    expect(centroTerceiro, closeTo(centroQuadro, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('duas equacoes sem chave duplicada e sem animacao', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SingleChildScrollView(
              child: FormulaArtefatoEstudos(
                selo: 'Art. 1º · CP',
                titulo: 'Equação do Artigo',
                frase:
                    'Lei anterior + conduta definida = crime\n'
                    'Lei anterior + pena prevista = pena',
                explicacao: 'As duas travas precisam estar de pé.',
                passos: ['Um?', 'Dois?'],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('A + B = conclusão'), findsNWidgets(2));
    expect(find.byKey(const Key('formula-leitura')), findsOneWidget);
    expect(find.byKey(const Key('formula-resultado-azul')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('irmaos da Formula seguem no componente unico', () {
    final player = File('lib/player_transcricao.dart').readAsStringSync();
    final vade = File('lib/tela_todas_funcoes.dart').readAsStringSync();
    final componente = File('lib/formula_artefato.dart').readAsStringSync();
    expect(player, contains('FormulaArtefatoEstudos('));
    expect(vade, contains('FormulaArtefatoEstudos('));
    expect(componente, contains('formula-selo-sigma'));
    expect(componente, contains('formula-leitura'));
    expect(componente, contains('CONDIÇÕES'));
    expect(componente, contains('RESULTADO'));
    expect(componente, contains('disableAnimationsOf'));
  });
}
