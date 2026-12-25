// Testes da parte Radar completo: uma tela por rota do real
// (/radares, /radar, /radar-legislativo, /radar-360,
// /radar/deputados, /radar/votacoes, /radar/rankings,
// /radar/proposicoes, /radar/deputado/:id e /radar/pl/:id),
// com carregadores falsos, sem rede e sem Supabase.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/radar.dart';

const _proposicaoCamara = ProposicaoTramitandoRadar(
  id: 'camara-1',
  idOriginal: '1',
  casa: CasaRadar.camara,
  siglaTipo: 'PL',
  numero: '5539',
  ano: '2026',
  codigoIdentificacao: 'PL 5539/2026',
  ementa: 'Altera o Código Penal para agravar a pena de furto.',
  autorNome: 'Dep. Maria Silva',
  autorCargo: 'Deputado(a) Federal',
  situacao: 'Aguardando parecer',
  orgao: 'CCJC',
  urlInteiroTeor: 'https://example.com/inteiro-teor',
  alteraLegislacao: true,
  leiAlvo: 'Código Penal (CP)',
);

const _proposicaoSenado = ProposicaoTramitandoRadar(
  id: 'senado-2',
  idOriginal: '2',
  casa: CasaRadar.senado,
  siglaTipo: 'PEC',
  numero: '10',
  ano: '2026',
  codigoIdentificacao: 'PEC 10/2026',
  ementa: 'Altera a Constituição Federal para dispor sobre o tema.',
  autorNome: 'Senador João Souza (PT/SP)',
  autorPartido: 'PT',
  autorUf: 'SP',
  autorCargo: 'Senador(a) Federal',
  situacao: 'Em tramitação no Senado',
  orgao: 'Senado Federal',
  alteraLegislacao: true,
  leiAlvo: 'Constituição Federal (CF/88)',
);

