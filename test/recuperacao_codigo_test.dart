import 'dart:io';

import 'package:estudos_juridicos_flutter/login.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('regra 605 codigo numerico validade e tentativas', () {
    expect(validarCodigoRecuperacaoVacatio('123456'), isNull);
    expect(validarCodigoRecuperacaoVacatio('12345'), isNotNull);
    expect(validarCodigoRecuperacaoVacatio('12345a'), isNotNull);
    expect(duracaoCodigoRecuperacaoVacatio, const Duration(minutes: 10));
    expect(maxTentativasCodigoRecuperacaoVacatio, 5);
    expect(esperaReenvioCodigoRecuperacaoVacatio,
        const Duration(seconds: 60));
    final fonte = File('lib/login.dart').readAsStringSync();
    expect(fonte, contains('OtpType.recovery'));
    expect(fonte, contains('verifyOTP'));
    expect(fonte, contains('updateUser(UserAttributes(password:'));
    expect(fonte, isNot(contains('Enviar link de recuperação')));
    expect(fonte, isNot(contains('Abra o link enviado')));
  });

  testWidgets('esqueci senha pede codigo numerico sem link', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TelaLogin()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Entrar'));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.ensureVisible(find.text('Esqueci minha senha'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Esqueci minha senha'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Recuperar senha'), findsOneWidget);
    expect(find.text('Enviar código'), findsOneWidget);
    expect(find.textContaining('código numérico'), findsOneWidget);
    expect(find.textContaining('link'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
