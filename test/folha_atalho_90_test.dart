import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:estudos_juridicos_flutter/folha_atalho_estudos.dart';
import 'package:estudos_juridicos_flutter/praticar_padrao_estudos.dart';

void main() {
  test('regra 569 atalhos das tres telas abrem folha de 90', () {
    for (final arquivo in [
      'lib/licoes_estrutura.dart',
      'lib/flashcards_prime_pagina.dart',
      'lib/questoes_prime_pagina_tela.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      expect(
        fonte,
        contains('abrirFolhaAtalhoEstudos'),
        reason: '$arquivo usa a folha de atalho',
      );
      final biblioteca = arquivo.contains('questoes_prime_pagina_tela')
          ? File('lib/questoes_prime_pagina.dart').readAsStringSync()
          : fonte;
      expect(
        biblioteca,
        contains("import 'folha_atalho_estudos.dart';"),
        reason: '$arquivo importa a folha de atalho',
      );
    }
    final folha = File('lib/folha_atalho_estudos.dart').readAsStringSync();
    expect(folha, contains('alturaMaximaFolhaAtalhoEstudos = 0.90'));
    // Build 180: fracao propria com teto de 90, o conteudo de
    // cada atalho tem rolagem propria e nunca anexa o
    // controlador do DraggableScrollableSheet.
    expect(folha, contains('heightFactor: _fracao'));
    expect(folha, contains('.clamp(0.0, alturaMaximaFolhaAtalhoEstudos)'));
    expect(folha, contains("Key('folha-atalho-abaixar')"));
    expect(folha, contains('barrierColor'));
  });

  testWidgets('folha sobe ate 90, busca fica e abaixar fecha', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => abrirFolhaAtalhoEstudos(
                context,
                builder: (_) => PaginaAtalhoPraticarEstudos(
                  titulo: 'FAVORITOS',
                  dicaBusca: 'Buscar favorito',
                  chaveBusca: const Key('busca-folha-teste'),
                  builder: (_, busca, atualizar) => ListView(
                    children: [
                      for (var i = 0; i < 30; i++)
                        ListTile(title: Text('Item $i $busca')),
                    ],
                  ),
                ),
              ),
              child: const Text('Abrir atalho'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir atalho'));
    await tester.pumpAndSettle();

    final folha = tester.widget<FractionallySizedBox>(
      find.ancestor(
        of: find.byKey(const Key('folha-atalho-90')),
        matching: find.byType(FractionallySizedBox),
      ),
    );
    expect(folha.heightFactor, 0.90);
    expect(find.byKey(const Key('folha-atalho-90')), findsOneWidget);
    expect(find.byKey(const Key('folha-atalho-abaixar')), findsOneWidget);
    expect(find.byKey(const Key('busca-folha-teste')), findsOneWidget);
    expect(find.text('FAVORITOS'), findsOneWidget);
    final alturaFolha = tester
        .getSize(find.byKey(const Key('folha-atalho-90')))
        .height;
    expect(alturaFolha, lessThanOrEqualTo(800 * 0.90 + 1));

    await tester.tap(find.byKey(const Key('folha-atalho-abaixar')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('folha-atalho-90')), findsNothing);
  });

  testWidgets('arrastar o topo para baixo fecha a folha', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => abrirFolhaAtalhoEstudos(
                context,
                builder: (_) => const Scaffold(
                  body: Center(child: Text('Conteudo do atalho')),
                ),
              ),
              child: const Text('Abrir atalho'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir atalho'));
    await tester.pumpAndSettle();
    expect(find.text('Conteudo do atalho'), findsOneWidget);

    await tester.drag(
      find.byKey(const Key('folha-atalho-arrastar')),
      const Offset(0, 320),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('folha-atalho-90')), findsNothing);
  });
}
