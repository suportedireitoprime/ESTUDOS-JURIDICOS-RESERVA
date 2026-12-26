// Modo Offline: download real em disco, validacao, espaco medido,
// limpeza que apaga arquivo e registro, capas e leitura nativa, e as
// telas iguais ao real com servico fake.
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/offline.dart';
import 'package:estudos_juridicos_flutter/offline_downloads.dart';
import 'package:estudos_juridicos_flutter/offline_store_io.dart';

final _mp3 = <int>[0x49, 0x44, 0x33, ...List.filled(200, 7)];
final _pdf = utf8.encode('%PDF-1.7\nconteudo do livro\n%%EOF');
final _webp = <int>[
  ...'RIFF'.codeUnits,
  16,
  0,
  0,
  0,
  ...'WEBP'.codeUnits,
  ...List.filled(40, 3),
];
final _png = <int>[0x89, 0x50, 0x4E, 0x47, ...List.filled(40, 5)];

class FonteFake extends FonteOfflineVacatio {
  @override
  Future<Map<String, int>> contagensNarracoes() async =>
      {'CP_CODIGO_PENAL': 2, 'cf': 1};

  @override
  Future<List<NarracaoOfflineVacatio>> narracoesDaLei(
          String tabelaNome) async =>
      [
        const NarracaoOfflineVacatio(
          id: 'n1',
          tabelaNome: 'CP_CODIGO_PENAL',
          artigoNumero: '121',
          tituloArtigo: 'Homicídio simples',
          audioUrl: 'https://exemplo.test/cp-121.mp3',
        ),
        const NarracaoOfflineVacatio(
          id: 'n2',
          tabelaNome: 'CP_CODIGO_PENAL',
          artigoNumero: '155',
          tituloArtigo: 'Furto',
          audioUrl: 'https://exemplo.test/cp-155.mp3',
        ),
      ];

  @override
  Future<List<String>> tabelasSugeridas() async => ['CP_CODIGO_PENAL'];

  @override
  Future<List<String>> urlsCapas() async =>
      ['https://exemplo.test/capa1.webp', 'https://exemplo.test/capa2.webp'];

  @override
  Future<List<(String, String)>> alvosLeituraNativa() async =>
      [('biblioteca_classicos', '7'), ('biblioteca_classicos', '8')];

  @override
  Future<Map<String, dynamic>?> leituraNativa(String tabela, String id) async {
    if (id != '7') return null;
    return {
      'conteudo_md_refinado':
          '# Livro\n\n![figura](https://exemplo.test/figura.png)\n\nTexto.',
      'sumario_json': [
        {'titulo': 'Capítulo 1'}
      ],
      'total_paginas': 10,
      'status': 'pronto',
      'refino_status': 'pronto',
    };
  }
}