Future<void> _montar(WidgetTester tester, Widget tela) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: tela));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _tocar(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  group('logica pura do real', () {
    test('extrairLeiAlterada reconhece codigo, lei conhecida e generico', () {
      expect(
        extrairLeiAlteradaRadar('Altera o Código Penal para agravar a pena.'),
        (true, 'Código Penal (CP)'),
      );
      expect(
        extrairLeiAlteradaRadar('Altera a Lei nº 11.340 para ampliar a rede.'),
        (true, 'Lei Maria da Penha'),
      );
      expect(
        extrairLeiAlteradaRadar('Institui o dia nacional do tema.'),
        (false, ''),
      );
      expect(
        extrairLeiAlteradaRadar('Altera a Lei nº 99.999 para ajustar prazos.'),
        (true, 'Lei nº 99.999'),
      );
    });

    test('categoria e filtros do Radar Legislativo', () {
      expect(categoriaProposicaoRadar(_proposicaoCamara),
          CategoriaNormaRadar.codigos);
      expect(categoriaProposicaoRadar(_proposicaoSenado),
          CategoriaNormaRadar.constituicao);
      const itens = [_proposicaoCamara, _proposicaoSenado];
      expect(
        filtrarTramitandoRadar(itens, casa: CasaRadar.senado).single.id,
        'senado-2',
      );
      expect(filtrarTramitandoRadar(itens, tipo: 'PL').single.id, 'camara-1');
      expect(
        filtrarTramitandoRadar(itens, busca: 'maria').single.id,
        'camara-1',
      );
      expect(
        filtrarTramitandoRadar(itens,
                categoria: CategoriaNormaRadar.constituicao)
            .single
            .id,
        'senado-2',
      );
      expect(
        filtrarTramitandoRadar(itens, apenasAlteracao: true),
        hasLength(2),
      );
    });

    test('ranking ordena proposicoes e presenca desc, despesas asc', () {
      const itens = [
        RankingRadar(
            deputadoId: '1',
            nome: 'A',
            totalProposicoes: 5,
            presencaPercentual: 80,
            totalDespesas: 900),
        RankingRadar(
            deputadoId: '2',
            nome: 'B',
            totalProposicoes: 9,
            presencaPercentual: 95,
            totalDespesas: 100),
      ];
      expect(
        ordenarRankingRadar(itens, CriterioRankingRadar.proposicoes).first.nome,
        'B',
      );
      expect(
        ordenarRankingRadar(itens, CriterioRankingRadar.despesas).first.nome,
        'B',
      );
      expect(CriterioRankingRadar.presenca.formatar(95.4), '95%');
      expect(CriterioRankingRadar.despesas.formatar(1234567), 'R\$ 1.234.567');
    });

    test('resenha: dias, filtro por data e tipo, data longa', () {
      final centro = DateTime(2026, 12, 17);
      final dias = diasResenhaRadar(centro);
      expect(dias, hasLength(7));
      expect(chaveDataRadar(dias.first), '2026-12-17');
      expect(chaveDataRadar(dias.last), '2026-12-11');
      const itens = [
        ResenhaRadar(
            id: '1',
            tipoAto: 'Lei',
            numeroAto: 'Lei nº 1',
            dataDou: '2026-12-17'),
        ResenhaRadar(
            id: '2',
            tipoAto: 'Decreto',
            numeroAto: 'Decreto nº 2',
            dataDou: '2026-12-17'),
        ResenhaRadar(
            id: '3',
            tipoAto: 'Lei',
            numeroAto: 'Lei nº 3',
            dataDou: '2026-12-16'),
      ];
      expect(filtrarResenhaRadar(itens, centro, 'Todos'), hasLength(2));
      expect(filtrarResenhaRadar(itens, centro, 'Lei').single.id, '1');
      expect(dataMaisRecenteResenhaRadar(itens), centro);
      expect(dataLongaRadar(centro), 'Quinta-Feira, 17 de Dezembro de 2026');
    });

    test('despesas agrupam por mes e categoria, moeda pt-BR', () {
      const despesas = [
        DespesaRadar(mes: 1, tipoDespesa: 'Passagens', valorLiquido: 100),
        DespesaRadar(mes: 1, tipoDespesa: 'Combustível', valorLiquido: 50),
        DespesaRadar(mes: 3, tipoDespesa: 'Passagens', valorLiquido: 200),
      ];
      expect(gastosPorMesRadar(despesas), [('Jan', 150.0), ('Mar', 200.0)]);
      expect(gastosPorCategoriaRadar(despesas).first, ('Passagens', 300.0));
      expect(formatarMoedaRadar(1234.5), 'R\$ 1.234,50');
      expect(dataBrRadar('2026-12-17T10:00:00'), '17/12/2026');
      expect(limparHtmlRadar('<p>Texto<br>integral</p>'), 'Texto\nintegral');
    });

    test('mapeamentos do Supabase e da API', () {
      final deputado = DeputadoRadar.deSupabase(const {
        'id': 7,
        'nome': 'Maria Silva',
        'sigla_partido': 'PT',
        'sigla_uf': 'SP',
        'foto_url': 'https://example.com/foto.jpg',
        'email': 'dep@example.com',
      });
      expect(deputado.id, '7');
      expect(deputado.partido, 'PT');
      final proposicao = ProposicaoRadar.deSupabase(const {
        'id_externo': '99',
        'sigla_tipo': 'PLP',
        'numero': 12,
        'ano': 2026,
        'ementa': 'Ementa do projeto.',
      });
      expect(proposicao.rotulo, 'PLP 12/2026');
      final votacao = VotacaoRadar.deApi(const {
        'id': 'v1',
        'descricao': 'Votação do requerimento',
        'aprovacao': 1,
        'dataHoraRegistro': '2026-12-17T10:00:00',
      });
      expect(votacao.resultado, 'Aprovado');
    });
  });

  testWidgets('/radares capa, bullets e CTA do real', (tester) async {
    var abriu = false;
    var abriuResenha = false;
    // Fonte real do aplicativo: sem ela o teste mede o texto na
    // fonte quadrada de teste, bem mais larga que a Plus Jakarta
    // Sans da tela, e o botao da Resenha estoura so na metrica.
    final fonte = FontLoader('PlusJakartaSans')
      ..addFont(rootBundle.load('assets/fonts/plus-jakarta-sans.ttf'));
    await fonte.load();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'PlusJakartaSans'),
        home: TelaRadares(
          onAbrirRadar360: () => abriu = true,
          onAbrirResenha: () => abriuResenha = true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    expect(find.text('Radares'), findsOneWidget);
    expect(find.text('Panorama legislativo em tempo real'), findsOneWidget);
    expect(find.text('Radar 360'), findsOneWidget);
    expect(find.text('PROJETOS EM TRAMITAÇÃO'), findsOneWidget);
    expect(find.text('Abrir Radar 360'), findsOneWidget);
    expect(find.text('Resenha Diária do DOU'), findsOneWidget);
    await _tocar(tester, find.text('Abrir Radar 360'));
    expect(abriu, isTrue);
    await _tocar(tester, find.byKey(const Key('radares-resenha-diaria')));
    expect(abriuResenha, isTrue);
    // A fonte carregada avisa a troca pelo relogio real e agenda
    // um callback de relayout: drenar a mensagem e o quadro
    // antes do fim, senao ele sobra apos o dispose da arvore.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('/radar lista, filtros e modal de tramitacao', (tester) async {
    await _montar(
      tester,
      TelaRadarLegislativo(
        carregar: (_) async => const [_proposicaoCamara, _proposicaoSenado],
        carregarHistorico: (_) async => const [
          PassoTramitacaoRadar(
            dataHora: '2026-12-17T10:00:00',
            siglaOrgao: 'CCJC',
            descricao: 'Aguardando parecer do relator',
            despacho: 'Designado relator.',
          ),
        ],
      ),
    );
    expect(find.text('Radar 360'), findsOneWidget);
    expect(find.text('Projetos em tramitação no Congresso Nacional'),
        findsOneWidget);
    expect(find.text('PL 5539/2026'), findsOneWidget);
    expect(find.text('PEC 10/2026'), findsOneWidget);
    expect(find.text('Código Penal (CP)'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await _tocar(tester, find.text('Senado Federal').first);
    await tester.pump();
    expect(find.text('PL 5539/2026'), findsNothing);
    expect(find.text('PEC 10/2026'), findsOneWidget);

    await _tocar(tester, find.text('Congresso (Todas)'));
    await tester.pump();
    await _tocar(tester, find.text('PL 5539/2026'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('EMENTA OFICIAL'), findsOneWidget);
    expect(find.text('PARLAMENTAR AUTOR'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.text('Aguardando parecer do relator'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.pump();
    expect(find.text('Aguardando parecer do relator'), findsOneWidget);
    expect(find.text('Abrir Inteiro Teor Oficial'), findsOneWidget);
    expect(find.text('Fechar'), findsOneWidget);
  });

  testWidgets('/radar-360 resenha por dia e detalhe com abas', (tester) async {
    const item = ResenhaRadar(
      id: '1',
      tipoAto: 'Lei',
      numeroAto: 'Lei nº 15.000, de 17 de dezembro de 2026',
      ementa: 'Altera a legislação vigente para dispor sobre o tema.',
      url: 'https://www.planalto.gov.br/lei-15000',
      dataPublicacao: '2026-12-17',
      dataDou: '2026-12-17',
      textoCompleto:
          'Art. 1º Esta Lei altera a legislação vigente.\n\nArt. 2º Esta Lei entra em vigor na data de sua publicação.',
    );
    await _montar(
      tester,
      TelaRadar360(
        carregar: () async => const [item],
        gerarExplicacao: (_) async => 'Explicação gerada do ato.',
      ),
    );
    expect(find.text('Radar Jurídico'), findsOneWidget);
    expect(find.text('Leis novas do Diário Oficial'), findsOneWidget);
    expect(find.text('1 ato'), findsOneWidget);
    expect(find.text(item.numeroAto), findsOneWidget);

    await _tocar(tester, find.text(item.numeroAto));
    await tester.pump();
    expect(find.text('Presidência da República'), findsOneWidget);
    expect(find.text('Lei'), findsWidgets);
    expect(find.text('Explicação'), findsOneWidget);
    expect(find.text('Ver texto oficial'), findsOneWidget);

    await _tocar(tester, find.text('Explicação'));
    await tester.pump();
    expect(find.text('Explicação didática com IA'), findsOneWidget);
    await _tocar(tester, find.text('Gerar explicação'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Explicação gerada do ato.'), findsOneWidget);
  });

  testWidgets('/radar-360 erro de carga nao vira semana vazia',
      (tester) async {
    var tentativas = 0;
    await _montar(
      tester,
      TelaRadar360(
        carregar: () async {
          tentativas++;
          if (tentativas == 1) throw StateError('servidor fora');
          return const [
            ResenhaRadar(
              id: 'semana',
              tipoAto: 'Lei',
              numeroAto: 'Lei nº 15.587, de 15.12.2026',
              ementa: 'Ato da semana conferida.',
              dataPublicacao: '2026-12-15',
              dataDou: '2026-12-16',
            ),
          ];
        },
      ),
    );
    expect(find.text('Não foi possível carregar o Radar Jurídico agora.'),
        findsOneWidget);
    expect(find.text('Nenhuma publicação nesta data.'), findsNothing);
    expect(find.text('Tentar de novo'), findsOneWidget);
    await _tocar(tester, find.text('Tentar de novo'));
    await tester.pump();
    expect(tentativas, 2);
    expect(find.text('Lei nº 15.587, de 15.12.2026'), findsOneWidget);
  });

  testWidgets('/radar/deputados lista, busca e detalhe interno',
      (tester) async {
    await _montar(
      tester,
      TelaRadarDeputados(
        carregar: (busca, uf) async => const [
          DeputadoRadar(
              id: '7',
              nome: 'Maria Silva',
              partido: 'PT',
              uf: 'SP',
              email: 'dep@example.com'),
        ],
        carregarDetalhe: (_) async => const DeputadoDetalheRadar(
          nomeCivil: 'Maria Silva Santos',
          escolaridade: 'Superior Completo',
          municipioNascimento: 'São Paulo',
          ufNascimento: 'SP',
        ),
        carregarDespesas: (_, __) async => const [
          DespesaRadar(
              tipoDespesa: 'Passagens aéreas',
              dataDocumento: '2026-12-01',
              valorDocumento: 1200),
        ],
      ),
    );
    expect(find.text('Deputados Federais'), findsOneWidget);
    expect(find.text('513 deputados em exercício'), findsOneWidget);
    expect(find.text('Maria Silva'), findsOneWidget);
    await _tocar(tester, find.text('Maria Silva'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Maria Silva Santos'), findsOneWidget);
    expect(find.text('Despesas Recentes'), findsOneWidget);
    expect(find.text('Total: R\$ 1.200,00'), findsOneWidget);
  });

  testWidgets('/radar/votacoes lista e votos nominais', (tester) async {
    await _montar(
      tester,
      TelaRadarVotacoes(
        carregar: () async => const [
          VotacaoRadar(
              idExterno: 'v1',
              descricao: 'Votação do requerimento de urgência',
              resultado: 'Aprovado',
              data: '2026-12-17T10:00:00'),
        ],
        carregarVotos: (_) async => const [
          VotoRadar(nome: 'Maria Silva', tipoVoto: 'Sim'),
          VotoRadar(nome: 'João Souza', tipoVoto: 'Não'),
        ],
      ),
    );
    expect(find.text('Votações'), findsOneWidget);
    expect(find.text('Aprovado'), findsOneWidget);
    await _tocar(tester, find.text('Votação do requerimento de urgência'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('1 Sim'), findsOneWidget);
    expect(find.text('1 Não'), findsOneWidget);
    expect(find.text('Maria Silva'), findsOneWidget);
  });

  testWidgets('/radar/rankings criterios e lista com trofeu', (tester) async {
    await _montar(
      tester,
      TelaRadarRankings(
        carregar: (criterio) async => const [
          RankingRadar(
              deputadoId: '7',
              nome: 'Maria Silva',
              partido: 'PT',
              uf: 'SP',
              totalProposicoes: 42,
              presencaPercentual: 98,
              totalDespesas: 1000),
        ],
      ),
    );
    expect(find.text('Rankings'), findsOneWidget);
    expect(find.text('Desempenho dos deputados federais'), findsOneWidget);
    expect(find.text('Proposições'), findsOneWidget);
    expect(find.text('Presença'), findsOneWidget);
    expect(find.text('Despesas'), findsOneWidget);
    expect(find.text('Maria Silva'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    await _tocar(tester, find.text('Despesas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('R\$ 1.000'), findsOneWidget);
  });

  testWidgets('/radar/rankings vazio igual ao real', (tester) async {
    await _montar(tester, TelaRadarRankings(carregar: (_) async => const []));
    expect(find.text('O ranking ainda não foi processado. Volte mais tarde.'),
        findsOneWidget);
  });

  testWidgets('/radar/proposicoes lista, busca e carregar mais',
      (tester) async {
    await _montar(
      tester,
      TelaRadarProposicoes(
        carregar: (pagina) async => [
          ProposicaoRadar(
              idExterno: '$pagina',
              siglaTipo: 'PL',
              numero: '$pagina',
              ano: '2026',
              ementa: 'Ementa da página $pagina.'),
        ],
      ),
    );
    expect(find.text('Projetos de Lei'), findsOneWidget);
    expect(find.text('PL 1/2026'), findsOneWidget);
    expect(find.text('Carregar mais'), findsOneWidget);
    await _tocar(tester, find.text('Carregar mais'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('PL 2/2026'), findsOneWidget);
  });

  testWidgets('/radar/deputado/:id total, graficos e despesas', (tester) async {
    await _montar(
      tester,
      TelaRadarDeputadoDetalhe(
        id: '7',
        carregarDetalhe: (_) async => const DeputadoDetalheRadar(
          nome: 'Maria Silva',
          partido: 'PT',
          uf: 'SP',
          email: 'dep@example.com',
        ),
        carregarDespesas: (_, ano) async => const [
          DespesaRadar(
              ano: 2026,
              mes: 12,
              tipoDespesa: 'Passagens aéreas',
              valorLiquido: 1200,
              nomeFornecedor: 'Companhia Aérea',
              dataDocumento: '2026-12-01',
              urlDocumento: 'https://example.com/doc'),
        ],
      ),
    );
    expect(find.text('Maria Silva'), findsWidgets);
    expect(find.text('TOTAL GASTO'), findsOneWidget);
    expect(find.text('R\$ 1.200,00'), findsWidgets);
    expect(find.text('Gastos por Mês'), findsOneWidget);
    expect(find.text('Por Categoria'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Despesas Detalhadas'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('1 registros'), findsOneWidget);
    expect(find.text('Ver documento'), findsOneWidget);
  });

  testWidgets('/radar/pl/:id ementa, situacao e historico', (tester) async {
    await _montar(
      tester,
      TelaRadarPLDetalhe(
        id: '99',
        carregarDetalhe: (_) async => const PLDetalheRadar(
          siglaTipo: 'PL',
          numero: '99',
          ano: '2026',
          ementa: 'Altera a legislação vigente.',
          status: 'Aguardando parecer',
          tramitacao: 'Designado relator',
          orgao: 'CCJC',
          dataApresentacao: '2026-12-01T10:00:00',
          urlInteiroTeor: 'https://example.com/inteiro-teor',
        ),
        carregarTramitacoes: (_) async => const [
          PassoTramitacaoRadar(
              dataHora: '2026-12-01T10:00:00',
              siglaOrgao: 'MESA',
              descricao: 'Apresentação do projeto'),
          PassoTramitacaoRadar(
              dataHora: '2026-12-10T10:00:00',
              siglaOrgao: 'CCJC',
              descricao: 'Designado relator',
              despacho: 'Ao relator para parecer.'),
        ],
      ),
    );
    expect(find.text('PL 99/2026'), findsOneWidget);
    expect(find.text('Radar Legislativo'), findsOneWidget);
    expect(find.text('EMENTA'), findsOneWidget);
    expect(find.text('Aguardando parecer'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Ver inteiro teor'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('HISTÓRICO DE TRAMITAÇÃO'), findsOneWidget);
    expect(find.text('Designado relator'), findsWidgets);
  });

  testWidgets('/radar/pl/:id offline igual ao real', (tester) async {
    await _montar(tester, const TelaRadarPLDetalhe(id: '99', offline: true));
    expect(
      find.text(
          'O Radar Legislativo só funciona com internet. Reconecte para ver este projeto.'),
      findsOneWidget,
    );
  });
}
