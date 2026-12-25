import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart';

void main() {
  for (final largura in [360.0, 412.0]) {
    testWidgets('catalogo sem corte em $largura', (tester) async {
      tester.view.physicalSize = Size(largura, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ListView(children: const [
              GradeDiaADia(),
              SizedBox(height: 24),
              ExplorarCatalogoVacatio(),
            ]),
          ),
        ),
      ));
      await tester.pump();
      // Titulo a 20 da borda, conteudo a 16, igual ao real px-4 + px-1.
      expect(tester.getTopLeft(find.text('DIA A DIA')).dx,
          greaterThanOrEqualTo(20));
      expect(
          tester.getTopLeft(find.text('EXPLORAR CATÁLOGO')).dx,
          tester.getTopLeft(find.text('DIA A DIA')).dx);
      expect(find.text('Súmulas'), findsOneWidget);
      expect(find.text('OAB'), findsOneWidget);
      final pagina = tester.getRect(find.byType(PageView));
      for (final nome in ['Súmulas', 'OAB']) {
        final r = tester.getRect(find.text(nome));
        expect(r.bottom, lessThanOrEqualTo(pagina.bottom));
        expect(r.right, lessThanOrEqualTo(largura - 16));
      }
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Leis Especiais'), findsOneWidget);
      final r = tester.getRect(find.text('Leis Especiais'));
      expect(r.bottom, lessThanOrEqualTo(pagina.bottom));
      expect(r.right, lessThanOrEqualTo(largura - 16));
      expect(tester.takeException(), isNull);
    });
  }

  // Ordem de Mason em 2026-12-19 a partir do print do Vade:
  // botoes do Explorar Catalogo e Areas do Direito no mesmo cinza
  // mais claro que o fundo da pagina, para ver a diferenca e
  // combinar. Token unico nas duas secoes, celular e desktop.
  testWidgets('catalogo e areas no mesmo cinza claro', (tester) async {
    expect(corFundoBotaoCatalogoAreaVacatio, const Color(0xFF2E3036));
    expect(corBordaBotaoCatalogoAreaVacatio, const Color(0xFF444852));
    expect(corFundoBotaoCatalogoAreaVacatio.computeLuminance(),
        greaterThan(corFundoVacatio.computeLuminance()));
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: ExplorarCatalogoVacatio()),
    ));
    await tester.pump();
    final card = tester.widget<Container>(find.descendant(
        of: find.byKey(const Key('catalogo-vade-Constituições')),
        matching: find.byType(Container)));
    final decoracao = card.decoration! as BoxDecoration;
    expect(decoracao.color, corFundoBotaoCatalogoAreaVacatio);
    expect((decoracao.border! as Border).top.color,
        corBordaBotaoCatalogoAreaVacatio);
    final main = File('lib/main.dart').readAsStringSync();
    expect('corFundoBotaoCatalogoAreaVacatio'.allMatches(main).length, 3,
        reason: 'areas desktop, bloco mobile e Material mobile');
    expect('corBordaBotaoCatalogoAreaVacatio'.allMatches(main).length, 3,
        reason: 'borda desktop, borda mobile e divisoria mobile');
    expect(tester.takeException(), isNull);
  });
}
