import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/artigo_piloto_cp_1_20.dart';

void main() {
  test('alternancia do artigo tem cinco abas, uma pergunta por aba', () {
    final main = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    final menu = main.substring(
      main.indexOf('// Opiniao aplicada em 2026-12-20'),
      main.indexOf('Padding(', main.indexOf('// Opiniao aplicada em 2026-12-20')),
    );
    expect(menu, contains("'Artigo'"));
    expect(menu, contains("'Ideia'"));
    expect(menu, contains("'Entenda'"));
    expect(menu, contains("'Exemplo'"));
    expect(menu, contains("'Pegadinhas'"));
    // Formula matematica aprovada ocupa o lugar de Pegadinhas
    // nos artigos com formula, sem virar sexta aba.
    expect(menu, contains("'Fórmula'"));
    expect(menu, contains('_formulaNoLugarPegadinhas'));
    expect(menu, isNot(contains("'Explicação'")));
    expect(menu, isNot(contains("'Raio-X'")));
    expect(menu, isNot(contains("'Termos'")));
    expect(menu, isNot(contains("'Diferenças'")));
    expect(menu, isNot(contains("'Jurisprudência'")));
    expect(main, contains("const {'Entenda', 'Exemplo'}"));
    // Diferencas saiu de Funcoes, ordem de Mason em 2026-12-20:
    // nao e aba nem funcao. Jurisprudencia continua em Funcoes.
    expect(main, isNot(contains("'Diferenças'")));
    expect(main, contains('Diferencas saiu de'));
    expect(main, contains("'Jurisprudência'"));
  });

  Future<void> montar(WidgetTester tester, String numero) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 900),
            textScaler: TextScaler.linear(1.3),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: ConteudoPilotoCp1a20(
                numeroArtigo: numero,
                aba: 'Entenda',
                fonte: 18,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull,
        reason: 'Entenda do art $numero estreita com fonte ampliada');
  }

  testWidgets('Entenda junta explicacao, anatomia e palavras', (tester) async {
    await montar(tester, '2');
    expect(find.byKey(const Key('folha-mapa-artigo-cp-art2-entenda')),
        findsOneWidget);
    expect(find.text('ENTENDA'), findsOneWidget);
    expect(find.text('Passo a passo'), findsOneWidget);
    expect(find.text('Desmontando o artigo'), findsOneWidget);
    expect(find.text('Palavras do artigo'), findsOneWidget);

    await montar(tester, '1');
    expect(find.byKey(const Key('folha-mapa-artigo-cp-art1-entenda')),
        findsOneWidget);
    expect(find.text('Primeira trava'), findsOneWidget);
    expect(find.text('Pergunta e resposta'), findsOneWidget);
    expect(find.text('TERMOS DO ARTIGO'), findsOneWidget);

    await montar(tester, '7');
    expect(find.byKey(const Key('folha-mapa-artigo-cp-art7-entenda')),
        findsOneWidget);
    expect(find.text('Caput'), findsOneWidget);
    expect(find.text('Ligações diretas'), findsOneWidget);
    expect(find.text('TERMOS DO ARTIGO'), findsOneWidget);
  });
}
