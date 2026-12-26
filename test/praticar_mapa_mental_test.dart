import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/estudar.dart';
import 'package:estudos_juridicos_flutter/estudos.dart';
import 'package:estudos_juridicos_flutter/praticar.dart';

Widget envolver(Widget tela) => MaterialApp(
      theme: ThemeData(brightness: Brightness.dark),
      home: tela,
    );

class GatewayPraticarFake extends PraticarGateway {
  List<LinhaLeiPraticarVacatio> linhas = const [];
  Map<String, ProgressoArtigoPraticar> progressoMapa = const {};
  final registros =
      <({String artigoId, String? leiId, int acertos, int total})>[];

  @override
  Future<List<LeiPraticarVacatio>> leis() async => const [];

  @override
  Future<LeiPraticarVacatio?> leiPorSlugOuId(String slug) async => null;

  @override
  Future<List<LinhaLeiPraticarVacatio>> artigos(String leiId,
          {int? inicio,
          int? fim,
          String? titulo,
          bool somenteComTexto = false}) async =>
      linhas;

  @override
  Future<Map<String, ProgressoArtigoPraticar>> progresso(
          List<String> ids) async =>
      progressoMapa;

  @override
  Future<void> registrarSessao(
      {required String artigoId,
      String? leiId,
      required int acertos,
      required int total}) async {
    registros.add(
        (artigoId: artigoId, leiId: leiId, acertos: acertos, total: total));
  }

}

class GatewayEstudosFake extends EstudosGateway {
  List<ArtigoEstudoVacatio> artigosLista = const [];
  bool liberado = true;

  @override
  Future<List<SessaoEstudoVacatio>> sessoes() async => const [];

  @override
  Future<List<EstatisticaLeiEstudoVacatio>> estatisticasLeis() async =>
      const [];

  @override
  Future<List<ArtigoEstudoVacatio>> artigos(LeiEstudoVacatio lei) async =>
      artigosLista;

  @override
  Future<bool> podeUsarMapaMental(
          LeiEstudoVacatio lei, String artigoNumero) async =>
      liberado;
}

const leiCp = LeiPraticarVacatio(id: 'cp-id', nome: 'Código Penal', slug: 'cp');

