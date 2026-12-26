import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/conta.dart';
import 'package:estudos_juridicos_flutter/main.dart' hide TelaLembretesEstudoVacatio, TelaMeusArtigosVacatio, TelaMeusAvisosVacatio, TelaMeusFilmesVacatio, TelaMeusLembretesVacatio, TelaMeusLivrosVacatio, TelaMinhasJurisprudenciasVacatio, TelaMinhasLeisVacatio, TelaMinhasTematicasVacatio, TelaPreferenciasLembretesVacatio;
import 'package:estudos_juridicos_flutter/lembretes.dart';
import 'package:estudos_juridicos_flutter/meu_espaco.dart';
import 'package:estudos_juridicos_flutter/meu_espaco_modelos.dart';
import 'package:estudos_juridicos_flutter/pessoal.dart';

class FontePessoalFake implements FontePessoalVacatio {
  List<AvisoVacatio> listaAvisos = [];
  List<MinhaLeiVacatio> leis = [];
  final chamadas = <String>[];

  @override
  Future<List<AvisoVacatio>> avisos() async => listaAvisos;
  @override
  Future<void> criarAviso({
    required String titulo,
    required String mensagem,
    required DateTime avisarEm,
    required String recorrencia,
  }) async {
    chamadas.add('criarAviso:$titulo:$recorrencia');
    listaAvisos = [
      ...listaAvisos,
      AvisoVacatio(
          id: 'novo',
          titulo: titulo,
          mensagem: mensagem,
          avisarEm: avisarEm,
          recorrencia: recorrencia),
    ];
  }

  @override
  Future<void> alternarAviso(AvisoVacatio aviso) async =>
      chamadas.add('alternarAviso:${aviso.id}');
  @override
  Future<void> excluirAviso(AvisoVacatio aviso) async =>
      chamadas.add('excluirAviso:${aviso.id}');
  @override
  Future<({List<LivroPessoalVacatio> favs, List<ProgressoLivroVacatio> prog})>
      livros() async => (
            favs: const <LivroPessoalVacatio>[],
            prog: const <ProgressoLivroVacatio>[]
          );
  @override
  Future<List<ObraPessoalVacatio>> obrasFavoritas() async => const [];
  @override
  Future<List<JurisprudenciaFavoritaVacatio>> jurisprudencias() async =>
      const [];
  @override
  Future<List<MinhaLeiVacatio>> minhasLeis() async => leis;
  @override
  Future<List<ItemContaVacatio>> artigosDaLei(String tabela) async => const [];
  @override
  Future<void> salvarOrdemLeis(List<String> ids) async =>
      chamadas.add('ordem:${ids.join(',')}');
  @override
  Future<void> adicionarLei(String leiId) async =>
      chamadas.add('adicionar:$leiId');
  @override
  Future<void> removerLei(String leiId) async => chamadas.add('remover:$leiId');
}

class FonteLembretesFake implements FonteLembretesVacatio {
  ConfigLembreteEstudoVacatio? config;
  List<LembreteLeituraVacatio> leitura = [];
  PreferenciasLembretesVacatio prefs = const PreferenciasLembretesVacatio();
  List<DisparoLembreteVacatio> disparos = [];
  final chamadas = <String>[];

  @override
  Future<ConfigLembreteEstudoVacatio?> configEstudo() async => config;
  @override
  Future<String?> salvarConfigEstudo(
      ConfigLembreteEstudoVacatio c, List<int> ids) async {
    chamadas.add('config:${c.dias.join(',')}:${c.horario}:'
        '${c.mensagemTipo}:${ids.join(',')}');
    config = c.copiar(id: 'cfg1');
    return 'cfg1';
  }

  @override
  Future<List<LembreteLeituraVacatio>> lembretesLeitura() async => leitura;
  @override
  Future<String> salvarLeitura(LembreteLeituraVacatio l) async {
    chamadas.add('salvarLeitura:${l.title}:${l.timeOfDay}:${l.preset}');
    leitura = [...leitura, l.copiar(id: 'l1')];
    return 'l1';
  }

  @override
  Future<void> alternarLeitura(LembreteLeituraVacatio l) async =>
      chamadas.add('alternarLeitura:${l.id}');
  @override
  Future<void> excluirLeitura(LembreteLeituraVacatio l) async =>
      chamadas.add('excluirLeitura:${l.id}');
  @override
  Future<PreferenciasLembretesVacatio> preferencias() async => prefs;
  @override
  Future<void> salvarPreferencias(PreferenciasLembretesVacatio p) async {
    chamadas.add('prefs:${p.timezone}:${p.defaultTime}:${p.pushEnabled}');
    prefs = p;
  }

