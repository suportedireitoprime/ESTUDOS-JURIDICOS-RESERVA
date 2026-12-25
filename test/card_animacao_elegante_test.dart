import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/card_animacao_elegante.dart';

void main() {
  test('padrao parado unico dos cards regra 587', () {
    expect(
      AnimacaoCardEleganteEstudos.duracaoEntrada,
      Duration.zero,
    );
    expect(
      AnimacaoCardEleganteEstudos.atrasoPorCard,
      Duration.zero,
    );
    expect(
      AnimacaoCardEleganteEstudos.duracaoPressao,
      Duration.zero,
    );
    expect(AnimacaoCardEleganteEstudos.curva, Curves.easeOutCubic);
    expect(AnimacaoCardEleganteEstudos.escalaPressao, 1);
    expect(
      AnimacaoCardEleganteEstudos.duracaoCena,
      Duration.zero,
    );
  });

  testWidgets('card parado sem entrada pressao nem brilho regra 587', (
    tester,
  ) async {
    var toques = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 236,
              height: 152,
              child: CardAnimadoEleganteEstudos(
                chaveCard: 'explorar-questoes',
                indice: 0,
                raio: 22,
                child: Material(
                  color: Colors.blue,
                  child: InkWell(
                    key: const Key('explorar-questoes'),
                    onTap: () => toques++,
                    child: const Text(
                      'Responda, corrija e veja onde errou',
                      maxLines: 2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Sem brilho varrendo nem faisca, ordem de Mason em
    // 2026-12-23.
    expect(
      find.byKey(const Key('explorar-questoes-brilho-elegante')),
      findsNothing,
    );
    expect(find.byType(AnimatedScale), findsNothing);
    await tester.tap(find.byKey(const Key('explorar-questoes')));
    await tester.pump();
    expect(toques, 1);
  });

  testWidgets('reducao de movimento nasce pronto e sem pressao', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: CardAnimadoEleganteEstudos(
              chaveCard: 'inicio-pilulas',
              indice: 3,
              raio: 22,
              child: SizedBox(width: 200, height: 120),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(AnimatedOpacity), findsNothing);
  });
}
