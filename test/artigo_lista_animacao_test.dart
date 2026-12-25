import 'package:estudos_juridicos_flutter/artigo_lista_animacao_vacatio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('cascata e reflexo dos artigos iguais ao Vacatio',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CascataArtigoVacatio(
            indice: 0,
            hover: true,
            child: ReflexoArtigoVacatio(
              ativo: true,
              child: SizedBox(width: 300, height: 84, child: Text('Art. 1')),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Art. 1'), findsOneWidget);
    expect(find.byKey(const Key('reflexo-artigo-vacatio')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reducao de movimento deixa lista parada', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: CascataArtigoVacatio(
              indice: 0,
              child: ReflexoArtigoVacatio(
                ativo: true,
                child: SizedBox(width: 300, height: 84, child: Text('Art. 2')),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Art. 2'), findsOneWidget);
    expect(find.byKey(const Key('reflexo-artigo-vacatio')), findsNothing);
    expect(find.byType(Opacity), findsNothing);
  });
}
