import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/contagem_inicio_praticar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget app({bool reduzirMovimento = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduzirMovimento),
      child: const ContagemInicioPraticar(
        titulo: 'Questões',
        cor: Color(0xFFE61942),
        filho: Scaffold(body: Center(child: Text('sessao-aberta'))),
      ),
    ),
  );

  testWidgets('contagem 3 2 1 Ja antes de a sessao aparecer', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pump();
    expect(find.byKey(const Key('contagem-inicio-praticar')), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('sessao-aberta'), findsNothing);

    await tester.pump(const Duration(milliseconds: 620));
    expect(find.text('2'), findsOneWidget);
    expect(find.text('sessao-aberta'), findsNothing);

    await tester.pump(const Duration(milliseconds: 620));
    expect(find.text('1'), findsOneWidget);
    expect(find.text('sessao-aberta'), findsNothing);

    await tester.pump(const Duration(milliseconds: 620));
    expect(find.text('Já!'), findsOneWidget);
    expect(find.text('sessao-aberta'), findsNothing);

    await tester.pump(const Duration(milliseconds: 520));
    expect(find.text('sessao-aberta'), findsOneWidget);
    expect(find.byKey(const Key('contagem-inicio-praticar')), findsNothing);
  });

  testWidgets('toque pula a contagem e abre a sessao', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('contagem-inicio-praticar')));
    await tester.pump();
    expect(find.text('sessao-aberta'), findsOneWidget);
  });

  testWidgets('reducao de movimento mantem a ordem sem travar', (
    tester,
  ) async {
    await tester.pumpWidget(app(reduzirMovimento: true));
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
    // 620 * 0.55 = 341 por numero e 520 * 0.55 = 286 no Ja.
    await tester.pump(const Duration(milliseconds: 341));
    expect(find.text('2'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 341));
    expect(find.text('1'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 341));
    expect(find.text('Já!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 286));
    expect(find.text('sessao-aberta'), findsOneWidget);
  });

  test('tres inicios usam a contagem unica', () {
    // Regra 598: questoes_prime_pagina partido em partes da
    // mesma biblioteca, a trava le o conjunto.
    final questoes = [
      'lib/questoes_prime_pagina.dart',
      'lib/questoes_prime_pagina_apoio.dart',
      'lib/questoes_prime_pagina_tela.dart',
      'lib/questoes_prime_pagina_filtro.dart',
    ].map((caminho) => File(caminho).readAsStringSync()).join('\n');
    final flashcards = File(
      'lib/flashcards_prime_pagina.dart',
    ).readAsStringSync();
    final simulados = File(
      'lib/simulados_prime_pagina.dart',
    ).readAsStringSync();
    for (final fonte in [questoes, flashcards, simulados]) {
      expect(fonte, contains("import 'contagem_inicio_praticar.dart';"));
      expect(fonte, contains('ContagemInicioPraticar('));
    }
    expect(questoes, contains("titulo: 'Questões'"));
    expect(flashcards, contains("titulo: 'Flashcards'"));
    expect(flashcards, contains('capaVermelhaRapida: true'));
    final contagem = File(
      'lib/contagem_inicio_praticar.dart',
    ).readAsStringSync();
    expect(contagem, contains('assets/audio/contagem-beep.wav'));
    expect(contagem, contains('assets/audio/contagem-ja.wav'));
    expect(contagem, contains('Color(0xFFE11D2E)'));
    expect(simulados, contains("titulo: 'Simulado'"));
    // A sessao so nasce depois do Ja: nenhum dos tres monta a tela da
    // sessao fora da contagem.
    expect('TelaQuestoesPrime('.allMatches(questoes).length, 1);
    expect('TelaFlashcardsPrime('.allMatches(flashcards).length, 1);
    expect('TelaQuestoesPrime('.allMatches(simulados).length, 1);
  });
}
