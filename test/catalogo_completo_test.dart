import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/main.dart' hide TelaCatalogoCompleto;
import 'package:estudos_juridicos_flutter/tela_catalogo_completo.dart';

void main() {
  test('ano de publicacao sai para as 138 leis do catalogo', () {
    expect(catalogoInicial.length, 138);
    for (final lei in catalogoInicial) {
      expect(anoPublicacaoLei(lei), isNotNull, reason: lei.id);
    }
    Lei porId(String id) => catalogoInicial.firstWhere((l) => l.id == id);
    expect(anoPublicacaoLei(porId('cf88')), 1988);
    expect(anoPublicacaoLei(porId('cp')), 1940);
    expect(anoPublicacaoLei(porId('cc')), 2002);
    expect(anoPublicacaoLei(porId('eoab')), 1994);
    expect(anoPublicacaoLei(porId('reg_oab')), 1994);
    expect(anoPublicacaoLei(porId('prov205')), 2021);
    expect(anoPublicacaoLei(porId('cf1824')), 1824);
  });

  test('descricao da lista mostra numero e ano, nunca so ano', () {
    Lei porId(String id) => catalogoInicial.firstWhere((l) => l.id == id);
    expect(descricaoNumeroAnoLei(porId('cp')), 'Decreto-Lei nº 2.848/1940');
    expect(descricaoNumeroAnoLei(porId('cc')), 'Lei nº 10.406/2002');
    expect(descricaoNumeroAnoLei(porId('cpc')), 'Lei nº 13.105/2015');
    expect(descricaoNumeroAnoLei(porId('eoab')), 'Lei nº 8.906/1994');
    expect(descricaoNumeroAnoLei(porId('prov205')), 'Provimento nº 205/2021');
    expect(descricaoNumeroAnoLei(porId('res02')), 'Resolução nº 02/2015');
    expect(descricaoNumeroAnoLei(porId('cf88')),
        'Constituição Cidadã de 1988');
    expect(descricaoNumeroAnoLei(porId('cf1891')),
        'Primeira Constituição Republicana do Brasil · 1891');
    for (final lei in catalogoInicial) {
      final d = descricaoNumeroAnoLei(lei);
      expect(d, isNot(startsWith('Ano de publicação')), reason: lei.id);
      expect(d, contains(RegExp(r'(18|19|20)\d\d')), reason: lei.id);
    }
  });

  test('leis mais buscadas vem primeiro no catalogo', () {
    final ordenadas = ordenarLeisCatalogo(catalogoInicial);
    expect(ordenadas.length, 138);
    expect(ordenadas.take(8).map((l) => l.id).toList(),
        ['cf88', 'cp', 'cc', 'cpc', 'cpp', 'cdc', 'clt', 'ctn']);
  });

  testWidgets(
      'catalogo completo alterna categoria, altura igual, numero ano e icone',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        const MaterialApp(home: TelaCatalogoCompleto()));
    await tester.pump();

    expect(find.byKey(const Key('catalogo-completo-alternancia')),
        findsOneWidget);
    expect(find.text('Todos (138)'), findsOneWidget);
    expect(find.text('Constituições (8)'), findsOneWidget);
    // A alternancia rola na horizontal e o chip de Codigos nem
    // nasce montado na lista preguicosa, entao ensureVisible
    // sozinho nao acha o elemento: rola a fileira primeiro e
    // so depois garante o chip na tela para conferir.
    await tester.drag(
        find.byKey(const Key('catalogo-completo-alternancia')),
        const Offset(-320, 0));
    await tester.pump();
    await tester.ensureVisible(
        find.byKey(const Key('catalogo-categoria-codigos')));
    await tester.pump();
    expect(find.text('Códigos (17)'), findsOneWidget);

    // Primeira lei e a mais buscada, com icone e descricao, sem sigla.
    expect(find.byKey(const Key('catalogo-lei-cf88')), findsOneWidget);
    expect(find.byKey(const Key('catalogo-lei-icone-cf88')),
        findsOneWidget);
    expect(find.byKey(const Key('catalogo-lei-sigla-cf88')), findsNothing);
    expect(find.text('Constituição Cidadã de 1988'), findsOneWidget);
    expect(find.textContaining('Ano de publicação'), findsNothing);

    // Todos os cards visiveis com a mesma altura.
    final alturas = tester
        .widgetList<Card>(find.byType(Card))
        .map((c) => tester.getSize(find.byWidget(c)).height)
        .toSet();
    expect(alturas, {CardLeiVacatio.altura});

    // Codigos: so eles mostram abreviacao de letras.
    await tester.ensureVisible(
        find.byKey(const Key('catalogo-categoria-codigos')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('catalogo-categoria-codigos')));
    // Titulo e contador animado (motion): dois pumps para a
    // contagem assentar no numero final da categoria.
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Catálogo completo (17)'), findsOneWidget);
    expect(find.byKey(const Key('catalogo-lei-sigla-cp')), findsOneWidget);
    expect(find.text('CP'), findsOneWidget);
    expect(find.text('Decreto-Lei nº 2.848/1940'), findsOneWidget);
    expect(find.byKey(const Key('catalogo-lei-cf88')), findsNothing);

    // Constituicoes: icone no lugar da sigla. O chip e o
    // segundo da alternancia e saiu da lista preguicosa quando
    // ela rolou para Codigos: ensureVisible sozinho nao acha
    // elemento nao montado, entao rola a fileira de volta
    // antes de garantir o chip na tela.
    await tester.scrollUntilVisible(
        find.byKey(const Key('catalogo-categoria-constituicoes')), -200,
        scrollable: find.descendant(
            of: find.byKey(const Key('catalogo-completo-alternancia')),
            matching: find.byType(Scrollable)));
    await tester.ensureVisible(
        find.byKey(const Key('catalogo-categoria-constituicoes')));
    await tester.pump();
    await tester
        .tap(find.byKey(const Key('catalogo-categoria-constituicoes')));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Catálogo completo (8)'), findsOneWidget);
    expect(find.byKey(const Key('catalogo-lei-icone-cf88')),
        findsOneWidget);
    expect(find.text('CF/88'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
