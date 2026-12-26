import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart';

Widget _app(Widget filho) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: filho)),
    );

void main() {
  testWidgets('regra 625 logo no painel somente no Inicio', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(
        const PainelHeroVacatio(titulo: 'Biblioteca Jurídica', icone: Icons.menu_book_outlined)));
    await tester.pump();
    expect(find.byType(LogoVacatio), findsNothing);
    expect(find.byType(MarcaVacatio), findsNothing);
    expect(find.text('Biblioteca Jurídica'), findsOneWidget);
    await tester.pumpWidget(_app(const PainelHeroVacatio(mostrarLogo: true)));
    await tester.pump();
    expect(find.byType(LogoVacatio), findsOneWidget);
    await tester.pumpWidget(_app(const PainelHeroVacatio(capaVadeMecum: true)));
    await tester.pump();
    expect(find.byType(LogoVacatio), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
