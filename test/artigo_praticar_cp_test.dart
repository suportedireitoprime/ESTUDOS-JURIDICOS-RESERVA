import 'dart:io';

import 'package:estudos_juridicos_flutter/artigo_praticar_cp.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GatewayFake implements QuestoesFlashcardsGateway {
  @override
  Future<Map<String, dynamic>> contagensFiltroFlashcards({
    String? segmento,
    String? area,
    String? materia,
  }) async => const {};
  String? questaoRespondida;
  String? alternativaRespondida;
  String? statusCard;
  int chamadasFlashcards = 0;

  @override
  Future<List<String>> areasQuestoes() async => ['Direito Penal'];

  @override
  Future<List<QuestaoPrime>> questoes(FiltroQuestoesPrime filtro) async =>
      const [];

  @override
  Future<void> registrarQuestao(
    QuestaoPrime q,
    String alternativa,
    bool acertou,
    int tempoMs,
  ) async {
    questaoRespondida = q.id;
    alternativaRespondida = alternativa;
  }

  @override
  Future<List<String>> areasFlashcards() async => ['Direito Penal'];

  @override
  Future<List<String>> temasFlashcards(String area) async => const [];
  Future<List<String>> temasFlashcardsLei(String leiSlug) async => const [];

  @override
  Future<List<FlashcardPrime>> flashcards(FiltroFlashcardsPrime filtro) async {
    chamadasFlashcards++;
    return const [];
  }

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