http.Client clienteFake() => MockClient((request) async {
      final caminho = request.url.path;
      if (caminho.contains('html')) {
        return http.Response('<html>erro</html>', 200,
            headers: {'content-type': 'text/html'});
      }
      if (caminho.endsWith('.mp3')) {
        return http.Response.bytes(_mp3, 200,
            headers: {'content-type': 'audio/mpeg'});
      }
      if (caminho.endsWith('.pdf')) {
        return http.Response.bytes(_pdf, 200,
            headers: {'content-type': 'application/pdf'});
      }
      if (caminho.endsWith('.webp')) {
        return http.Response.bytes(_webp, 200,
            headers: {'content-type': 'image/webp'});
      }
      if (caminho.endsWith('.png')) {
        return http.Response.bytes(_png, 200,
            headers: {'content-type': 'image/png'});
      }
      return http.Response('nao achei', 404);
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory pasta;
  late ServicoDownloadsOfflineVacatio servico;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    pasta = await Directory.systemTemp.createTemp('vacatio-offline-teste');
    servico = ServicoDownloadsOfflineVacatio(
      armazenamento: ArmazenamentoOfflineDisco(raiz: pasta),
      cliente: clienteFake(),
      fonte: FonteFake(),
      espacoLivreBytes: () async => 1000000,
    );
  });

  tearDown(() async {
    if (await pasta.exists()) await pasta.delete(recursive: true);
  });

  group('download real em disco', () {
    test('narracao grava arquivo, registra, mede e remove', () async {
      final item = await servico.baixarNarracao(
        const NarracaoOfflineVacatio(
          id: 'n1',
          tabelaNome: 'CP_CODIGO_PENAL',
          artigoNumero: '121',
          audioUrl: 'https://exemplo.test/cp-121.mp3',
        ),
        leiNome: 'Código Penal',
      );
      expect(item.bytes, _mp3.length);
      final caminho = await servico.caminhoLocalPorUrl(item.urlOrigem!);
      expect(caminho, isNotNull);
      expect(await File(caminho!).length(), _mp3.length);
      expect(await servico.artigosBaixados('CP_CODIGO_PENAL'), {'121'});
      expect(await servico.baixadosPorTabela(), {'CP_CODIGO_PENAL': 1});

      final stats = await servico.estatisticas();
      expect(stats.audios, hasLength(1));
      expect(stats.bytesAudios, _mp3.length);
      expect(stats.usoBytes, _mp3.length);
      expect(stats.quotaBytes, _mp3.length + 1000000);

      // Baixar de novo nao baixa de novo, devolve o item existente.
      final deNovo = await servico.baixarNarracao(
        const NarracaoOfflineVacatio(
          id: 'n1',
          tabelaNome: 'CP_CODIGO_PENAL',
          artigoNumero: '121',
          audioUrl: 'https://exemplo.test/cp-121.mp3',
        ),
        leiNome: 'Código Penal',
      );
      expect(deNovo.id, item.id);

      await servico.remover(item.id);
      expect(await File(caminho).exists(), isFalse);
      expect(await servico.itens(), isEmpty);
    });

    test('falha HTTP e HTML nao registram nem deixam arquivo', () async {
      await expectLater(
        servico.baixarAudio(
            id: 'a1', titulo: 'Sumiu', url: 'https://exemplo.test/sumiu'),
        throwsA(isA<DownloadOfflineException>()),
      );
      await expectLater(
        servico.baixarAudio(
            id: 'a2',
            titulo: 'Pagina de erro',
            url: 'https://exemplo.test/html.mp3'),
        throwsA(isA<DownloadOfflineException>()),
      );
      expect(await servico.itens(), isEmpty);
      final arquivos = await pasta
          .list(recursive: true)
          .where((e) => e is File)
          .length;
      expect(arquivos, 0);
    });

    test('pdf valido baixa, pdf falso nao, limpar pdfs apaga tudo', () async {
      final item = await servico.baixarPdf(
          titulo: 'Livro Teste', url: 'https://exemplo.test/livro.pdf');
      expect(item.bytes, _pdf.length);
      expect(
          await servico.pdfBaixado('https://exemplo.test/livro.pdf'), isTrue);
      await expectLater(
        servico.baixarPdf(
            titulo: 'Falso', url: 'https://exemplo.test/html.pdf'),
        throwsA(isA<DownloadOfflineException>()),
      );
      await servico.limparPdfs();
      expect(await servico.itens(), isEmpty);
      expect(
          await Directory('${pasta.path}/biblioteca-pdfs').exists(), isFalse);
    });

    test('registro antigo sem arquivo e descartado, sem fingir', () async {
      SharedPreferences.setMockInitialValues({
        'offline_itens_v1': jsonEncode([
          {
            'id': 'audio-velho',
            'titulo': 'Narração antiga',
            'tipo': 'audio',
            'bytes': 9999,
          }
        ]),
      });
      expect(await servico.itens(), isEmpty);
      final stats = await servico.estatisticas();
      expect(stats.usoBytes, 0);
    });

    test('limpar audios mantem pdfs', () async {
      await servico.baixarAudio(
          id: 'audioaula-1',
          titulo: 'Aula',
          url: 'https://exemplo.test/aula.mp3');
      await servico.baixarPdf(
          titulo: 'Livro', url: 'https://exemplo.test/livro.pdf');
      await servico.limparAudios();
      final itens = await servico.itens();
      expect(itens, hasLength(1));
      expect(itens.single.tipo, 'pdf');
    });
  });

  group('capas e leitura nativa', () {
    test('capas baixam, indice aponta para arquivo e limpar apaga', () async {
      final progresso = await servico.baixarCapas();
      expect(progresso.status, StatusPrefetchOffline.pronto);
      expect(progresso.feitos, 2);
      final caminho =
          await servico.caminhoCapaLocal('https://exemplo.test/capa1.webp');
      expect(caminho, isNotNull);
      expect(await File(caminho!).exists(), isTrue);
      final estado = await servico.estadoCapas();
      expect(estado.status, StatusPrefetchOffline.pronto);
      await servico.limparCapas();
      expect(await servico.caminhoCapaLocal('https://exemplo.test/capa1.webp'),
          isNull);
      expect(
          await Directory('${pasta.path}/biblioteca-capas').exists(), isFalse);
    });

    test('leitura nativa grava content.json com imagem local', () async {
      final progresso = await servico.baixarLeituraNativa();
      expect(progresso.status, StatusPrefetchOffline.pronto);
      expect(progresso.feitos, 2);
      final local =
          await servico.leituraNativaLocal('biblioteca_classicos', '7');
      expect(local, isNotNull);
      expect(local!['conteudo_md'], contains('file://'));
      expect(local['conteudo_md'], isNot(contains('https://exemplo.test')));
      expect(local['total_paginas'], 10);
      // Livro sem leitura pronta nao inventa conteudo.
      expect(await servico.leituraNativaLocal('biblioteca_classicos', '8'),
          isNull);
      await servico.limparLeituraNativa();
      expect(await servico.leituraNativaLocal('biblioteca_classicos', '7'),
          isNull);
    });
  });

  group('telas iguais ao real', () {
    Widget envolver(Widget tela) => MaterialApp(
          theme: ThemeData(brightness: Brightness.dark),
          home: tela,
        );

    testWidgets('central mostra hero, categoria, armazenamento e online',
        (tester) async {
      final fake = ServicoFakeOffline();
      await tester.pumpWidget(envolver(TelaOfflineVacatio(servico: fake)));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Modo Offline'), findsWidgets);
      expect(find.text('Estude mesmo sem internet'), findsOneWidget);
      expect(find.text('Narrações de leis'), findsOneWidget);
      expect(find.textContaining('138 leis'), findsOneWidget);
      expect(find.text('Armazenamento'), findsOneWidget);
      expect(find.textContaining('2 áudios'), findsWidgets);
      expect(find.text('Limpar áudios'), findsOneWidget);
      await tester.scrollUntilVisible(
          find.text('O que não funciona sem internet'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('O que não funciona sem internet'));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.scrollUntilVisible(find.text('Radar Legislativo'), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Radar Legislativo'), findsOneWidget);
    });

    testWidgets('leis lista sugestoes e folha baixa artigo', (tester) async {
      final fake = ServicoFakeOffline();
      await tester.pumpWidget(envolver(TelaOfflineLeisVacatio(servico: fake)));
      await tester.pumpAndSettle();
      expect(find.text('Todos os textos já estão offline'), findsOneWidget);
      expect(find.text('Sugestões pra você'), findsOneWidget);
      expect(find.text('Todas as leis'), findsOneWidget);
      // Toca na sugestao, primeira ocorrencia do Codigo Penal.
      await tester.tap(find.text('Código Penal').first);
      await tester.pumpAndSettle();
      expect(find.text('ÁUDIOS · OFFLINE'), findsOneWidget);
      expect(find.text('Art. 121'), findsOneWidget);
      expect(find.text('Baixar todos (2)'), findsOneWidget);
      await tester.tap(find.byTooltip('Baixar').first);
      await tester.pumpAndSettle();
      expect(fake.baixou, ['121']);
      expect(find.text('Baixar todos (1)'), findsOneWidget);
    });

    testWidgets('livros lista pdf baixado e limpa com confirmacao',
        (tester) async {
      final fake = ServicoFakeOffline();
      await tester
          .pumpWidget(envolver(TelaOfflineLivrosVacatio(servico: fake)));
      await tester.pumpAndSettle();
      expect(find.text('1 livro salvo'), findsOneWidget);
      expect(find.text('Livro Teste'), findsOneWidget);
      expect(find.text('Escolher livros'), findsOneWidget);
      expect(find.text('Capas e leitura nativa'), findsOneWidget);
      await tester.tap(find.text('Limpar livros baixados'));
      await tester.pumpAndSettle();
      expect(find.text('Remover todos os livros baixados?'), findsOneWidget);
      await tester.tap(find.text('Remover'));
      await tester.pumpAndSettle();
      expect(fake.limpouPdfs, isTrue);
    });

    testWidgets('biblioteca offline mostra capas, nativa e pdfs',
        (tester) async {
      final fake = ServicoFakeOffline();
      await tester
          .pumpWidget(envolver(TelaBibliotecaOfflineVacatio(servico: fake)));
      await tester.pumpAndSettle();
      expect(find.text('Capas da biblioteca'), findsOneWidget);
      expect(find.text('Leitura nativa'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('PDFs baixados'), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('PDFs baixados'), findsOneWidget);
      expect(find.text('Liberar todo o espaço de PDFs'), findsOneWidget);
    });
  });
}

/// Servico fake para as telas, sem disco nem rede.
class ServicoFakeOffline extends ServicoDownloadsOfflineVacatio {
  ServicoFakeOffline() : super(fonte: FonteFake());

  final baixou = <String>[];
  bool limpouPdfs = false;
  final _baixados = <String>{};

  static const _itens = [
    ItemOfflineVacatio(
      id: 'audio:CP_CODIGO_PENAL::1',
      titulo: 'Código Penal · Art. 1',
      tipo: 'audio',
      bytes: 2048,
      caminhoLocal: 'audios/a.mp3',
      tabelaNome: 'CP_CODIGO_PENAL',
      artigoNumero: '1',
    ),
    ItemOfflineVacatio(
      id: 'audio:cf::5',
      titulo: 'Constituição · Art. 5',
      tipo: 'audio',
      bytes: 1024,
      caminhoLocal: 'audios/b.mp3',
      tabelaNome: 'cf',
      artigoNumero: '5',
    ),
    ItemOfflineVacatio(
      id: 'pdf:1',
      titulo: 'Livro Teste',
      tipo: 'pdf',
      bytes: 4096,
      caminhoLocal: 'biblioteca-pdfs/livro.pdf',
    ),
  ];

  @override
  Future<EstatisticasOfflineVacatio> estatisticas() async =>
      EstatisticasOfflineVacatio(
        itens:
            limpouPdfs ? _itens.where((i) => i.tipo != 'pdf').toList() : _itens,
        bytesCapas: 0,
        bytesLeituraNativa: 0,
        usoBytes: 7168,
        quotaBytes: 1000000,
      );

  @override
  Future<Map<String, int>> baixadosPorTabela() async =>
      {'CP_CODIGO_PENAL': 1, 'cf': 1};

  @override
  Future<Set<String>> artigosBaixados(String tabelaNome) async => _baixados;

  @override
  Future<ItemOfflineVacatio> baixarNarracao(
    NarracaoOfflineVacatio narracao, {
    required String leiNome,
    void Function(int carregados, int total)? onProgresso,
  }) async {
    baixou.add(narracao.artigoNumero);
    _baixados.add(narracao.artigoNumero);
    return ItemOfflineVacatio(
      id: 'x',
      titulo: leiNome,
      tipo: 'audio',
      bytes: 10,
      caminhoLocal: 'audios/x.mp3',
    );
  }

  @override
  Future<void> limparPdfs() async => limpouPdfs = true;

  @override
  Future<bool> get suportado async => true;

  @override
  Future<ProgressoPrefetchOffline> estadoCapas() async =>
      const ProgressoPrefetchOffline(
          feitos: 10, total: 10, status: StatusPrefetchOffline.pronto);

  @override
  Future<ProgressoPrefetchOffline> estadoLeituraNativa() async =>
      const ProgressoPrefetchOffline();
}
