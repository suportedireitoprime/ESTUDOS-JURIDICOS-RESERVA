import 'dart:io';

import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show PesoNormalSemNegritoForcadoEstudos;
import 'package:estudos_juridicos_flutter/formula_artefato.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// Regra 469, print da Sumula 2 do STF: Formula em estilo
// equacao em Lei Seca, sumulas, Vade Mecum e player, pelo
// componente unico FormulaArtefatoEstudos.
void main() {
  testWidgets('equacao estilo Sumula 2 com condicoes e resultado', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FormulaArtefatoEstudos(
              selo: 'Súmula 2 · STF',
              titulo: 'Equação da Súmula',
              frase:
                  'Extraditando preso + Mais de 60 dias = '
                  'Liberdade vigiada',
              explicacao: 'Prazo superado: prisão não pode mais se manter.',
              passos: ['Extraditando preso', 'Mais de 60 dias'],
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('formula-equacao-sumula2')), findsOneWidget);
    expect(find.byKey(const Key('formula-selo-fonte')), findsOneWidget);
    expect(find.text('Súmula 2 · STF'), findsOneWidget);
    expect(find.text('Equação da Súmula'), findsOneWidget);
    expect(
      find.byKey(const Key('formula-condicao-Extraditando preso')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('formula-condicao-Mais de 60 dias')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('formula-sinal-+')), findsOneWidget);
    expect(find.byKey(const Key('formula-sinal-=')), findsOneWidget);
    expect(find.byKey(const Key('formula-resultado-azul')), findsOneWidget);
    expect(find.byKey(const Key('formula-frase-guardar')), findsOneWidget);
    expect(find.text('Liberdade vigiada'), findsNWidgets(2));
    expect(find.textContaining('Prazo superado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('frase sem equacao usa passos curtos como condicoes', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FormulaArtefatoEstudos(
              frase: 'Frase fórmula do artigo.',
              explicacao: 'Por que funciona.',
              passos: ['um', 'dois', 'três'],
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('formula-condicao-um')), findsOneWidget);
    expect(find.byKey(const Key('formula-condicao-dois')), findsOneWidget);
    expect(find.byKey(const Key('formula-condicao-três')), findsOneWidget);
    expect(find.byKey(const Key('formula-resultado-azul')), findsOneWidget);
    expect(find.byKey(const Key('formula-frase-guardar')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });


  testWidgets('frase longa resultado curto sem repetir nem oval', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const fraseLonga =
        'Para fechar, a fórmula que resolve a questão. '
        'Termo de adesão válido não se apaga no automático. '
        'Sem ponderar o caso concreto, desconsiderar o acordo '
        'ofende o ato jurídico perfeito. '
        'Acordo da lei complementar, só cai com exame concreto. '
        'Essa é a Súmula Vinculante um.';
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(boldText: true),
          child: Scaffold(
            body: SingleChildScrollView(
              child: FormulaArtefatoEstudos(
                selo: 'Súmula',
                titulo: 'Equação da Súmula',
                frase: fraseLonga,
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
      ),
    );
    expect(
      find.text('Acordo da lei complementar, só cai com exame concreto.'),
      findsOneWidget,
    );
    expect(find.text(fraseLonga), findsOneWidget);
    expect(find.byKey(const Key('formula-explicacao')), findsOneWidget);
    expect(find.byKey(const Key('formula-frase-guardar')), findsOneWidget);
    final guardar = tester.widget<Container>(
      find.byKey(const Key('formula-frase-guardar')),
    );
    final decoracao = guardar.decoration! as BoxDecoration;
    expect(decoracao.borderRadius, BorderRadius.circular(14));
    final contexto = tester.element(find.text(fraseLonga));
    expect(MediaQuery.of(contexto).boldText, isFalse);
    expect(
      find.ancestor(
        of: find.text(fraseLonga),
        matching: find.byType(PesoNormalSemNegritoForcadoEstudos),
      ),
      findsOneWidget,
    );
    final estilo = tester.widget<Text>(find.text(fraseLonga)).style!;
    expect(estilo.fontWeight, FontWeight.w400);
    expect(tester.takeException(), isNull);
  });

  test('todos os lugares da Formula usam o componente unico', () {
    final player = File('lib/player_transcricao.dart').readAsStringSync();
    final vade = File('lib/tela_todas_funcoes.dart').readAsStringSync();
    final componente = File('lib/formula_artefato.dart').readAsStringSync();
    expect(player, contains('FormulaArtefatoEstudos('));
    expect(player, contains("'Equação da Súmula'"));
    expect(player, contains("'Equação do Artigo'"));
    expect(vade, contains('FormulaArtefatoEstudos('));
    expect(vade, contains("'Equação do Artigo'"));
    expect(componente, contains('formula-equacao-sumula2'));
    expect(componente, contains('formula-resultado-azul'));
    expect(componente, contains('formula-frase-guardar'));
    expect(componente, contains('PesoNormalSemNegritoForcadoEstudos'));
    expect(componente, contains('_resultadoCurto'));
  });
}
