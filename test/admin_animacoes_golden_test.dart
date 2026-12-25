import 'package:estudos_juridicos_flutter/admin_animacoes_motor1829.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _fontes() async {
  for (final peso in [400, 600, 700, 800]) {
    final loader = FontLoader('Barlow')
      ..addFont(rootBundle.load('assets/fonts/barlow-$peso.ttf'));
    await loader.load();
  }
}

void main() {
  testWidgets('capturas João fiel artefato cena a cena', (tester) async {
    await _fontes();
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: 'Barlow'),
        home: const TelaAdminAnimacoesMotor1829(audioAtivo: false)));
    await tester.tap(find.byKey(const Key('animacao-assistir-joao')));
    await tester.pump();
    // cena 1 abertura polêmica, carimbo
    await tester.pump(const Duration(seconds: 6));
    await expectLater(find.byKey(const Key('animacao-palco-boundary')),
        matchesGoldenFile('goldens/joao-cena01-abertura.png'));
    // avança até cenas-chave e captura no meio da ação
    const alvos = {3: 4, 6: 4, 8: 3, 10: 4, 11: 7, 12: 6, 13: 4};
    var atual = 1;
    for (final e in alvos.entries) {
      while (atual < e.key) {
        await tester.ensureVisible(
            find.byKey(const Key('animacao-proxima-cena')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('animacao-proxima-cena')));
        await tester.pump();
        atual++;
      }
      await tester.ensureVisible(find.byKey(const Key('animacao-palco')));
      await tester.pump(Duration(seconds: e.value));
      await expectLater(
          find.byKey(const Key('animacao-palco-boundary')),
          matchesGoldenFile(
              'goldens/joao-cena${e.key.toString().padLeft(2, '0')}.png'));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('capturas Balança autocorreção', (tester) async {
    await _fontes();
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: 'Barlow'),
        home: const TelaAdminAnimacoesMotor1829(audioAtivo: false)));
    await tester.tap(find.byKey(const Key('animacao-assistir-praticar')));
    await tester.pump(const Duration(seconds: 2));
    await expectLater(find.byKey(const Key('animacao-palco-boundary')),
        matchesGoldenFile('goldens/balanca-cena01.png'));
    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(
          find.byKey(const Key('animacao-proxima-cena')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('animacao-proxima-cena')));
      await tester.pump();
    }
    await tester.ensureVisible(find.byKey(const Key('animacao-palco')));
    await tester.pump(const Duration(seconds: 2));
    await expectLater(find.byKey(const Key('animacao-palco-boundary')),
        matchesGoldenFile('goldens/balanca-cena04.png'));
    expect(tester.takeException(), isNull);
  });
}
