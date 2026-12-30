import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';
import 'package:estudos_juridicos_flutter/questoes_prime_pagina.dart';

class GatewayFake implements QuestoesFlashcardsGateway {
  @override
  Future<Map<String, dynamic>> contagensFiltroFlashcards({
    String? segmento,
    String? area,
    String? materia,
  }) async => const {};
  FiltroQuestoesPrime? ultimoFiltro;
  @override
  Future<List<String>> areasQuestoes() async =>
      ['Direito Administrativo', 'Direito Penal'];
  @override
  Future<List<QuestaoPrime>> questoes(FiltroQuestoesPrime filtro) async {
    ultimoFiltro = filtro;
    return const [
        QuestaoPrime(
          id: 'q1',
          enunciado: 'Pergunta do banco',
          alternativas: {'a': 'Errada', 'b': 'Certa'},
          gabarito: 'b',
          disciplina: 'Direito Penal',
        ),
      ];
  }
  @override
  Future<void> registrarQuestao(
      QuestaoPrime q, String alternativa, bool acertou, int tempoMs) async {}
  // Contagens reais levantadas no banco em 2026-12-19: Direito
  // Administrativo tem 258 questoes, todas de OAB. Conceituais so
  // existe em Direito Penal e concursos e policiais verdadeiros sao 0,
  // entao esses segmentos tem que nascer travados nesta materia.
  Future<Map<String, dynamic>> contagens(
    List<String> segmentos,
    List<String> disciplinas,
    List<String> materias,
    List<String> assuntos,
    List<int> anos,
    List<String> bancas,
  ) async {
    final administrativo = disciplinas.contains('Direito Administrativo');
    final conceituais = segmentos.contains('conceituais');
    return {
      'total': conceituais
          ? 14995
          : !administrativo
          ? 18757
          : segmentos.isEmpty || segmentos.contains('oab')
          ? 258
          : 0,
      'segmentos': {
        'conceituais': administrativo ? 0 : 14995,
        'concursos': 0,
        'policiais': 0,
        'oab': administrativo ? 258 : 3762,
      },
      'disciplinas': conceituais
          ? {'Direito Penal': 14995}
          : {'Direito Administrativo': 258, 'Direito Penal': 15287},
      'materias': administrativo
          ? {'Atos Administrativos': 258}
          : {'Noções Fundamentais': 14995},
      'assuntos': administrativo
          ? {'Licitações': 258}
          : {'Princípios limitadores do poder punitivo estatal': 31},
      'bancas': conceituais ? {'Conceitual': 14995} : {'FGV': 258},
      'anos': conceituais ? {'2026': 14995} : {'2025': 258},
    };
  }

  @override
  Future<List<String>> areasFlashcards() async => const [];
  @override
  Future<List<String>> temasFlashcards(String area) async => const [];
  Future<List<String>> temasFlashcardsLei(String leiSlug) async => const [];
  @override
  Future<List<FlashcardPrime>> flashcards(FiltroFlashcardsPrime filtro) async =>
      const [];
  @override
  Future<void> registrarFlashcard(FlashcardPrime c, String status) async {}
  @override
  Future<void> salvarCaderno(String nome, FiltroQuestoesPrime filtro,
      {String descricao = 'Caderno personalizado', String cor = '#8B5CF6'}) async {}
}

