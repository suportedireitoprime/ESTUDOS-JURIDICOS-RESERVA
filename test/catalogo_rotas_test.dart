import 'package:estudos_juridicos_flutter/catalogo_rotas.dart';
import 'package:estudos_juridicos_flutter/main.dart' hide TelaTodasFuncoes;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:estudos_juridicos_flutter/tela_todas_funcoes.dart';

void main() {
  testWidgets('catalogo lista grupos, subrotas e preview numerado',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TelaTodasFuncoes()));
    await tester.pump();

    expect(find.text('Todas as funções'), findsOneWidget);
    expect(find.textContaining('167 rotas do código'), findsOneWidget);
    expect(find.byKey(const Key('catalogo-rotas-preview')), findsOneWidget);
    expect(find.byKey(const Key('catalogo-grupo-Início')), findsOneWidget);

    await tester.tap(find.byKey(const Key('catalogo-grupo-Início')));
    await tester.pumpAndSettle();
    expect(find.textContaining('rotas em Início'), findsOneWidget);
    expect(find.byKey(const Key('catalogo-rota-/')), findsOneWidget);
    expect(find.byKey(const Key('catalogo-rota-/explorar')), findsOneWidget);

    await tester.tap(find.byKey(const Key('subrotas-preview')));
    // Preview monta a tela real do Inicio, com carrossel e
    // cena animando sem parar de proposito: pumpAndSettle
    // nunca assenta. Quadros limitados cobrem a transicao
    // da rota e a pagina, sem esperar a animacao infinita.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.textContaining('Preview 1 de'), findsOneWidget);
    expect(find.textContaining('1. Início'), findsWidgets);
    expect(find.byKey(const Key('preview-rota-proxima')), findsOneWidget);

    await tester.tap(find.byKey(const Key('preview-rota-proxima')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.textContaining('Preview 2 de'), findsOneWidget);
  });

  testWidgets('busca acha rota oculta e dinamica', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TelaTodasFuncoes()));
    await tester.pump();
    await tester.enterText(
        find.byKey(const Key('catalogo-rotas-busca')), '/admin-rotas');
    await tester.pump();
    expect(find.byKey(const Key('catalogo-rota-/admin-rotas')),
        findsOneWidget);
    expect(find.textContaining('oculta'), findsWidgets);

    await tester.enterText(
        find.byKey(const Key('catalogo-rotas-busca')), '/radar/pl/:id');
    await tester.pump();
    expect(
        find.byKey(const Key('catalogo-rota-/radar/pl/:id')), findsOneWidget);
    expect(find.textContaining('dinâmica'), findsWidgets);
  });

  testWidgets('preview de rota sem tela mostra ficha honesta', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: TelaPreviewRotasEstudos(
        rotas: const [
          RotaCatalogoEstudos(
            icone: Icons.route_outlined,
            nome: 'Projeto de Lei',
            rota: '/radar/pl/:id',
            grupo: 'Radar',
            dinamica: true,
          ),
        ],
        onAbrir: (_, __) {},
      ),
    ));
    await tester.pump();
    expect(find.text('Preview 1 de 1'), findsOneWidget);
    expect(find.text('Tela 1 de 1'), findsOneWidget);
    expect(find.textContaining('Rota dinâmica'), findsOneWidget);
  });
}
