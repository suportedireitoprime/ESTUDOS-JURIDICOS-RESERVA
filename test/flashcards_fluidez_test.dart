import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';

// Fluidez de Flashcards, ordem de Wesley em 2026-12-30: responder
// nao espera a rede, toque abre sem gravar historico antes e a
// lista de materias monta so o que aparece.
class _GatewayRegistroLento implements QuestoesFlashcardsGateway {
  final registro = Completer<void>();
  int registros = 0;

  @override
  Future<Map<String, dynamic>> contagensFiltroFlashcards({
    String? segmento,
    String? area,
    String? materia,
  }) async => const {};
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
  Future<List<String>> temasFlashcardsLei(String leiSlug) async => const [];
  @override
  Future<List<FlashcardPrime>> flashcards(
    FiltroFlashcardsPrime filtro,
  ) async => const [];
  @override
  Future<void> registrarFlashcard(FlashcardPrime c, String status) {
    registros++;
    return registro.future;
  }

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

  testWidgets('registro lento nao segura o card seguinte', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gateway = _GatewayRegistroLento();
    await tester.pumpWidget(
      MaterialApp(
        home: TelaFlashcardsPrime(
          gateway: gateway,
          onSomFlip: () {},
          iniciais: const [
            FlashcardPrime(
              id: 'f1',
              area: 'Direito Penal',
              tema: 'Crime',
              pergunta: 'Pergunta um',
              resposta: 'Resposta um',
            ),
            FlashcardPrime(
              id: 'f2',
              area: 'Direito Penal',
              tema: 'Crime',
              pergunta: 'Pergunta dois',
              resposta: 'Resposta dois',
            ),
          ],
        ),
      ),
    );
    // Entrada flutuante termina antes do toque, igual aos
    // testes de virada: tocar durante a entrada nao vira.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Pergunta um'), findsOneWidget);
    await tester.tap(find.byKey(const Key('flashcard-cartao')));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Resposta um'), findsOneWidget);
    await tester.tap(find.byKey(const Key('flashcard-compreendido')));
    await tester.pump();
    // Saida de 260 ms e entrada do proximo, com o registro ainda
    // pendurado na rede: o card dois ja tem que estar na tela.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 450));
    expect(gateway.registros, 1);
    expect(find.text('Pergunta dois'), findsOneWidget);
    gateway.registro.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  test('abertura, lista e consulta sem peso morto', () {
    final pagina = File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    final gateway = File(
      'lib/questoes_flashcards_prime_gateway.dart',
    ).readAsStringSync();
    // Materias preguiçosas, toque sem esperar historico e cache
    // de leis sem reserva de contagem repetida.
    expect(pagina, contains('SliverList.builder'));
    expect(pagina, contains('unawaited(gravacaoSessao)'));
    expect(pagina, contains('gravacaoSessao.then((_) => _carregar())'));
    expect(pagina, contains('_resumoLeisCarregado = true'));
    // Sessao direta baixa margem de 3 vezes, nao 500 para 20, e
    // artigo exato consulta em paralelo.
    expect(gateway, contains('f.quantidade * 3'));
    expect(gateway, contains('Consultas exatas em paralelo'));
  });
}
