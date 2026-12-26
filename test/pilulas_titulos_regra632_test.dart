import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show ItemTituloAudioEstudos, TitulosCapitulosAudioEstudos;

/// Trava da regra 632, ordem de Wesley em 2026-12-25: card do
/// menu de alternancia dos titulos das Pilulas sem Titulo I
/// dentro, so nome e faixa de artigos, e carrossel sangrando
/// ate a borda esquerda, tipo infinito.
void main() {
  testWidgets('card sem rotulo e carrossel ate a borda', (tester) async {
    tester.view.physicalSize = const Size(412, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: TitulosCapitulosAudioEstudos(
              cor: Colors.green,
              margemEsquerda: 24,
              margemDireita: 24,
              itens: [
                ItemTituloAudioEstudos(
                  chave: const Key('titulo-card-1'),
                  nome: 'Dos princípios fundamentais',
                  faixa: 'Arts. 1º a 4',
                  ativo: true,
                  onTap: () {},
                ),
                ItemTituloAudioEstudos(
                  nome: 'Dos direitos e garantias fundamentais',
                  faixa: 'Arts. 5º a 17',
                  ativo: false,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('TÍTULO I'), findsNothing);
    expect(find.text('Dos princípios fundamentais'), findsOneWidget);
    expect(find.text('Arts. 1º a 4'), findsOneWidget);
    // Regra 634: primeiro card segue a margem lateral esquerda.
    expect(tester.getRect(find.byKey(const Key('titulo-card-1'))).left, 24);
    expect(tester.takeException(), isNull);
  });

  test('pilulas passa a margem dos dois lados e mantem rotulo fora', () {
    final tela = File('lib/pilulas_tela.dart').readAsStringSync();
    expect(tela, contains('margemEsquerda: margem'));
    expect(tela, contains('margemDireita: margem'));
    expect(tela, contains('mostrarFila: false'));
    expect('alturaMinima: 64'.allMatches(tela).length, 2);
    expect(tela, contains('assetCapaLeiMini(lei.id)'));
    expect(tela, contains("Key('pilulas-etapa-meta-\$i')"));
    expect(tela, contains('Você ouviu'));
    expect(tela, isNot(contains('pílulas concluídas nesta lei')));
    expect(tela, contains("'\${titulo.rotulo} · \${titulo.nome}'"));
  });
}
