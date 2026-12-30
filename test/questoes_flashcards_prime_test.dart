import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show BrilhoAmbiente, PesoNormalSemNegritoForcadoEstudos;
import 'package:estudos_juridicos_flutter/flashcards_prime_pagina.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';
import 'package:estudos_juridicos_flutter/simulados_prime_pagina.dart';

class GatewayFake implements QuestoesFlashcardsGateway {
  String? resposta;
  String? statusCard;
  FiltroFlashcardsPrime? ultimoFiltro;
  @override
  Future<List<String>> areasQuestoes() async => ['Direito Penal'];
  @override
  Future<List<QuestaoPrime>> questoes(FiltroQuestoesPrime filtro) async => const [];
  @override
  Future<void> registrarQuestao(QuestaoPrime q, String alternativa, bool acertou, int tempoMs) async {
    resposta = alternativa;
  }
  @override
  Future<List<String>> areasFlashcards() async => ['Direito Penal'];
  @override
  Future<List<String>> temasFlashcards(String area) async =>
      ['2. Penas', '1. Crimes', 'Crimes contra o patrimônio'];
  Future<List<String>> temasFlashcardsLei(String leiSlug) async => const [];
  @override
  Future<Map<String, dynamic>> contagensFiltroFlashcards({
    String? segmento,
    String? area,
    String? materia,
  }) async => {
        'total': materia == null ? 5917 : 119,
        'segmentos': {'materias': 42485, 'lei_artigo': 50},
        'areas': {'Direito Penal': 5917, 'Direito Administrativo': 2452},
        'materias': {'Crimes contra o patrimônio': 119, 'Penas': 80},
        'assuntos': {'Furto': 40, 'Roubo': 30},
      };
  @override
  Future<List<FlashcardPrime>> flashcards(FiltroFlashcardsPrime filtro) async { ultimoFiltro = filtro; return const []; }
  @override
  Future<void> registrarFlashcard(FlashcardPrime c, String status) async {
    statusCard = status;
  }
  @override
  Future<void> salvarCaderno(String nome, FiltroQuestoesPrime filtro,
      {String descricao = 'Caderno personalizado', String cor = '#8B5CF6'}) async {}
}

