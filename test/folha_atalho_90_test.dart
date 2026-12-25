import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:estudos_juridicos_flutter/folha_atalho_estudos.dart';
import 'package:estudos_juridicos_flutter/praticar_padrao_estudos.dart';


// Regra 598: biblioteca quebrada em parts da mesma
// biblioteca. A trava le o arquivo principal mais as
// parts dele, senao procura no arquivo errado.
String _fonteBiblioteca(String caminho) {
  final principal = File(caminho).readAsStringSync();
  final pasta = caminho.substring(0, caminho.lastIndexOf('/') + 1);
  final partes = RegExp(r"^part '([^']+)';", multiLine: true)
      .allMatches(principal)
      .map((m) => File('$pasta${m.group(1)}').readAsStringSync());
  return [principal, ...partes].join('\n');
}

void main() {
  test('regra 569 atalhos das tres telas abrem folha de 90', () {
    for (final arquivo in [
      'lib/licoes_estrutura.dart',
      'lib/flashcards_prime_pagina.dart',
      'lib/questoes_prime_pagina.dart',
    ]) {
      final fonte = _fonteBiblioteca(arquivo);
      expect(
        fonte,
        contains('abrirFolhaAtalhoEstudos'),
        reason: '$arquivo usa a folha de atalho',
      );
      expect(
        fonte,
        contains("import 'folha_atalho_estudos.dart';"),
        reason: '$arquivo importa a folha de atalho',
      );
    }
    final folha = File('lib/folha_atalho_estudos.dart').readAsStringSync();
    expect(folha, contains('alturaMaximaFolhaAtalhoEstudos = 0.90'));
    expect(folha, contains('maxChildSize: alturaMaximaFolhaAtalhoEstudos'));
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

    final folha = tester.widget<DraggableScrollableSheet>(
      find.byType(DraggableScrollableSheet),
    );
    expect(folha.initialChildSize, 0.90);
    expect(folha.maxChildSize, 0.90);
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

    // Arrastar para baixo com velocidade fecha: _soltar
    // fecha acima de 700 ou abaixo de 68% da folha.
    await tester.fling(
      find.byKey(const Key('folha-atalho-arrastar')),
      const Offset(0, 320),
      1200,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('folha-atalho-90')), findsNothing);
  });
}