  @override
  Future<List<DisparoLembreteVacatio>> historico() async => disparos;
}

class AgendadorFake implements AgendadorLembretesVacatio {
  final chamadas = <String>[];
  @override
  Future<List<int>> agendarEstudo(ConfigLembreteEstudoVacatio c) async {
    chamadas.add('estudo:${c.ativo}');
    return [99992, 99993];
  }

  @override
  Future<void> agendarLeitura(LembreteLeituraVacatio l) async =>
      chamadas.add('leitura:${l.id}');
  @override
  Future<void> cancelarLeitura(String id) async => chamadas.add('cancelar:$id');
}

Widget envolver(Widget tela) => MaterialApp(home: tela);

void telaGrande(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  test('minhas leis junta favorito, artigos e recente sem duplicar', () {
    final leis = montarMinhasLeisVacatio(
      favoritadas: [(leiId: 'cp', ts: 10)],
      tabelasComArtigos: ['CP_CODIGO_PENAL', 'CP_CODIGO_PENAL', 'cc'],
      recentes: [(chave: 'cp', ts: 99), (chave: 'cdc', ts: 50)],
      excluidas: {'cdc'},
    );
    expect(leis.length, 2);
    expect(leis.first.lei.id, 'cp');
    expect(leis.first.fonte, FonteMinhaLeiVacatio.favorito);
    expect(leis.first.artigos, 2);
    expect(leis.first.detalhe, '2 artigos salvos');
    expect(leis.last.lei.id, 'cc');
    expect(leis.last.artigos, 1);

    final ordenadas = montarMinhasLeisVacatio(
      favoritadas: [(leiId: 'cp', ts: 10), (leiId: 'cc', ts: 20)],
      tabelasComArtigos: const [],
      recentes: const [],
      ordem: ['cc', 'cp'],
    );
    expect(ordenadas.map((m) => m.lei.id), ['cc', 'cp']);
    expect(rotuloTipoLeiVacatio('lei-especial'), 'Leis Especiais');
    expect(rotuloTipoLeiVacatio('codigo'), 'Códigos');
  });

  test('livros separa lendo, favoritos e concluidos', () {
    final secoes = secoesLivrosPessoaisVacatio(
      const [
        LivroPessoalVacatio(chave: 'direito-penal.pdf', categoria: 'Penal'),
        LivroPessoalVacatio(chave: 'processo-civil'),
        LivroPessoalVacatio(chave: 'constitucional'),
      ],
      const [
        ProgressoLivroVacatio(chave: 'direito-penal.pdf', percentual: 40),
        ProgressoLivroVacatio(chave: 'processo-civil', percentual: 97),
        ProgressoLivroVacatio(chave: 'outro-livro', percentual: 10),
      ],
    );
    expect(secoes.lendo.length, 2);
    expect(secoes.lendo.first.$2, 40);
    expect(secoes.concluidos.single.$1.chave, 'processo-civil');
    expect(secoes.favoritos.single.$1.chave, 'constitucional');
    expect(nomeBonitoLivroVacatio('direito-penal.pdf'), 'direito penal');
  });

  test('filmes agrupa assistir depois e categorias', () {
    const obras = [
      ObraPessoalVacatio(
          id: '1', titulo: 'Filme A', categoria: 'Penal', tipo: 'movie'),
      ObraPessoalVacatio(id: '2', titulo: 'Serie B', tipo: 'tv'),
    ];
    final grupos = gruposFilmesVacatio(obras);
    expect(grupos.keys.first, 'Assistir depois');
    expect(grupos['Assistir depois']!.length, 2);
    expect(grupos['Penal']!.single.titulo, 'Filme A');
    expect(grupos['Sem categoria']!.single.titulo, 'Serie B');
    expect(dataCurtaVacatio(DateTime(2026, 12, 5)), '05 de dez.');
  });

  test('mapas e payloads das tabelas reais de lembretes', () {
    final aviso = AvisoVacatio.deMapa({
      'id': 'a1',
      'titulo': 'Prova',
      'mensagem': null,
      'avisar_em': '2026-12-20T12:00:00Z',
      'recorrencia': 'semanal',
      'ativo': true,
    });
    expect(aviso.titulo, 'Prova');
    expect(aviso.recorrencia, 'semanal');

    final config = ConfigLembreteEstudoVacatio.deMapa({
      'id': 'c1',
      'ativo': true,
      'dias': ['seg', 'qua'],
      'horario': '20:00:00',
      'mensagem_tipo': 'oab',
    });
    expect(config.horario, '20:00');
    expect(config.paraSalvar('u1', [99992])['horario'], '20:00:00');
    expect(config.paraSalvar('u1', [99992])['local_notification_ids'], [99992]);

    final leitura = LembreteLeituraVacatio.deMapa({
      'id': 'r1',
      'enabled': true,
      'livro_titulo': 'Manual de Penal',
      'title': 'Ler Manual de Penal',
      'time_of_day': '07:30:00',
      'preset': 'weekdays',
      'days_of_week': [1, 2, 3, 4, 5],
      'channels': ['local'],
    });
    expect(leitura.tituloExibicao, 'Manual de Penal');
    expect(leitura.timeOfDay, '07:30');
    final payload = leitura.paraSalvar('u1', canais: ['local']);
    expect(payload['time_of_day'], '07:30:00');
    expect(payload['message_style'], 'padrao');
    expect(payload['next_fire_at'], isNull);
    expect(diasDoPresetLembreteVacatio('weekends'), [0, 6]);
    expect(rotuloPresetLembreteVacatio('custom'), 'Personalizado');

    final prefs = PreferenciasLembretesVacatio.deMapa({
      'timezone': 'America/Sao_Paulo',
      'default_time': '09:00',
      'push_enabled': true,
      'horus_enabled': false,
      'failure_alerts': true,
    });
    expect(prefs.paraSalvar('u1')['user_id'], 'u1');

    final disparo = DisparoLembreteVacatio.deMapa({
      'id': 'd1',
      'reminder_type': 'reading',
      'canal': 'push',
      'status': 'sent',
      'retry_attempt': 0,
      'livro_titulo': 'Manual',
      'created_at': '2026-12-17T10:00:00Z',
    });
    expect(disparo.rotuloTipo, 'Leitura');
  });

  test('ids locais iguais ao real, estudo 9999 e leitura 88000', () {
    expect(LembreteService.weekdayEstudo['dom'], 1);
    expect(LembreteService.weekdayEstudo['sab'], 7);
    final id = LembreteService.idLeitura('abc-123', 3);
    expect(id, greaterThanOrEqualTo(88000));
    expect(id % 10, 3);
    expect(LembreteService.idLeitura('abc-123', 3), id);
  });

  test('rotas pessoais e de lembretes registradas', () {
    for (final rota in [
      '/pessoal/avisos',
      '/pessoal/artigos',
      '/pessoal/leis',
      '/pessoal/livros',
      '/pessoal/filmes',
      '/pessoal/jurisprudencias',
      '/pessoal/tematicas',
      '/ajustes/lembretes',
      '/meus-lembretes',
      '/lembretes/preferencias',
    ]) {
      expect(rotasAlunoVacatio, contains(rota), reason: rota);
    }
  });

  testWidgets('artigos agrupa por lei e mostra vazio', (tester) async {
    telaGrande(tester);
    await tester.pumpWidget(envolver(TelaMeusArtigosVacatio(iniciais: [
      ItemContaVacatio(
          tipo: TipoItemMeuEspaco.favorito,
          id: '1',
          tabela: 'CP_CODIGO_PENAL',
          numeroArtigo: '121',
          preview: 'Matar alguem',
          data: DateTime(2026, 12, 17)),
    ])));
    await tester.pump();
    expect(find.text('Meus artigos'), findsOneWidget);
    expect(find.text('CP'), findsOneWidget);
    expect(find.text('Art. 121'), findsOneWidget);
    expect(find.text('Matar alguem'), findsOneWidget);

    await tester.pumpWidget(envolver(
        const TelaMeusArtigosVacatio(key: ValueKey('vazio'), iniciais: [])));
    await tester.pump();
    expect(
        find.text('Você ainda não favoritou nenhum artigo.'), findsOneWidget);
  });

  testWidgets('avisos liga, exclui com confirmacao e cria pela folha',
      (tester) async {
    final semantica = tester.ensureSemantics();
    telaGrande(tester);
    final fonte = FontePessoalFake()
      ..listaAvisos = [
        AvisoVacatio(
            id: 'a1',
            titulo: 'Prova da OAB',
            mensagem: 'Revisar penal',
            avisarEm: DateTime(2026, 12, 20, 9),
            recorrencia: 'semanal'),
      ];
    await tester.pumpWidget(envolver(TelaMeusAvisosVacatio(fonte: fonte)));
    await tester.pump();
    expect(find.text('Meus avisos'), findsOneWidget);
    expect(find.text('Prova da OAB'), findsOneWidget);
    expect(find.text('SEMANAL'), findsOneWidget);

    // A entrada escalonada comeca com opacidade zero e o
    // FadeTransition exclui a semantica nesse instante; o rotulo
    // do interruptor so entra na arvore quando a entrada de
    // 700ms termina.
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.bySemanticsLabel('Desligar aviso'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Desligar aviso'));
    await tester.pump();
    expect(fonte.chamadas, contains('alternarAviso:a1'));

    await tester.tap(find.byTooltip('Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Excluir este aviso?'), findsOneWidget);
    await tester.tap(find.text('Excluir').last);
    // Sem pumpAndSettle daqui em diante: o estado vazio tem
    // animacao idle em loop e nunca assenta.
    await tester.pump(const Duration(milliseconds: 400));
    expect(fonte.chamadas, contains('excluirAviso:a1'));
    expect(find.text('Nenhum aviso agendado.'), findsOneWidget);

    await tester.tap(find.byTooltip('Novo aviso'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Novo aviso'), findsOneWidget);
    // A folha rola e o Criar nasce fora da tela.
    await tester.ensureVisible(find.text('Criar'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Criar'));
    await tester.pump();
    expect(find.text('Preencha título e data'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Prazo');
    await tester.ensureVisible(find.text('Data'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Data'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('OK'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(find.text('Diária'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Diária'));
    await tester.pump();
    await tester.ensureVisible(find.text('Criar'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Criar'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(fonte.chamadas, contains('criarAviso:Prazo:diaria'));
    semantica.dispose();
  });

  testWidgets('minhas leis agrupa, organiza e acrescenta', (tester) async {
    telaGrande(tester);
    final fonte = FontePessoalFake();
    final leis = montarMinhasLeisVacatio(
      favoritadas: [(leiId: 'cp', ts: 1)],
      tabelasComArtigos: ['CP_CODIGO_PENAL'],
      recentes: const [],
    );
    await tester.pumpWidget(
        envolver(TelaMinhasLeisVacatio(fonte: fonte, iniciais: leis)));
    await tester.pump();
    expect(find.text('Minhas leis'), findsOneWidget);
    expect(find.textContaining('item'), findsWidgets);
    expect(find.text('CÓDIGOS · 1'), findsOneWidget);
    expect(find.text('Código Penal'), findsOneWidget);
    expect(find.text('1 artigo salvo'), findsOneWidget);

    await tester.tap(find.text('Organizar'));
    await tester.pumpAndSettle();
    expect(find.text('Organizar Minhas Leis'), findsOneWidget);
    expect(find.text('Ordem (1)'), findsOneWidget);
    await tester.tap(find.text('Acrescentar'));
    await tester.pumpAndSettle();
    expect(find.text('Pesquisar lei, código, estatuto...'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Código Civil');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar').first);
    await tester.pumpAndSettle();
    expect(fonte.chamadas, contains('adicionar:cc'));
    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();
  });

  testWidgets('livros, filmes, jurisprudencias e tematicas', (tester) async {
    telaGrande(tester);
    await tester.pumpWidget(envolver(const TelaMeusLivrosVacatio(
      iniciais: (
        favs: [
          LivroPessoalVacatio(chave: 'direito-penal', categoria: 'Penal'),
          LivroPessoalVacatio(chave: 'constitucional'),
        ],
        prog: [
          ProgressoLivroVacatio(chave: 'direito-penal', percentual: 40),
        ],
      ),
    )));
    await tester.pump();
    expect(find.text('Meus livros'), findsOneWidget);
    expect(find.text('LENDO AGORA · 1'), findsOneWidget);
    expect(find.text('FAVORITOS · 1'), findsOneWidget);
    expect(find.text('Direito penal'), findsOneWidget);

    const obras = [
      ObraPessoalVacatio(
          id: '1',
          titulo: 'Filme A',
          categoria: 'Penal',
          tipo: 'movie',
          ano: '2020'),
    ];
    await tester
        .pumpWidget(envolver(const TelaMeusFilmesVacatio(iniciais: obras)));
    await tester.pump();
    expect(find.text('Meus filmes'), findsOneWidget);
    expect(find.text('ASSISTIR DEPOIS · 1'), findsOneWidget);
    expect(find.text('PENAL · 1'), findsOneWidget);
    expect(find.text('Filme A'), findsNWidgets(2));

    await tester
        .pumpWidget(envolver(const TelaMinhasJurisprudenciasVacatio(iniciais: [
      JurisprudenciaFavoritaVacatio(
          id: 'j1', titulo: 'Sumula 1', categoria: 'STF', numeroArtigo: '5'),
    ])));
    await tester.pump();
    expect(find.text('Minhas jurisprudências'), findsOneWidget);
    expect(find.text('Sumula 1'), findsOneWidget);
    expect(find.text('STF · Art. 5'), findsOneWidget);

    await tester.pumpWidget(
        envolver(const TelaMinhasTematicasVacatio(iniciais: obras)));
    await tester.pump();
    expect(find.text('Filmes favoritos'), findsOneWidget);
    expect(find.text('Filme A'), findsOneWidget);
  });

  testWidgets('lembretes de estudo salva config e agenda', (tester) async {
    telaGrande(tester);
    final fonte = FonteLembretesFake();
    final agendador = AgendadorFake();
    await tester.pumpWidget(envolver(TelaLembretesEstudoVacatio(
        fonte: fonte,
        agendador: agendador,
        inicial: const ConfigLembreteEstudoVacatio())));
    await tester.pump();
    expect(find.text('Lembretes de estudo'), findsOneWidget);
    expect(find.text('Ativar lembretes'), findsOneWidget);
    expect(find.text('20:00'), findsOneWidget);
    await tester.tap(find.text('Foco OAB'));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Salvar'), 200);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Salvar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(agendador.chamadas, contains('estudo:true'));
    expect(fonte.chamadas.single,
        'config:seg,ter,qua,qui,sex:20:00:oab:99992,99993');
    expect(find.text('Lembretes agendados!'), findsOneWidget);
  });

  testWidgets('meus lembretes filtra, liga e cria pela folha', (tester) async {
    telaGrande(tester);
    final fonte = FonteLembretesFake()
      ..leitura = [
        const LembreteLeituraVacatio(
            id: 'r1',
            livroId: 'livro1',
            livroTitulo: 'Manual de Penal',
            title: 'Ler Manual de Penal',
            timeOfDay: '07:30',
            channels: ['local']),
        const LembreteLeituraVacatio(
            id: 'r2', title: 'Rotina', timeOfDay: '20:00'),
      ];
    final agendador = AgendadorFake();
    await tester.pumpWidget(
        envolver(TelaMeusLembretesVacatio(fonte: fonte, agendador: agendador)));
    await tester.pump();
    expect(find.text('Meus Lembretes'), findsOneWidget);
    expect(find.text('Manual de Penal'), findsOneWidget);
    expect(find.text('Rotina de leitura'), findsOneWidget);
    expect(find.text('Agendando…'), findsNWidgets(2));

    await tester.tap(find.text('Leitura'));
    await tester.pump();
    expect(find.text('Manual de Penal'), findsOneWidget);
    expect(find.text('Rotina de leitura'), findsNothing);
    await tester.tap(find.text('Todos'));
    await tester.pump();

    await tester.tap(find.byType(InterruptorLembreteVacatio).first);
    await tester.pumpAndSettle();
    expect(fonte.chamadas, contains('alternarLeitura:r1'));
    expect(agendador.chamadas, contains('cancelar:r1'));

    await tester.tap(find.text('Novo lembrete'));
    await tester.pumpAndSettle();
    expect(find.text('Novo Lembrete'), findsOneWidget);
    expect(find.text('Alarme no celular'), findsOneWidget);
    await tester.tap(find.text('Repetir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dias da semana'));
    await tester.pump();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar lembrete'));
    await tester.pumpAndSettle();
    expect(fonte.chamadas,
        contains('salvarLeitura:Rotina de leitura:20:00:weekdays'));
    expect(agendador.chamadas, contains('leitura:l1'));
  });

  testWidgets('preferencias salva e mostra historico', (tester) async {
    telaGrande(tester);
    final fonte = FonteLembretesFake()
      ..disparos = [
        DisparoLembreteVacatio(
            id: 'd1',
            tipo: 'reading',
            canal: 'push',
            status: 'sent',
            livroTitulo: 'Manual de Penal',
            criadoEm: DateTime(2026, 12, 17, 9)),
      ];
    await tester.pumpWidget(envolver(TelaPreferenciasLembretesVacatio(
        fonte: fonte,
        iniciais: const PreferenciasLembretesVacatio(),
        historicoInicial: fonte.disparos)));
    await tester.pump();
    expect(find.text('Preferências de lembretes'), findsOneWidget);
    expect(find.text('Sua conta'), findsOneWidget);
    expect(find.text('Push (celular)'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Salvar preferências'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Salvar preferências'));
    await tester.pumpAndSettle();
    expect(fonte.chamadas.single, 'prefs:America/Sao_Paulo:09:00:true');
    await tester.scrollUntilVisible(find.text('Histórico de disparos'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Manual de Penal'), findsOneWidget);
    expect(find.textContaining('Leitura · push'), findsOneWidget);
  });
}
