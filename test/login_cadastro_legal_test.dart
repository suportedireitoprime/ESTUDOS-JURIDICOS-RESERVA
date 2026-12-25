import 'dart:io';

import 'package:estudos_juridicos_flutter/login.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Fonte real do aplicativo: sem ela o teste mede na fonte
  // quadrada de teste, bem mais larga que Barlow e Playfair da
  // tela, e a landing estoura so na metrica em 360 com fonte
  // ampliada.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final peso in [400, 500, 600, 700, 800]) {
      final fonte = FontLoader('Barlow')
        ..addFont(rootBundle.load('assets/fonts/barlow-$peso.ttf'));
      await fonte.load();
    }
    final playfair = FontLoader('PlayfairDisplay')
      ..addFont(rootBundle.load('assets/fonts/playfair.ttf'))
      ..addFont(rootBundle.load('assets/fonts/playfair-italic.ttf'));
    await playfair.load();
  });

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
      MaterialApp(
        theme: ThemeData(fontFamily: 'Barlow'),
        home: const MediaQuery(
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
