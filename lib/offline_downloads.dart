// Downloads reais do Modo Offline do Vacatio Flutter.
//
// Convertido dos servicos do Vacatio real:
// - audioDownloadService.ts: narracoes de narracoes_artigos por
//   tabela_nome, baixar, remover, limpar tudo e medir bytes.
// - bibliotecaPdfCache.ts: PDF sob demanda em biblioteca-pdfs, listar,
//   remover e limpar, nunca download automatico de PDF.
// - bibliotecaCapasPrefetch.ts: capas em biblioteca-capas com indice
//   url para arquivo, progresso e limpeza.
// - leituraNativaPrefetch.ts: leitura-nativa/<tabela>__<id>/content.json
//   com imagens do OCR baixadas e markdown reescrito para o arquivo local.
//
// Diferenca honesta de plataforma: no real o audio web fica no
// IndexedDB e o PDF so no app instalado. Aqui o arquivo fica em disco
// no app instalado. Na web, sem pasta persistente neste build, baixar
// lanca OfflineIndisponivelException em vez de fingir arquivo em memoria.
//
// Nada entra na lista de baixados sem arquivo gravado e conferido:
// status HTTP, tipo do conteudo e assinatura do arquivo sao validados,
// a gravacao e atomica com .part e o registro local so nasce depois.
// Item de registro antigo sem arquivo no disco e descartado na leitura.
import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'conta_servicos.dart' show LembreteService;
import 'offline_store.dart';

export 'offline_store.dart'
    show ArmazenamentoOffline, ArquivoOffline, OfflineIndisponivelException;

