import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/main.dart';
import 'package:estudos_juridicos_flutter/onboarding.dart';
import 'package:estudos_juridicos_flutter/splash.dart';
import 'package:estudos_juridicos_flutter/landing_page.dart';

void main() {
  // Trava estrutural da tela vermelha '_dependents.isEmpty' de
  // 2026-12-23: nada de Overlay proprio capturando o Navigator
  // no builder, nada de KeyedSubtree de geracao reparentando o
  // Navigator desktop com a mesma GlobalKey.
  test('builder sem overlay capturando navigator', () {
    final fonte = File('lib/main.dart').readAsStringSync();
    expect(fonte.contains('initialEntries'), isFalse);
    expect(fonte.contains('OverlayEntry('), isFalse);
    expect(fonte.contains('ValueKey(_geracaoDesktop'), isFalse);
    expect(fonte.contains('key: _chaveNavDesktop'), isTrue);
    expect(fonte.contains('child: PlayerGlobalOverlayVacatio('), isTrue);
  });

  testWidgets('abertura completa splash portao casca', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: SplashVacatio(
        child: PortaoAuthVacatio(
          testeSemLogin: true,
          child: TelaPrincipal(),
        ),
      ),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
    }
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('landing abertura e desmontagem', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: SplashVacatio(
        child: TelaLandingPageEstudos(
          onIniciarJornada: () {},
          onEntrar: () {},
        ),
      ),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -800));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('abertura logada troca abas rota e tamanho sem dependents',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: SplashVacatio(
        child: PortaoAuthVacatio(
          testeSemLogin: true,
          child: TelaPrincipal(),
        ),
      ),
    ));
    // Quadros de 16 ms atravessando splash e saida, sem saltos:
    // a ordem de desativacao aparece nos quadros intermediarios.
    for (var i = 0; i < 260; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull);
    }
    // Troca as cinco abas e volta, tocando na ja aberta tambem.
    for (final rotulo in ['vade mecum', 'aulas', 'biblioteca', 'tutoriais', 'início', 'início']) {
      final alvo = find.byKey(Key('rodape-$rotulo'));
      if (alvo.evaluate().isNotEmpty) {
        await tester.tap(alvo.first, warnIfMissed: false);
      }
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull);
      }
    }
    // Mudanca de tamanho e teclado durante a abertura logada.
    tester.view.physicalSize = const Size(2400, 1080);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.viewInsets = const FakeViewPadding(bottom: 800);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
