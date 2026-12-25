import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';

class _GatewayFake implements QuestoesFlashcardsGateway {
  String? statusCard;
  @override
  Future<List<String>> areasQuestoes() async => const [];
  @override
  Future<List<QuestaoPrime>> questoes(FiltroQuestoesPrime filtro) async =>
      const [];
  @override
  Future<void> registrarQuestao(
    QuestaoPrime q,
    String alternativa,
    bool acertou,
    int tempoMs,
  ) async {}
  @override
  Future<List<String>> areasFlashcards() async => const [];
  @override
  Future<List<String>> temasFlashcards(String area) async => const [];
  @override
  Future<Map<String, dynamic>> contagensFiltroFlashcards({
    String? segmento,
    String? area,
    String? materia,
  }) async => const {};

  @override
  Future<List<FlashcardPrime>> flashcards(
    FiltroFlashcardsPrime filtro,
  ) async => const [];
  @override
  Future<void> registrarFlashcard(FlashcardPrime c, String status) async {
    statusCard = status;
  }

  @override
  Future<void> salvarCaderno(
    String nome,
    FiltroQuestoesPrime filtro, {
    String descricao = 'Caderno personalizado',
    String cor = '#8B5CF6',
  }) async {}
}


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
  TestWidgetsFlutterBinding.ensureInitialized();

  test('regra 550 tempos da virada, saida e entrada', () {
    final fonte = _fonteBiblioteca('lib/questoes_flashcards_prime.dart');
    expect(fonte, contains('duracaoViradaFlashcard'));
    expect(fonte, contains('Duration(milliseconds: 500)'));
    expect(fonte, contains('Duration(milliseconds: 260)'));
    expect(fonte, contains('Duration(milliseconds: 420)'));
    expect(fonte, contains('Curves.easeInOutCubic'));
    expect(fonte, contains('onHorizontalDragUpdate'));
    expect(fonte, isNot(contains('tween: Tween<double>(begin: 0')));
  });

  testWidgets('regra 550 arrasto vira, botao sai e proximo entra', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gateway = _GatewayFake();
    await tester.pumpWidget(
      MaterialApp(
        home: TelaFlashcardsPrime(
          gateway: gateway,
          onSomFlip: () {},
          iniciais: const [
            FlashcardPrime(
              id: 'v1',
              area: 'Direito Ambiental',
              tema: 'Direito Ambiental',
              subtema: 'Reserva Legal',
              pergunta: 'Pergunta um',
              resposta: 'Resposta um',
            ),
            FlashcardPrime(
              id: 'v2',
              area: 'Direito Ambiental',
              tema: 'Direito Ambiental',
              subtema: 'Reserva Legal',
              pergunta: 'Pergunta dois',
              resposta: 'Resposta dois',
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Pergunta um'), findsOneWidget);
    // Arrastar acompanha o dedo e completa a virada.
    await tester.drag(
      find.byKey(const Key('flashcard-cartao')),
      const Offset(-220, 0),
    );
    await tester.pump(const Duration(milliseconds: 550));
    expect(find.text('Resposta um'), findsOneWidget);
    // Botao dispara a mesma saida animada e o proximo entra depois.
    await tester.tap(find.byKey(const Key('flashcard-compreendido')));
    await tester.pump(const Duration(milliseconds: 140));
    expect(find.text('Resposta um'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 450));
    expect(gateway.statusCard, 'compreendido');
    expect(find.text('Pergunta dois'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