List<LinhaLeiPraticarVacatio> linhasCp() => const [
      LinhaLeiPraticarVacatio(
          id: 't1',
          numero: 'TÍTULO I',
          texto: 'TÍTULO I\nDA APLICAÇÃO DA LEI',
          ordem: 1),
      LinhaLeiPraticarVacatio(
          id: 'a1',
          numero: '1',
          texto: 'Art. 1º Não há crime sem lei anterior que o defina.',
          epigrafe: 'Anterioridade da lei',
          ordem: 2),
      LinhaLeiPraticarVacatio(
          id: 'a2',
          numero: '2',
          texto: 'Art. 2º Ninguém pode ser punido por fato posterior.',
          ordem: 3),
      LinhaLeiPraticarVacatio(
          id: 't2',
          numero: 'TÍTULO II',
          texto: 'TÍTULO II\nDO CRIME',
          ordem: 4),
      LinhaLeiPraticarVacatio(
          id: 'a3',
          numero: '13',
          texto: 'Art. 13 O resultado de que depende a existência do crime.',
          ordem: 5),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('classificacao por area igual ao praticarAreas real', () {
    test('ordem e heuristicas', () {
      expect(areaDaLeiPraticar(leiCp), 'penal');
      expect(
          areaDaLeiPraticar(const LeiPraticarVacatio(
              id: 'x', nome: 'Código de Processo Penal', slug: 'cpp')),
          'processo-penal');
      expect(
          areaDaLeiPraticar(const LeiPraticarVacatio(
              id: 'x', nome: 'Código de Processo Civil', slug: 'cpc')),
          'processo-civil');
      expect(
          areaDaLeiPraticar(const LeiPraticarVacatio(
              id: 'x',
              nome: 'Estatuto do Desarmamento',
              slug: 'estatuto-desarmamento')),
          'penal');
      expect(
          areaDaLeiPraticar(const LeiPraticarVacatio(
              id: 'x', nome: 'Lei de Drogas', slug: 'lei-drogas')),
          'penal');
      expect(
          areaDaLeiPraticar(const LeiPraticarVacatio(
              id: 'x', nome: 'Constituição Federal', slug: 'cf')),
          'constitucional');
      expect(
          areaDaLeiPraticar(
              const LeiPraticarVacatio(id: 'x', nome: 'Lei Qualquer')),
          'outras');
      expect(areasPraticarVacatio.map((a) => a.nome),
          containsAll(['Estatutos & Proteções', 'Trânsito & Transporte']));
    });

    test('leis da area usa match, outras usa classificacao', () {
      const todas = [
        leiCp,
        LeiPraticarVacatio(id: 'cc', nome: 'Código Civil', slug: 'cc'),
        LeiPraticarVacatio(id: 'z', nome: 'Lei Qualquer'),
      ];
      expect(leisDaAreaPraticar('penal', todas).map((l) => l.id), ['cp-id']);
      expect(leisDaAreaPraticar('outras', todas).map((l) => l.id), ['z']);
    });
  });

  group('estrutura da lei igual ao praticarLeiEstrutura real', () {
    test('blocos por titulo com faixa e ordem', () {
      final blocos = montarBlocosDaLeiPraticar(linhasCp());
      expect(blocos, hasLength(2));
      expect(blocos.first.titulo, 'Da aplicação da lei');
      expect(blocos.first.artigos.map((a) => a.numero), ['1', '2']);
      expect(formatarFaixaArtigosPraticar(blocos.first.artigos),
          'Art. 1 – Art. 2');
      expect(blocos.first.ordemInicio, 1);
      expect(blocos.first.ordemFim, 3);
      expect(blocos.last.titulo, 'Do crime');
    });

    test('artigo embutido em cabecalho nao some nem duplica', () {
      final blocos = montarBlocosDaLeiPraticar(const [
        LinhaLeiPraticarVacatio(
            id: 'e1',
            numero: 'TÍTULO I',
            texto: 'TÍTULO I DISPOSIÇÕES PRELIMINARES Art. 1º. Esta Lei '
                'institui o sistema nacional de políticas públicas.',
            ordem: 1),
        LinhaLeiPraticarVacatio(
            id: 'e2',
            numero: '2',
            texto: 'Art. 2º Texto do segundo.',
            ordem: 2),
      ]);
      final numeros = blocos.expand((b) => b.artigos.map((a) => a.numero));
      expect(numeros, containsAll(['1', '2']));
    });

    test('sem estrutura vira artigos da lei seca', () {
      final blocos = montarBlocosDaLeiPraticar(const [
        LinhaLeiPraticarVacatio(
            id: 'a1', numero: '1', texto: 'Art. 1º Texto.', ordem: 1),
      ]);
      expect(blocos.single.titulo, 'Artigos da lei seca');
      expect(blocos.single.tipo, 'ARTIGOS');
    });
  });

  group('progresso igual ao praticarProgress real', () {
    test('nivel, estrelas e pct', () {
      expect(estrelasDoPctPraticar(100), 3);
      expect(estrelasDoPctPraticar(70), 2);
      expect(estrelasDoPctPraticar(10), 1);
      expect(estrelasDoPctPraticar(0), 0);
      expect(nivelDoArtigoPraticar(null), NivelDominioPraticar.novo);
      expect(
          nivelDoArtigoPraticar(
              const ProgressoArtigoPraticar(acertos: 1, tentativas: 4)),
          NivelDominioPraticar.aprendiz);
      expect(
          nivelDoArtigoPraticar(
              const ProgressoArtigoPraticar(acertos: 3, tentativas: 4)),
          NivelDominioPraticar.mediano);
      expect(
          nivelDoArtigoPraticar(
              const ProgressoArtigoPraticar(estrelas: 3, tentativas: 1)),
          NivelDominioPraticar.dominante);
      final pct = calcularProgressoPctPraticar([
        'a',
        'b'
      ], {
        'a': const ProgressoArtigoPraticar(dominado: true),
      });
      expect(pct, (dominados: 1, total: 2, pct: 50));
    });
  });

  group('desafios deterministicos iguais aos utils reais', () {
    const texto = 'Art. 1º Não há crime sem lei anterior que o defina.\n'
        'I - primeira conduta descrita aqui;\n'
        'II - segunda conduta descrita aqui;\n'
        'III - terceira conduta descrita aqui.';

    test('pegadinha troca pelo oposto e vf marca o trecho', () {
      final pegadinha = gerarPegadinhaPraticar(texto, Random(3));
      expect(pegadinha, isNotNull);
      expect(pegadinha!.palavras[pegadinha.indice].adulterada, isTrue);
      expect(opostosPraticar[pegadinha.correta.trim().toLowerCase()],
          pegadinha.substituta.trim().toLowerCase());
      final trechos = gerarTrechosPegadinhaPraticar(texto);
      expect(trechos.first.rotulo, 'Caput do artigo');
      final vf = gerarItemVfPraticar(trechos.first.texto, Random(1));
      expect(vf, isNotNull);
    });

    test('segmentar, incisos e pares', () {
      expect(segmentarParaMontarPraticar(texto, 3), hasLength(4));
      expect(extrairIncisosPraticar(texto), hasLength(3));
      const longo =
          'A pena privativa de liberdade deve ser cumprida em regime fechado. '
          'O condenado pode progredir de regime após cumprir parte da pena.';
      expect(gerarParesLigarPraticar(longo), hasLength(2));
      expect(limparTextoArtigoPraticar('Texto (Redação dada pela Lei 1).'),
          'Texto.');
    });

    test('sessao de um artigo garante os modos na ordem do real', () {
      const artigo = ArtigoTrilhaPraticar(
        id: 'a1',
        numero: '1',
        texto: 'Art. 1º Não há crime sem lei anterior que o defina e sem '
            'prévia cominação legal para a conduta descrita neste artigo.\n'
            'I - primeira conduta descrita aqui com detalhes suficientes;\n'
            'II - segunda conduta descrita aqui com detalhes suficientes;\n'
            'III - terceira conduta descrita aqui com detalhes suficientes.',
      );
      final desafios = criarDesafiosPraticar([artigo], Random(7));
      expect(desafios.first.modo, ModoDesafioPraticar.monte);
      expect(desafios.map((d) => d.modo), contains(ModoDesafioPraticar.ordene));
      expect(
          desafios.map((d) => d.modo), contains(ModoDesafioPraticar.pegadinha));
      expect(desafios.map((d) => d.modo), contains(ModoDesafioPraticar.vf));
    });
  });

  group('mapa mental', () {
    test('catalogo de 138 leis sem aprender e sem estadual', () {
      expect(leisEstudoVacatio, hasLength(138));
      expect(
          leisEstudoVacatio.any((l) => l.nome.contains('Estadual')), isFalse);
      expect(leisEstudoVacatio.first.tabela, 'cf');
    });

    test('mapa monta caput, incisos e paragrafos do artigo', () {
      final mapa = montarMapaMentalArtigoVacatio(
        leiNome: 'Código Penal',
        artigo: const ArtigoEstudoVacatio(
          numero: '121',
          rotulo: 'Homicídio simples',
          caput: 'Matar alguem:',
          incisos: ['I - primeira hipotese'],
          paragrafos: ['§ 1º Se o agente comete o crime impelido.'],
        ),
      );
      expect(mapa.label, 'Art. 121');
      expect(mapa.explicacao, 'Homicídio simples');
      expect(mapa.children.map((c) => c.label),
          ['Caput', 'Incisos', 'Parágrafos']);
    });
  });

  testWidgets('praticar admin mostra hero e abre a area com contexto',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(envolver(TelaPraticarVacatio(
      verificarAdmin: () async => true,
      leisInjetadas: const [
        leiCp,
        LeiPraticarVacatio(id: 'cc', nome: 'Código Civil', slug: 'cc'),
      ],
    )));
    await tester.pumpAndSettle();
    expect(find.text('MIRE NA LEI SECA'), findsOneWidget);
    expect(find.text('Sessão aleatória'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Direito Penal'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Direito Penal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Direito Penal'));
    await tester.pumpAndSettle();
    expect(find.text('Escolha uma lei'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.text('Suas conquistas'.toUpperCase()), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Suas conquistas'.toUpperCase()), findsOneWidget);
    expect(find.text('Nível: Aprendiz'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Código Penal'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Código Penal'), findsOneWidget);
    expect(find.text('Código Civil'), findsNothing);
  });

  testWidgets('area favorita lei na chave leis_favoritas_v1', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(envolver(const TelaPraticarAreaVacatio(
      areaSlug: 'penal',
      leisInjetadas: [leiCp],
    )));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byIcon(Icons.star_border), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byIcon(Icons.star_border));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(await lerFavoritosLeisPraticar(), {'cp-id'});
  });

  testWidgets('lei mostra trilha, lista e detalhe do bloco com sessao',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final gateway = GatewayPraticarFake()..linhas = linhasCp();
    ({
      LeiPraticarVacatio lei,
      String? bloco,
      int? inicio,
      int? fim,
      String? artigoId
    })? sessao;
    await tester.pumpWidget(envolver(TelaPraticarLeiVacatio(
      leiSlug: 'cp',
      leiInjetada: leiCp,
      gateway: gateway,
      progressoInjetado: const {
        'a1': ProgressoArtigoPraticar(
            acertos: 3, tentativas: 3, dominado: true, estrelas: 3),
      },
      onSessao: ({required lei, bloco, inicio, fim, artigoId}) {
        sessao = (
          lei: lei,
          bloco: bloco,
          inicio: inicio,
          fim: fim,
          artigoId: artigoId
        );
      },
    )));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 blocos · 3 artigos'), findsOneWidget);
    expect(find.text('Da aplicação da lei'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.text('Toque num artigo pra começar a prática'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Toque num artigo pra começar a prática'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Lista'), -200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lista'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Art. 1 – Art. 2'), findsOneWidget);
    await tester.tap(find.text('Da aplicação da lei'));
    await tester.pumpAndSettle();
    expect(find.text('Seu nível'.toUpperCase()), findsOneWidget);
    expect(find.text('Você domina'.toUpperCase()), findsOneWidget);
    await tester.tap(find.text('Começar prática'));
    await tester.pumpAndSettle();
    expect(sessao?.lei.nome, 'Código Penal');
    expect(sessao?.bloco, 'Da aplicação da lei');
    expect(sessao?.inicio, 1);
    expect(sessao?.fim, 3);
  });

  testWidgets('sessao de um artigo conclui e registra progresso',
      (tester) async {
    final gateway = GatewayPraticarFake();
    const artigo = ArtigoTrilhaPraticar(
      id: 'a1',
      numero: '1',
      texto: 'Art. 1º Regra um.\nParte dois aqui.\nParte tres aqui.',
    );
    await tester.pumpWidget(envolver(TelaPraticarSessaoVacatio(
      leiSlug: 'cp',
      leiInjetada: leiCp,
      artigosInjetados: const [artigo],
      artigoIdFoco: 'a1',
      bloco: 'Da aplicação da lei',
      gateway: gateway,
      random: Random(2),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Monte o artigo'), findsNWidgets(2));
    expect(find.text('CÓDIGO PENAL'), findsOneWidget);
    for (final trecho in const [
      'Art. 1º Regra um.',
      'Parte dois aqui.',
      'Parte tres aqui.',
    ]) {
      await tester.ensureVisible(find.text(trecho).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(trecho).last);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('Conferir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conferir'));
    await tester.pumpAndSettle();
    expect(find.text('Ordem correta!'), findsOneWidget);
    await tester.ensureVisible(find.text('Próximo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Próximo'));
    await tester.pumpAndSettle();
    expect(find.text('Sessão concluída'), findsOneWidget);
    expect(gateway.registros.single.artigoId, 'a1');
    expect(gateway.registros.single.leiId, 'cp-id');
    expect(gateway.registros.single.acertos, 1);
  });

  testWidgets('estudos hub mostra meta, semana e modulos reais',
      (tester) async {
    final agora = DateTime(2026, 12, 17, 10);
    await tester.pumpWidget(envolver(TelaEstudosVacatio(
      agora: agora,
      sessoesInjetadas: [
        SessaoEstudoVacatio(
          tabelaNome: 'CP_CODIGO_PENAL',
          artigoNumero: '121',
          mode: 'questoes',
          total: 10,
          correct: 4,
          createdAt: agora,
        ),
        SessaoEstudoVacatio(
          tabelaNome: 'CP_CODIGO_PENAL',
          artigoNumero: '121',
          mode: 'questoes',
          total: 10,
          correct: 4,
          createdAt: agora.subtract(const Duration(days: 1)),
        ),
        SessaoEstudoVacatio(
          tabelaNome: 'CP_CODIGO_PENAL',
          artigoNumero: '121',
          mode: 'questoes',
          total: 10,
          correct: 4,
          createdAt: agora.subtract(const Duration(days: 2)),
        ),
      ],
      estatisticasInjetadas: const [
        EstatisticaLeiEstudoVacatio(
            tabela: 'CP_CODIGO_PENAL',
            nome: 'Código Penal',
            pct: 40,
            total: 30,
            correct: 12,
            sessions: 3),
      ],
    )));
    await tester.pumpAndSettle();
    expect(find.text('Sua central OAB · 3 dias de sequência'), findsOneWidget);
    expect(find.text('Meta diária'), findsOneWidget);
    expect(find.text('1/5 atividades'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Praticar agora'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Resumos Jurídicos'), findsOneWidget);
    expect(find.text('Em breve'), findsNWidgets(2));
    await tester.scrollUntilVisible(find.text('Precisa revisar'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Art. 121'), findsOneWidget);
  });

  testWidgets('mapa mental pelo menu estudar ate a arvore do artigo',
      (tester) async {
    final gateway = GatewayEstudosFake()
      ..artigosLista = const [
        ArtigoEstudoVacatio(
          numero: '121',
          rotulo: 'Homicídio simples',
          caput: 'Matar alguem:',
          incisos: ['I - primeira hipotese'],
          paragrafos: ['§ 1º Se o agente comete o crime impelido.'],
        ),
      ];
    await tester.pumpWidget(envolver(TelaEstudarVacatio(
      verificarAdmin: () async => false,
      estudosGateway: gateway,
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mapa Mental'));
    await tester.pumpAndSettle();
    expect(
        find.text('Escolha a lei para gerar o mapa mental:'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Código Penal'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Código Penal'));
    await tester.pumpAndSettle();
    expect(find.text('Art. 121'), findsOneWidget);
    await tester.tap(find.text('Art. 121'));
    await tester.pumpAndSettle();
    expect(find.text('Caput'), findsOneWidget);
    expect(find.text('Incisos'), findsOneWidget);
    expect(find.text('Parágrafos'), findsOneWidget);
    expect(find.text('Homicídio simples'), findsOneWidget);
  });

  testWidgets('mapa mental bloqueado abre o gate premium', (tester) async {
    final gateway = GatewayEstudosFake()
      ..liberado = false
      ..artigosLista = const [
        ArtigoEstudoVacatio(numero: '121', caput: 'Matar alguem:'),
      ];
    await tester.pumpWidget(envolver(TelaSelecionarArtigoMapaMentalVacatio(
      lei: const LeiEstudoVacatio(
          id: 'cp',
          nome: 'Código Penal',
          sigla: 'CP',
          tabela: 'CP_CODIGO_PENAL'),
      gateway: gateway,
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Art. 121'));
    await tester.pumpAndSettle();
    expect(find.text('Mapas Mentais com IA'), findsOneWidget);
    expect(find.text('Ver planos'), findsOneWidget);
  });

  testWidgets('telas novas sem overflow no celular 411x844', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(411, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(envolver(const TelaPraticarAreaVacatio(
      areaSlug: 'penal',
      leisInjetadas: [leiCp],
    )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final gateway = GatewayPraticarFake()..linhas = linhasCp();
    await tester.pumpWidget(envolver(TelaPraticarLeiVacatio(
      leiSlug: 'cp',
      leiInjetada: leiCp,
      gateway: gateway,
      progressoInjetado: const {},
    )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(envolver(const TelaMapaMentalVacatio(
      lei: LeiEstudoVacatio(
          id: 'cp',
          nome: 'Código Penal',
          sigla: 'CP',
          tabela: 'CP_CODIGO_PENAL'),
      artigo: ArtigoEstudoVacatio(
        numero: '121',
        rotulo: 'Homicídio simples',
        caput: 'Matar alguem:',
        incisos: ['I - primeira hipotese'],
        paragrafos: ['§ 1º Se o agente comete o crime impelido.'],
      ),
    )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
