import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show
        ItemTituloAudioEstudos,
        ProgressoListaAudioEstudos,
        TitulosCapitulosAudioEstudos;

/// Trava da regra 633, ordem de Wesley em 2026-12-25: card do
/// menu de alternancia so com Titulo I, Titulo II dentro,
/// nome do titulo fora, e Metas ao lado de Estrutura da lei
/// abrindo tela toda de metas com progresso real.
void main() {
  testWidgets('card so Titulo I e botoes Metas e Estrutura', (tester) async {
    tester.view.physicalSize = const Size(412, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var metas = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                ProgressoListaAudioEstudos(
                  texto: 'Você ouviu 0 de 10 pílulas',
                  fracao: 0,
                  percentual: 0,
                  cor: Colors.amber,
                  rotuloMetas: 'Ver metas',
                  onMetas: () => metas++,
                  rotuloEstrutura: 'Estrutura da lei',
                  onEstrutura: () {},
                ),
                TitulosCapitulosAudioEstudos(
                  cor: Colors.amber,
                  margemEsquerda: 20,
                  margemDireita: 20,
                  itens: [
                    ItemTituloAudioEstudos(
                      nome: 'Título I',
                      faixa: 'Arts. 1º a 4',
                      ativo: true,
                      onTap: () {},
                    ),
                    ItemTituloAudioEstudos(
                      nome: 'Título II',
                      faixa: 'Arts. 5º a 17',
                      ativo: false,
                      onTap: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Título I'), findsOneWidget);
    expect(find.text('Título II'), findsOneWidget);
    expect(find.text('Dos princípios fundamentais'), findsNothing);
    expect(find.text('Arts. 1º a 4'), findsOneWidget);
    await tester.tap(find.text('Ver metas'));
    expect(metas, 1);
    expect(find.text('Estrutura da lei'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('tela passa rotulo dentro, nome fora e metas reais', () {
    final tela = File('lib/pilulas_tela.dart').readAsStringSync();
    expect(tela, contains('nome: item.rotulo'));
    expect(tela, contains("'\${titulo.rotulo} · \${titulo.nome}'"));
    expect(tela, contains("rotuloMetas: 'Ver metas'"));
    expect(tela, contains('_abrirMetasLei'));
    expect(tela, contains('Pílulas escutadas'));
    expect(tela, contains('Minutos escutados'));
    expect(tela, contains('Zerar a lei'));
    expect(tela, contains('class _TelaMetasPilulas'));
  });
}
