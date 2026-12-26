import 'dart:io';

import 'package:estudos_juridicos_flutter/login.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('regra 606 bloco legal fora da frase, sem link embutido', () {
    final fonte = File('lib/login.dart').readAsStringSync();
    expect(fonte, contains("_blocoLegalCadastro()"));
    expect(fonte, contains("ValueKey('legal-cadastro')"));
    expect(fonte, contains("'Ao continuar, você concorda com'"));
    expect(fonte, isNot(contains("'Ao continuar, você concorda com os '")));
    expect(fonte, isNot(contains("' e com a '")));
    expect(fonte, contains("_linkLegal('Termos de Uso', 'termos')"));
    expect(
      fonte,
      contains("_linkLegal('Política de Privacidade', 'privacidade')"),
    );
  });

  testWidgets('cadastro legal alinhado em tela estreita e fonte ampliada',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: TelaLogin(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Cadastrar'));
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.byKey(const ValueKey('legal-cadastro')), findsOneWidget);
    expect(find.text('Ao continuar, você concorda com'), findsOneWidget);
    expect(find.text('Termos de Uso'), findsOneWidget);
    expect(find.text('Política de Privacidade'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final termos = tester.getRect(find.text('Termos de Uso'));
    final privacidade = tester.getRect(find.text('Política de Privacidade'));
    final bloco = tester.getRect(find.byKey(const ValueKey('legal-cadastro')));
    expect(termos.left, greaterThanOrEqualTo(bloco.left));
    expect(privacidade.right, lessThanOrEqualTo(bloco.right + 1));

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
