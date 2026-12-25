import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/biblioteca.dart';
import 'package:estudos_juridicos_flutter/estudos.dart';
import 'package:estudos_juridicos_flutter/feed.dart';
import 'package:estudos_juridicos_flutter/audiobooks_inicio.dart';
import 'package:estudos_juridicos_flutter/inicio.dart';
import 'package:estudos_juridicos_flutter/busca_geral_inicio.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show AcoesInicioVacatio, IconeWhatsAppEstudos, corPrincipalVacatio;
import 'package:estudos_juridicos_flutter/main.dart'
    show PainelArea, TelaBuscaGeralInicio;

void main() {
  test('saudacao muda por horario', () {
    expect(saudacaoInicio(DateTime(2026, 12, 17, 8)), 'Bom dia');
    expect(saudacaoInicio(DateTime(2026, 12, 17, 14)), 'Boa tarde');
    expect(saudacaoInicio(DateTime(2026, 12, 17, 20)), 'Boa noite');
  });

  test('semana comeca segunda e progresso usa sessoes reais', () {
    final agora = DateTime(2026, 12, 17, 20);
    final semana = semanaInicio(agora);
    expect(semana.first, DateTime(2026, 12, 14));
    expect(semana.last, DateTime(2026, 12, 20));
    final sessoes = [
      SessaoEstudoVacatio(
          tabelaNome: 'CP',
          artigoNumero: '1',
          mode: 'questoes',
          total: 7,
          correct: 5,
          createdAt: agora),
      SessaoEstudoVacatio(
          tabelaNome: 'CP',
          artigoNumero: '2',
          mode: 'flashcards',
          total: 3,
          correct: 3,
          createdAt: agora.subtract(const Duration(days: 1))),
    ];
    expect(atividadesNoDiaInicio(sessoes, agora), 7);
    expect(sequenciaDiasInicio(sessoes, agora), 2);
  });

  test('datas e recomendacao alternam por dia', () {
    final datas = datasRecomendacaoInicio(DateTime(2026, 12, 18, 20));
    expect(datas.length, 7);
    expect(datas.first, DateTime(2026, 12, 18));
    expect(datas.last, DateTime(2026, 12, 24));
    expect(tipoRecomendacaoInicio(datas[0]), TipoRecomendacaoInicio.audiobook);
    expect(tipoRecomendacaoInicio(datas[1]), TipoRecomendacaoInicio.leitura);
    expect(tipoRecomendacaoInicio(datas[2]), TipoRecomendacaoInicio.questoes);
    expect(tipoRecomendacaoInicio(datas[3]), TipoRecomendacaoInicio.flashcards);
    expect(tipoRecomendacaoInicio(datas[4]), TipoRecomendacaoInicio.licoes);
    expect(tipoRecomendacaoInicio(datas[5]), TipoRecomendacaoInicio.audiobook);
  });

  testWidgets('inicio mostra resumo e destinos reais', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final abertos = <String>[];
    void registrar(String nome) => abertos.add(nome);
    await tester.pumpWidget(MaterialApp(
      home: TelaInicio(
        agora: DateTime(2026, 12, 18, 20),
        nomeUsuario: 'Mason',
        carregarSessoes: () async => [
          SessaoEstudoVacatio(
              tabelaNome: 'CP_CODIGO_PENAL',
              artigoNumero: '121',
              mode: 'questoes',
              total: 7,
              correct: 5,
              createdAt: DateTime(2026, 12, 17, 20)),
        ],
        carregarNoticia: () async => NoticiaFeed(
            id: 'migalhas:1',
            titulo: 'STF decide tema jurídico do dia',
            fonte: 'migalhas',
            dataPublicacao: DateTime(2026, 12, 18, 9, 30)),
        carregarLivroRecente: () async => (
              const LivroBiblioteca(
                  id: 1,
                  titulo: 'Vigiar e Punir',
                  colecaoId: 'classicos',
                  autor: 'Michel Foucault',
                  pdf: 'https://exemplo.test/vigiar.pdf'),
              42
            ),
        onBuscar: (_) => registrar('buscar'),
        onMenu: (_) => registrar('menu'),
        onNotificacoes: (_) => registrar('notificacoes'),
        onProfessor: (_) => registrar('professor'),
        onChatJuridico: (_) => registrar('chat-juridico'),
        onAudioaulas: (_) => registrar('audioaulas'),
        onResumos: (_) => registrar('resumos'),
        onQuestoes: (_) => registrar('questoes'),
        onFlashcards: (_) => registrar('flashcards'),
        onLicoes: (_) => registrar('licoes'),
        onLeis: (_) => registrar('leis'),
        onBiblioteca: (_) => registrar('biblioteca'),
        onAulasInterativas: (_) => registrar('aulas-interativas'),
        onPilulas: (_) => registrar('pilulas'),
        onPraticar: (_) => registrar('praticar'),
        onFeed: (_) => registrar('feed'),
        onContinuarLivro: (_, __, ___) => registrar('livro'),
      ),
    ));
    await tester.pump();
    expect(find.text('Boa noite, Mason'), findsOneWidget);
    // Topo compacto, sem carrossel: recomendacao de audiobook classico.
    expect(tester.getSize(find.byKey(const Key('inicio-painel'))).height,
        lessThan(250));
    expect(find.text('Destaques'), findsNothing);
    expect(find.byKey(const Key('inicio-destaques')), findsNothing);
    expect(find.text('Recomendação do dia'), findsOneWidget);
    expect(find.byKey(const Key('inicio-recomendacao-audiobook')),
        findsOneWidget);
    expect(find.byKey(const Key('inicio-recomendacao-play')), findsOneWidget);
    expect(find.text('Ouvir agora'), findsOneWidget);
    final livro = audiobookDoDiaInicio(DateTime(2026, 12, 18, 20));
    // O mesmo titulo tambem aparece em Continuar de onde parou
    // (livro recente), entao a conferencia fica dentro do card da
    // recomendacao, sem depender de titulo unico na tela.
    final cardRecomendacao =
        find.byKey(const Key('inicio-recomendacao-audiobook'));
    expect(
        find.descendant(of: cardRecomendacao, matching: find.text(livro.titulo)),
        findsOneWidget);
    expect(
        find.descendant(of: cardRecomendacao, matching: find.text(livro.autor)),
        findsOneWidget);
    expect(find.byKey(const Key('inicio-datas')), findsOneWidget);
    expect(find.text('HOJE'), findsOneWidget);
    await tester.tap(find.byKey(const Key('inicio-data-2026-12-19')));
    await tester.pump();
    expect(find.text('Recomendação de 19/12'), findsOneWidget);
    expect(find.byKey(const Key('inicio-recomendacao-leitura')),
        findsOneWidget);
    expect(find.text('Ler na Biblioteca'), findsOneWidget);
    await tester.tap(find.byKey(const Key('inicio-data-2026-12-20')));
    await tester.pump();
    expect(find.byKey(const Key('inicio-recomendacao-questoes')),
        findsOneWidget);
    expect(find.text('Questões do dia'), findsOneWidget);
    await tester.tap(find.byKey(const Key('inicio-data-2026-12-18')));
    await tester.pump();
    expect(find.text('Recomendação do dia'), findsOneWidget);
    // Sem barra de pesquisar no Inicio, busca fica em Leis.
    expect(find.text('Tudo do Direito, em segundos'), findsNothing);
    expect(find.byKey(const Key('inicio-buscar')), findsNothing);
    // Noticia do dia em faixa fina abaixo da recomendacao.
    expect(find.byKey(const Key('inicio-noticia-dia')), findsOneWidget);
    expect(find.text('STF decide tema jurídico do dia'), findsOneWidget);
    await tester.tap(find.byKey(const Key('inicio-noticia-dia')));
    await tester.tap(find.byKey(const Key('inicio-menu')));
    await tester.tap(find.byKey(const Key('inicio-notificacoes')));
    await tester.scrollUntilVisible(
        find.byKey(const Key('inicio-desempenho')).first, 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Seu desempenho'), findsOneWidget);
    // Radar minimalista a esquerda, bem menor que o antigo.
    expect(
        tester.getSize(find.byKey(const Key('inicio-desempenho-radar'))).width,
        lessThanOrEqualTo(140));
    expect(find.text('Meta do dia'), findsOneWidget);
    expect(find.byKey(const Key('inicio-desempenho-funcoes')), findsOneWidget);
    expect(find.text('Questões'), findsWidgets);
    expect(find.text('0 de 20 atividades'), findsOneWidget);
    // Continuar real: livro recente com pagina salva.
    await tester.scrollUntilVisible(
        find.byKey(const Key('inicio-continuar')), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('CONTINUAR DE ONDE PAROU'), findsOneWidget);
    expect(find.text('Michel Foucault · página 42'), findsOneWidget);
    await tester.tap(find.byKey(const Key('inicio-continuar')));
    await tester.scrollUntilVisible(
        find.byKey(const Key('inicio-professor')), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const Key('inicio-professor-personagem')),
        findsOneWidget);
    expect(find.byKey(const Key('inicio-chat-juridico-personagem')),
        findsOneWidget);
    expect(find.byKey(const Key('inicio-horus')), findsNothing);
    expect(find.text('Chat Jurídico'), findsOneWidget);
    expect(find.text('Falar agora'), findsOneWidget);
    expect(find.text('Perguntar agora'), findsOneWidget);
    expect(find.text('Fale, mostre e aprenda ao vivo'), findsNothing);
    expect(find.text('Sua coruja jurídica, sempre alerta'), findsNothing);
    await tester.tap(find.byKey(const Key('inicio-professor')));
    await tester.tap(find.byKey(const Key('inicio-chat-juridico')));
    await tester.scrollUntilVisible(
        find.byKey(const Key('inicio-aprenda-tres')), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const Key('inicio-aprenda-tres')), findsOneWidget);
    for (final chave in ['inicio-pilulas','inicio-audioaulas','inicio-audiobooks']) {
      // Audiobooks nasce no cache do carrossel centralizado,
      // fora do viewport: uma vez so na arvore.
      expect(find.byKey(Key(chave), skipOffstage: false), findsOneWidget,
          reason: chave);
      expect(
          tester.getSize(find.byKey(Key(chave), skipOffstage: false)).height,
          SecaoAprendaDoSeuJeitoVacatio.tamanhoCard(412).height,
          reason: chave);
    }
    expect(find.byKey(const Key('inicio-resumos')), findsNothing);
    await Scrollable.ensureVisible(
        tester.element(find.byKey(const Key('inicio-audioaulas'))),
        alignment: .5);
    await tester.pump();
    await tester.tap(find.byKey(const Key('inicio-audioaulas')));
    // Atalhos repetidos do fim sairam.
    expect(find.text('Dia a dia'), findsNothing);
    expect(find.byKey(const Key('inicio-atalho-leis')), findsNothing);
    expect(find.byKey(const Key('inicio-questoes')), findsNothing);
    expect(find.byKey(const Key('inicio-flashcards')), findsNothing);
    expect(
        abertos,
        containsAll([
          'menu',
          'notificacoes',
          'professor',
          'chat-juridico',
          'audioaulas',
          'feed',
          'livro'
        ]));
  });

  testWidgets('leis nao repete menu lateral e mantem notificacoes',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: PainelArea(
          titulo: 'Leis',
          icone: Icons.balance_outlined,
          mostrarMenu: false,
        ),
      ),
    ));
    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.byIcon(Icons.notifications_none), findsOneWidget);
  });

  testWidgets('inicio move atalhos da capa para fileira abaixo da busca',
      (tester) async {
    final abertos = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          const PainelArea(
            titulo: 'Início',
            icone: Icons.home_outlined,
            mostrarAcoesPainel: false,
          ),
          AcoesInicioVacatio(
            onHorus: () => abertos.add('horus'),
            onDesempenho: () => abertos.add('desempenho'),
            onProfessor: () => abertos.add('professor'),
            onChatJuridico: () => abertos.add('chat-juridico'),
          ),
        ]),
      ),
    ));
    expect(find.byIcon(Icons.menu), findsOneWidget);
    // Sino de notificacoes de volta no painel da capa e Horus
    // com icone do WhatsApp no lugar dele na fileira.
    expect(find.byIcon(Icons.notifications_none), findsOneWidget);
    expect(find.byType(IconeWhatsAppEstudos), findsOneWidget);
    // Horus completo e vermelho, nunca contorno verde aberto.
    final iconeHorus =
        tester.widget<IconeWhatsAppEstudos>(
            find.byType(IconeWhatsAppEstudos));
    expect(iconeHorus.cor, corPrincipalVacatio);
    // Sem bolha de vidro e sem risquinho, ordens de Wesley em
    // 2026-12-23: atalho so icone e nome, regra 443.
    for (final rotulo in [
      'horus',
      'desempenho',
      'professor',
      'chat jurídico'
    ]) {
      expect(find.byKey(Key('inicio-vidro-$rotulo')), findsNothing);
      expect(find.byKey(Key('inicio-risquinho-$rotulo')), findsNothing);
    }
    for (final rotulo in [
      'Horus',

      'Desempenho',
      'Professor',
      'Chat Jurídico'
    ]) {
      expect(find.text(rotulo), findsOneWidget);
      await tester.tap(find.text(rotulo));
    }
    expect(abertos, ['horus', 'desempenho', 'professor', 'chat-juridico']);
    // Desktop saiu da fileira e foi para o painel, ao lado da
    // notificacao, ordem de Wesley em 2026-12-23.
    expect(find.byIcon(Icons.monitor_outlined), findsOneWidget);
  });

  testWidgets('busca do inicio e geral, sem modo numero', (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: TelaBuscaGeralInicio()));
    expect(find.text('Buscar em tudo'), findsOneWidget);
    expect(find.text('Digite um número'), findsNothing);
    final campo = find.byKey(const Key('busca-geral-campo'));
    expect(tester.widget<TextField>(campo).keyboardType,
        TextInputType.text);
    await tester.enterText(campo, 'professor');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Funções'), findsOneWidget);
    expect(find.text('Professor'), findsWidgets);
  });
}
