import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('regra 610 fonte, fundos e entrada flutuante no codigo', () {
    final parte = File('lib/questoes_flashcards_prime_tela_flashcards.dart');
    final fonte =
        (parte.existsSync()
                ? parte
                : File('lib/questoes_flashcards_prime.dart'))
            .readAsStringSync();
    expect(fonte, contains('flashcard-botoes-verso'));
    expect(fonte, contains('flashcard-botoes-ocultos'));
    expect(fonte, contains('mostrarBotoes = _verso'));
    expect(fonte, contains('flashcard-resposta-fundo-cinza'));
    expect(fonte, contains('flashcard-extra-fundo-cinza-'));
    expect(fonte, contains('Color(0xFF55585F)'));
    expect(fonte, contains('Color.lerp(corArea, Colors.black, .82)'));
    expect(fonte, contains('textAlign: TextAlign.left'));
    expect(fonte, contains('estreito ? 22.0'));
    expect(fonte, contains('flutuacao'));
    expect(fonte, contains('_iniciarEntrada'));
  });

  testWidgets('regra 610 botoes so no verso, desvirar some, fonte ampliada', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: TelaFlashcardsPrime(
          onSomFlip: () {},
          iniciais: const [
            FlashcardPrime(
              id: 'r609',
              area: 'Direito Administrativo',
              tema: 'Direito Administrativo',
              subtema: 'Elementos do Ato Administrativo',
              pergunta: 'O que é vício de forma?',
              resposta:
                  'É a omissão ou observância incompleta de '
                  'formalidades indispensáveis ao ato.',
              exemplo: 'Ato sem formalidade essencial tem vício.',
              baseLegal: 'Lei nº 4.717/65, art. 2º',
              dica: 'Forma essencial descumprida é vício.',
            ),
          ],
        ),
      ),
    );
    // Entrada flutuante termina e a frente nao mostra os botoes.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('O que é vício de forma?'), findsOneWidget);
    expect(find.byKey(const Key('flashcard-revisar')), findsNothing);
    expect(find.byKey(const Key('flashcard-compreendido')), findsNothing);
    final pergunta = tester.widget<Text>(
      find.byKey(const Key('flashcard-pergunta-peso-normal')),
    );
    expect(pergunta.style!.fontSize, greaterThanOrEqualTo(22));

    // Virar mostra resposta em fundo cinza, extras a esquerda e botoes.
    await tester.tap(find.byKey(const Key('flashcard-cartao')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byKey(const Key('flashcard-resposta-fundo-cinza')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('flashcard-extra-fundo-cinza-0')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('flashcard-revisar')), findsOneWidget);
    expect(find.byKey(const Key('flashcard-compreendido')), findsOneWidget);
    final resposta = tester.widget<Text>(
      find.byKey(const Key('flashcard-resposta-peso-normal')),
    );
    expect(resposta.textAlign, TextAlign.left);

    // Desvirar some com os botoes de novo.
    await tester.tap(find.byKey(const Key('flashcard-cartao')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('flashcard-revisar')), findsNothing);
    expect(find.byKey(const Key('flashcard-compreendido')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
