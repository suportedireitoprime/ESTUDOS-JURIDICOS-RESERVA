// Resumos Lei Seca por artigo em todos os formatos, regra
// 656: leitura paginada com cache de resumos_lei_seca_metodos,
// modelos tolerantes ao schema do piloto, navegacao lei e
// artigo em cada formato, vazio honesto, nao aplicavel com
// motivo e nenhum botao Gerar com IA na Lei Seca.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/resumos.dart';
import 'package:estudos_juridicos_flutter/resumos_lei_seca.dart';

Map<String, dynamic> linhaLeiSeca(
  String metodo,
  String numero, {
  bool aplicavel = true,
  Map<String, dynamic> conteudo = const {},
}) =>
    {
      'artigo_id': 'cp-$numero-$metodo',
      'lei_slug': 'cp',
      'numero_canonico': numero,
      'metodo': metodo,
      'titulo': 'Titulo do artigo $numero',
      'frase_guardar': 'Frase para guardar do $numero',
      'pegadinhas': ['Pegadinha do $numero'],
      'aplicavel': aplicavel,
      'motivo_nao_aplicavel':
          aplicavel ? '' : 'Artigo de vigencia, sem comparacao possivel.',
      'conteudo': conteudo,
      'versao_padrao': '1',
    };

Map<String, dynamic> conteudoDoFormato(String metodo) => switch (metodo) {
      'cornell' => {
          'texto_lei': 'Texto da lei do artigo.',
          'perguntas': ['O que o artigo manda?'],
          'anotacoes': ['Anotacao principal do artigo.'],
          'sintese': 'Sintese do artigo.',
        },
      'feynman' => {
          'texto_lei': 'Texto da lei do artigo.',
          'explique_simples': 'Explicacao simples do artigo.',
          'analogia': 'Analogia do dia a dia.',
          'exemplo': 'Exemplo concreto resolvido.',
          'lacunas': ['Onde trava e como conserta.'],
          'ensine_de_volta': ['Ensine sem olhar.'],
        },
      'sq3r' => {
          'texto_lei': 'Texto da lei do artigo.',
          'explorar': 'Visao geral antes de ler.',
          'perguntas': ['Pergunta de leitura?'],
          'leitura': ['Ponto da leitura.'],
          'recitar': ['Recite sem olhar.'],
          'revisar': ['Revise amanha.'],
        },
      'comparativas' => {
          'texto_lei': 'Texto da lei do artigo.',
          'primeira_coluna': 'Lado A',
          'segunda_coluna': 'Lado B',
          'linhas': [
            {
              'criterio': 'Efeito',
              'primeira': 'Efeito do lado A.',
              'segunda': 'Efeito do lado B.',
            },
          ],
          'conclusao': 'Conclusao da tabela.',
        },
      'fluxograma' => {
          'inicio': 'INÍCIO: fato do artigo',
          'passos': [
            {
              'pergunta': 'Aconteceu a condicao do artigo?',
              'sim': 'Segue',
              'nao': 'Para aqui',
              'resultado_sim': 'RESULTADO SIM do artigo.',
              'resultado_nao': 'RESULTADO NAO do artigo.',
            },
          ],
          'exemplo': 'Exemplo do fluxo.',
        },
      'mapas' => {
          'ramos': [
            {
              'titulo': 'Ramo principal',
              'palavra_chave': 'regra',
              'resumo': 'Resumo do ramo principal.',
              'itens': ['Item do ramo.'],
            },
          ],
        },
      'palacio' => {
          'palacio': 'Uma casa conhecida, comeco na porta.',
          'comodos': [
            {
              'nome': 'Porta de entrada',
              'imagem': 'Uma placa gigante na porta.',
              'associacao': 'A placa guarda a regra do artigo.',
            },
          ],
        },
      _ => {
          'texto_lei': 'Texto da lei do artigo.',
          'ideia_central': 'Ideia central do artigo.',
          'blocos': [
            {'titulo': 'Bloco um', 'texto': 'Texto do bloco um.'},
          ],
          'exemplo': {'titulo': 'Caso', 'texto': 'Exemplo do artigo.'},
        },
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ServicoResumosLeiSeca.limparCacheMemoria();
  });

  test('oito formatos canonicos tolerantes a apelido', () {
    expect(metodosResumosLeiSeca, [
      'conceituais',
      'cornell',
      'feynman',
      'sq3r',
      'comparativas',
      'fluxograma',
      'mapas',
      'palacio',
    ]);
    expect(metodoCanonicoLeiSeca('conceitual'), 'conceituais');
    expect(metodoCanonicoLeiSeca('tabelas comparativas'), 'comparativas');
    expect(metodoCanonicoLeiSeca('fluxogramas'), 'fluxograma');
    expect(metodoCanonicoLeiSeca('mapas_mentais'), 'mapas');
    expect(metodoCanonicoLeiSeca('palacio_da_memoria'), 'palacio');
    expect(metodoCanonicoResumo('palacio'), 'palacio');
    expect(rotuloMetodoResumo('palacio'), 'Palácio da Memória');
    expect(catalogoLeisResumosLeiSeca.length, 130);
    expect(leiResumoLeiSecaPorSlug('cp')?.nome, 'Código Penal');
    expect(leiResumoLeiSecaPorSlug('cf1824'), isNull);
    expect(leiResumoLeiSecaPorSlug('ca')?.nome, 'Código de Águas');
    expect(leiResumoLeiSecaPorSlug('cagua'), isNull);
    expect(leiResumoLeiSecaPorSlug('cf')?.sigla, 'CF/88');
  });

  test('modelo tolerante ao schema do piloto e ordenacao', () {
    final artigo = ResumoLeiSecaMetodo.deLinha({
      'artigo_id': 42,
      'lei_slug': 'CP',
      'numero_canonico': '121-A',
      'metodo': 'tabelas_comparativas',
      'titulo': 'Feminicidio',
      'frase_guardar': 'Frase curta.',
      'pegadinhas': '["Pegadinha um", "Pegadinha dois"]',
      'aplicavel': 'true',
      'conteudo': '{"texto_lei": "Texto.", "linhas": []}',
      'versao_padrao': 2,
    });
    expect(artigo.leiSlug, 'cp');
    expect(artigo.metodo, 'comparativas');
    expect(artigo.rotulo, 'Art. 121-A');
    expect(artigo.numeroInteiro, 121);
    expect(artigo.pegadinhas.length, 2);
    expect(artigo.textoLei, 'Texto.');
    final ordenados = [
      ResumoLeiSecaMetodo.deLinha(linhaLeiSeca('cornell', '10')),
      ResumoLeiSecaMetodo.deLinha(linhaLeiSeca('cornell', '2')),
      ResumoLeiSecaMetodo.deLinha(linhaLeiSeca('cornell', '121-A')),
      ResumoLeiSecaMetodo.deLinha(linhaLeiSeca('cornell', '121')),
    ]..sort(compararResumosLeiSeca);
    expect(ordenados.map((a) => a.numeroCanonico).toList(),
        ['2', '10', '121', '121-A']);
  });

  test('servico pagina o indice, usa cache e busca o artigo', () async {
    var paginas = 0;
    final servico = ServicoResumosLeiSeca(
      buscarPagina: (slug, metodo, completo, de, ate) async {
        paginas++;
        expect(slug, 'cp');
        expect(metodo, 'cornell');
        expect(completo, isFalse);
        final todas = [
          for (var i = 1; i <= 1200; i++)
            linhaLeiSeca('cornell', '$i')..remove('conteudo'),
        ];
        return todas.sublist(de, ate + 1 > todas.length ? todas.length : ate + 1);
      },
      buscarArtigo: (slug, numero, metodo) async =>
          linhaLeiSeca(metodo, numero, conteudo: conteudoDoFormato(metodo)),
    );
    final artigos = await servico.listarArtigos('cp', 'cornell');
    expect(artigos.length, 1200);
    expect(paginas, 3);
    final deNovo = await servico.listarArtigos('cp', 'cornell');
    expect(deNovo.length, 1200);
    expect(paginas, 3, reason: 'segunda leitura vem do cache');
    final artigo = await servico.carregarArtigo('cp', '1', 'cornell');
    expect(artigo?.temConteudo, isTrue);
    expect(artigo?.paraCornell()?.perguntas, ['O que o artigo manda?']);
  });

  test('cada formato casa com a folha do piloto ou a generica', () {
    for (final metodo in metodosResumosLeiSeca) {
      final artigo = ResumoLeiSecaMetodo.deLinha(
          linhaLeiSeca(metodo, '1', conteudo: conteudoDoFormato(metodo)));
      switch (metodo) {
        case 'cornell':
          expect(artigo.paraCornell(), isNotNull, reason: metodo);
        case 'feynman':
          expect(artigo.paraFeynman(), isNotNull, reason: metodo);
        case 'sq3r':
          expect(artigo.paraSq3r(), isNotNull, reason: metodo);
        case 'comparativas':
          expect(artigo.paraComparativas(), isNotNull, reason: metodo);
        case 'fluxograma':
          expect(artigo.paraFluxograma(), isNotNull, reason: metodo);
        case 'mapas':
          expect(artigo.ramosMapa(), isNotEmpty, reason: metodo);
        default:
          expect(artigo.secoesGenericas(), isNotEmpty, reason: metodo);
      }
    }
  });

  for (final metodo in metodosResumosLeiSeca) {
    testWidgets('navegacao Lei Seca abre artigo em $metodo', (tester) async {
      tester.view.physicalSize = const Size(412, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final servico = ServicoResumosLeiSeca(
        buscarPagina: (slug, m, completo, de, ate) async => [
          linhaLeiSeca(m, '1')..remove('conteudo'),
          linhaLeiSeca(m, '2', aplicavel: false)..remove('conteudo'),
        ],
        buscarArtigo: (slug, numero, m) async =>
            linhaLeiSeca(m, numero, conteudo: conteudoDoFormato(m)),
      );
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SecaoResumosLeiSeca(metodoInicial: metodo, servico: servico),
          ),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const Key('resumos-lei-seca-secao')), findsOneWidget);
      // Regra 703: sem alternancia de formatos dentro da
      // tela do metodo, cada metodo tem a sua tela.
      expect(find.byKey(Key('resumos-lei-seca-formato-$metodo')),
          findsNothing);
      await tester.tap(find.byKey(const Key('resumos-lei-seca-lei-cp')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
          find.byKey(Key('resumos-lei-seca-artigo-cp-1-cp-1-$metodo')),
          findsOneWidget);
      expect(find.textContaining('1 de 2 artigos'), findsOneWidget);
      await tester.tap(
          find.byKey(Key('resumos-lei-seca-artigo-cp-1-cp-1-$metodo')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.textContaining('Titulo do artigo 1'), findsWidgets,
          reason: metodo);
      expect(find.textContaining('Gerar com IA'), findsNothing,
          reason: metodo);
      expect(tester.takeException(), isNull, reason: metodo);
    });
  }

  testWidgets('vazio honesto e nao aplicavel com motivo, sem gerar',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vazio = ServicoResumosLeiSeca(
      buscarPagina: (slug, m, completo, de, ate) async => const [],
    );
    await tester.pumpWidget(MaterialApp(
      home: TelaArtigosResumoLeiSeca(
        lei: leiResumoLeiSecaPorSlug('cp')!,
        metodo: 'palacio',
        servico: vazio,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('resumos-lei-seca-vazio')), findsOneWidget);
    expect(find.textContaining('Nenhum resumo de Palácio da Memória'),
        findsOneWidget);
    expect(find.textContaining('Gerar com IA'), findsNothing);

    final naoAplicavel = ResumoLeiSecaMetodo.deLinha(
        linhaLeiSeca('comparativas', '2', aplicavel: false));
    await tester.pumpWidget(MaterialApp(
      home: FolhaResumoLeiSeca(resumo: naoAplicavel, leiNome: 'Código Penal'),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('resumos-lei-seca-nao-aplicavel')),
        findsOneWidget);
    expect(find.textContaining('sem comparacao possivel'), findsOneWidget);
    expect(find.textContaining('Gerar com IA'), findsNothing);
  });

  test('trava de fonte: tabela, secao na tela e sem gerar na Lei Seca', () {
    final fonte = File('lib/resumos_lei_seca.dart').readAsStringSync();
    expect(fonte, contains("'resumos_lei_seca_metodos'"));
    expect(fonte, contains('lei_slug'));
    expect(fonte, contains('numero_canonico'));
    expect(fonte, isNot(contains('Gerar com IA')));
    expect(fonte, isNot(contains('.insert(')));
    expect(fonte, isNot(contains('.upsert(')));
    final tela = File('lib/resumos_tela.dart').readAsStringSync();
    expect(tela, contains('SecaoResumosLeiSeca'));
    expect(tela, contains('regra 656'));
  });
}