class DownloadOfflineException implements Exception {
  const DownloadOfflineException(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

/// Lei do catalogo para o Modo Offline, id do asset, nome e
/// tabela_nome igual ao LEIS_CATALOG real.
class LeiOfflineVacatio {
  const LeiOfflineVacatio({
    required this.id,
    required this.nome,
    required this.tabelaNome,
    required this.corValor,
  });
  final String id;
  final String nome;
  final String tabelaNome;
  final int corValor;
}

/// Linha de narracoes_artigos, igual ao NarracaoRow real.
class NarracaoOfflineVacatio {
  const NarracaoOfflineVacatio({
    required this.id,
    required this.tabelaNome,
    required this.artigoNumero,
    required this.audioUrl,
    this.tituloArtigo,
  });

  factory NarracaoOfflineVacatio.fromJson(Map<String, dynamic> json) =>
      NarracaoOfflineVacatio(
        id: json['id']?.toString() ?? '',
        tabelaNome: json['tabela_nome']?.toString() ?? '',
        artigoNumero: json['artigo_numero']?.toString() ?? '',
        tituloArtigo: json['titulo_artigo']?.toString(),
        audioUrl: json['audio_url']?.toString() ?? '',
      );

  final String id;
  final String tabelaNome;
  final String artigoNumero;
  final String? tituloArtigo;
  final String audioUrl;
}

/// Item baixado de verdade, com arquivo no aparelho.
class ItemOfflineVacatio {
  const ItemOfflineVacatio({
    required this.id,
    required this.titulo,
    required this.tipo,
    required this.bytes,
    this.baixadoEm,
    this.caminhoLocal,
    this.urlOrigem,
    this.tabelaNome,
    this.artigoNumero,
  });

  final String id;
  final String titulo;

  /// audio ou pdf.
  final String tipo;
  final int bytes;
  final DateTime? baixadoEm;

  /// Caminho relativo dentro da pasta offline, por exemplo
  /// `audios/hash.mp3` ou `biblioteca-pdfs/hash.pdf`.
  final String? caminhoLocal;
  final String? urlOrigem;
  final String? tabelaNome;
  final String? artigoNumero;

  ItemOfflineVacatio copyWith({int? bytes}) => ItemOfflineVacatio(
        id: id,
        titulo: titulo,
        tipo: tipo,
        bytes: bytes ?? this.bytes,
        baixadoEm: baixadoEm,
        caminhoLocal: caminhoLocal,
        urlOrigem: urlOrigem,
        tabelaNome: tabelaNome,
        artigoNumero: artigoNumero,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'titulo': titulo,
        'tipo': tipo,
        'bytes': bytes,
        'baixadoEm': baixadoEm?.toIso8601String(),
        'caminhoLocal': caminhoLocal,
        'urlOrigem': urlOrigem,
        'tabelaNome': tabelaNome,
        'artigoNumero': artigoNumero,
      };

  factory ItemOfflineVacatio.fromJson(Map<String, dynamic> json) =>
      ItemOfflineVacatio(
        id: json['id']?.toString() ?? '',
        titulo: json['titulo']?.toString() ?? '',
        tipo: json['tipo']?.toString() ?? 'outro',
        bytes: (json['bytes'] as num?)?.toInt() ?? 0,
        baixadoEm: json['baixadoEm'] == null
            ? null
            : DateTime.tryParse(json['baixadoEm'].toString()),
        caminhoLocal: json['caminhoLocal']?.toString(),
        urlOrigem: json['urlOrigem']?.toString(),
        tabelaNome: json['tabelaNome']?.toString(),
        artigoNumero: json['artigoNumero']?.toString(),
      );
}

/// Espaco medido no disco, igual ao cartao Armazenamento do real.
class EstatisticasOfflineVacatio {
  const EstatisticasOfflineVacatio({
    required this.itens,
    required this.bytesCapas,
    required this.bytesLeituraNativa,
    required this.usoBytes,
    required this.quotaBytes,
  });

  final List<ItemOfflineVacatio> itens;
  final int bytesCapas;
  final int bytesLeituraNativa;

  /// Tudo que a pasta offline ocupa de verdade.
  final int usoBytes;

  /// Uso mais o espaco livre do aparelho, quando o sistema informa.
  /// Zero quando nao informa, e a tela mostra so o uso, sem inventar cota.
  final int quotaBytes;

  List<ItemOfflineVacatio> get audios =>
      itens.where((i) => i.tipo == 'audio').toList();
  List<ItemOfflineVacatio> get pdfs =>
      itens.where((i) => i.tipo == 'pdf').toList();
  int get bytesAudios => audios.fold(0, (soma, i) => soma + i.bytes);
  int get bytesPdfs => pdfs.fold(0, (soma, i) => soma + i.bytes);
  double get fracaoUso =>
      quotaBytes > 0 ? (usoBytes / quotaBytes).clamp(0, 1).toDouble() : 0;
}

enum StatusPrefetchOffline { aguardando, baixando, pronto, erro }

class ProgressoPrefetchOffline {
  const ProgressoPrefetchOffline({
    this.feitos = 0,
    this.total = 0,
    this.status = StatusPrefetchOffline.aguardando,
    this.erro,
  });
  final int feitos;
  final int total;
  final StatusPrefetchOffline status;
  final String? erro;
  double get fracao => total > 0 ? feitos / total : 0;
}

/// Fonte de dados do Modo Offline, mesma base do real. Teste injeta fake.
abstract class FonteOfflineVacatio {
  /// Narracoes disponiveis por tabela_nome.
  Future<Map<String, int>> contagensNarracoes();

  Future<List<NarracaoOfflineVacatio>> narracoesDaLei(String tabelaNome);

  /// tabela_nome mais vistas pela pessoa, da mais vista para a menos.
  Future<List<String>> tabelasSugeridas();

  Future<List<String>> urlsCapas();

  /// Pares tabela e id dos livros alvo da leitura nativa.
  Future<List<(String, String)>> alvosLeituraNativa();

  /// Linha pronta de biblioteca_leitura_nativa, ou null sem leitura pronta.
  Future<Map<String, dynamic>?> leituraNativa(String tabela, String id);
}

class SupabaseFonteOfflineVacatio implements FonteOfflineVacatio {
  SupabaseFonteOfflineVacatio({http.Client? cliente})
      : _cliente = cliente ?? http.Client();

  final http.Client _cliente;

  // COLECOES do real, tabela e campo da capa.
  static const _colecoesCapas = <(String, String)>[
    ('biblioteca_estudos', 'capa_livro'),
    ('biblioteca_classicos', 'imagem'),
    ('biblioteca_lideranca', 'imagem'),
    ('biblioteca_oab', 'capa_livro'),
    ('biblioteca_oratoria', 'capa_livro'),
  ];

  // TABELAS_ALVO do leituraNativaPrefetch.ts real.
  static const tabelasLeituraNativa = <String>[
    'biblioteca_estudos',
    'biblioteca_classicos',
    'biblioteca_lideranca',
    'biblioteca_oab',
    'biblioteca_fora_da_toga',
    'biblioteca_oratoria',
    'biblioteca_portugues',
    'biblioteca_pesquisa_cientifica',
  ];

  String? get _tokenSessao {
    try {
      return Supabase.instance.client.auth.currentSession?.accessToken;
    } catch (_) {
      return null;
    }
  }

  String? get _usuarioId {
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> _buscar(
    String tabela, {
    required String select,
    Map<String, String> filtros = const {},
    String? ordem,
    bool paginar = false,
    int limite = 1000,
  }) async {
    if (supabaseAnonKeyVacatio.isEmpty) {
      throw const DownloadOfflineException(
          'Chave pública ausente nesta build.');
    }
    final token = _tokenSessao;
    final headers = {
      'apikey': supabaseAnonKeyVacatio,
      'Authorization': 'Bearer ${token ?? supabaseAnonKeyVacatio}',
    };
    final linhas = <Map<String, dynamic>>[];
    var offset = 0;
    while (true) {
      final uri = Uri.parse('$supabaseUrlVacatio/rest/v1/$tabela').replace(
        queryParameters: {
          'select': select,
          ...filtros,
          if (ordem != null) 'order': ordem,
          'limit': '$limite',
          if (paginar) 'offset': '$offset',
        },
      );
      final resposta = await _cliente
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 30));
      if (resposta.statusCode != 200) {
        throw DownloadOfflineException(
            'A base respondeu ${resposta.statusCode}.');
      }
      final dados = jsonDecode(resposta.body);
      if (dados is! List) break;
      linhas.addAll(
          dados.whereType<Map>().map((m) => Map<String, dynamic>.from(m)));
      if (!paginar || dados.length < limite) break;
      offset += limite;
    }
    return linhas;
  }

  @override
  Future<Map<String, int>> contagensNarracoes() async {
    // Contagem de todas as narracoes em cache do aparelho com
    // prazo de 24 horas: baixar a tabela inteira so para
    // contar a cada abertura era o peso da tela offline.
    const chave = 'offline_contagens_narracoes_v1';
    try {
      final prefs = await SharedPreferences.getInstance();
      final em = prefs.getInt('${chave}_em') ?? 0;
      final bruto = prefs.getString(chave);
      if (bruto != null &&
          bruto.isNotEmpty &&
          DateTime.now().millisecondsSinceEpoch - em <
              const Duration(hours: 24).inMilliseconds) {
        final mapa = jsonDecode(bruto) as Map<String, dynamic>;
        return {
          for (final e in mapa.entries)
            e.key: (e.value as num?)?.toInt() ?? 0,
        };
      }
    } catch (_) {}
    final linhas = await _buscar('narracoes_artigos',
        select: 'tabela_nome', ordem: 'tabela_nome.asc', paginar: true);
    final contagens = <String, int>{};
    for (final linha in linhas) {
      final tabela = linha['tabela_nome']?.toString() ?? '';
      if (tabela.isNotEmpty) contagens[tabela] = (contagens[tabela] ?? 0) + 1;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(chave, jsonEncode(contagens));
      await prefs.setInt(
          '${chave}_em', DateTime.now().millisecondsSinceEpoch);
    } catch (_) {}
    return contagens;
  }

  @override
  Future<List<NarracaoOfflineVacatio>> narracoesDaLei(String tabelaNome) async {
    final linhas = await _buscar(
      'narracoes_artigos',
      select: 'id, tabela_nome, artigo_numero, titulo_artigo, audio_url',
      filtros: {'tabela_nome': 'eq.$tabelaNome'},
      ordem: 'artigo_numero.asc',
      paginar: true,
    );
    return linhas
        .map(NarracaoOfflineVacatio.fromJson)
        .where((n) => n.audioUrl.startsWith('http'))
        .toList();
  }

  @override
  Future<List<String>> tabelasSugeridas() async {
    final usuario = _usuarioId;
    if (usuario == null || usuario.isEmpty) return const [];
    final linhas = await _buscar(
      'artigos_visualizacoes',
      select: 'tabela_codigo',
      filtros: {'user_id': 'eq.$usuario'},
      ordem: 'created_at.desc',
      limite: 200,
    );
    final frequencia = <String, int>{};
    for (final linha in linhas) {
      final tabela = linha['tabela_codigo']?.toString() ?? '';
      if (tabela.isNotEmpty) {
        frequencia[tabela] = (frequencia[tabela] ?? 0) + 1;
      }
    }
    final ordenadas = frequencia.keys.toList()
      ..sort((a, b) => frequencia[b]!.compareTo(frequencia[a]!));
    return ordenadas;
  }

  @override
  Future<List<String>> urlsCapas() async {
    final urls = <String>{};
    for (final (tabela, campoCapa) in _colecoesCapas) {
      try {
        final linhas = await _buscar(tabela,
            select: 'id, $campoCapa, capa_horizontal',
            ordem: 'id.asc',
            paginar: true);
        for (final linha in linhas) {
          for (final campo in [campoCapa, 'capa_horizontal']) {
            final url = linha[campo]?.toString().trim() ?? '';
            if (url.startsWith('http')) urls.add(url);
          }
        }
      } catch (_) {
        // Colecao que falhou nao derruba as outras, igual ao real.
      }
    }
    return urls.toList();
  }

  @override
  Future<List<(String, String)>> alvosLeituraNativa() async {
    final alvos = <(String, String)>[];
    for (final tabela in tabelasLeituraNativa) {
      try {
        final linhas =
            await _buscar(tabela, select: 'id', ordem: 'id.asc', paginar: true);
        for (final linha in linhas) {
          final id = linha['id']?.toString() ?? '';
          if (id.isNotEmpty) alvos.add((tabela, id));
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'offline_downloads'); }
    }
    return alvos;
  }

  @override
  Future<Map<String, dynamic>?> leituraNativa(String tabela, String id) async {
    final linhas = await _buscar(
      'biblioteca_leitura_nativa',
      select:
          'conteudo_md_refinado, sumario_json, total_paginas, status, refino_status',
      filtros: {'livro_tabela': 'eq.$tabela', 'livro_id': 'eq.$id'},
      limite: 1,
    );
    if (linhas.isEmpty) return null;
    final linha = linhas.first;
    final conteudo = linha['conteudo_md_refinado']?.toString() ?? '';
    if (linha['status'] != 'pronto' ||
        linha['refino_status'] != 'pronto' ||
        conteudo.isEmpty) {
      return null;
    }
    return linha;
  }
}

enum _TipoArquivo { audio, pdf, imagem }

/// Servico unico de downloads offline, usado pela central, pela folha
/// de audios da lei, pelo detalhe do livro e pelos baixados de audio.
class ServicoDownloadsOfflineVacatio {
  ServicoDownloadsOfflineVacatio({
    ArmazenamentoOffline? armazenamento,
    http.Client? cliente,
    FonteOfflineVacatio? fonte,
    Future<int?> Function()? espacoLivreBytes,
  })  : _armazenamento = armazenamento ?? criarArmazenamentoOffline(),
        _cliente = cliente ?? http.Client(),
        _fonte = fonte ?? SupabaseFonteOfflineVacatio(cliente: cliente),
        _espacoLivreBytes = espacoLivreBytes ?? _espacoLivreDoAparelho;