class GatewayLento extends GatewayFake {
  @override
  Future<List<String>> areasQuestoes() => Completer<List<String>>().future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('hub Questoes APP.PRIME abre areas atalhos e subpaginas',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: TelaQuestoesPrimePagina(gateway: GatewayFake()),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('QUESTÕES'), findsWidgets);
    expect(find.text('COMENTADAS'), findsOneWidget);
    expect(find.text('Desafios'), findsNothing);
    expect(find.text('MATÉRIAS (2)'), findsOneWidget);
    expect(find.text('RESPONDIDAS'), findsOneWidget);
    expect(find.text('TAXA DE ACERTO'), findsOneWidget);
    expect(find.text('BANCO TOTAL'), findsOneWidget);
    // sem RPC, banco total nao afirma numero velho
    expect(find.text('18.757'), findsNothing);
    expect(find.text('Praticar Questões'), findsWidgets);
    expect(find.byKey(const Key('questoes-filtro-rapido')), findsOneWidget);
    expect(find.text('Histórico'), findsWidgets);
    expect(find.text('Cadernos'), findsWidgets);
    expect(find.text('Revisão'), findsOneWidget);
    expect(find.text('Desempenho'), findsWidgets);
    await tester.tap(find.byKey(const Key('questoes-filtro-rapido')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filtro-questoes-gaveta-direita')), findsOneWidget);
    expect(find.text('Filtrar questões'), findsOneWidget);
    expect(find.text('Segmento'), findsOneWidget);
    expect(find.text('Área'), findsOneWidget);
    expect(find.text('Matéria'), findsOneWidget);
    expect(find.text('Assunto'), findsOneWidget);
    // Status nasce abaixo da dobra da gaveta em 800x600:
    // rolar ate ele, igual Banca, Ano e Quantidade abaixo.
    await tester.scrollUntilVisible(find.text('Status'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Status'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Banca'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Banca'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Ano'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Ano'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Quantidade'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Quantidade'), findsOneWidget);
    expect(find.text('Limpar'), findsOneWidget);
    expect(find.byKey(const Key('filtro-questoes-aplicar')), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Direito Penal'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Direito Penal'), findsOneWidget);
    final progressoPenal = tester.widget<LinearProgressIndicator>(
        find.byKey(const Key('questoes-progresso-penal')));
    expect(progressoPenal.minHeight, 6);
    expect(
        find.byKey(const Key('questoes-progresso-percentual-penal')),
        findsOneWidget);
    expect(find.text('0%'), findsWidgets);
    expect(find.byKey(const Key('questoes-area-iniciar-penal')),
        findsOneWidget);
    expect(find.text('Praticar'), findsWidgets);
    expect(find.text('Progresso aguardando banco'), findsWidgets);
    await tester.ensureVisible(find.text('Cadernos').first);
    await tester.pump();
    await tester.tap(find.text('Cadernos').first);
    await tester.pump();
    expect(find.text('Novo caderno'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Meus cadernos'), 300,
        scrollable: find
            .descendant(
                of: find.byType(ListView).first,
                matching: find.byType(Scrollable))
            .first);
    expect(find.text('Meus cadernos'), findsOneWidget);
  });

  testWidgets('filtro questoes exige segmento area materia assunto', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final gateway = GatewayFake();
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: TelaQuestoesPrimePagina(
        gateway: gateway,
        carregarContagensFiltro: gateway.contagens,
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('questoes-filtro-rapido')));
    // Spinner da contagem sem banco anima para sempre: pump fixo.
    // Quadro inicial para a animacao nascer, depois o tempo
    // dela: pump unico longo so inseria a gaveta fora da tela.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('Todos os segmentos'), findsNothing);
    expect(find.text('Preencha 0 de 4'), findsOneWidget);
    final aplicar = tester.widget<FilledButton>(
        find.byKey(const Key('filtro-questoes-aplicar')));
    expect(aplicar.onPressed, isNull);

    await tester.tap(find.byKey(const Key('filtro-questoes-passo-2')));
    await tester.pump();
    expect(find.text('Escolha o segmento primeiro.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));

    Future<void> passo(int numero, String opcao) async {
      await tester.ensureVisible(
          find.byKey(Key('filtro-questoes-passo-$numero')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.tap(find.byKey(Key('filtro-questoes-passo-$numero')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.tap(find.byKey(Key('filtro-questoes-opcao-$opcao')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('filtro-questoes-confirmar')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
    }

    await tester.tap(find.byKey(const Key('filtro-questoes-passo-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byIcon(Icons.check_circle), findsNothing);
    await tester.tap(find.byKey(const Key('filtro-questoes-opcao-OAB')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('filtro-questoes-confirmar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('1/4'), findsOneWidget);

    await passo(2, 'Direito Penal');
    // Correcao de Mason: escolher segmento e disciplina nao
    // pre-preenche assuntos, status, quantidade nem ordem.
    expect(find.text('2/4'), findsOneWidget);
    expect(find.text('Escolha uma matéria'), findsOneWidget);
    // Status e o passo seguinte e nasce abaixo da dobra da
    // gaveta: rolar ate ele antes de conferir que nao veio
    // pre-preenchido. Antes dos assuntos a dica do Status e
    // 'Escolha os assuntos primeiro' (passo travado); o texto
    // 'Escolha o status' so nasce depois do passo 3, entao
    // rolar procurando ele aqui nunca acha o elemento.
    await tester.scrollUntilVisible(
        find.text('Escolha os assuntos primeiro'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(
        find.descendant(
            of: find.byKey(const Key('filtro-questoes-passo-5')),
            matching: find.text('Escolha os assuntos primeiro')),
        findsOneWidget);
    await passo(3, 'Noções Fundamentais');
    await passo(4, 'Princípios limitadores do poder punitivo estatal');
    expect(find.text('4/4'), findsOneWidget);
    expect(find.text('Opcional, sem filtro de status'), findsOneWidget);
    // Botao mostra o total da combinacao, igual ao filtro
    // pela area com 'Aplicar filtros  258'.
    expect(find.text('Aplicar filtros  18.757'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filtro-questoes-aplicar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Contagem 3-2-1-Ja antes da sessao: toque pula para a questao.
    expect(find.byKey(const Key('contagem-inicio-praticar')), findsOneWidget);
    await tester.tap(find.byKey(const Key('contagem-inicio-praticar')));
    // Regra 682: busca roda durante a contagem e a sessao monta
    // com esqueleto, a pergunta entra no quadro seguinte.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(gateway.ultimoFiltro?.segmentos, ['oab']);
    expect(gateway.ultimoFiltro?.disciplinas, ['Direito Penal']);
    expect(gateway.ultimoFiltro?.materias, ['Noções Fundamentais']);
    expect(gateway.ultimoFiltro?.assuntos,
        ['Princípios limitadores do poder punitivo estatal']);
    expect(gateway.ultimoFiltro?.status, isEmpty);
    expect(gateway.ultimoFiltro?.bancas, isEmpty);
    expect(gateway.ultimoFiltro?.anos, isEmpty);
    expect(gateway.ultimoFiltro?.quantidade, 20);
    expect(gateway.ultimoFiltro?.embaralhado, isTrue);
    expect(find.text('Pergunta do banco'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'filtro pela area nao mostra Area e segmento zerado trava',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gateway = GatewayFake();
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: TelaQuestoesPrimePagina(
        gateway: gateway,
        carregarContagensFiltro: gateway.contagens,
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.dragUntilVisible(find.text('Direito Administrativo'),
        find.byType(Scrollable).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Direito Administrativo'));
    await tester.pumpAndSettle();
    // Area abre a escolha Trilhas ou Filtro antes do filtro.
    expect(find.byKey(const Key('questoes-area-trilhas')), findsOneWidget);
    expect(find.byKey(const Key('questoes-area-filtro')), findsOneWidget);
    await tester.tap(find.byKey(const Key('questoes-area-filtro')));
    await tester.pumpAndSettle();

    // Entrou pela propria materia: Disciplinas nao aparece, sao 7
    // passos visiveis renumerados, sem pedir a materia de novo.
    // Cabecalho responsivo em 412: abrevia sem cortar no meio da
    // materia e o nome completo fica acessivel. Negrito so no
    // titulo, regra global: cabecalho e titulo do passo w700,
    // rotulo do passo e opcao em peso normal.
    final cabecalho = tester.widget<Text>(
        find.byKey(const Key('filtro-questoes-titulo')));
    expect(cabecalho.data, 'Filtrar Administrativo');
    expect(cabecalho.style?.fontWeight, FontWeight.w700);
    expect(find.bySemanticsLabel('Filtrar Direito Administrativo'),
        findsOneWidget);
    final tituloSegmento = tester.widget<Text>(find.text('Segmento'));
    expect(tituloSegmento.style?.fontWeight, FontWeight.w400);
    expect(find.text('Segmento, área, matéria e assunto. O resto é opcional.'),
        findsOneWidget);
    expect(find.text('Área'), findsNothing);
    expect(find.text('Preencha 0 de 3'), findsOneWidget);
    expect(find.text('0/3'), findsOneWidget);

    // Materia agora e o passo 2 e continua travado ate o segmento.
    await tester.tap(find.byKey(const Key('filtro-questoes-passo-2')));
    await tester.pump();
    expect(find.text('Escolha o segmento primeiro.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));

    await tester.tap(find.byKey(const Key('filtro-questoes-passo-1')));
    await tester.pumpAndSettle();
    final tituloPasso = tester.widget<Text>(
        find.byKey(const Key('filtro-questoes-titulo-passo')));
    expect(tituloPasso.data, 'Segmento');
    expect(tituloPasso.style?.fontWeight, FontWeight.w700);
    final textoOab = tester.widget<Text>(find.descendant(
        of: find.byKey(const Key('filtro-questoes-opcao-OAB')),
        matching: find.text('OAB')));
    expect(textoOab.style?.fontWeight, FontWeight.w400);
    // Administrativo so tem OAB no banco. Os outros segmentos nascem
    // travados com o motivo, em vez de deixar a pessoa preencher tudo
    // e so no fim descobrir que a combinacao tem zero questoes.
    expect(
        find.text('Sem questões de Direito Administrativo neste segmento.'),
        findsWidgets);
    final concursos = tester.widget<ListTile>(
        find.byKey(const Key('filtro-questoes-opcao-Concursos')));
    expect(concursos.enabled, isFalse);
    await tester.tap(find.byKey(const Key('filtro-questoes-opcao-Concursos')));
    await tester.pump();
    final confirmar = tester.widget<FilledButton>(
        find.byKey(const Key('filtro-questoes-confirmar')));
    expect(confirmar.onPressed, isNull);

    await tester.tap(find.byKey(const Key('filtro-questoes-opcao-OAB')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('filtro-questoes-confirmar')));
    await tester.pumpAndSettle();
    // Materia fixada, mas nada de baixo pre-preenchido.
    expect(find.text('1/3'), findsOneWidget);
    expect(find.text('Escolha uma matéria'), findsOneWidget);

    Future<void> passo(int numero, String opcao) async {
      await tester.ensureVisible(
          find.byKey(Key('filtro-questoes-passo-$numero')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('filtro-questoes-passo-$numero')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('filtro-questoes-opcao-$opcao')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('filtro-questoes-confirmar')));
      await tester.pumpAndSettle();
    }

    await passo(2, 'Atos Administrativos');
    expect(find.text('2/3'), findsOneWidget);
    await passo(3, 'Licitações');
    expect(find.text('3/3'), findsOneWidget);
    expect(find.text('Aplicar filtros  258'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filtro-questoes-aplicar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Contagem 3-2-1-Ja antes da sessao: toque pula para a questao.
    expect(find.byKey(const Key('contagem-inicio-praticar')), findsOneWidget);
    await tester.tap(find.byKey(const Key('contagem-inicio-praticar')));
    // Regra 682: busca roda durante a contagem e a sessao monta
    // com esqueleto, a pergunta entra no quadro seguinte.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    // A materia fixada continua indo na consulta, so nao vira passo.
    expect(gateway.ultimoFiltro?.segmentos, ['oab']);
    expect(gateway.ultimoFiltro?.disciplinas, ['Direito Administrativo']);
    expect(gateway.ultimoFiltro?.area, 'Direito Administrativo');
    expect(find.text('Pergunta do banco'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'segmento nasce com quantidade do cache e selecao sobe de baixo',
      (tester) async {
    // Celular igual ao teste vizinho do filtro pela materia:
    // no padrao 800x600 a folha da area estoura embaixo.
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // Contagem da abertura anterior guardada no aparelho. A busca nova
    // nunca responde nesta trava: mesmo assim o Segmento tem que
    // nascer com a quantidade de cada segmento, sem esperar rede.
    SharedPreferences.setMockInitialValues({
      'questoes_filtro_contagens_cache_v3': jsonEncode({
        jsonEncode([
          <String>[],
          ['Direito Administrativo'],
          <String>[],
          <String>[],
          <int>[],
          <String>[],
        ]): {
          'total': 258,
          'segmentos': {
            'conceituais': 0,
            'concursos': 0,
            'policiais': 0,
            'oab': 258,
          },
          'disciplinas': {'Direito Administrativo': 258},
          'materias': {'Atos Administrativos': 258},
          'assuntos': {'Licitações': 258},
          'bancas': {'FGV': 258},
          'anos': {'2025': 258},
        },
      }),
    });
    final gateway = GatewayFake();
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: TelaQuestoesPrimePagina(
        gateway: gateway,
        carregarContagensFiltro: (s, d, m, a, anos, b) =>
            Completer<Map<String, dynamic>>().future,
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.dragUntilVisible(find.text('Direito Administrativo'),
        find.byType(Scrollable).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Direito Administrativo'));
    await tester.pumpAndSettle();
    // Area abre a escolha Trilhas ou Filtro antes do filtro.
    expect(find.byKey(const Key('questoes-area-trilhas')), findsOneWidget);
    expect(find.byKey(const Key('questoes-area-filtro')), findsOneWidget);
    await tester.tap(find.byKey(const Key('questoes-area-filtro')));
    // Pump fixo, sem pumpAndSettle: a contagem falsa nunca volta
    // e o spinner do aplicar anima para sempre, entao o settle
    // nunca assenta (build 162 erro 2). Quadro inicial para a
    // gaveta nascer e depois o tempo do deslize dela, senao o
    // toque no passo acerta fora da tela.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // A folha da area fecha e a gaveta do filtro entra em
    // sequencia: esperar o passo 1 nascer antes de tocar.
    for (var i = 0;
        i < 20 &&
            find
                .byKey(const Key('filtro-questoes-passo-1'))
                .evaluate()
                .isEmpty;
        i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byKey(const Key('filtro-questoes-passo-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Quantidade disponivel de imediato, ainda no meio da subida.
    // OAB e a ultima opcao e ainda esta subindo: fora da dobra,
    // mas ja na arvore com a quantidade do cache.
    expect(find.text('258', skipOffstage: false), findsOneWidget);
    expect(find.text('0'), findsWidgets);
    expect(
        find.text('Sem questões de Direito Administrativo neste segmento.'),
        findsWidgets);
    // Selecao abre de baixo para cima: deslize so vertical, ainda
    // assentando, nunca vindo da direita.
    final deslize = tester.widget<SlideTransition>(find
        .ancestor(
          of: find.byKey(const ValueKey('passo-segmento')),
          matching: find.byType(SlideTransition),
        )
        .first);
    expect(deslize.position.value.dx, 0);
    expect(deslize.position.value.dy, greaterThan(0));
    expect(deslize.position.value.dy, lessThan(1));
    await tester.pump(const Duration(milliseconds: 400));
    final concursos = tester.widget<ListTile>(
        find.byKey(const Key('filtro-questoes-opcao-Concursos')));
    expect(concursos.enabled, isFalse);
    expect(tester.takeException(), isNull);
    // A contagem falsa nunca responde e o timeout de 10s da
    // gaveta fica pendente: deixar ele vencer antes de fechar
    // o teste, sem timer vazando para o proximo.
    await tester.pump(const Duration(seconds: 11));
    expect(tester.takeException(), isNull);
  });

  testWidgets('hub Questoes abre desenhado sem esperar o banco',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'questoes_areas_cache_v1': jsonEncode([
        {'area': 'Direito Penal', 'total': 1234},
      ]),
      'questoes_banco_total_cache_v1': 18757,
    });
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: TelaQuestoesPrimePagina(gateway: GatewayLento()),
    ));
    // Primeiro quadro: pagina ja aberta, sem spinner de tela cheia e sem
    // botao de carregar, mesmo com a busca de areas nunca respondendo.
    expect(find.text('QUESTÕES'), findsWidgets);
    expect(find.text('Praticar Questões'), findsWidgets);
    expect(find.byKey(const Key('questoes-filtro-rapido')), findsOneWidget);
    expect(find.text('MATÉRIAS (18)'), findsOneWidget);
    // Cache JSON da abertura anterior entra antes da rede.
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('MATÉRIAS (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lista de areas mostra porcentagem e acao do progresso',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'questoes_areas_cache_v1': jsonEncode([
        {'area': 'Direito Penal', 'total': 200, 'respondidas': 50},
        {'area': 'Direito Civil', 'total': 100, 'respondidas': 100},
      ]),
    });
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.3)),
        child: child!,
      ),
      home: TelaQuestoesPrimePagina(gateway: GatewayLento()),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.scrollUntilVisible(find.text('Direito Penal'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('25%'), findsWidgets);
    // Penal aparece em Leis mais cobradas e em Materias, os
    // dois com Continuar: conferir o botao da lista de
    // materias pela chave propria, sem repetir chave.
    expect(
        find.descendant(
            of: find.byKey(const Key('questoes-area-iniciar-penal')),
            matching: find.text('Continuar')),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const Key('questoes-area-iniciar-penal-lei')),
            matching: find.text('Continuar')),
        findsOneWidget);
    await tester.scrollUntilVisible(find.text('Direito Civil'), 200,
        scrollable: find.byType(Scrollable).last);
    // Civil tambem aparece nas duas listas: porcentagem e
    // acao conferidas pelas chaves da lista de materias.
    final percentualCivil = tester.widget<Text>(
        find.byKey(const Key('questoes-progresso-percentual-civil')));
    expect(percentualCivil.data, '100%');
    expect(
        find.descendant(
            of: find.byKey(const Key('questoes-area-iniciar-civil')),
            matching: find.text('Revisar')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });


  testWidgets(
      'conceituais sem banca e ano, nada pre-preenchido e status organizado',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gateway = GatewayFake();
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: TelaQuestoesPrimePagina(
        gateway: gateway,
        carregarContagensFiltro: gateway.contagens,
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('questoes-filtro-rapido')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filtro-questoes-passo-1')));
    await tester.pumpAndSettle();
    expect(find.text('14.995'), findsOneWidget);
    await tester.tap(find.byKey(const Key('filtro-questoes-opcao-Conceituais')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('filtro-questoes-confirmar')));
    await tester.pumpAndSettle();

    // Conceituais tira Banca e Ano e nao pre-preenche nada de baixo:
    // so o segmento escolhido conta.
    expect(find.text('Banca'), findsNothing);
    expect(find.text('Ano'), findsNothing);
    expect(find.text('1/4'), findsOneWidget);
    expect(find.text('Escolha uma área'), findsOneWidget);

    // Disciplinas explica por que so Penal aparece hoje.
    await tester.tap(find.byKey(const Key('filtro-questoes-passo-2')));
    await tester.pumpAndSettle();
    expect(
        find.textContaining('Hoje só Direito Penal tem questões conceituais'),
        findsOneWidget);
    expect(find.text('Todas as disciplinas'), findsNothing);
    expect(
        find.descendant(
            of: find.byKey(const Key('filtro-questoes-opcao-Direito Penal')),
            matching: find.text('Direito Penal')),
        findsOneWidget);
    await tester.tap(find.byKey(const Key('filtro-questoes-opcao-Direito Penal')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('filtro-questoes-confirmar')));
    await tester.pumpAndSettle();
    expect(find.text('2/4'), findsOneWidget);
    await tester.tap(find.byKey(const Key('filtro-questoes-passo-3')));
    await tester.pumpAndSettle();
    expect(find.text('Todos os assuntos'), findsNothing);
    await tester.tap(find.byKey(const Key('filtro-questoes-opcao-Noções Fundamentais')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('filtro-questoes-confirmar')));
    await tester.pumpAndSettle();
    expect(find.text('3/4'), findsOneWidget);
    await tester.tap(find.byKey(const Key('filtro-questoes-passo-4')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key(
        'filtro-questoes-opcao-Princípios limitadores do poder punitivo estatal')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('filtro-questoes-confirmar')));
    await tester.pumpAndSettle();
    expect(find.text('4/4'), findsOneWidget);

    // Status organizado em grupos, com padrao e combinacao segura.
    await tester.ensureVisible(find.byKey(const Key('filtro-questoes-passo-5')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filtro-questoes-passo-5')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filtro-questoes-status-organizado')),
        findsOneWidget);
    expect(find.text('Começar agora'), findsOneWidget);
    expect(find.text('Revisar'), findsOneWidget);
    // Historico tambem aparece na gaveta atras da folha:
    // conferir o grupo dentro da folha de status organizada.
    expect(
        find.descendant(
            of: find.byKey(const Key('filtro-questoes-status-organizado')),
            matching: find.text('Histórico')),
        findsOneWidget);
    expect(find.text('Recomendado'), findsOneWidget);
    await tester.tap(find.byKey(const Key('filtro-questoes-opcao-Errei')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('filtro-questoes-opcao-Favoritas')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('filtro-questoes-confirmar')));
    await tester.pumpAndSettle();
    expect(find.text('4/4'), findsOneWidget);
    // Quantidade e ordem tambem sao escolha da pessoa.
    await tester.ensureVisible(find.byKey(const Key('filtro-questoes-passo-6')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filtro-questoes-passo-6')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filtro-questoes-opcao-20 questões, padrão')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('filtro-questoes-confirmar')));
    await tester.pumpAndSettle();
    expect(find.text('4/4'), findsOneWidget);
    await tester.ensureVisible(find.text('Embaralhado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Embaralhado'));
    await tester.pumpAndSettle();
    expect(find.text('4/4'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filtro-questoes-aplicar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Contagem 3-2-1-Ja antes da sessao: toque pula e nao deixa
    // timer pendente no fim do teste.
    expect(find.byKey(const Key('contagem-inicio-praticar')), findsOneWidget);
    await tester.tap(find.byKey(const Key('contagem-inicio-praticar')));
    // Regra 682: busca roda durante a contagem e a sessao monta
    // com esqueleto, a pergunta entra no quadro seguinte.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(gateway.ultimoFiltro?.segmentos, ['conceituais']);
    expect(gateway.ultimoFiltro?.disciplinas, ['Direito Penal']);
    expect(gateway.ultimoFiltro?.status, ['errei', 'favoritas']);
    expect(gateway.ultimoFiltro?.bancas, isEmpty);
    expect(gateway.ultimoFiltro?.anos, isEmpty);
    expect(gateway.ultimoFiltro?.quantidade, 20);
    expect(gateway.ultimoFiltro?.embaralhado, isTrue);
    expect(tester.takeException(), isNull);
  });

  test('catalogo de Questoes nao pisca com prefetch e recarga', () {
    final pagina = _fonteComPartes('lib/questoes_prime_pagina.dart');
    final motor =
        _fonteComPartes('lib/questoes_flashcards_prime.dart');
    // Agregacao em passada unica com linhas normalizadas em cache.
    expect(motor, contains('_linhasContagemQuestoesCache'));
    expect(motor, contains('Uma passada so'));
    // Cards identificados e isolados de pintura.
    expect(pagina, contains("ValueKey(\n                  'questoes-area-"));
    expect(pagina, contains('RepaintBoundary('));
    expect(pagina, contains('cacheExtent: 180'));
    // Catalogo igual nao troca a lista nem remonta os cards.
    expect(pagina, contains('jsonEncode(areasOrdenadas) != jsonEncode(_areas)'));
    // Prefetch com respiro e salvamento de cache agrupado.
    expect(pagina, contains('Duration(milliseconds: 900)'));
    expect(pagina, contains('_agendarSalvarContagensFiltroCache'));
  });

  test('Questoes e Flashcards na mesma tonalidade de fundo', () {
    final tema = File('lib/tema_estudos.dart').readAsStringSync();
    final questoes = _fonteComPartes('lib/questoes_prime_pagina.dart');
    final flashcards =
        File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    // Token unico com a tonalidade das areas de Flashcards.
    expect(tema, contains('const corSuperficieLista = corCard;'));
    expect(tema, contains('const corFundoPraticar = corSuperficieLista;'));
    expect(tema, contains('const corBordaPraticar = corBordaLista;'));
    // Flashcards usa o token escuro unico nas areas, no filtro
    // e nas listas, sem cinza claro solto: 15 fundos.
    expect('corFundoPraticar'.allMatches(flashcards).length, 7);
    expect(flashcards, contains('border: Border.all(color: corBordaPraticar)'));
    // Questoes usa o mesmo token no card do Filtro Rapido, nos
    // atalhos, nas areas, na busca e nos chips do menu de
    // alternancia, nos passos e nas opcoes: 19 fundos e 24 bordas
    // na mesma tonalidade dos Flashcards.
    expect('corFundoPraticar'.allMatches(questoes).length, 13);
    expect('corBordaPraticar'.allMatches(questoes).length, 17);
    expect(questoes, contains('tileColor: corFundoPraticar'));
  });

  test('menu de alternancia agrupa as 141 areas sem esconder nenhuma', () {
    // Nomes reais do banco Estudos em 2026-12-23, um de cada grupo e
    // os casos que nao podem cair no grupo errado pelo nome.
    expect(grupoAreaQuestaoEstudos('Direito Constitucional'),
        'Principais áreas');
    expect(grupoAreaQuestaoEstudos('Direito Processual Penal'),
        'Principais áreas');
    expect(grupoAreaQuestaoEstudos('Direito Financeiro e Econômico'),
        'Principais áreas');
    expect(grupoAreaQuestaoEstudos('Ética Profissional'),
        'Principais áreas');
    expect(grupoAreaQuestaoEstudos('ECA'), 'Leis especiais');
    expect(grupoAreaQuestaoEstudos('Legislação de Trânsito'),
        'Leis especiais');
    expect(grupoAreaQuestaoEstudos('Direito Penal Militar'),
        'Leis especiais');
    expect(grupoAreaQuestaoEstudos('Estatuto da Pessoa Idosa'),
        'Leis especiais');
    expect(grupoAreaQuestaoEstudos('Língua Portuguesa'), 'Básicas');
    expect(grupoAreaQuestaoEstudos('Raciocínio Lógico'), 'Básicas');
    expect(grupoAreaQuestaoEstudos('Noções de Informática'), 'Básicas');
    expect(grupoAreaQuestaoEstudos('Medicina Legal'), 'Especial');
    expect(grupoAreaQuestaoEstudos('Peças Práticas'), 'Especial');
    expect(grupoAreaQuestaoEstudos('Contabilidade'), 'Especial');
    // Nome novo desconhecido nao some: cai em Especial, achavel na
    // busca e em Todas.
    expect(grupoAreaQuestaoEstudos('Área Nova Qualquer'), 'Especial');
    expect(gruposAreasQuestoesEstudos, [
      'Principais áreas',
      'Especial',
      'Leis especiais',
      'Básicas',
      'Todas',
    ]);
    final pagina = _fonteComPartes('lib/questoes_prime_pagina.dart');
    expect(pagina, contains("Key('questoes-busca-areas')"));
    expect(pagina, isNot(contains('questoes-grupo-')));
    expect(pagina, contains("Key('questoes-areas-mostrar-mais')"));
    expect(pagina, contains('_areasVisiveisQuestoes()'));
  });
}

// Fonte com as parts: a biblioteca foi dividida em arquivos
// part nas regras 640 a 657, a trava le a biblioteca inteira.
String _fonteComPartes(String caminho) {
  final fonte = File(caminho).readAsStringSync();
  final pasta = caminho.substring(0, caminho.lastIndexOf('/') + 1);
  final partes = RegExp(r"^part '([^']+)';", multiLine: true)
      .allMatches(fonte)
      .map((m) => File('$pasta${m.group(1)}').readAsStringSync());
  return [fonte, ...partes].join('\n');
}
