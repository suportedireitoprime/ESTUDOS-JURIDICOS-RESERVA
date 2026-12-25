import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/main.dart' hide TelaItensContaVacatio, TelaMeuEspacoVacatio;
import 'package:estudos_juridicos_flutter/meu_espaco.dart';
import 'package:estudos_juridicos_flutter/meu_espaco_modelos.dart';
import 'package:estudos_juridicos_flutter/tela_artigo_aberto.dart';

class FonteFake implements FonteMeuEspacoVacatio {
  FonteFake(this.itens);
  List<ItemContaVacatio> itens;
  @override
  Future<List<ItemContaVacatio>> listar(TipoItemMeuEspaco tipo) async =>
      itens.where((i) => i.tipo == tipo).toList();
  @override
  Future<void> excluir(ItemContaVacatio item) async =>
      itens = itens.where((i) => i.chave != item.chave).toList();
  @override
  Future<void> restaurar(ItemContaVacatio item) async =>
      itens = [item, ...itens];
}

ItemContaVacatio item(TipoItemMeuEspaco tipo, String tabela, String numero,
        {String preview = '', int dias = 0}) =>
    ItemContaVacatio(
      tipo: tipo,
      id: '$tabela-$numero',
      tabela: tabela,
      numeroArtigo: numero,
      preview: preview,
      data: DateTime(2026, 12, 17).subtract(Duration(days: dias)),
    );

