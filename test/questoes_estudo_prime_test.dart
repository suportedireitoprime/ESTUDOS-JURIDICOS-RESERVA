// Questoes e Estudo iguais ao APP.PRIME: cor da disciplina na
// sessao, teclado do ResolverPadrao, veu do feedback, grade com
// certo e errado, linha da alternativa eliminada e menu Estudar
// com os mesmos rotulos do Estudar.tsx. Sem desafio, regra 681.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/estudar.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';

class GatewayFake implements QuestoesFlashcardsGateway {
  @override
  Future<List<String>> areasQuestoes() async => const [];
  @override
  Future<List<QuestaoPrime>> questoes(FiltroQuestoesPrime filtro) async =>
      const [];
  @override
  Future<void> registrarQuestao(
      QuestaoPrime q, String alternativa, bool acertou, int tempoMs) async {}
  @override
  Future<List<String>> areasFlashcards() async => const [];
  @override
  Future<List<String>> temasFlashcards(String area) async => const [];
  @override
  Future<List<String>> temasFlashcardsLei(String leiSlug) async => const [];
  @override
  Future<Map<String, dynamic>> contagensFiltroFlashcards({
    String? segmento,
    String? area,
    String? materia,
  }) async =>
      const {};
  @override
  Future<List<FlashcardPrime>> flashcards(FiltroFlashcardsPrime filtro) async =>
      const [];
  @override
  Future<void> registrarFlashcard(FlashcardPrime c, String status) async {}
  @override
  Future<void> salvarCaderno(String nome, FiltroQuestoesPrime filtro,
      {String descricao = 'Caderno personalizado',
      String cor = '#8B5CF6'}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sessao veste a cor da disciplina e responde no teclado',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      home: TelaQuestoesPrime(
        gateway: GatewayFake(),
        iniciais: const [
          QuestaoPrime(
            id: 'q1',
            disciplina: 'Direito Civil',
            enunciado: 'Primeira pergunta',
            alternativas: {'a': 'Errada', 'b': 'Certa', 'c': 'Outra'},
            gabarito: 'b',
          ),
          QuestaoPrime(
            id: 'q2',
            disciplina: 'Direito Penal',
            enunciado: 'Segunda pergunta',
            alternativas: {'a': 'Certa', 'b': 'Errada'},
            gabarito: 'a',
          ),
        ],
      ),
    ));
    await tester.pump();
    // Cabecalho azul do Direito Civil, igual getDisciplinaColors.
    final cabecalho = tester.widgetList<Container>(find.byType(Container));
    expect(
      cabecalho.any((c) => c.color == const Color(0xFF2563EB)),
      isTrue,
    );
    // Segurar elimina com linha atravessando o cartao.
    await tester.longPress(find.byKey(const Key('questao-alt-c')));
    await tester.pump();
    expect(find.byKey(const Key('questao-alt-riscada-c')), findsOneWidget);
    // Tecla B escolhe e Enter responde, igual ResolverPadrao.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Responder alternativa B'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Resposta correta!'), findsOneWidget);
    // Veu escuro sobre a questao oculta o feedback no toque.
    expect(find.byKey(const Key('sessao-feedback-veu')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sessao-feedback-veu')));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Feedback'), findsOneWidget);
    // Grade: respondida com icone de certo, atual com numero.
    await tester.tap(find.byKey(const Key('sessao-grade')));
    await tester.pumpAndSettle();
    expect(find.text('Cartão Resposta'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('simulado-grade-2')));
    await tester.pumpAndSettle();
    expect(find.text('Segunda pergunta'), findsOneWidget);
    // Seta esquerda volta para a primeira.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(find.text('Primeira pergunta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('menu Estudar com rotulos do APP.PRIME', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: TelaEstudarVacatio(verificarAdmin: () async => false),
    ));
    await tester.pump();
    expect(find.text('Estudar'), findsOneWidget);
    expect(find.text('Questões e flashcards por artigo'), findsOneWidget);
    expect(find.text('Questões'), findsOneWidget);
    expect(find.text('6 tipos de questão por artigo'), findsOneWidget);
    expect(find.text('Flashcards'), findsOneWidget);
    expect(find.text('Cards com animação flip'), findsOneWidget);
    expect(find.text('Mapa Mental'), findsOneWidget);
    expect(find.text('Visualização hierárquica'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('fonte sem desafio novo e sem dado inventado do APP.PRIME', () {
    final sessao =
        File('lib/questoes_flashcards_prime_tela_questoes.dart')
            .readAsStringSync();
    final pagina =
        File('lib/questoes_prime_pagina_tela.dart').readAsStringSync();
    // Ranking e percentual de acerto inventados nao entram.
    expect(pagina, isNot(contains('RANKING_RESPONDIDAS')));
    expect(sessao, isNot(contains('acertaram')));
    // Arrastar so antes de responder, limiar do APP.PRIME.
    expect(sessao, contains('_arrastoHorizontal.abs() <= 60'));
    expect(sessao, contains('v.abs() <= 300'));
  });
}
