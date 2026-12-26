import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/anotacoes.dart';

class FonteFake implements FonteAnotacoesVacatio {
  FonteFake(this.itens);
  List<AnotacaoContaVacatio> itens;
  @override
  Future<List<AnotacaoContaVacatio>> listar() async => itens;
  @override
  Future<void> criar(AnotacaoContaVacatio a) async => itens = [a, ...itens];
  @override
  Future<void> excluir(AnotacaoContaVacatio a) async =>
      itens = itens.where((i) => i.id != a.id).toList();
  @override
  Future<void> restaurar(AnotacaoContaVacatio a) async => itens = [a, ...itens];
}

AnotacaoContaVacatio nota(String id, String tabela, String numero, String texto) =>
    AnotacaoContaVacatio(
        id: id,
        tabela: tabela,
        numeroArtigo: numero,
        texto: texto,
        atualizadaEm: DateTime(2026, 12, 17));

void main() {
  testWidgets('anotacoes agrupa por lei, filtra e exclui com desfazer',
      (tester) async {
    final fonte = FonteFake([
      nota('1', 'CP_CODIGO_PENAL', '121', 'Homicidio simples'),
      nota('2', 'CP_CODIGO_PENAL', '155', 'Furto'),
      nota('3', 'CC_CODIGO_CIVIL', '186', 'Ato ilicito'),
    ]);
    // Motion studio pos paragrafos em foco no topo: viewport
    // alta para os grupos nascerem na tela do teste.
    tester.view.physicalSize = const Size(390, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: TelaAnotacoesVacatio(fonte: fonte, iniciais: fonte.itens)));
    await tester.pump();
    expect(find.text('Minhas anotações'), findsOneWidget);
    expect(find.textContaining('CÓDIGO PENAL · 2'), findsOneWidget);
    expect(find.textContaining('CÓDIGO CIVIL · 1'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'furto');
    await tester.pump();
    expect(find.text('Art. 155'), findsOneWidget);
    expect(find.text('Art. 121'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.pump();
    await tester.tap(find.byTooltip('Apagar anotação').first);
    await tester.pump();
    expect(find.text('Desfazer'), findsOneWidget);
    tester.widget<SnackBarAction>(find.byType(SnackBarAction)).onPressed();
    await tester.pumpAndSettle();
    expect(fonte.itens.length, 3);
  });

  testWidgets('nova anotacao segue categoria, lei, artigo e texto',
      (tester) async {
    final fonte = FonteFake([]);
    await tester.pumpWidget(MaterialApp(
        home: TelaAnotacoesVacatio(fonte: fonte, iniciais: const [])));
    await tester.pump();
    expect(find.text('Nenhuma anotação ainda.'), findsOneWidget);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Nova anotação'), findsOneWidget);
    // Bolhas motion repetem o rotulo da categoria: toca no
    // item da lista, que e o ultimo com o mesmo texto.
    await tester.tap(find.text('Códigos').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('CP'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Ex: 121 (Deixe vazio para anotar sobre a lei toda)'), '121');
    await tester.enterText(find.byType(TextField).last, 'Revisar pena');
    await tester.tap(find.text('Salvar anotação'));
    await tester.pumpAndSettle();
    expect(fonte.itens.length, 1);
    expect(fonte.itens.first.tabela, 'CP_CODIGO_PENAL');
    expect(fonte.itens.first.numeroArtigo, '121');
  });
}
