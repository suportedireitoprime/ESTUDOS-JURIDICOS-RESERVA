import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:estudos_juridicos_flutter/rolagem_fluida.dart'
    show CarrosselAutomaticoInicioEstudos, CarrosselInicioEstudos;

// Regra da area de toque dos carrosseis do Inicio, pedido de
// Wesley em 2026-12-24 as 00:37: Pratique e fixe e Aprenda em
// audio pareciam com area de toque reduzida, dedo no lado
// direito nao arrastava. Causa: Transform mais OverflowBox so
// recebe toque dentro da largura da secao, a faixa da direita
// alem da margem ficava morta, e o respiro entre cards caia
// para a rolagem vertical da pagina.
void main() {
  Future<void> montar(WidgetTester tester, List<int> toques) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              const SizedBox(height: 40),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: CarrosselAutomaticoInicioEstudos(
                  chaveLista: const Key('carrossel-teste-toque'),
                  foco: CarrosselInicioEstudos.pratique,
                  larguraCard: 128,
                  larguraTotal: 360,
                  alturaCard: 106,
                  respiro: 14,
                  destaqueCentral: true,
                  margemEsquerda: 16,
                  construtores: [
                    for (var i = 0; i < 4; i++)
                      (sufixo) => GestureDetector(
                            key: Key('card-teste-$i$sufixo'),
                            onTap: () => toques.add(i),
                            child: Container(
                              color: const Color(0xFF2E3036),
                              alignment: Alignment.center,
                              child: Text('Card $i'),
                            ),
                          ),
                  ],
                ),
              ),
              const SizedBox(height: 900),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  double centroX(WidgetTester tester) =>
      tester.getCenter(find.byKey(const Key('card-teste-0'))).dx;

  testWidgets('arrastar comecando na faixa da direita move o carrossel',
      (tester) async {
    final toques = <int>[];
    await montar(tester, toques);
    final antes = centroX(tester);
    // x 352 e a faixa morta antiga: alem da largura da secao,
    // sobre o vizinho parcialmente visivel na borda direita.
    final y = tester.getCenter(find.byKey(const Key('card-teste-0'))).dy;
    await tester.dragFrom(Offset(352, y), const Offset(-90, 0));
    await tester.pump(const Duration(milliseconds: 700));
    expect(centroX(tester), lessThan(antes - 40),
        reason: 'dedo na borda direita tem que arrastar o carrossel');
  });

  testWidgets('arrastar comecando no respiro entre cards move o carrossel',
      (tester) async {
    final toques = <int>[];
    await montar(tester, toques);
    final antes = centroX(tester);
    final card = tester.getRect(find.byKey(const Key('card-teste-0')));
    // Meio do respiro de 14 a direita do card central.
    final inicio = Offset(card.right + 7, card.center.dy);
    await tester.dragFrom(inicio, const Offset(-90, 0));
    await tester.pump(const Duration(milliseconds: 700));
    expect(centroX(tester), lessThan(antes - 40),
        reason: 'respiro entre cards tambem e area de arrasto');
  });

  testWidgets('toque curto no card continua abrindo, sem arrastar',
      (tester) async {
    final toques = <int>[];
    await montar(tester, toques);
    await tester.tap(find.byKey(const Key('card-teste-0')));
    await tester.pump();
    expect(toques, [0]);
  });

  // Regra 608, correcao de Wesley em 2026-12-24: arrastar,
  // soltar e clicar no card ainda a caminho do centro nao
  // abria, so depois de centralizar. O dedo acompanha o
  // card em movimento, deriva mais que o limiar de arrasto
  // de 10 e o clique normal do card morre na arena.
  testWidgets('clicar com deriva durante o encaixe abre o card',
      (tester) async {
    final toques = <int>[];
    await montar(tester, toques);
    final centro = tester.getCenter(find.byKey(const Key('card-teste-0')));
    // Arrasta com tempo de dedo de verdade e solta: o encaixe
    // centralizado comeca. O drag instantaneo jogava o card
    // para fora da tela com a velocidade do gesto sem tempo,
    // e o clique seguinte caia fora do carrossel, build 176
    // erro 4.
    await tester.timedDragFrom(
      centro,
      const Offset(-70, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pump(const Duration(milliseconds: 16));
    // Clica no card ainda em movimento, com deriva de 18,
    // acima do limiar de 10 e abaixo de arrasto de verdade.
    // Ponto recalculado no card em movimento: o centro antigo
    // ja caiu no respiro ou no vizinho depois do arrasto, e a
    // janela de movimento e curta em CI lento.
    final centroMovendo =
        tester.getCenter(find.byKey(const Key('card-teste-0')));
    expect(centroMovendo.dx, inInclusiveRange(0, 360),
        reason: 'card em movimento ainda dentro da tela');
    final gesto = await tester.startGesture(centroMovendo);
    await tester.pump(const Duration(milliseconds: 16));
    await gesto.moveBy(const Offset(-18, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await gesto.up();
    await tester.pump();
    expect(toques, hasLength(1),
        reason: 'clique durante o encaixe abre sem esperar o centro');
  });

  testWidgets('arrasto de verdade durante o encaixe nao vira clique',
      (tester) async {
    final toques = <int>[];
    await montar(tester, toques);
    final centro = tester.getCenter(find.byKey(const Key('card-teste-0')));
    await tester.dragFrom(centro, const Offset(-70, 0));
    await tester.pump(const Duration(milliseconds: 60));
    final gesto = await tester.startGesture(centro);
    await tester.pump(const Duration(milliseconds: 40));
    await gesto.moveBy(const Offset(-70, 0));
    await tester.pump(const Duration(milliseconds: 40));
    await gesto.up();
    await tester.pump(const Duration(milliseconds: 700));
    expect(toques, isEmpty,
        reason: 'arrasto acima da deriva de clique nunca abre card');
  });
}
