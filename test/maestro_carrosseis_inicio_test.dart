import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/rolagem_fluida.dart';

// Maestro unico dos carrosseis do Inicio, regra 429, ordem de
// Mason em 2026-12-23: mesma mecanica em todos, card central
// com zoom, vizinho parado, animacao do central por etapas de
// cima para baixo, um carrossel animando por vez.
void main() {
  test('ordem das etapas e de cima para baixo nos 4 carrosseis', () {
    expect(CarrosselInicioEstudos.values, [
      CarrosselInicioEstudos.pratique,
      CarrosselInicioEstudos.aprenda,
      CarrosselInicioEstudos.ferramentas,
      CarrosselInicioEstudos.audiobooks,
    ]);
    expect(duracaoEtapaMaestroInicioEstudos,
        const Duration(milliseconds: 4600));
    final ferramentas =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    final audiobooks =
        File('lib/audiobooks_secao_inicio.dart').readAsStringSync();
    // Regra 584: cena de Ferramentas parada na imagem pronta,
    // o maestro so segura o autoavanco pelo podeMover.
    expect(ferramentas, contains('_registroFoco.podeMover'));
    expect(ferramentas, contains('CarrosselInicioEstudos.ferramentas'));
    expect(audiobooks, contains('_registroMaestro.podeAnimarCena'));
    expect(audiobooks, contains('CarrosselInicioEstudos.audiobooks'));
  });

  testWidgets('so um carrossel anima por vez, etapa desce e volta',
      (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget carrossel(Key chave, CarrosselInicioEstudos foco, String nome) {
      return CarrosselAutomaticoInicioEstudos(
        chaveLista: chave,
        foco: foco,
        construtores: [
          for (var i = 0; i < 3; i++)
            (sufixo) => Material(
                  color: Colors.transparent,
                  child: Text('$nome$i$sufixo'),
                ),
        ],
        larguraCard: 128,
        larguraTotal: 412,
        alturaCard: 106,
        respiro: 14,
        destaqueCentral: true,
      );
    }

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          carrossel(const Key('maestro-pratique'),
              CarrosselInicioEstudos.pratique, 'pratique'),
          const SizedBox(height: 40),
          carrossel(const Key('maestro-aprenda'),
              CarrosselInicioEstudos.aprenda, 'aprenda'),
          const SizedBox(height: 600),
        ]),
      ),
    ));
    await tester.pump();
    await tester.pump();

    bool centralAnima(Key chave) {
      final tickers = find.descendant(
        of: find.byKey(chave),
        matching: find.byType(TickerMode),
        skipOffstage: false,
      );
      var ligados = 0;
      for (final elemento in tickers.evaluate()) {
        if ((elemento.widget as TickerMode).enabled) ligados++;
      }
      return ligados == 1;
    }

    // Etapa comeca por cima: Pratique anima, Aprenda parado.
    expect(centralAnima(const Key('maestro-pratique')), isTrue);
    expect(centralAnima(const Key('maestro-aprenda')), isFalse);

    // Passa a etapa: desce para Aprenda, Pratique congela.
    await tester.pump(duracaoEtapaMaestroInicioEstudos);
    await tester.pump();
    expect(centralAnima(const Key('maestro-pratique')), isFalse);
    expect(centralAnima(const Key('maestro-aprenda')), isTrue);

    // Depois do ultimo visivel volta ao primeiro.
    await tester.pump(duracaoEtapaMaestroInicioEstudos);
    await tester.pump();
    expect(centralAnima(const Key('maestro-pratique')), isTrue);
    expect(centralAnima(const Key('maestro-aprenda')), isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  // Regra 451, ordem de Wesley em 2026-12-23: igual
  // Ferramentas, passar os cards nunca para no meio termo,
  // sempre card centralizado ao soltar.
  testWidgets('soltar carrossel encaixa card centralizado', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CarrosselAutomaticoInicioEstudos(
          chaveLista: const Key('encaixe-carrossel'),
          foco: CarrosselInicioEstudos.pratique,
          construtores: [
            for (var i = 0; i < 4; i++)
              (sufixo) => Material(
                    color: Colors.transparent,
                    child: Text('card$i$sufixo'),
                  ),
          ],
          larguraCard: 128,
          larguraTotal: 412,
          alturaCard: 106,
          respiro: 14,
          destaqueCentral: true,
        ),
      ),
    ));
    await tester.pump();
    // Base 1080, card0 centralizado na abertura.
    expect(tester.getCenter(find.text('card0')).dx, closeTo(206, 1));
    // Passa mais da metade do passo e solta: encaixa o
    // proximo no centro, sem meio termo.
    await tester.drag(
        find.byKey(const Key('encaixe-carrossel')), const Offset(-100, 0));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('card1')).dx, closeTo(206, 1));
    // Volta e solta: encaixa o anterior no centro.
    await tester.drag(
        find.byKey(const Key('encaixe-carrossel')), const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('card0')).dx, closeTo(206, 1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('encaixe centralizado ligado nos carrosseis em lista', () {
    final rolagem = File('lib/rolagem_fluida.dart').readAsStringSync();
    final audiobooks =
        File('lib/audiobooks_secao_inicio.dart').readAsStringSync();
    final ferramentas =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(rolagem, contains('class FisicaCarrosselCentralizadoEstudos'));
    expect(rolagem, contains('physics: FisicaCarrosselCentralizadoEstudos('));
    expect(audiobooks,
        contains('physics: FisicaCarrosselCentralizadoEstudos('));
    // Ferramentas ja encaixava pelo PageView, referencia do padrao.
    expect(ferramentas, contains('PageView.builder('));
  });
}
