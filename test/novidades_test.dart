import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/novidades.dart';

NovaLeiVacatio _ato(String id, String tipo, String numero, String data,
        {String ementa = 'Ementa do ato.', String? texto, String? explicacao}) =>
    NovaLeiVacatio(
      id: id,
      tipoAto: tipo,
      numeroAto: numero,
      ano: data.substring(0, 4),
      tituloCurto: numero,
      ementa: ementa,
      dataPublicacao: data,
      url: 'https://www.planalto.gov.br/exemplo.htm',
      textoCompleto: texto,
      explicacao: explicacao,
    );

void main() {
  test('mesclagem dedup por numero e ordena recente primeiro', () {
    final mescladas = mesclarNovasLeisVacatio([
      _ato('r1', 'Lei', 'Lei nº 15.000/2026', '2026-12-10'),
      // Repetida da curadoria, nao entra duas vezes.
      _ato('r2', 'Lei Complementar', 'LC nº 214/2025', '2025-12-15'),
      _ato('r3', 'Decreto', 'Decreto nº 12.000/2026', '2026-12-16'),
    ]);
    expect(mescladas.length, novasLeisCuradasVacatio.length + 2);
    expect(mescladas.first.numeroAto, 'Decreto nº 12.000/2026');
    expect(
        mescladas.where((l) => l.numeroAto == 'LC nº 214/2025').length, 1);
  });

  test('filtros por tipo e busca iguais ao real', () {
    final todas = mesclarNovasLeisVacatio([
      _ato('r1', 'Medida Provisória', 'MP nº 1.300/2026', '2026-12-10',
          ementa: 'Credito extraordinario.'),
      _ato('r2', 'Decreto', 'Decreto nº 12.000/2026', '2026-12-16'),
    ]);
    expect(
        filtrarNovasLeisVacatio(todas, TipoFiltroNovidades.emenda, '')
            .every((l) => l.tipoAto.contains('Emenda')),
        isTrue);
    expect(
        filtrarNovasLeisVacatio(todas, TipoFiltroNovidades.lei, '')
            .any((l) => l.tipoAto.contains('Complementar')),
        isFalse);
    expect(
        filtrarNovasLeisVacatio(todas, TipoFiltroNovidades.mp, '').length, 1);
    expect(
        filtrarNovasLeisVacatio(
                todas, TipoFiltroNovidades.todos, 'feminicídio')
            .single
            .numeroAto,
        'Lei nº 14.994/2024');
    expect(dataBrNovidades('2026-12-16'), '16/12/2026');
    expect(dataBrNovidades(''), 'Recente');
  });

  testWidgets('novidades capa, chips, carrossel e grade do real',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: TelaNovidades(
            carregar: () async => [
                  _ato('r1', 'Lei', 'Lei nº 15.000/2026', '2026-12-10',
                      texto: 'Art. 1º Texto completo do ato.',
                      explicacao: 'Impacto pratico do ato.'),
                ])));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Novidades'), findsOneWidget);
    expect(
        find.text(
            'Leis e atos normativos publicados no Portal do Planalto com datas oficiais'),
        findsOneWidget);
    expect(find.text('Todas (10)'), findsOneWidget);
    expect(find.text('Emendas Constitucionais'), findsOneWidget);
    expect(find.text('Novidades Legislativas do Planalto'), findsOneWidget);
    expect(find.text('10 atos'), findsOneWidget);
    expect(find.text('Lei nº 15.000/2026'), findsWidgets);

    // Chip de emendas filtra a grade.
    await tester.tap(find.text('Emendas Constitucionais'));
    await tester.pump();
    expect(find.text('1 ato'), findsOneWidget);
    expect(find.text('EC nº 140/2026'), findsWidgets);
    await tester.tap(find.text('Todas (10)'));
    await tester.pump();

    // Busca sem resultado mostra o vazio do real.
    await tester.enterText(find.byType(TextField), 'zzz sem lei');
    await tester.pump();
    expect(
        find.text(
            'Nenhuma lei encontrada para o filtro ou termo pesquisado.'),
        findsOneWidget);
    await tester.enterText(find.byType(TextField), '15.000');
    await tester.pump();

    // Card abre a folha de detalhe e o inteiro teor no app.
    await tester.tap(find.text('Lei nº 15.000/2026').first);
    await tester.pumpAndSettle();
    expect(find.text('EMENTA OFICIAL'), findsOneWidget);
    expect(find.text('ANÁLISE DE IMPACTO JURÍDICO'), findsOneWidget);
    await tester.tap(find.text('Ler Inteiro Teor no App'));
    await tester.pumpAndSettle();
    expect(find.text('Inteiro Teor'), findsOneWidget);
    expect(find.text('Art. 1º Texto completo do ato.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('novidades desktop grade em colunas e setas do carrossel',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        MaterialApp(home: TelaNovidades(carregar: () async => [])));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Todas (9)'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