  static final ServicoDownloadsOfflineVacatio instancia =
      ServicoDownloadsOfflineVacatio();

  static const chaveRegistro = 'offline_itens_v1';
  static const _chaveIndiceCapas = 'biblioteca-capas:index';
  static const _chaveCapasProntas = 'biblioteca-capas:done';
  static const _chaveNativaPronta = 'leitura-nativa:done:v2';
  static const _canalEspaco = MethodChannel('vacatio/offline_espaco');

  final ArmazenamentoOffline _armazenamento;
  final http.Client _cliente;
  final FonteOfflineVacatio _fonte;
  final Future<int?> Function() _espacoLivreBytes;
  final _emAndamento = <String, Future<ItemOfflineVacatio>>{};
  final _cancelados = <String>{};

  /// Cancela o download em andamento deste item, regra 539.
  /// O parcial e descartado pela gravacao atomica e nenhum
  /// registro nasce. Chamado pelo botao Cancelar da
  /// notificacao de progresso e pela tela Offline.
  void cancelarDownload(String id) {
    if (_emAndamento.containsKey(id)) _cancelados.add(id);
  }

  bool estaBaixando(String id) => _emAndamento.containsKey(id);
  final _progressosEmAndamento =
      <String, List<void Function(int carregados, int total)>>{};
  Future<void> _cadeiaRegistro = Future<void>.value();