Future<void> _pump(
  WidgetTester tester,
  Widget filho, {
  Size tamanho = const Size(390, 844),
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(home: filho));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('piloto CP 1 a 5 tem contagem, niveis e comentarios completos', () {
    final artigos = artigosPraticarCp();
    expect(artigos.map((a) => a.numero), [1, 2, 3, 4, 5]);

    final idsQuestoes = <String>{};
    final idsFlashcards = <String>{};
    final idsLicoes = <String>{};
    var totalExercicios = 0;

    for (final artigo in artigos) {
      expect(artigo.questoes, hasLength(15), reason: artigo.rotulo);
      expect(artigo.flashcards, hasLength(10), reason: artigo.rotulo);
      expect(artigo.licao.exercicios, hasLength(8), reason: artigo.rotulo);
      totalExercicios += artigo.licao.exercicios.length;
      expect(idsLicoes.add(artigo.licao.id), isTrue);

      final niveis = <String, int>{};
      for (final questao in artigo.questoes) {
        expect(idsQuestoes.add(questao.id), isTrue, reason: questao.id);
        expect(questao.alternativas.keys.toSet(), {'a', 'b', 'c', 'd'});
        expect(questao.alternativas.containsKey(questao.gabarito), isTrue);
        expect(questao.disciplina, 'Direito Penal');
        expect(questao.assunto, artigo.assunto);
        expect(questao.banca, 'Conceitual');
        expect(questao.segmento, 'conceituais');
        expect(questao.origem, 'questoes');
        expect(questao.explicacao, contains('Alternativas incorretas:'));
        final incorretas = questao.comentarioIncorretas ?? '';
        expect(
          RegExp(r'^[A-D]\)', multiLine: true).allMatches(incorretas),
          hasLength(3),
          reason: questao.enunciado,
        );
        final nivel = (questao.nivel ?? '').split(',').last.trim();
        niveis[nivel] = (niveis[nivel] ?? 0) + 1;
      }
      expect(niveis, {
        'conceitual': 5,
        'aplicacao': 5,
        'aprofundamento': 5,
      }, reason: artigo.rotulo);

      for (final card in artigo.flashcards) {
        expect(idsFlashcards.add(card.id), isTrue, reason: card.id);
        expect(card.valido, isTrue);
        expect(card.area, 'Direito Penal');
        expect(card.tema, artigo.assunto);
        expect(card.artigoNumero, '${artigo.numero}');
        expect(card.tipo, 'conceitual');
      }

      expect(artigo.licao.exercicios.map((e) => e.tipo).toSet(), {
        'completar',
        'sim_nao',
        'alternativas',
        'qual_artigo',
        'classificar',
        'organizar',
        'erro',
        'caca_palavra',
      }, reason: artigo.rotulo);
    }

    expect(idsQuestoes, hasLength(75));
    expect(idsFlashcards, hasLength(50));
    expect(idsLicoes, hasLength(5));
    expect(totalExercicios, 40);
    expect(estrelasLicaoCp(0), 1);
    expect(estrelasLicaoCp(69), 1);
    expect(estrelasLicaoCp(70), 2);
    expect(estrelasLicaoCp(100), 3);
  });

  test('main liga CP 1 a 5 ao hub e migration 029 tem o mesmo acervo', () {
    final main = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    final inicio = main.indexOf('void _abrirPraticar()');
    final fim = main.indexOf('void _ouvir()', inicio);
    expect(inicio, greaterThanOrEqualTo(0));
    expect(fim, greaterThan(inicio));
    final praticar = main.substring(inicio, fim);
    expect(praticar, contains('TelaPraticarArtigoCp(numero: numeroCp)'));
    expect(praticar, contains('numeroCp >= 1 && numeroCp <= 5'));
    // Regra 672: fora do piloto CP, Questoes, Flashcards e
    // Licoes abrem no layout proprio do artigo, modos 0, 1 e 2,
    // nunca na funcao geral.
    expect(praticar, contains('TelaPraticarArtigo('));
    expect(praticar, contains('modo: 0'));
    expect(praticar, contains('modo: 1'));
    expect(praticar, contains('modo: 2'));
    expect(praticar, isNot(contains('const TelaFlashcards()')));
    expect(praticar, isNot(contains('TelaPraticarOpcoesVacatio')));

    final migration = File(
      'supabase/praticar-artigo-cp/migrations/'
      '029_praticar_artigo_cp_1_5.sql',
    ).readAsStringSync();
    expect('insert into public.questoes'.allMatches(migration), hasLength(75));
    expect(
      'insert into public.flashcards_cards'.allMatches(migration),
      hasLength(50),
    );
    expect(
      'insert into public.lei_seca_licoes'.allMatches(migration),
      hasLength(5),
    );
    expect(migration, contains('PRATICAR_CP_1_5_OK'));
    expect(migration, contains("origem_conteudo='praticar_artigo_cp_1_5'"));
    for (final artigo in artigosPraticarCp()) {
      expect(migration, contains(artigo.licao.id));
      expect(migration, contains(artigo.questoes.first.id));
      expect(migration, contains(artigo.flashcards.first.id));
    }
  });

  testWidgets('hub do art. 5 mostra 15, 10, 8 e historico vazio honesto', (
    tester,
  ) async {
    await _pump(
      tester,
      TelaPraticarArtigoCp(numero: 5, gateway: GatewayFake()),
    );

    expect(find.byKey(const Key('praticar-artigo-questoes')), findsOneWidget);
    expect(find.byKey(const Key('praticar-artigo-flashcards')), findsOneWidget);
    expect(find.byKey(const Key('praticar-artigo-licao')), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('8 exercícios'), findsOneWidget);
    expect(
      find.text('Reserva embutida com os mesmos IDs do banco compartilhado'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('Seu histórico neste artigo'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(
      find.text(
        'Nenhuma prática ainda. Sua nota e suas tentativas vão aparecer aqui.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('questoes do artigo respondem e abrem comentario completo', (
    tester,
  ) async {
    final gateway = GatewayFake();
    final artigo = artigoPraticarCp(5)!;
    final questao = artigo.questoes.first;
    await _pump(tester, TelaPraticarArtigoCp(numero: 5, gateway: gateway));

    await tester.tap(find.byKey(const Key('praticar-artigo-questoes')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byKey(const Key('contagem-inicio-praticar')), findsOneWidget);
    await tester.tap(find.byKey(const Key('contagem-inicio-praticar')));
    await tester.pump();

    // Questao do artigo abre direto no enunciado, sem aba Texto
    // nem botao Ir para Questao no caminho.
    expect(find.text('Ir para Questão'), findsNothing);
    expect(
        find.byKey(const Key('questao-cartao-enunciado')), findsOneWidget);

    final alternativa = find.byKey(Key('questao-alt-${questao.gabarito}'));
    await tester.scrollUntilVisible(
      alternativa,
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(alternativa);
    await tester.pump();

    final responder = find.byKey(const Key('questao-responder'));
    await tester.scrollUntilVisible(
      responder,
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(responder);
    await tester.pump();

    expect(gateway.questaoRespondida, questao.id);
    expect(gateway.alternativaRespondida, questao.gabarito);
    expect(find.text('Resposta correta!'), findsOneWidget);
    expect(find.text('Ver comentário completo'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sessao-comentario')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Comentário completo'), findsOneWidget);
    expect(find.byKey(const Key('comentario-correta')), findsOneWidget);
    expect(
      find.text('Por que a ${questao.gabarito.toUpperCase()} está correta'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('flashcards diretos gravam sessao e refazer mantem o artigo', (
    tester,
  ) async {
    final gateway = GatewayFake();
    final artigo = artigoPraticarCp(5)!;
    final sessoes = <(int, int, int, bool)>[];
    await _pump(
      tester,
      TelaFlashcardsPrime(
        gateway: gateway,
        onSomFlip: () {},
        iniciais: [artigo.flashcards.first],
        filtroInicial: FiltroFlashcardsPrime(
          area: 'Direito Penal',
          tema: artigo.assunto,
          temas: [artigo.assunto],
          quantidade: 1,
          embaralhado: false,
          tipos: const ['conceitual'],
        ),
        aoAtualizarSessao: (revisados, compreendidos, revisar, concluida) {
          sessoes.add((revisados, compreendidos, revisar, concluida));
        },
      ),
    );

    expect(find.text(artigo.flashcards.first.pergunta), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('flashcard-cartao')));
    // Dois pumps, igual aos testes irmaos de flashcards: o
    // primeiro quadro da virada so arma o relogio da animacao
    // e os botoes do verso nascem no quadro seguinte.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('flashcard-compreendido')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    expect(gateway.statusCard, 'compreendido');
    expect(sessoes.last, (1, 1, 0, true));
    expect(find.text('Refazer flashcards'), findsOneWidget);
    expect(find.text('Voltar aos filtros'), findsNothing);

    await tester.tap(find.text('Refazer flashcards'));
    await tester.pump();
    expect(gateway.chamadasFlashcards, 0);
    expect(sessoes.last, (0, 0, 0, false));
    expect(find.text(artigo.flashcards.first.pergunta), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('licao do art. 5 verifica, explica e mostra o artigo', (
    tester,
  ) async {
    final artigo = artigoPraticarCp(5)!;
    final exercicio = artigo.licao.exercicios.first;
    await _pump(tester, TelaLicaoCpPlayer(artigo: artigo));

    expect(find.text('Exercício 1 de 8'), findsOneWidget);
    expect(find.text(exercicio.enunciado), findsOneWidget);
    await tester.tap(find.text(exercicio.resposta));
    await tester.pump();
    await tester.tap(find.byKey(const Key('licao-cp-verificar')));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byKey(const Key('licao-cp-explicacao')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();

    expect(find.byKey(const Key('licao-cp-explicacao')), findsOneWidget);
    expect(find.text('Você acertou!'), findsOneWidget);
    expect(find.text(exercicio.explicacao), findsOneWidget);
    expect(find.text('Ver artigo'), findsOneWidget);

    await tester.tap(find.text('Ver artigo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.textContaining('território nacional'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('trilha geral de licoes mostra 5 licoes e progresso', (
    tester,
  ) async {
    await _pump(tester, const TelaLicoesCpTrilha());

    expect(find.text('Lições'), findsOneWidget);
    expect(find.textContaining('Código Penal, Parte Geral'), findsOneWidget);
    expect(find.text('0 de 5 lições concluídas · 0%'), findsOneWidget);
    expect(find.text('0 de 15 estrelas · 40 exercícios'), findsOneWidget);
    for (var numero = 1; numero <= 5; numero++) {
      final item = find.byKey(Key('licao-cp-artigo-$numero'));
      await tester.scrollUntilVisible(
        item,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(item, findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
