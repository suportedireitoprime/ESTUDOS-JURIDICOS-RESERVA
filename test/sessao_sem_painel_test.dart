import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/main.dart' show PainelArea;
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';
import 'package:estudos_juridicos_flutter/tela_conteudo_legado.dart'
    show TelaConteudo;

class _GatewayFake implements QuestoesFlashcardsGateway {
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
  Future<List<String>> temasFlashcardsLei(String leiSlug) async => const [];
  @override
  Future<Map<String, dynamic>> contagensFiltroFlashcards({
    String? segmento,
    String? area,
    String? materia,
  }) async => const {};
  @override
  Future<List<FlashcardPrime>> flashcards(FiltroFlashcardsPrime filtro) async =>
      const [];
  @override
  Future<void> registrarFlashcard(FlashcardPrime c, String status) async {}
  @override
  Future<void> salvarCaderno(
    String nome,
    FiltroQuestoesPrime filtro, {
    String descricao = 'Caderno personalizado',
    String cor = '#8B5CF6',
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'regra 600 Flashcards carregando sessao e resultado sem painel capa',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: TelaFlashcardsPrime(
            gateway: _GatewayFake(),
            onSomFlip: () {},
            iniciais: const [
              FlashcardPrime(
                id: 'c1',
                pergunta: 'Pergunta um',
                resposta: 'Resposta um',
                area: 'Direito Penal',
              ),
              FlashcardPrime(
                id: 'c2',
                pergunta: 'Pergunta dois',
                resposta: 'Resposta dois',
                area: 'Direito Penal',
              ),
            ],
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const Key('flashcards-sessao-sem-painel')),
        findsOneWidget,
      );
      expect(find.byType(PainelArea), findsNothing);
      expect(find.byType(TelaConteudo), findsNothing);
      expect(find.text('Pergunta um'), findsOneWidget);

      for (final pergunta in ['Pergunta um', 'Pergunta dois']) {
        expect(find.text(pergunta), findsOneWidget);
        await tester.drag(
          find.byKey(const Key('flashcard-cartao')),
          const Offset(-220, 0),
        );
        await tester.pump(const Duration(milliseconds: 550));
        await tester.tap(find.byKey(const Key('flashcard-compreendido')));
        await tester.pump(const Duration(milliseconds: 340));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(PainelArea), findsNothing);
        expect(find.byType(TelaConteudo), findsNothing);
      }

      expect(find.text('Sessão concluída'), findsOneWidget);
      expect(find.text('2 compreendidos e 0 para revisar'), findsOneWidget);
      expect(find.text('Refazer flashcards'), findsOneWidget);
      expect(find.text('Voltar'), findsOneWidget);
      expect(find.text('Estudos'), findsNothing);
      expect(find.text('Uso profissional'), findsNothing);
      expect(find.byType(PainelArea), findsNothing);
      expect(find.byType(TelaConteudo), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  test('regra 600 Questoes e Licoes sem TelaConteudo na sessao', () {
    final arquivoQuestoes = File(
      'lib/questoes_flashcards_prime_tela_questoes.dart',
    );
    final questoes = arquivoQuestoes.existsSync()
        ? arquivoQuestoes.readAsStringSync()
        : File('lib/questoes_flashcards_prime.dart').readAsStringSync();
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    final praticar = File('lib/praticar.dart').readAsStringSync();
    expect(questoes.contains("titulo: 'Flashcards'"), isFalse);
    expect(licoes.contains('TelaConteudo('), isFalse);
    expect(praticar.contains('TelaConteudo('), isFalse);
  });
}