/// Regra 598: arquivos gigantes quebrados em partes da mesma
/// biblioteca. A trava de fonte le todas as partes juntas.
String fontePartes(String prefixo) => Directory('lib')
    .listSync()
    .whereType<File>()
    .where((f) => f.path.contains(prefixo))
    .map((f) => f.readAsStringSync())
    .join('\n');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('modelos leem tabelas do APP.PRIME e aprender_blocos', () {
    final q = QuestaoPrime.fromJson({
      'id': 'q1',
      'disciplina': 'Direito Penal',
      'enunciado': 'Pergunta',
      'alt_a': 'Errada',
      'alt_b': 'Certa',
      'gabarito_oficial': 'B',
      'gabarito_comentado': 'Explicação real',
    });
    expect(q.valida, isTrue);
    expect(q.gabarito, 'b');
    final c = FlashcardPrime.fromJson({
      'id': 'c1',
      'payload': {'frente': 'Frente', 'verso': 'Verso'},
    });
    expect(c.valido, isTrue);
    const filtro = FiltroFlashcardsPrime(tema: 'Crimes', temas: ['Crimes', 'Penas']);
    expect(filtro.temasEfetivos, ['Crimes', 'Penas']);
    const filtroQuestoes = FiltroQuestoesPrime(
      segmentos: ['oab'],
      status: ['errei'],
      quantidade: 100,
      quantidadeTodas: true,
    );
    final volta = FiltroQuestoesPrime.fromJson(filtroQuestoes.toJson());
    expect(volta.segmentos, ['oab']);
    expect(volta.status, ['errei']);
    expect(volta.quantidadeTodas, isTrue);
  });

  test('contagens sem RPC vem da tabela questoes por disciplina', () {
    final linhas = <Map<String, dynamic>>[
      {
        'disciplina': 'Direito Penal',
        'assunto': 'Crimes contra a vida > Homicidio',
        'tema_central': 'Crimes contra a vida',
        'banca': 'FGV',
        'ano': 2024,
        'cargo': 'Exame de Ordem',
        'nivel': 'OAB',
        'orgao': 'OAB',
        'prova': 'OAB 40',
      },
      {
        'disciplina': 'Direito Penal',
        'assunto': 'Penas',
        'tema_central': 'Penas',
        'banca': 'CESPE',
        'ano': 2023,
        'cargo': 'Delegado de Policia Civil',
        'nivel': 'Superior',
        'orgao': 'Polícia Civil',
        'prova': 'Concurso Delegado',
      },
      {
        'disciplina': 'Direito Civil',
        'assunto': 'Contratos',
        'tema_central': 'Contratos',
        'banca': 'FGV',
        'ano': 2024,
        'cargo': 'Analista',
        'nivel': 'Superior',
        'orgao': 'Tribunal',
        'prova': 'Concurso Analista',
      },
    ];
    final porDisciplina = contagensFiltroQuestoesPrime(
      linhas,
      disciplinas: const ['Direito Penal'],
    );
    expect(porDisciplina['total'], 2);
    expect(porDisciplina['assuntos'], {
      'Crimes contra a vida > Homicidio': 1,
      'Penas': 1,
    });
    expect(porDisciplina['bancas'], {'FGV': 1, 'CESPE': 1});
    expect(porDisciplina['anos'], {'2024': 1, '2023': 1});
    // Dimensao propria nao some: Civil continua trocavel na gaveta.
    expect(porDisciplina['disciplinas'], {
      'Direito Penal': 2,
      'Direito Civil': 1,
    });
    expect(porDisciplina['segmentos']['oab'], 1);
    expect(porDisciplina['segmentos']['policiais'], 1);
    expect(porDisciplina['segmentos']['concursos'], 1);

    final combinado = contagensFiltroQuestoesPrime(
      linhas,
      segmentos: const ['oab'],
      disciplinas: const ['Direito Penal', 'Direito Civil'],
      assuntos: const ['Crimes contra a vida'],
      anos: const [2024, 2023],
      bancas: const ['FGV', 'CESPE'],
    );
    expect(combinado['total'], 1);
    expect(segmentoQuestaoPrimeCombina('Polícia Federal', 'policiais'), isTrue);
    expect(segmentoQuestaoPrimeCombina('Teoria geral', 'conceituais'), isTrue);
  });

  test('aprender_blocos opcional e multi-selecao direta travados', () {
    final fonte = fontePartes('questoes_flashcards_prime');
    expect(fonte, contains("inFilter('disciplina', f.disciplinas)"));
    expect(fonte, contains("inFilter('banca', f.bancas)"));
    expect(fonte, contains("inFilter('ano', f.anos)"));
    expect(fonte, contains("inFilter('tema', f.temasEfetivos)"));
    expect(fonte, contains('aprender_blocos opcional'));
    expect(fonte, contains('if (consultaDiretaOk) return const [];'));
    final pagina = fontePartes('questoes_prime_pagina');
    expect(pagina, contains('contagensFiltroQuestoesPrime('));
    expect(pagina, contains('.range(inicio, inicio + pagina - 1)'));
  });

  testWidgets('questao seleciona responde corrige e explica', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final gateway = GatewayFake();
    await tester.pumpWidget(MaterialApp(
      home: TelaQuestoesPrime(
        gateway: gateway,
        iniciais: const [
          QuestaoPrime(
            id: 'q1',
            enunciado: 'Qual alternativa está certa?',
            alternativas: {'a': 'Errada', 'b': 'Certa'},
            gabarito: 'b',
            disciplina: 'Direito Penal',
            tema: 'Crimes contra a vida',
            assunto: 'Homicídio qualificado',
            explicacao: 'Porque a lei diz assim.',
          ),
        ],
      ),
    ));
    await tester.pump();
    expect(find.byKey(const Key('questao-tema-topico')), findsOneWidget);
    expect(find.textContaining('Crimes contra a vida', findRichText: true), findsOneWidget);
    expect(find.textContaining('Homicídio qualificado', findRichText: true), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('questao-alt-b')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('questao-alt-b')));
    await tester.pump();
    await tester.scrollUntilVisible(find.byKey(const Key('questao-responder')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('questao-responder')));
    await tester.pump();
    expect(gateway.resposta, 'b');
    expect(find.text('Resposta correta!'), findsOneWidget);
    expect(find.textContaining('Porque a lei'), findsOneWidget);
  });

  testWidgets('tema e topico mostram so o principal e expandem', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: TelaQuestoesPrime(
          iniciais: [
            QuestaoPrime(
              id: 'q-tema',
              enunciado: 'Pergunta?',
              alternativas: {'a': 'Um', 'b': 'Dois'},
              gabarito: 'a',
              disciplina: 'Direito Administrativo',
              tema:
                  'Controle da Administração Pública (ADM-11); Serviços '
                  'públicos (ADM-06); Licitações e contratos (ADM-05)',
              assunto:
                  'Controle da administração pública; Serviços Públicos; '
                  'Conceito e Características',
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(
      find.textContaining('Controle da Administração Pública', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('ADM-11', findRichText: true), findsNothing);
    expect(find.textContaining('Licitações e contratos', findRichText: true), findsNothing);
    expect(find.byKey(const Key('questao-tema-topico-expandir')),
        findsOneWidget);
    await tester.tap(find.byKey(const Key('questao-tema-topico-expandir')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Licitações e contratos', findRichText: true), findsOneWidget);
    expect(find.textContaining('Conceito e Características'), findsOneWidget);
    expect(principalTemaTopicoPrime('A (X-1); B'), 'A');
  });

  testWidgets('flashcard sem painel vira com som e sem overflow', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final gateway = GatewayFake();
    var sonsFlip = 0;
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: TelaFlashcardsPrime(
          gateway: gateway,
          onSomFlip: () => sonsFlip++,
          iniciais: const [
            FlashcardPrime(
              id: 'c1',
              area: 'Direito Administrativo',
              tema: 'Origens e Definições do Direito Administrativo',
              subtema: 'Constitucionalização do Direito Administrativo',
              pergunta: 'Frente',
              resposta:
                  'Quando ela vem ao encontro da Administração pública, torna-se dinâmica.',
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('flashcards-fechar-voltar')), findsOneWidget);
    expect(find.text('USO PROFISSIONAL'), findsNothing);
    expect(find.text('Frente'), findsOneWidget);
    expect(find.byKey(const Key('flashcard-tema-topico-frente')), findsOneWidget);
    expect(find.textContaining('Direito Administrativo', findRichText: true), findsWidgets);
    expect(find.textContaining('Constitucionalização do Direito Administrativo', findRichText: true), findsWidgets);
    expect(tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor, corFundoPraticarCinza);
    expect(find.byType(BrilhoAmbiente), findsOneWidget);
    expect(find.byKey(const Key('flashcard-toque-virar')), findsNothing);
    await tester.tap(find.byKey(const Key('flashcard-cartao')));
    expect(sonsFlip, 1);
    // Flip 3D de 560ms: conferir so depois que a virada fecha.
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 700));
    expect(
      find.textContaining('Quando ela vem ao encontro', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Frente'), findsNothing);
    expect(find.byKey(const Key('flashcard-toque-voltar')), findsNothing);
    expect(find.byKey(const Key('flashcard-tema-topico-verso')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('flashcard-revisar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(gateway.statusCard, 'revisar');
    expect(find.text('Frente'), findsOneWidget);
    expect(find.textContaining('Quando ela vem', findRichText: true), findsNothing);
    expect(tester.takeException(), isNull);
  });


  testWidgets('regra 482 flashcard cor da materia e troca animada',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(boldText: true),
        child: child!,
      ),
      home: TelaFlashcardsPrime(
        gateway: GatewayFake(),
        onSomFlip: () {},
        iniciais: const [
          FlashcardPrime(
            id: 'a1',
            area: 'Direito Administrativo',
            tema: 'Administração Pública',
            subtema: 'Cargos em comissão',
            pergunta: 'Pergunta um',
            resposta: 'Resposta um sem negrito',
          ),
          FlashcardPrime(
            id: 'a2',
            area: 'Direito Administrativo',
            tema: 'Administração Pública',
            subtema: 'Servidores',
            pergunta: 'Pergunta dois',
            resposta: 'Resposta dois',
          ),
        ],
      ),
    ));
    await tester.pump();
    final pergunta = tester.widget<Text>(
        find.byKey(const Key('flashcard-pergunta-peso-normal')));
    expect(pergunta.style?.fontWeight, FontWeight.w400);
    expect(
      MediaQuery.of(tester.element(
              find.byKey(const Key('flashcard-pergunta-peso-normal'))))
          .boldText,
      isFalse,
    );
    expect(find.byKey(const Key('flashcard-troca-animada')), findsOneWidget);
    await tester.tap(find.byKey(const Key('flashcard-cartao')));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('flashcard-tema-topico-verso')),
        findsNothing);
    await tester.tap(find.byKey(const Key('flashcard-compreendido')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));
    expect(find.textContaining('Resposta um'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Pergunta dois'), findsOneWidget);
    expect(find.textContaining('Resposta um'), findsNothing);
    expect(find.text('Anterior'), findsNothing);
    expect(find.text('Filtros'), findsNothing);
    final barra = tester.widget<LinearProgressIndicator>(
        find.byKey(const Key('flashcards-barra-progresso-sessao')));
    expect(barra.value, .5);
    await tester.tap(find.byKey(const Key('flashcards-fechar-voltar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('flashcards-confirmar-saida')), findsOneWidget);
    expect(find.text('Quer sair da sessão?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('flashcards-continuar-sessao')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('flashcards-confirmar-saida')), findsNothing);
    expect(find.text('Pergunta dois'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('flashcards nao dependem da coluna tipo e tem flip com revisao', () {
    final fonte = fontePartes('questoes_flashcards_prime');
    // Causa do erro da rota: RPC ausente e flashcards_cards sem tipo.
    expect(fonte, contains("'id,area,tema,subtema,pergunta,resposta'"));
    expect(fonte, contains('_filtrarModoFlashcards'));
    expect(fonte, contains('rotateY(angulo)'));
    expect(fonte, contains('_agendaRevisaoEspacada'));
    expect(fonte, contains('proxima_revisao_em'));
    expect(fonte, contains('flashcards-fechar-voltar'));
    expect(fonte, contains('BrilhoAmbiente('));
    expect(fonte, isNot(contains('flashcard-toque-voltar')));
    expect(fonte, contains("assets/audio/swoosh.mp3"));
    expect(fonte, isNot(contains('Compreendi ou Revisar abaixo')));
    expect(fonte, contains('corFundoPraticarCinza = Color(0xFF181819)'));
    expect(fonte, contains('corAreaFlashcard(c.area)'));
    expect(fonte, contains("a.contains('ambient')"));
    expect(fonte, contains('Color(0xFF22C55E)'));
    expect(fonte, contains('Color(0xFF2E3036)'));
    expect(fonte, contains('corDestaque: corArea'));
    expect(fonte, contains("Key('flashcard-troca-animada')"));
    // Partes concatenadas: escopar na parte da tela de
    // flashcards, senao o resto das partes entra no trecho.
    final fonteFlashcards = File(
            'lib/questoes_flashcards_prime_tela_flashcards.dart')
        .readAsStringSync();
    expect(fonteFlashcards, isNot(contains('Flashcards do APP.PRIME')));
    expect(fonteFlashcards, isNot(contains('Voltar aos filtros')));
    expect(fonteFlashcards, isNot(contains("Text('Anterior')")));
    expect(fonteFlashcards, isNot(contains("Text('Filtros')")));
    expect(fonte, isNot(contains('backgroundColor: const Color(0xFFFACC15)')));
    // Verde 16A34A e so o botao Compreendi, nao fundo de card.
    expect(fonte, isNot(contains("verso ? 'RESPOSTA' : 'PERGUNTA'")));
    expect(fonte, isNot(contains('verso ? const Color(0xFF22C55E)')));
    final hubFlashcards = File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    final hubQuestoes = fontePartes('questoes_prime_pagina');
    expect(hubFlashcards, isNot(contains('0xFF09090B')));
    expect(hubQuestoes, isNot(contains('0xFF09090B')));
    expect(hubFlashcards, isNot(contains("Key('flashcards-filtro-rapido')")));
  });

  testWidgets('pagina flashcards APP.PRIME hub completo', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      home: TelaFlashcardsPrimePagina(gateway: GatewayFake()),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('FLASHCARDS'), findsOneWidget);
    expect(find.text('REVISADOS'), findsOneWidget);
    expect(find.text('BANCO TOTAL'), findsOneWidget);
    expect(find.text('411.079'), findsOneWidget); // regra 663, banco total real
    // Regra 681: sem Desafio de hoje no hub. Areas em lista
    // preguicosa, regra 682: botao Estudar so monta ao rolar.
    expect(find.text('Desafio de hoje'), findsNothing);
    expect(find.byKey(const Key('flashcards-carrossel-decks')), findsOneWidget);
    expect(find.textContaining('Memorize, revise'), findsNothing);
    expect(find.textContaining('Escolha uma matéria'), findsNothing);
    expect(find.textContaining('Toque para filtrar'), findsNothing);
    expect(find.byKey(const Key('flashcards-filtro-rapido')), findsNothing);
    expect(find.text('Filtro Rápido'), findsNothing);
    // So Historico, Decks, Revisao e Progresso, com icones Lucide.
    expect(find.text('Categorias'), findsNothing);
    expect(find.text('Histórico'), findsOneWidget);
    expect(find.text('Decks'), findsOneWidget);
    expect(find.text('Revisão'), findsOneWidget);
    expect(find.text('Desempenho'), findsOneWidget);
    expect(find.byKey(const Key('flashcards-atalho-historico')), findsOneWidget);
    expect(find.byKey(const Key('flashcards-atalho-decks')), findsOneWidget);
    expect(find.byKey(const Key('flashcards-atalho-revisao')), findsOneWidget);
    expect(find.byKey(const Key('flashcards-atalho-progresso')), findsOneWidget);
    // Atalhos limpos: so icone e texto, sem fundo nem circulo azul.
    for (final chave in [
      'flashcards-atalho-historico',
      'flashcards-atalho-decks',
      'flashcards-atalho-revisao',
      'flashcards-atalho-progresso',
    ]) {
      final decorados = find.descendant(
        of: find.byKey(Key(chave)),
        matching: find.byWidgetPredicate(
            (w) => w is Container && w.decoration != null),
      );
      expect(decorados, findsOneWidget); // atalho cinza claro diferenciado do fundo
    }
    // Trilhas e acao dos decks de categoria, nao atalho do topo.
    expect(find.text('Trilhas'), findsNothing); // regra 663, Trilhas dentro da area
    expect(find.text('Cargos'), findsNothing);
    expect(find.text('Desafios'), findsNothing);
    await tester.dragUntilVisible(
        find.byKey(const Key('flashcards-progresso-administrativo')),
        find.byKey(const Key('flashcards-lista-principal')),
        const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('flashcards-progresso-administrativo')),
        findsOneWidget);
    expect(find.text('0 de 31.144 revisados'), findsOneWidget);
    // Sem revisados ainda o botao da area e Estudar, Continuar
    // so depois de revisar algum card.
    expect(find.text('Estudar'), findsWidgets);
    expect(find.text('Continuar'), findsNothing);
  });

  testWidgets('area fecha e Trilhas mostra assuntos em ordem', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      home: TelaFlashcardsPrimePagina(gateway: GatewayFake()),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.dragUntilVisible(
        find.byKey(const Key('flashcards-area-administrativo')),
        find.byKey(const Key('flashcards-lista-principal')),
        const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const Key('flashcards-area-administrativo')));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('flashcards-area-fechar')), findsOneWidget);
    expect(find.text('Filtrar Assuntos'), findsOneWidget);
    // Trilhas tambem e rotulo de acao dos decks atras do modal.
    expect(find.text('Trilhas'), findsWidgets);
    expect(find.text('Assuntos da matéria'), findsNothing);
    await tester.tap(find.text('Assuntos em ordem, um passo de cada vez'));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Trilhas · Administrativo'), findsOneWidget);
    // Trilha igual as Licoes: bolinha numerada, estrelas e porcentagem.
    expect(find.byKey(const Key('trilha-praticar-bolinha-1')), findsOneWidget);
    expect(find.byKey(const Key('trilha-praticar-etapa-1')), findsOneWidget);
    expect(find.text('1. Crimes'), findsOneWidget);
    expect(find.text('2. Penas'), findsOneWidget);
    expect(find.textContaining('0 de 20 cards · 0%'), findsWidgets);
    expect(find.byIcon(Icons.star_border), findsWidgets);
    expect(tester.getTopLeft(find.text('1. Crimes')).dy,
        lessThan(tester.getTopLeft(find.text('2. Penas')).dy));
    // Botao voltar padrao do Estudos tem tooltip em portugues.
    await tester.tap(find.byTooltip('Voltar'));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Trilhas · Administrativo'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filtro rapido assuntos APP PRIME fecha sem overflow', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gateway = GatewayFake();
    await tester.pumpWidget(MaterialApp(
      home: TelaFlashcardsPrimePagina(gateway: gateway),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.dragUntilVisible(
        find.byKey(const Key('flashcards-area-administrativo')),
        find.byKey(const Key('flashcards-lista-principal')),
        const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Administrativo').first);
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Filtrar Assuntos'));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Filtro Flashcards'), findsOneWidget);
    expect(find.text('Segmento'), findsOneWidget);
    expect(find.text('Área'), findsOneWidget);
    expect(find.text('Matéria'), findsOneWidget);
    expect(find.text('Assunto'), findsOneWidget);
    expect(find.text('Tipo de Flashcard'), findsNothing);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Quantidade'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('flashcards-filtro-fechar')));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Filtro Flashcards'), findsNothing);

    await tester.dragUntilVisible(
        find.byKey(const Key('flashcards-area-administrativo')),
        find.byKey(const Key('flashcards-lista-principal')),
        const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Administrativo').first);
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Filtrar Assuntos'));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('flashcards-filtro-passo-1')));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Todos'), findsNothing);
    await tester.tap(find.text('Matérias'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('flashcards-filtro-confirmar')));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('flashcards-filtro-passo-2')));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(
        find.byKey(const Key('flashcards-filtro-busca')), 'Penal');
    await tester.pump();
    await tester.ensureVisible(find.text('Direito Penal').last);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Direito Penal').last);
    await tester.pump();
    await tester.tap(find.byKey(const Key('flashcards-filtro-confirmar')));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('flashcards-filtro-passo-3')));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Crimes contra o patrimônio'), findsOneWidget);
    await tester.tap(find.text('Crimes contra o patrimônio'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('flashcards-filtro-confirmar')));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('flashcards-filtro-passo-4')));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Furto'), findsOneWidget);
    await tester.tap(find.text('Furto'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('flashcards-filtro-confirmar')));
    // Motion em loop nao assenta: o primeiro quadro inicia a
    // transicao da folha ou da rota, o segundo completa.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('flashcards-filtro-aplicar')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    // Contagem 3-2-1-Ja antes da sessao: esperar ela fechar
    // para nao deixar timer pendente no fim do teste.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 700));
    }
    expect(gateway.ultimoFiltro?.segmento, 'materias');
    expect(gateway.ultimoFiltro?.area, 'Direito Penal');
    expect(gateway.ultimoFiltro?.temas, ['Crimes contra o patrimônio']);
    expect(gateway.ultimoFiltro?.assuntos, ['Furto']);
    expect(gateway.ultimoFiltro?.quantidade, 20);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sessao preserva selecao e nao fecha com pendente',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final gateway = GatewayFake();
    await tester.pumpWidget(MaterialApp(
      home: TelaQuestoesPrime(
        gateway: gateway,
        iniciais: const [
          QuestaoPrime(
            id: 'q1',
            enunciado: 'Primeira pergunta',
            alternativas: {'a': 'Errada', 'b': 'Certa'},
            gabarito: 'b',
          ),
          QuestaoPrime(
            id: 'q1',
            enunciado: 'Duplicada que nao entra',
            alternativas: {'a': 'Errada', 'b': 'Certa'},
            gabarito: 'b',
          ),
          QuestaoPrime(
            id: 'q2',
            enunciado: 'Segunda pergunta',
            alternativas: {'a': 'Certa', 'b': 'Errada'},
            gabarito: 'a',
          ),
        ],
      ),
    ));
    await tester.pump();
    // Cabecalho da sessao: numero grande e total ao lado,
    // dois textos separados, nunca um '1 de 2' unico.
    expect(find.text('01'), findsOneWidget);
    expect(find.text('de 2'), findsOneWidget);
    // Seleciona sem responder e troca de questao pela grade:
    // a selecao pendente tem que continuar marcada ao voltar.
    await tester.scrollUntilVisible(find.byKey(const Key('questao-alt-b')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('questao-alt-b')));
    await tester.pump();
    // Rodape troca com AnimatedSwitcher de 240 ms e os dois
    // estados tem o botao da grade: esperar assentar para a
    // chave nao ficar duplicada no toque.
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.byKey(const Key('sessao-grade')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('simulado-grade-2')));
    await tester.pumpAndSettle();
    expect(find.text('Segunda pergunta'), findsOneWidget);
    // Rodape troca com AnimatedSwitcher de 240 ms e os dois
    // estados tem o botao da grade: esperar assentar para a
    // chave nao ficar duplicada no toque.
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.byKey(const Key('sessao-grade')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('simulado-grade-1')));
    await tester.pumpAndSettle();
    expect(find.text('Primeira pergunta'), findsOneWidget);
    expect(find.text('Responder alternativa B'), findsOneWidget);
    // Responde a segunda primeiro: Ver resultado nao fecha a
    // sessao com a primeira pendente, volta para ela avisando.
    // Rodape troca com AnimatedSwitcher de 240 ms e os dois
    // estados tem o botao da grade: esperar assentar para a
    // chave nao ficar duplicada no toque.
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.byKey(const Key('sessao-grade')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('simulado-grade-2')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('questao-alt-a')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('questao-alt-a')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('questao-responder')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('sessao-proxima')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Ver resultado'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sessao-proxima')));
    await tester.pump();
    expect(
      find.textContaining('Faltam 1 questões'),
      findsOneWidget,
    );
    expect(find.text('Sessão concluída'), findsNothing);
    expect(find.text('Primeira pergunta'), findsOneWidget);
    // Aviso some e a selecao pendente continua la para responder.
    // O temporizador de 4 s do SnackBar so comeca quando a
    // animacao de entrada termina, e pump unico de 5 s termina
    // a entrada so naquele quadro final: o temporizador nasce
    // ali e o aviso continua na arvore 5,6 s depois do toque,
    // cobrindo o Responder (build 165.4). Avancar em passos
    // curtos desde o comeco roda entrada, temporizador e saida
    // na ordem real, 6 s no total, e tira o aviso da arvore.
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Faltam 1 questões'), findsNothing);
    expect(find.text('Responder alternativa B'), findsOneWidget);
    await tester.tap(find.byKey(const Key('questao-responder')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('sessao-proxima')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('sessao-proxima')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Segunda pergunta'), findsOneWidget);
    // Rodape troca com AnimatedSwitcher: um pump unico de 1 s
    // constroi o estado novo no quadro final e a transicao
    // comeca ali, com sessao-proxima duplicada na arvore
    // (build 165, Bad state Too many elements). Esperar a
    // transicao assentar antes de procurar o botao.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.ensureVisible(find.byKey(const Key('sessao-proxima')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('sessao-proxima')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Sessão concluída'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('caderno local nao duplica e guarda descricao e cor', () async {
    SharedPreferences.setMockInitialValues({});
    final gateway = SupabaseQuestoesFlashcardsGateway();
    const filtro = FiltroQuestoesPrime(segmentos: ['oab']);
    await gateway.salvarCaderno('Caderno da OAB', filtro,
        descricao: 'Exame de Ordem (FGV)', cor: '#8B5CF6');
    await gateway.salvarCaderno('Caderno da OAB', filtro,
        descricao: 'Exame de Ordem (FGV)', cor: '#8B5CF6');
    final prefs = await SharedPreferences.getInstance();
    final locais = prefs.getStringList('questoes_cadernos_locais_v1') ?? [];
    expect(locais, hasLength(1));
    expect(locais.single, contains('Exame de Ordem (FGV)'));
    expect(locais.single, contains('#8B5CF6'));
  });
  test('simulado_questions do APP.PRIME vira questao valida', () {
    final q = QuestaoPrime.fromJson({
      'id': 'sq1',
      'numero_questao': 7,
      'disciplina': 'Direito Penal',
      'assunto': 'Crimes contra a vida',
      'text': 'Enunciado da edicao oficial',
      'options': {'A': 'Errada', 'B': 'Certa', 'C': 'Outra', 'D': 'Mais uma'},
      'gabarito': 'B',
      'correct_comment': 'Gabarito Comentado: a lei manda assim. Detalhe.',
      'incorrect_comment': 'As demais falham por outro motivo.',
    });
    expect(q.valida, isTrue);
    expect(q.enunciado, contains('edicao oficial'));
    expect(q.alternativas['b'], 'Certa');
    expect(q.explicacao, contains('lei manda'));
    expect(q.comentarioIncorretas, contains('demais'));
    expect(
      tituloProvaSimulado({
        'year': 2024,
        'prova_url': 'FGV - 40 Exame de Ordem - 2024',
        'exam': {'name': 'OAB'},
      }),
      contains('40 Exame'),
    );
  });

  testWidgets('simulado sem painel vermelho responde e surge comentario',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final gateway = GatewayFake();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      // Simula o Galaxy com texto em negrito da acessibilidade
      // ligado, causa do print de Wesley em 2026-12-23. Sem a
      // trava, o Flutter troca o w400 do enunciado por bold.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(boldText: true),
        child: child!,
      ),
      home: TelaQuestoesPrime(
        gateway: gateway,
        modoSimulado: true,
        tituloSessao: '40 Exame de Ordem (2024)',
        iniciais: const [
          QuestaoPrime(
            id: 's1',
            enunciado: 'Questao da edicao oficial?',
            alternativas: {'a': 'Errada', 'b': 'Certa'},
            gabarito: 'b',
            disciplina: 'Direito Penal',
            assunto: 'Crimes contra a vida',
            ano: 2024,
            banca: 'FGV',
            explicacao: 'A lei manda assim neste caso. Detalhe completo.',
            comentarioIncorretas: 'A errada confunde os institutos.',
          ),
        ],
      ),
    ));
    await tester.pump();
    expect(find.text('01'), findsOneWidget);
    expect(find.text('Praticar'), findsNothing);
    expect(find.byKey(const Key('questao-responder')), findsNothing);
    expect(find.byKey(const Key('sessao-escolha-alternativa')), findsOneWidget);
    expect(find.text('Escolha uma alternativa'), findsOneWidget);
    final enunciado = tester.widget<Text>(
        find.byKey(const Key('questao-cartao-enunciado')));
    // Sem negrito no celular, igual ao valor do Topico, regra 416.
    expect(enunciado.style?.fontWeight, FontWeight.w400);
    expect(enunciado.style?.fontSize, 15);
    final alternativa =
        tester.widget<Text>(find.text('Certa'));
    expect(alternativa.style?.fontWeight, FontWeight.w400);
    expect(alternativa.style?.fontSize, 15);
    // A acessibilidade continua ligada fora, mas nao entra no
    // enunciado nem na alternativa, regra 416 e 477.
    expect(
      MediaQuery.of(
        tester.element(find.byKey(const Key('questao-cartao-enunciado'))),
      ).boldText,
      isFalse,
    );
    expect(
      MediaQuery.of(tester.element(find.text('Certa'))).boldText,
      isFalse,
    );
    expect(
      find.ancestor(
        of: find.byKey(const Key('questao-cartao-enunciado')),
        matching: find.byType(PesoNormalSemNegritoForcadoEstudos),
      ),
      findsOneWidget,
    );
    for (final arquivo in const [
      'lib/questoes_flashcards_prime.dart',
      'lib/artigo_praticar_cp.dart',
      'lib/questoes_comentadas_audio.dart',
      'lib/admin_animacoes_motor1829.dart',
    ]) {
      final fonte = arquivo.contains('questoes_flashcards_prime')
          ? fontePartes('questoes_flashcards_prime')
          : File(arquivo).readAsStringSync();
      expect(
        'PesoNormalSemNegritoForcadoEstudos'.allMatches(fonte).length,
        greaterThanOrEqualTo(3),
        reason: arquivo,
      );
    }
    await tester.tap(find.byKey(const Key('questao-alt-b')));
    await tester.pump();
    expect(find.byKey(const Key('questao-responder')), findsOneWidget);
    await tester.tap(find.byKey(const Key('questao-responder')));
    await tester.pump();
    expect(find.byKey(const Key('sessao-feedback')), findsOneWidget);
    expect(find.text('Resposta correta!'), findsOneWidget);
    expect(find.text('FUNDAMENTO RÁPIDO'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sessao-comentario')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Comentário completo'), findsOneWidget);
    expect(find.textContaining('confunde os institutos'), findsOneWidget);
    final fonte = File('lib/simulados_prime_pagina.dart').readAsStringSync();
    expect(fonte, contains('Filtro Rápido'));
    expect(fonte, contains('Provas Oficiais'));
    expect(fonte, contains('modoSimulado: true'));
    final sessao = fontePartes('questoes_flashcards_prime');
    expect(sessao, isNot(contains("titulo: widget.praticar ? 'Praticar'")));
  });

  testWidgets(
      'conceitual sem chips duplicados, erro vermelho e comentario organizado',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final gateway = GatewayFake();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: TelaQuestoesPrime(
        gateway: gateway,
        iniciais: const [
          QuestaoPrime(
            id: 'c1',
            enunciado: 'Quem pode ser sujeito ativo do crime de homicídio?',
            alternativas: {
              'a': 'Somente funcionário público',
              'b': 'Qualquer pessoa, pois é crime comum',
              'c': 'Somente maior de idade',
              'd': 'Somente quem conhece a vítima',
            },
            gabarito: 'b',
            disciplina: 'Direito Penal',
            assunto: 'Crimes Contra a Pessoa',
            tema: 'HOMICÍDIO E TIPICIDADE',
            ano: 2026,
            banca: 'Conceitual',
            orgao: 'Conceitual',
            explicacao:
                '✅ Gabarito: B, correta. Qualquer pessoa pode ser autora '
                'do homicídio, pois é crime comum ou geral.\n\n'
                'Alternativas incorretas:\n'
                '❌ (A) Incorreta. SUJEITO ERRADO: o homicídio não exige '
                'qualidade especial do autor.\n'
                '❌ (C) Incorreta. SUJEITO ERRADO: a menoridade é tema de '
                'imputabilidade, não de sujeição ativa.\n'
                '❌ (D) Incorreta. SUJEITO ERRADO: não é exigida relação '
                'com a vítima.\n\n'
                'A regra em 1 frase: Qualquer pessoa pode ser sujeito '
                'ativo do homicídio, pois é crime comum.',
          ),
        ],
      ),
    ));
    await tester.pump();
    expect(find.text('Questão conceitual'), findsOneWidget);
    expect(find.text('Ano: 2026'), findsNothing);
    expect(find.text('Banca: Conceitual'), findsNothing);
    expect(find.text('Conceitual'), findsNothing);
    expect(find.textContaining('Assunto:'), findsNothing);
    expect(find.byKey(const Key('sessao-escolha-alternativa')), findsOneWidget);

    await tester.scrollUntilVisible(find.byKey(const Key('questao-alt-a')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('questao-alt-a')));
    await tester.pump();
    expect(find.text('Responder alternativa A'), findsOneWidget);
    await tester.tap(find.byKey(const Key('questao-responder')));
    await tester.pump();
    expect(find.text('Resposta incorreta'), findsOneWidget);
    final tituloErro = tester.widget<Text>(find.text('Resposta incorreta'));
    expect(tituloErro.style?.color, const Color(0xFFF0A3A3));
    final feedback = tester.widget<Container>(
        find.byKey(const Key('sessao-feedback')));
    final decoracao = feedback.decoration! as BoxDecoration;
    expect(decoracao.gradient, isNotNull);
    expect(find.textContaining('Qualquer pessoa pode ser autora'),
        findsOneWidget);
    expect(find.textContaining('Gabarito: B, correta'), findsNothing);

    await tester.tap(find.byKey(const Key('sessao-comentario')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byKey(const Key('comentario-correta')), findsOneWidget);
    expect(find.text('Por que a B está correta'), findsOneWidget);
    expect(find.byKey(const Key('comentario-incorretas')), findsOneWidget);
    expect(find.text('Por que as outras não servem'), findsOneWidget);
    expect(find.text('Sujeito errado'), findsWidgets);
    await tester.scrollUntilVisible(
        find.byKey(const Key('comentario-regra')), 200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Regra para lembrar'), findsOneWidget);
    expect(find.textContaining('✅'), findsNothing);
    expect(find.textContaining('❌'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'praticar do artigo sem Texto, sem rodape de escolha, cartao '
      'flutuante e incorretas B C D separadas', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final gateway = GatewayFake();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: TelaQuestoesPrime(
        gateway: gateway,
        praticar: true,
        modoArtigo: true,
        iniciais: const [
          QuestaoPrime(
            id: 'artigo-cp-1-q1',
            enunciado: 'Qual princípio é expresso pela regra de que '
                'não há crime sem lei anterior que o defina?',
            alternativas: {
              'a': 'Legalidade penal, com anterioridade da lei '
                  'incriminadora.',
              'b': 'Oportunidade da persecução penal.',
              'c': 'Presunção absoluta de culpabilidade.',
              'd': 'Livre criação judicial de crimes.',
            },
            gabarito: 'a',
            disciplina: 'Direito Penal',
            assunto: 'Código Penal, Art. 1º, Anterioridade da lei penal',
            tema: 'Princípio da legalidade e da anterioridade penal',
            banca: 'Conceitual',
            textoAssociado: 'Não há crime sem lei anterior que o defina. '
                'Não há pena sem prévia cominação legal.',
            explicacao: 'O art. 1º consagra a legalidade penal.\n\n'
                'Alternativas incorretas:\n'
                'B) Oportunidade diz respeito à conveniência de agir, '
                'não à existência prévia de lei incriminadora. '
                'C) A presunção é de inocência, e ela não substitui a '
                'exigência de lei anterior. '
                'D) O juiz não pode criar crime, pois a definição '
                'depende de lei prévia.',
            comentarioIncorretas:
                'B) Oportunidade diz respeito à conveniência de agir, '
                'não à existência prévia de lei incriminadora.\n'
                'C) A presunção é de inocência, e ela não substitui a '
                'exigência de lei anterior.\n'
                'D) O juiz não pode criar crime, pois a definição '
                'depende de lei prévia.',
          ),
        ],
      ),
    ));
    await tester.pump();
    expect(find.text('Texto'), findsNothing);
    expect(find.text('Questão'), findsNothing);
    expect(find.byKey(const Key('questao-cartao-enunciado')),
        findsOneWidget);
    expect(find.byKey(const Key('sessao-escolha-alternativa')),
        findsNothing);
    expect(find.text('Escolha uma alternativa'), findsNothing);
    expect(find.byKey(const Key('sessao-grade-flutuante')), findsOneWidget);
    expect(find.text('0/1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sessao-grade-flutuante')));
    await tester.pumpAndSettle();
    expect(find.text('Cartão Resposta'), findsOneWidget);
    await tester.tapAt(const Offset(12, 12));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.byKey(const Key('questao-alt-b')),
        200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('questao-alt-b')));
    await tester.pump();
    expect(find.text('Responder alternativa B'), findsOneWidget);
    expect(find.byKey(const Key('sessao-grade-flutuante')), findsOneWidget);
    await tester.tap(find.byKey(const Key('questao-responder')));
    await tester.pump();
    expect(find.byKey(const Key('sessao-feedback')), findsOneWidget);
    expect(find.byKey(const Key('sessao-grade-flutuante')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sessao-comentario')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Por que as outras não servem'), findsOneWidget);
    for (final letra in const ['b', 'c', 'd']) {
      await tester.scrollUntilVisible(
          find.byKey(Key('comentario-incorreta-$letra')), 200,
          scrollable: find.byType(Scrollable).last);
      expect(find.byKey(Key('comentario-incorreta-$letra')), findsOneWidget);
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('comentario-incorreta-b')),
        matching: find.textContaining('presunção é de inocência'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('comentario-incorreta-c')),
        matching: find.textContaining('presunção é de inocência'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('comentario-incorreta-d')),
        matching: find.textContaining('juiz não pode criar crime'),
      ),
      findsOneWidget,
    );
    final artigo = File('lib/artigo_praticar_cp.dart').readAsStringSync();
    expect(artigo, contains('modoArtigo: true'));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'regra 562 ECA conceitual prosa separa letras fundamento base '
      'legal reflexo e proxima fixa no comentario', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    QuestaoPrime questao(String id, String enunciado) => QuestaoPrime(
          id: id,
          enunciado: enunciado,
          alternativas: const {
            'a': 'Severidade máxima',
            'b': 'Necessidade e menor restrição eficaz',
            'c': 'Vaga disponível',
            'd': 'Afastar vínculos familiares',
          },
          gabarito: 'b',
          disciplina: 'ECA',
          assunto: 'Critérios de escolha da medida',
          tema: 'Medidas de proteção',
          banca: 'Conceitual',
          explicacao:
              'A alternativa b está correta. A escolha é '
              'individualizada, preserva vínculos e prefere a '
              'providência menos restritiva eficaz.',
          comentarioIncorretas:
              'A letra a troca necessidade e menor restrição por '
              'severidade máxima. A letra c faz a vaga decidir, '
              'ignorando vínculos e necessidades da criança. '
              'A letra d afasta vínculos familiares que os arts. '
              '99 e 100 mandam manter.',
          baseLegal: 'Arts. 99 e 100 da Lei 8.069/1990',
        );
    await tester.pumpWidget(MaterialApp(
      home: TelaQuestoesPrime(
        gateway: GatewayFake(),
        iniciais: [
          questao(
            'eca-99-100',
            'Na escolha da medida de proteção, o que deve ser '
                'considerado segundo os arts. 99 e 100?',
          ),
          questao('eca-seguinte', 'Segunda questão do bloco?'),
        ],
      ),
    ));
    await tester.pump();
    await tester.scrollUntilVisible(find.byKey(const Key('questao-alt-a')),
        200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('questao-alt-a')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('questao-responder')));
    await tester.pump();
    expect(find.text('Resposta incorreta'), findsOneWidget);
    expect(find.textContaining('A alternativa b está correta'),
        findsNothing);
    expect(find.textContaining('escolha é individualizada'),
        findsOneWidget);
    expect(find.textContaining('Base legal: Arts. 99 e 100'),
        findsOneWidget);
    expect(find.byKey(const Key('sessao-comentario-reflexo')),
        findsOneWidget);
    await tester.tap(find.byKey(const Key('sessao-comentario')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byKey(const Key('comentario-correta')), findsOneWidget);
    expect(find.byKey(const Key('comentario-base-legal')), findsOneWidget);
    expect(find.text('Arts. 99 e 100 da Lei 8.069/1990'), findsOneWidget);
    for (final letra in const ['a', 'c', 'd']) {
      await tester.scrollUntilVisible(
          find.byKey(Key('comentario-incorreta-$letra')), 200,
          scrollable: find.byType(Scrollable).last);
      expect(find.byKey(Key('comentario-incorreta-$letra')),
          findsOneWidget);
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('comentario-incorreta-a')),
        matching: find.textContaining('severidade máxima'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('comentario-incorreta-a')),
        matching: find.textContaining('vaga decidir'),
      ),
      findsNothing,
    );
    // Proxima fixa embaixo, visivel sem rolar o comentario.
    expect(find.byKey(const Key('comentario-rodape-proxima')),
        findsOneWidget);
    expect(find.byKey(const Key('comentario-proxima')), findsOneWidget);
    await tester.tap(find.byKey(const Key('comentario-proxima')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Comentário completo'), findsNothing);
    expect(find.textContaining('Segunda questão do bloco'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