  /// Serializa ler, mudar e gravar o registro. Baixar varios audios
  /// ao mesmo tempo nao perde item: sem isto, cada download lia a
  /// lista antiga e o ultimo a gravar apagava os outros do registro,
  /// mesmo com o arquivo no disco.
  Future<T> _serializarRegistro<T>(Future<T> Function() acao) {
    final resultado = _cadeiaRegistro.then((_) => acao());
    _cadeiaRegistro = resultado.then<void>((_) {}, onError: (_) {});
    return resultado;
  }

  FonteOfflineVacatio get fonte => _fonte;
  Future<bool> get suportado => _armazenamento.suportado;

  static Future<int?> _espacoLivreDoAparelho() async {
    try {
      final resposta =
          await _canalEspaco.invokeMapMethod<String, dynamic>('espaco');
      return (resposta?['livre'] as num?)?.toInt();
    } catch (_) {
      return null;
    }
  }

  // Registro local, so com arquivo conferido no disco.

  Future<List<ItemOfflineVacatio>> _lerRegistro() async {
    final prefs = await _prefs();
    final bruto = prefs.getString(chaveRegistro);
    if (bruto == null || bruto.isEmpty) return const [];
    try {
      return (jsonDecode(bruto) as List)
          .whereType<Map>()
          .map((m) => ItemOfflineVacatio.fromJson(Map<String, dynamic>.from(m)))
          .where((i) => i.id.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _gravarRegistro(List<ItemOfflineVacatio> itens) async {
    final prefs = await _prefs();
    await prefs.setString(
        chaveRegistro, jsonEncode(itens.map((i) => i.toJson()).toList()));
  }

  Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  /// Itens com arquivo de verdade no disco, bytes medidos agora.
  /// Registro sem arquivo sai da lista e do registro, sem fingir.
  Future<List<ItemOfflineVacatio>> itens() async {
    final registrados = await _lerRegistro();
    final conferidos = <ItemOfflineVacatio>[];
    final idsVistos = <String>{};
    var mudou = false;
    for (final item in registrados) {
      // Registro duplicado antigo nao mostra o mesmo item duas vezes.
      if (!idsVistos.add(item.id)) {
        mudou = true;
        continue;
      }
      final caminho = item.caminhoLocal;
      final bytes =
          caminho == null ? null : await _armazenamento.tamanho(caminho);
      if (bytes == null || bytes <= 0) {
        mudou = true;
        continue;
      }
      if (bytes != item.bytes) mudou = true;
      conferidos.add(item.copyWith(bytes: bytes));
    }
    if (mudou) {
      // Regrava dentro da fila relendo o registro, para nao apagar
      // item que um download simultaneo acabou de registrar.
      await _serializarRegistro(() async {
        final atuais = await _lerRegistro();
        final idsConferidos = conferidos.map((i) => i.id).toSet();
        final idsOriginais = registrados.map((i) => i.id).toSet();
        await _gravarRegistro([
          ...conferidos,
          for (final item in atuais)
            if (!idsConferidos.contains(item.id) &&
                !idsOriginais.contains(item.id))
              item,
        ]);
      });
    }
    return conferidos;
  }

  Future<EstatisticasOfflineVacatio> estatisticas() async {
    final lista = await itens();
    final uso = await _armazenamento.tamanhoPasta('');
    final livre = await _espacoLivreBytes();
    return EstatisticasOfflineVacatio(
      itens: lista,
      bytesCapas: await _armazenamento.tamanhoPasta('biblioteca-capas'),
      bytesLeituraNativa: await _armazenamento.tamanhoPasta('leitura-nativa'),
      usoBytes: uso,
      quotaBytes: livre == null ? 0 : uso + livre,
    );
  }

  Future<Map<String, int>> baixadosPorTabela() async {
    final mapa = <String, int>{};
    for (final item in await itens()) {
      final tabela = item.tabelaNome;
      if (item.tipo == 'audio' && tabela != null && tabela.isNotEmpty) {
        mapa[tabela] = (mapa[tabela] ?? 0) + 1;
      }
    }
    return mapa;
  }

  Future<Set<String>> artigosBaixados(String tabelaNome) async => {
        for (final item in await itens())
          if (item.tabelaNome == tabelaNome && item.artigoNumero != null)
            item.artigoNumero!,
      };

  Future<ItemOfflineVacatio?> itemPorId(String id) async {
    for (final item in await itens()) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<ItemOfflineVacatio?> itemPorUrl(String url) async {
    for (final item in await itens()) {
      if (item.urlOrigem == url) return item;
    }
    return null;
  }

  Future<bool> pdfBaixado(String url) async =>
      (await itemPorUrl(url))?.tipo == 'pdf';

  /// Caminho absoluto do arquivo baixado desta URL, para abrir offline.
  Future<String?> caminhoLocalPorUrl(String url) async {
    final item = await itemPorUrl(url);
    final caminho = item?.caminhoLocal;
    if (caminho == null) return null;
    return _armazenamento.caminhoAbsoluto(caminho);
  }

  Future<String?> uriLocalPorUrl(String url) async {
    final caminho = await caminhoLocalPorUrl(url);
    return caminho == null ? null : Uri.file(caminho).toString();
  }

  /// Igual ao uriLocalPorUrl para varias grafias da mesma URL,
  /// com uma varredura so do registro. O player chamava duas
  /// vezes em sequencia antes do play, e cada chamada relia e
  /// conferia o registro inteiro, atrasando o inicio da narracao.
  Future<String?> uriLocalPorUrls(List<String> urls) async {
    final procuradas = urls.where((u) => u.isNotEmpty).toSet();
    if (procuradas.isEmpty) return null;
    for (final item in await itens()) {
      if (!procuradas.contains(item.urlOrigem)) continue;
      final caminho = item.caminhoLocal;
      if (caminho == null) return null;
      final absoluto = await _armazenamento.caminhoAbsoluto(caminho);
      return absoluto == null ? null : Uri.file(absoluto).toString();
    }
    return null;
  }

  // Baixar.

  static String idAudioLei(String tabelaNome, String artigoNumero) =>
      'audio:$tabelaNome::$artigoNumero';

  static String idPdf(String url) => 'pdf:${sha256.convert(utf8.encode(url))}';

  Future<ItemOfflineVacatio> baixarNarracao(
    NarracaoOfflineVacatio narracao, {
    required String leiNome,
    void Function(int carregados, int total)? onProgresso,
  }) =>
      _baixarItem(
        id: idAudioLei(narracao.tabelaNome, narracao.artigoNumero),
        titulo: '$leiNome · Art. ${narracao.artigoNumero}',
        tipo: 'audio',
        url: narracao.audioUrl,
        tabelaNome: narracao.tabelaNome,
        artigoNumero: narracao.artigoNumero,
        onProgresso: onProgresso,
      );

  /// Audio de audioaula, audio lei ou pilula, com id estavel da tela.
  Future<ItemOfflineVacatio> baixarAudio({
    required String id,
    required String titulo,
    required String url,
    void Function(int carregados, int total)? onProgresso,
  }) =>
      _baixarItem(
        id: id,
        titulo: titulo,
        tipo: 'audio',
        url: url,
        onProgresso: onProgresso,
      );

  Future<ItemOfflineVacatio> baixarPdf({
    required String titulo,
    required String url,
    void Function(int carregados, int total)? onProgresso,
  }) =>
      _baixarItem(
        id: idPdf(url),
        titulo: titulo,
        tipo: 'pdf',
        url: url,
        onProgresso: onProgresso,
      );

  Future<ItemOfflineVacatio> _baixarItem({
    required String id,
    required String titulo,
    required String tipo,
    required String url,
    String? tabelaNome,
    String? artigoNumero,
    void Function(int carregados, int total)? onProgresso,
  }) {
    final andamento = _emAndamento[id];
    if (andamento != null) {
      // Segunda tela pedindo o mesmo item recebe o mesmo download,
      // com progresso proprio, sem baixar duas vezes.
      if (onProgresso != null) {
        _progressosEmAndamento.putIfAbsent(id, () => []).add(onProgresso);
      }
      return andamento;
    }
    if (onProgresso != null) {
      _progressosEmAndamento[id] = [onProgresso];
    }
    LembreteService.cancelamentosDownload[id] = () => cancelarDownload(id);
    var ultimoPct = -1;
    final futuro = _baixarItemAgora(
      id: id,
      titulo: titulo,
      tipo: tipo,
      url: url,
      tabelaNome: tabelaNome,
      artigoNumero: artigoNumero,
      onProgresso: (carregados, total) {
        for (final ouvir in List.of(_progressosEmAndamento[id] ?? const [])) {
          ouvir(carregados, total);
        }
        // Notificacao de progresso atualiza so quando o
        // percentual muda, sem inundar o sistema a cada pedaco.
        final pct = total > 0 ? carregados * 100 ~/ total : 0;
        if (pct != ultimoPct) {
          ultimoPct = pct;
          unawaited(LembreteService.mostrarProgressoDownload(
            id: id,
            titulo: titulo,
            carregados: carregados,
            total: total,
          ).catchError((_) {}));
        }
      },
    );
    _emAndamento[id] = futuro;
    return futuro.then((item) {
      unawaited(LembreteService.concluirDownload(
              id: id, titulo: titulo, sucesso: true)
          .catchError((_) {}));
      return item;
    }).catchError((Object erro) {
      unawaited(LembreteService.concluirDownload(
              id: id, titulo: titulo, sucesso: false)
          .catchError((_) {}));
      throw erro;
    }).whenComplete(() {
      _emAndamento.remove(id);
      _progressosEmAndamento.remove(id);
      _cancelados.remove(id);
      LembreteService.cancelamentosDownload.remove(id);
    });
  }

  Future<ItemOfflineVacatio> _baixarItemAgora({
    required String id,
    required String titulo,
    required String tipo,
    required String url,
    String? tabelaNome,
    String? artigoNumero,
    void Function(int carregados, int total)? onProgresso,
  }) async {
    final existente = await itemPorId(id);
    if (existente != null) return existente;
    if (!await suportado) throw const OfflineIndisponivelException();
    final pasta = tipo == 'pdf' ? 'biblioteca-pdfs' : 'audios';
    final nomeBase =
        sha256.convert(utf8.encode(id)).toString().substring(0, 32);
    // Extensao provisoria pelo endereco; o tipo real e conferido no
    // conteudo, e o nome final usa a extensao do endereco quando valida.
    final extensao = _extensaoValida(
        url, tipo == 'pdf' ? _TipoArquivo.pdf : _TipoArquivo.audio);
    final caminho = '$pasta/$nomeBase.$extensao';
    final bytes = await _baixarArquivo(
      url,
      caminho,
      id: id,
      tipo == 'pdf' ? _TipoArquivo.pdf : _TipoArquivo.audio,
      onProgresso: onProgresso,
    );
    final item = ItemOfflineVacatio(
      id: id,
      titulo: titulo,
      tipo: tipo,
      bytes: bytes,
      baixadoEm: DateTime.now(),
      caminhoLocal: caminho,
      urlOrigem: url,
      tabelaNome: tabelaNome,
      artigoNumero: artigoNumero,
    );
    try {
      await _serializarRegistro(() async {
        final lista = List<ItemOfflineVacatio>.of(await _lerRegistro())
          ..removeWhere((i) => i.id == id)
          ..insert(0, item);
        await _gravarRegistro(lista);
      });
    } catch (_) {
      await _armazenamento.apagar(caminho);
      rethrow;
    }
    return item;
  }

  String _extensaoValida(String url, _TipoArquivo tipo) {
    final caminho = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    final ponto = caminho.lastIndexOf('.');
    final ext = ponto >= 0 ? caminho.substring(ponto + 1) : '';
    const audios = {'mp3', 'm4a', 'aac', 'ogg', 'oga', 'opus', 'wav', 'flac'};
    const imagens = {'webp', 'jpg', 'jpeg', 'png', 'gif'};
    return switch (tipo) {
      _TipoArquivo.pdf => 'pdf',
      _TipoArquivo.audio => audios.contains(ext) ? ext : 'mp3',
      _TipoArquivo.imagem => imagens.contains(ext) ? ext : 'webp',
    };
  }

  /// Baixa um arquivo com validacao de status, tipo e assinatura.
  /// Devolve os bytes gravados. Falha nao deixa arquivo no destino.
  Future<int> _baixarArquivo(
    String url,
    String caminhoRelativo,
    _TipoArquivo tipo, {
    String? id,
    void Function(int carregados, int total)? onProgresso,
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const DownloadOfflineException('Endereço inválido para baixar.');
    }
    // Servidor que aceita e nao responde nao deixa o download
    // pendurado para sempre na tela.
    final resposta = await _cliente
        .send(http.Request('GET', uri))
        .timeout(const Duration(seconds: 20));
    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      await resposta.stream.drain<void>().catchError((_) {});
      throw DownloadOfflineException(
          'O servidor respondeu ${resposta.statusCode}.');
    }
    final tipoConteudo = (resposta.headers['content-type'] ?? '').toLowerCase();
    if (tipoConteudo.contains('text/html') ||
        tipoConteudo.contains('application/json')) {
      await resposta.stream.drain<void>().catchError((_) {});
      throw const DownloadOfflineException(
          'O servidor não devolveu o arquivo esperado.');
    }
    final total = resposta.contentLength ?? 0;
    // Sem pedaco novo por 30 segundos e conexao morta, nao download
    // lento: encerra com erro e o parcial e descartado.
    final fluxo = _validarAssinatura(
        resposta.stream.timeout(const Duration(seconds: 30)), tipo)
        .map((pedaco) {
      if (id != null && _cancelados.contains(id)) {
        throw const DownloadOfflineException('Download cancelado.');
      }
      return pedaco;
    });
    final bytes = await _armazenamento.gravarStream(
      caminhoRelativo,
      fluxo,
      onProgresso: (carregados) => onProgresso?.call(carregados, total),
    );
    if (bytes <= 0) {
      await _armazenamento.apagar(caminhoRelativo);
      throw const DownloadOfflineException('O arquivo veio vazio.');
    }
    final codificacao =
        (resposta.headers['content-encoding'] ?? '').toLowerCase();
    if (total > 0 && bytes != total && !codificacao.contains('gzip')) {
      await _armazenamento.apagar(caminhoRelativo);
      throw const DownloadOfflineException(
          'O download terminou incompleto. Tente de novo.');
    }
    return bytes;
  }

  Stream<List<int>> _validarAssinatura(
      Stream<List<int>> fluxo, _TipoArquivo tipo) async* {
    final cabeca = <int>[];
    var validado = false;
    await for (final pedaco in fluxo) {
      if (!validado) {
        cabeca.addAll(pedaco);
        if (cabeca.length < 16) continue;
        _conferirAssinatura(cabeca, tipo);
        validado = true;
        // Copia: limpar a cabeca depois nao pode esvaziar o pedaco ja
        // entregue para quem grava em disco.
        yield List<int>.of(cabeca);
        cabeca.clear();
      } else {
        yield pedaco;
      }
    }
    if (!validado) {
      _conferirAssinatura(cabeca, tipo);
      if (cabeca.isNotEmpty) yield cabeca;
    }
  }

  void _conferirAssinatura(List<int> cabeca, _TipoArquivo tipo) {
    bool comecaCom(List<int> assinatura, [int deslocamento = 0]) {
      if (cabeca.length < deslocamento + assinatura.length) return false;
      for (var i = 0; i < assinatura.length; i++) {
        if (cabeca[deslocamento + i] != assinatura[i]) return false;
      }
      return true;
    }

    final texto = String.fromCharCodes(cabeca.take(1024));
    final ok = switch (tipo) {
      _TipoArquivo.pdf => texto.contains('%PDF-'),
      _TipoArquivo.imagem => comecaCom([0xFF, 0xD8]) || // jpeg
          comecaCom([0x89, 0x50, 0x4E, 0x47]) || // png
          comecaCom('GIF8'.codeUnits) ||
          (comecaCom('RIFF'.codeUnits) && texto.contains('WEBP')),
      _TipoArquivo.audio => comecaCom('ID3'.codeUnits) ||
          comecaCom('OggS'.codeUnits) ||
          comecaCom('fLaC'.codeUnits) ||
          comecaCom('RIFF'.codeUnits) ||
          comecaCom('ftyp'.codeUnits, 4) ||
          (cabeca.length >= 2 &&
              cabeca[0] == 0xFF &&
              (cabeca[1] & 0xE0) == 0xE0),
    };
    if (!ok) {
      throw const DownloadOfflineException(
          'O servidor não devolveu o arquivo esperado.');
    }
  }

  // Remover e limpar, arquivo e registro juntos.

  Future<void> remover(String id) async {
    await _serializarRegistro(() async {
      final registrados = await _lerRegistro();
      for (final item in registrados.where((i) => i.id == id)) {
        final caminho = item.caminhoLocal;
        if (caminho != null) await _armazenamento.apagar(caminho);
      }
      await _gravarRegistro(registrados.where((i) => i.id != id).toList());
    });
  }

  Future<void> removerPorUrl(String url) async {
    final item = await itemPorUrl(url);
    if (item != null) await remover(item.id);
  }

  Future<void> limparAudios() => _limparTipo('audio', 'audios');

  Future<void> limparPdfs() => _limparTipo('pdf', 'biblioteca-pdfs');

  Future<void> _limparTipo(String tipo, String pasta) async {
    await _serializarRegistro(() async {
      await _armazenamento.apagarPasta(pasta);
      final registrados = await _lerRegistro();
      await _gravarRegistro(
          registrados.where((i) => i.tipo != tipo).toList());
    });
  }

  // Capas da biblioteca, igual ao bibliotecaCapasPrefetch real.

  Future<Map<String, String>> _indiceCapas() async {
    final prefs = await _prefs();
    final bruto = prefs.getString(_chaveIndiceCapas);
    if (bruto == null || bruto.isEmpty) return {};
    try {
      final dados = jsonDecode(bruto);
      if (dados is Map) {
        return {
          for (final e in dados.entries) '${e.key}': '${e.value}',
        };
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'offline_downloads'); }
    return {};
  }

  Future<ProgressoPrefetchOffline> estadoCapas() async {
    final indice = await _indiceCapas();
    var existentes = 0;
    for (final nome in indice.values) {
      if (await _armazenamento.existe('biblioteca-capas/$nome')) existentes++;
    }
    final prefs = await _prefs();
    final pronta = prefs.getString(_chaveCapasProntas) == '1' &&
        existentes > 0 &&
        existentes == indice.length;
    return ProgressoPrefetchOffline(
      feitos: existentes,
      total: indice.length,
      status: pronta
          ? StatusPrefetchOffline.pronto
          : StatusPrefetchOffline.aguardando,
    );
  }

  Future<String?> caminhoCapaLocal(String url) async {
    final nome = (await _indiceCapas())[url];
    if (nome == null) return null;
    return _armazenamento.caminhoAbsoluto('biblioteca-capas/$nome');
  }

  Future<ProgressoPrefetchOffline> baixarCapas({
    void Function(ProgressoPrefetchOffline progresso)? onProgresso,
  }) async {
    if (!await suportado) throw const OfflineIndisponivelException();
    final urls = await _fonte.urlsCapas();
    if (urls.isEmpty) {
      const progresso = ProgressoPrefetchOffline(
        status: StatusPrefetchOffline.erro,
        erro: 'Nenhuma capa encontrada na base agora.',
      );
      onProgresso?.call(progresso);
      return progresso;
    }
    final indice = await _indiceCapas();
    final pendentes = <String>[];
    var feitos = 0;
    for (final url in urls) {
      final nome = indice[url];
      if (nome != null &&
          await _armazenamento.existe('biblioteca-capas/$nome')) {
        feitos++;
      } else {
        pendentes.add(url);
      }
    }
    void emitir(StatusPrefetchOffline status, [String? erro]) =>
        onProgresso?.call(ProgressoPrefetchOffline(
          feitos: feitos,
          total: urls.length,
          status: status,
          erro: erro,
        ));
    emitir(StatusPrefetchOffline.baixando);
    var falhas = 0;
    var proxima = 0;
    var desdeUltimoIndice = 0;
    Future<void> trabalhadora() async {
      while (proxima < pendentes.length) {
        final url = pendentes[proxima++];
        final nome =
            '${sha256.convert(utf8.encode(url)).toString().substring(0, 32)}.${_extensaoValida(url, _TipoArquivo.imagem)}';
        try {
          await _baixarArquivo(
              url, 'biblioteca-capas/$nome', _TipoArquivo.imagem);
          indice[url] = nome;
          feitos++;
          // Indice salvo durante o lote: fechar o app no meio nao
          // obriga a rebaixar capa que ja esta no disco.
          if (++desdeUltimoIndice >= 25) {
            desdeUltimoIndice = 0;
            final prefs = await _prefs();
            await prefs.setString(_chaveIndiceCapas, jsonEncode(indice));
          }
        } catch (_) {
          falhas++;
        }
        emitir(StatusPrefetchOffline.baixando);
      }
    }

    await Future.wait(List.generate(8, (_) => trabalhadora()));
    final prefs = await _prefs();
    await prefs.setString(_chaveIndiceCapas, jsonEncode(indice));
    if (falhas == 0) {
      await prefs.setString(_chaveCapasProntas, '1');
      emitir(StatusPrefetchOffline.pronto);
      return ProgressoPrefetchOffline(
          feitos: feitos,
          total: urls.length,
          status: StatusPrefetchOffline.pronto);
    }
    await prefs.remove(_chaveCapasProntas);
    final erro = '$falhas capas não baixaram. Toque em baixar de novo.';
    emitir(StatusPrefetchOffline.erro, erro);
    return ProgressoPrefetchOffline(
        feitos: feitos,
        total: urls.length,
        status: StatusPrefetchOffline.erro,
        erro: erro);
  }

  Future<void> limparCapas() async {
    await _armazenamento.apagarPasta('biblioteca-capas');
    final prefs = await _prefs();
    await prefs.remove(_chaveIndiceCapas);
    await prefs.remove(_chaveCapasProntas);
  }

  // Leitura nativa, igual ao leituraNativaPrefetch real.

  static String _pastaLeitura(String tabela, String id) =>
      'leitura-nativa/${tabela}__${id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}';

  Future<ProgressoPrefetchOffline> estadoLeituraNativa() async {
    final arquivos = await _armazenamento.listar('leitura-nativa');
    final prontos = arquivos
        .where((a) => a.caminhoRelativo.endsWith('/content.json'))
        .length;
    final prefs = await _prefs();
    final pronta = prefs.getString(_chaveNativaPronta) == '1';
    return ProgressoPrefetchOffline(
      feitos: prontos,
      total: prontos,
      status: pronta
          ? StatusPrefetchOffline.pronto
          : StatusPrefetchOffline.aguardando,
    );
  }

  Future<Map<String, dynamic>?> leituraNativaLocal(
      String tabela, String id) async {
    final bytes = await _armazenamento
        .lerBytes('${_pastaLeitura(tabela, id)}/content.json');
    if (bytes == null) return null;
    try {
      final dados = jsonDecode(utf8.decode(bytes));
      return dados is Map ? Map<String, dynamic>.from(dados) : null;
    } catch (_) {
      return null;
    }
  }

  Future<ProgressoPrefetchOffline> baixarLeituraNativa({
    void Function(ProgressoPrefetchOffline progresso)? onProgresso,
  }) async {
    if (!await suportado) throw const OfflineIndisponivelException();
    final alvos = await _fonte.alvosLeituraNativa();
    if (alvos.isEmpty) {
      const progresso = ProgressoPrefetchOffline(
        status: StatusPrefetchOffline.erro,
        erro: 'Nenhum livro encontrado na base agora.',
      );
      onProgresso?.call(progresso);
      return progresso;
    }
    var feitos = 0;
    var falhas = 0;
    var proximo = 0;
    void emitir(StatusPrefetchOffline status, [String? erro]) =>
        onProgresso?.call(ProgressoPrefetchOffline(
          feitos: feitos,
          total: alvos.length,
          status: status,
          erro: erro,
        ));
    emitir(StatusPrefetchOffline.baixando);
    Future<void> trabalhadora() async {
      while (proximo < alvos.length) {
        final (tabela, id) = alvos[proximo++];
        try {
          await _cachearLeituraNativa(tabela, id);
        } catch (_) {
          falhas++;
        }
        feitos++;
        emitir(StatusPrefetchOffline.baixando);
      }
    }

    await Future.wait(List.generate(2, (_) => trabalhadora()));
    final prefs = await _prefs();
    if (falhas == 0) {
      await prefs.setString(_chaveNativaPronta, '1');
      emitir(StatusPrefetchOffline.pronto);
      return ProgressoPrefetchOffline(
          feitos: feitos,
          total: alvos.length,
          status: StatusPrefetchOffline.pronto);
    }
    await prefs.remove(_chaveNativaPronta);
    final erro = '$falhas livros não baixaram. Toque em baixar de novo.';
    emitir(StatusPrefetchOffline.erro, erro);
    return ProgressoPrefetchOffline(
        feitos: feitos,
        total: alvos.length,
        status: StatusPrefetchOffline.erro,
        erro: erro);
  }

  Future<bool> _cachearLeituraNativa(String tabela, String id) async {
    final pasta = _pastaLeitura(tabela, id);
    if (await _armazenamento.existe('$pasta/content.json')) return true;
    final linha = await _fonte.leituraNativa(tabela, id);
    if (linha == null) return false;
    var conteudo = linha['conteudo_md_refinado']?.toString() ?? '';
    // Imagens do markdown baixam para img/ e o texto aponta para o
    // arquivo local, igual ao real. Imagem que falhar fica com a URL.
    final padrao = RegExp(r'!\[([^\]]*)\]\((https?://[^\s)]+)\)');
    final urls = padrao.allMatches(conteudo).map((m) => m.group(2)!).toSet();
    final mapa = <String, String>{};
    for (final url in urls) {
      final nome =
          '${sha256.convert(utf8.encode(url)).toString().substring(0, 32)}.${_extensaoValida(url, _TipoArquivo.imagem)}';
      try {
        await _baixarArquivo(url, '$pasta/img/$nome', _TipoArquivo.imagem);
      } catch (_) {
        continue;
      }
      final absoluto = await _armazenamento.caminhoAbsoluto('$pasta/img/$nome');
      if (absoluto != null) mapa[url] = Uri.file(absoluto).toString();
    }
    conteudo = conteudo.replaceAllMapped(
        padrao, (m) => '![${m.group(1)}](${mapa[m.group(2)] ?? m.group(2)})');
    final payload = {
      'conteudo_md': conteudo,
      'sumario_json': linha['sumario_json'],
      'total_paginas': linha['total_paginas'],
      'refino_status': 'pronto',
    };
    await _armazenamento.gravarBytes(
        '$pasta/content.json', utf8.encode(jsonEncode(payload)));
    return true;
  }

  Future<void> limparLeituraNativa() async {
    await _armazenamento.apagarPasta('leitura-nativa');
    final prefs = await _prefs();
    await prefs.remove(_chaveNativaPronta);
  }
}