void main() {
  test('mapas das tabelas reais e insert de restaurar', () {
    final favorito = ItemContaVacatio.deFavorito({
      'id': 'f1',
      'tabela_codigo': 'CP_CODIGO_PENAL',
      'numero_artigo': '121',
      'conteudo_preview': 'Matar alguem',
      'created_at': '2026-12-17T10:00:00Z',
    });
    expect(favorito.preview, 'Matar alguem');
    expect(favorito.paraInsert('u1')['artigo_id'], 'CP_CODIGO_PENAL::121');
    expect(favorito.paraInsert('u1')['user_id'], 'u1');

    final grifo = ItemContaVacatio.deGrifo({
      'id': 'g1',
      'tabela_codigo': 'CC_CODIGO_CIVIL',
      'numero_artigo': '186',
      'highlights': [
        {'text': 'ato ilicito', 'color': 'rgba(234, 179, 8, 0.55)'}
      ],
      'updated_at': '2026-12-17T10:00:00Z',
    });
    expect(grifo.preview, 'ato ilicito');
    expect(corDoGrifoVacatio(grifo.corGrifo), const Color(0xFFEAB308));
    expect(grifo.paraInsert('u1')['highlights'], isNotEmpty);

    final recente = ItemContaVacatio.deRecente({
      'tabela_codigo': 'cp',
      'numero_artigo': 'CAPA',
      'visualizado_em': '2026-12-17T10:00:00Z',
    });
    expect(recente.ehCapa, isTrue);
    expect(recente.paraInsert('u1')['origem'], 'leis_recentes');
    // Historico do real grava leiId na mesma coluna da tabela.
    expect(leiDoItemContaVacatio('cp')?.tabela, 'CP_CODIGO_PENAL');
    expect(leiDoItemContaVacatio('CP_CODIGO_PENAL')?.id, 'cp');
  });

  test('recentes deduplica, tira busca e noticia, mais novo primeiro', () {
    final lista = deduplicarRecentesVacatio([
      item(TipoItemMeuEspaco.recente, 'CP_CODIGO_PENAL', '121', dias: 2),
      item(TipoItemMeuEspaco.recente, 'CP_CODIGO_PENAL', '121'),
      item(TipoItemMeuEspaco.recente, 'CP_CODIGO_PENAL', 'BUSCA'),
      item(TipoItemMeuEspaco.recente, 'noticia', '1'),
      item(TipoItemMeuEspaco.recente, 'CC_CODIGO_CIVIL', '186', dias: 1),
    ]);
    expect(lista.length, 2);
    expect(lista.first.numeroArtigo, '121');
    expect(lista.last.numeroArtigo, '186');
  });

  testWidgets('favoritos agrupa por lei, filtra e exclui com desfazer',
      (tester) async {
    final fonte = FonteFake([
      item(TipoItemMeuEspaco.favorito, 'CP_CODIGO_PENAL', '121',
          preview: 'Homicidio'),
      item(TipoItemMeuEspaco.favorito, 'CP_CODIGO_PENAL', '155',
          preview: 'Furto'),
      item(TipoItemMeuEspaco.favorito, 'CC_CODIGO_CIVIL', '186',
          preview: 'Ato ilicito'),
    ]);
    await tester.pumpWidget(MaterialApp(
        home: TelaItensContaVacatio(
            tipo: TipoItemMeuEspaco.favorito,
            fonte: fonte,
            iniciais: fonte.itens)));
    await tester.pump();
    expect(find.text('Meus Favoritos'), findsOneWidget);
    expect(find.text('CP'), findsOneWidget);
    expect(find.text('CC'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'furto');
    await tester.pump();
    expect(find.text('Art. 155'), findsOneWidget);
    expect(find.text('Art. 121'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.pump();
    await tester.tap(find.byTooltip('Excluir').first);
    await tester.pump();
    expect(find.text('Favorito removido.'), findsOneWidget);
    expect(fonte.itens.length, 2);
    tester.widget<SnackBarAction>(find.byType(SnackBarAction)).onPressed();
    await tester.pumpAndSettle();
    expect(fonte.itens.length, 3);
    expect(find.text('Art. 121'), findsOneWidget);
  });

  testWidgets('grifos mostra trecho e recentes mostra historico',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final grifos = FonteFake([
      item(TipoItemMeuEspaco.grifo, 'CP_CODIGO_PENAL', '121',
          preview: 'Matar alguem'),
    ]);
    await tester.pumpWidget(MaterialApp(
        home: TelaItensContaVacatio(
            tipo: TipoItemMeuEspaco.grifo,
            fonte: grifos,
            iniciais: grifos.itens)));
    await tester.pump();
    expect(find.text('Meus grifos'), findsOneWidget);
    expect(find.text('"Matar alguem"'), findsOneWidget);

    final recentes = FonteFake([
      item(TipoItemMeuEspaco.recente, 'CP_CODIGO_PENAL', 'CAPA'),
      item(TipoItemMeuEspaco.recente, 'CC_CODIGO_CIVIL', '186'),
    ]);
    await tester.pumpWidget(MaterialApp(
        home: TelaItensContaVacatio(
            key: const ValueKey('recentes-teste'),
            tipo: TipoItemMeuEspaco.recente,
            fonte: recentes,
            iniciais: recentes.itens)));
    await tester.pump();
    expect(find.text('Recentes'), findsOneWidget);
    expect(find.text('CP'), findsWidgets);
    expect(find.textContaining('Art. 186'), findsWidgets);
    await tester.tap(find.byTooltip('Excluir').first);
    await tester.pump();
    expect(find.text('Removido do histórico.'), findsOneWidget);
    tester.widget<SnackBarAction>(find.byType(SnackBarAction)).onPressed();
    await tester.pumpAndSettle();
    expect(recentes.itens.length, 2);
  });

  testWidgets('meu espaco junta atividade, conta e filtra', (tester) async {
    final fonte = FonteFake([
      item(TipoItemMeuEspaco.favorito, 'CP_CODIGO_PENAL', '121',
          preview: 'Homicidio'),
      item(TipoItemMeuEspaco.grifo, 'CC_CODIGO_CIVIL', '186',
          preview: 'Ato ilicito', dias: 1),
      item(TipoItemMeuEspaco.recente, 'CP_CODIGO_PENAL', '155', dias: 2),
    ]);
    await tester.pumpWidget(MaterialApp(
        home: TelaMeuEspacoVacatio(fonte: fonte, iniciais: fonte.itens)));
    await tester.pump();
    expect(find.text('Meu Espaço'), findsOneWidget);
    expect(find.text('1 favoritos'), findsOneWidget);
    expect(find.text('1 grifos'), findsOneWidget);
    expect(find.text('1 no histórico'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.textContaining('Artigo favorito'), findsWidgets);
    expect(find.textContaining('Lei acessada'), findsWidgets);

    await tester.enterText(find.byType(TextField).first, 'ilicito');
    await tester.pump();
    expect(find.textContaining('Art. 186'), findsOneWidget);
    expect(find.textContaining('Art. 121'), findsNothing);
  });
}
