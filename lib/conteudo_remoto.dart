// Conteudo pesado fora da build, arquitetura de Mason em
// 2026-12-21: texto no Supabase, imagem e audio no R2
// aplicativo-midias, cache local no aparelho e fallback
// honesto. Nada pesado entra no pacote: mapas, estudo, leis,
// capas, capas de lei e audio do Blog moram no servidor e so
// baixam quando a pessoa abre aquela tela.
//
// Convencao unica de caminho no R2: o mesmo caminho interno
// que o arquivo tinha em assets, sem o prefixo assets. Por
// exemplo assets/mapas/cp/personagem-cp-art-121.jpg vira
// mapas/cp/personagem-cp-art-121.jpg no bucket, e
// assets/capas-leis/lei-cover-cp.webp vira
// capas-leis/lei-cover-cp.webp. Quem sobe o acervo usa esta
// mesma convencao, sem renomear arquivo.
//
// Cache local: disco do aplicativo pela mesma pasta offline
// ja existente, conteudo-remoto/<hash>.<extensao>. Na web nao
// ha disco persistente neste build, entao o cache e so de
// memoria da sessao e nada finge offline depois de fechar a
// aba. Sem rede e sem cache, quem chamou mostra aviso honesto
// ou quadro vazio, nunca conteudo inventado.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'offline_store.dart';
import 'r2_compartilhado.dart';
import 'registro_erros.dart';

/// URL publica no R2 de um caminho de conteudo. Aceita o
/// caminho antigo de asset, o caminho interno do bucket ou
/// uma URL http pronta, que volta normalizada para o bucket
/// compartilhado. Vazio volta vazio, sem inventar endereco.
String urlR2Conteudo(String caminho) {
  var limpo = caminho.trim();
  if (limpo.isEmpty) return '';
  if (limpo.startsWith('http://') || limpo.startsWith('https://')) {
    return normalizarUrlR2Compartilhado(limpo);
  }
  if (limpo.startsWith('assets/')) limpo = limpo.substring(7);
  while (limpo.startsWith('/')) {
    limpo = limpo.substring(1);
  }
  if (limpo.isEmpty) return '';
  return '$r2BaseCompartilhado/$limpo';
}

/// Cache local do conteudo remoto, disco quando existe e
/// memoria da sessao sempre. Chave e o hash da URL ou da
/// chave logica do Supabase, nunca o caminho cru, para nao
/// colidir nem vazar nome de arquivo no aparelho.
class CacheConteudoRemoto {
  CacheConteudoRemoto._();

  /// Injetavel para teste, igual ao armazenamento offline.
  static ArmazenamentoOffline armazenamento = criarArmazenamentoOffline();

  static final _memoria = <String, Uint8List>{};
  static final _baixando = <String, Future<Uint8List?>>{};

  /// Carimbo de quando cada chave entrou no cache, memoria da
  /// sessao e espelho em disco ao lado do arquivo. Sem carimbo
  /// o cache central nunca vencia e conteudo corrigido no
  /// servidor nao chegava ao aparelho.
  static final _carimbos = <String, DateTime>{};
  static final _revalidando = <String>{};

  /// TTL curto padrao do conteudo remoto. Vencido nao apaga:
  /// a tela mostra o cache na hora e a revalidacao em segundo
  /// plano troca para a proxima abertura, offline intacto.
  static const ttlPadrao = Duration(hours: 6);

  /// TTL do JSON de catalogo e artigos, que muda mais rapido
  /// que imagem de mapa ou capa.
  static const ttlJson = Duration(minutes: 30);

  static String _caminhoCache(String chave, {String extensao = 'bin'}) {
    final hash = sha256.convert(utf8.encode(chave)).toString();
    final ext = extensao.replaceAll(RegExp(r'[^a-z0-9]'), '');
    return 'conteudo-remoto/$hash.${ext.isEmpty ? 'bin' : ext}';
  }

  static String _extensaoDe(String url) {
    final caminho = Uri.tryParse(url)?.path ?? url;
    final ponto = caminho.lastIndexOf('.');
    if (ponto < 0 || ponto == caminho.length - 1) return 'bin';
    return caminho.substring(ponto + 1).toLowerCase();
  }

  static void _guardarMemoria(String chave, Uint8List bytes) {
    // Teto simples de sessao: imagem de mapa e capa sao
    // pequenas, audio grande nao entra aqui. Passou de 80
    // itens, sai o mais antigo.
    _memoria.remove(chave);
    _memoria[chave] = bytes;
    while (_memoria.length > 80) {
      _memoria.remove(_memoria.keys.first);
    }
  }

  /// Bytes do cache local, memoria primeiro e disco depois.
  /// Null quando nunca baixou neste aparelho.
  static Future<Uint8List?> lerBytesCache(String chave) async {
    final emMemoria = _memoria[chave];
    if (emMemoria != null) return emMemoria;
    try {
      final doDisco = await armazenamento.lerBytes(
        _caminhoCache(chave, extensao: _extensaoDe(chave)),
      );
      if (doDisco != null && doDisco.isNotEmpty) {
        final bytes = Uint8List.fromList(doDisco);
        _guardarMemoria(chave, bytes);
        return bytes;
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'conteudo_remoto_cache');
    }
    return null;
  }

  /// Idade do cache da chave. Null quando nao ha carimbo, por
  /// exemplo cache gravado por build antiga, e ai a chave conta
  /// como vencida para revalidar uma vez e ganhar carimbo.
  static Future<Duration?> idadeCache(String chave) async {
    final emMemoria = _carimbos[chave];
    if (emMemoria != null) return DateTime.now().difference(emMemoria);
    try {
      final bruto = await armazenamento.lerBytes(
        '${_caminhoCache(chave, extensao: _extensaoDe(chave))}.carimbo',
      );
      final millis = int.tryParse(utf8.decode(bruto ?? const []));
      if (millis != null) {
        final quando = DateTime.fromMillisecondsSinceEpoch(millis);
        _carimbos[chave] = quando;
        return DateTime.now().difference(quando);
      }
    } catch (_) {
      // Sem carimbo legivel, vencido e o caminho seguro.
    }
    return null;
  }

  /// Cache vencido pelo TTL pedido. Sem carimbo tambem vence,
  /// para cache de build antiga revalidar em segundo plano.
  static Future<bool> cacheVencido(
    String chave, {
    Duration ttl = ttlPadrao,
  }) async {
    final idade = await idadeCache(chave);
    return idade == null || idade > ttl;
  }

  static Future<void> gravarBytesCache(
    String chave,
    List<int> bytes, {
    bool guardarMemoria = true,
  }) async {
    if (bytes.isEmpty) return;
    _carimbos[chave] = DateTime.now();
    if (guardarMemoria) _guardarMemoria(chave, Uint8List.fromList(bytes));
    try {
      await armazenamento.gravarBytes(
        _caminhoCache(chave, extensao: _extensaoDe(chave)),
        bytes,
      );
      // Carimbo em disco para o TTL valer entre aberturas do
      // aplicativo, nao so na sessao. Falha aqui nao perde o
      // conteudo, so volta a tratar a chave como vencida.
      await armazenamento.gravarBytes(
        '${_caminhoCache(chave, extensao: _extensaoDe(chave))}.carimbo',
        utf8.encode('${DateTime.now().millisecondsSinceEpoch}'),
      );
    } catch (_) {
      // Web sem disco persistente: fica so na memoria da
      // sessao, sem fingir que gravou para depois.
    }
  }

  /// Baixa do R2 com cache local. Cache primeiro, porque
  /// imagem e audio do acervo nao mudam de nome: o mesmo
  /// caminho e o mesmo arquivo. Sem cache e sem rede, ou com
  /// resposta que nao e sucesso, devolve null e quem chamou
  /// mostra o fallback honesto. Pedidos iguais ao mesmo
  /// tempo dividem o mesmo download.
  static Future<Uint8List?> baixarBytes(
    String url, {
    Duration timeout = const Duration(seconds: 20),
    bool guardarMemoria = true,
    Duration ttl = ttlPadrao,
  }) async {
    final endereco = urlR2Conteudo(url);
    if (endereco.isEmpty) return null;
    final emCache = await lerBytesCache(endereco);
    if (emCache != null) {
      // Cache fresco volta sem rede. Vencido volta na hora do
      // mesmo jeito e revalida em segundo plano, uma vez por
      // chave, sem segurar a tela nem quebrar o offline: se a
      // rede falhar, o cache antigo continua valendo.
      if (await cacheVencido(endereco, ttl: ttl)) {
        _revalidarBytes(endereco, timeout: timeout);
      }
      return emCache;
    }
    return _baixando.putIfAbsent(
      endereco,
      () => _baixarBytesRede(
        endereco,
        timeout: timeout,
        guardarMemoria: guardarMemoria,
      ),
    );
  }

  static void _revalidarBytes(String endereco, {required Duration timeout}) {
    if (!_revalidando.add(endereco)) return;
    unawaited(
      _baixarBytesRede(endereco, timeout: timeout, guardarMemoria: true)
          .catchError((_) => null)
          .whenComplete(() => _revalidando.remove(endereco)),
    );
  }

  static Future<Uint8List?> _baixarBytesRede(
    String endereco, {
    required Duration timeout,
    required bool guardarMemoria,
  }) async {
    try {
      final resposta = await http.get(Uri.parse(endereco)).timeout(timeout);
      if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
        return null;
      }
      if (resposta.bodyBytes.isEmpty) return null;
      await gravarBytesCache(
        endereco,
        resposta.bodyBytes,
        guardarMemoria: guardarMemoria,
      );
      return resposta.bodyBytes;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'conteudo_remoto_download');
      return null;
    } finally {
      _baixando.remove(endereco);
    }
  }

  /// Texto do R2, por exemplo o indice de capas. Rede
  /// primeiro para indice novo valer, cache local como
  /// reserva honesta quando a rede falha.
  static Future<String?> baixarTexto(String url) async {
    final endereco = urlR2Conteudo(url);
    if (endereco.isEmpty) return null;
    try {
      final resposta = await http
          .get(Uri.parse(endereco))
          .timeout(const Duration(seconds: 15));
      if (resposta.statusCode >= 200 && resposta.statusCode < 300) {
        final texto = utf8.decode(resposta.bodyBytes);
        if (texto.isNotEmpty) {
          await gravarBytesCache(endereco, resposta.bodyBytes);
          return texto;
        }
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'conteudo_remoto_texto');
    }
    final emCache = await lerBytesCache(endereco);
    return emCache == null ? null : utf8.decode(emCache);
  }

  /// Audio do R2 pronto para o player: baixa uma vez, grava
  /// no cache local e devolve o caminho absoluto no aparelho.
  /// Na web, ou sem baixar, devolve null e quem chamou toca
  /// pela URL direta, sem fingir arquivo local.
  static Future<String?> caminhoAudioCache(String url) async {
    final endereco = urlR2Conteudo(url);
    if (endereco.isEmpty) return null;
    final caminho = _caminhoCache(endereco, extensao: _extensaoDe(endereco));
    try {
      final existente = await armazenamento.caminhoAbsoluto(caminho);
      if (existente != null) return existente;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'conteudo_remoto-audio-cache');
    }
    final bytes = await baixarBytes(endereco, guardarMemoria: false);
    if (bytes == null) return null;
    try {
      return await armazenamento.caminhoAbsoluto(caminho);
    } catch (_) {
      return null;
    }
  }

  /// Caminho do audio somente se ja estiver no cache local,
  /// sem baixar nada. Null na primeira abertura, e quem
  /// chamou toca em fluxo da URL enquanto o cache enche em
  /// segundo plano, sem baixar o mesmo arquivo duas vezes
  /// segurando o play.
  static Future<String?> caminhoAudioSeEmCache(String url) async {
    final endereco = urlR2Conteudo(url);
    if (endereco.isEmpty) return null;
    try {
      return await armazenamento.caminhoAbsoluto(
        _caminhoCache(endereco, extensao: _extensaoDe(endereco)),
      );
    } catch (_) {
      return null;
    }
  }

  /// JSON vindo do Supabase guardado no aparelho, por chave
  /// logica como artigo_estudo_conteudo/cp/121 ou
  /// vade_mecum_artigos/cp. Reabrir sem rede mostra o que ja
  /// foi baixado de verdade, nunca texto gerado na hora.
  static Future<Object?> lerJsonCache(String chave) async {
    final bytes = await lerBytesCache('supabase:$chave');
    if (bytes == null) return null;
    try {
      return jsonDecode(utf8.decode(bytes));
    } catch (_) {
      return null;
    }
  }

  /// JSON em cache vencido pelo TTL curto. Quem le JSON usa
  /// isto para revalidar em segundo plano so quando venceu, em
  /// vez de ir a rede em toda abertura da tela.
  static Future<bool> jsonCacheVencido(
    String chave, {
    Duration ttl = ttlJson,
  }) => cacheVencido('supabase:$chave', ttl: ttl);

  static Future<void> gravarJsonCache(String chave, Object? valor) async {
    if (valor == null) return;
    // Memoria tambem: na web nao ha disco persistente e a
    // sessao precisa reaproveitar o que ja baixou.
    await gravarBytesCache('supabase:$chave', utf8.encode(jsonEncode(valor)));
  }
}

/// Imagem do R2 com cache local, no lugar do Image.asset dos
/// acervos pesados. Enquanto baixa mostra o [carregando] ou
/// um quadro vazio do mesmo tamanho, sem pulo de layout.
/// Sem rede e sem cache mostra o [erro] ou icone de imagem,
/// nunca outra imagem fingindo ser esta.
class ImagemConteudoRemoto extends StatefulWidget {
  const ImagemConteudoRemoto({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.cacheWidth,
    this.filterQuality = FilterQuality.medium,
    this.semanticLabel,
    this.carregando,
    this.erro,
  });

  final String url;
  final BoxFit fit;
  final Alignment alignment;
  final int? cacheWidth;
  final FilterQuality filterQuality;
  final String? semanticLabel;
  final Widget? carregando;
  final Widget? erro;

  @override
  State<ImagemConteudoRemoto> createState() => _ImagemConteudoRemotoState();
}

class _ImagemConteudoRemotoState extends State<ImagemConteudoRemoto> {
  // Futuro guardado fora do build: reconstrucao da tela nao
  // cria download novo nem volta ao quadro vazio, regra 613.
  late Future<Uint8List?> _futuro;

  @override
  void initState() {
    super.initState();
    _futuro = _baixar();
  }

  @override
  void didUpdateWidget(ImagemConteudoRemoto antiga) {
    super.didUpdateWidget(antiga);
    if (antiga.url != widget.url) _futuro = _baixar();
  }

  Future<Uint8List?> _baixar() {
    final endereco = urlR2Conteudo(widget.url);
    if (endereco.isEmpty) return Future<Uint8List?>.value(null);
    return CacheConteudoRemoto.baixarBytes(endereco);
  }

  @override
  Widget build(BuildContext context) {
    final endereco = urlR2Conteudo(widget.url);
    if (endereco.isEmpty) return widget.erro ?? const SizedBox.expand();
    return FutureBuilder<Uint8List?>(
      future: _futuro,
      builder: (context, snap) {
        final bytes = snap.data;
        if (bytes != null && bytes.isNotEmpty) {
          return Image.memory(
            bytes,
            width: double.infinity,
            height: double.infinity,
            fit: widget.fit,
            alignment: widget.alignment,
            cacheWidth: widget.cacheWidth,
            filterQuality: widget.filterQuality,
            semanticLabel: widget.semanticLabel,
            errorBuilder: (_, __, ___) =>
                widget.erro ?? const SizedBox.expand(),
          );
        }
        if (snap.connectionState != ConnectionState.done) {
          return widget.carregando ?? const SizedBox.expand();
        }
        return widget.erro ??
            const Center(
              child: Icon(
                Icons.image_not_supported_outlined,
                size: 40,
                color: Color(0xFF9E9E9E),
              ),
            );
      },
    );
  }
}

/// Cliente Supabase do conteudo, null sem chave publica na
/// build ou sem inicializar. Quem chamou mostra fallback
/// honesto, nunca libera conteudo por falta de chave.
SupabaseClient? clienteSupabaseConteudo() {
  if (supabaseAnonKeyVacatio.isEmpty) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}

/// Codigo do catalogo do aplicativo para o slug real de
/// vade_mecum_leis no Supabase Estudos. O catalogo nasceu com
/// siglas antigas, como cf88, eca e lep, e o banco usa cf,
/// estatuto-eca e lei-lep. Sem este mapa a lei abria vazia ou
/// so com amostra antiga, erro visto no Galaxy em 2026-12-24
/// no CPC com zero artigos e na CF so com o artigo 5.
const Map<String, String> slugBancoPorCodigoLeiEstudos = {
  'cf88': 'cf',
  'cflor': 'cflorestal',
  'cagua': 'ca',
  'cmin': 'cdm',
  'ctel': 'cbt',
  'eca': 'estatuto-eca',
  'ei': 'estatuto-idoso',
  'epd': 'estatuto-pessoa-deficiencia',
  'eir': 'estatuto-igualdade-racial',
  'ec': 'estatuto-cidade',
  'ed': 'estatuto-desarmamento',
  'eoab': 'estatuto-oab',
  'et': 'estatuto-torcedor',
  'ej': 'estatuto-juventude',
  'em': 'estatuto-militares',
  'eind': 'estatuto-indio',
  'eterra': 'estatuto-terra',
  'emig': 'estatuto-migracao',
  'eref': 'estatuto-refugiado',
  'emet': 'estatuto-metropole',
  'eme': 'lc-simples-nacional',
  'epc': 'estatuto-cancer',
  'lep': 'lei-lep',
  'lmp': 'lei-maria-penha',
  'ld': 'lei-drogas',
  'loc': 'lei-organizacoes-criminosas',
  'laa': 'lei-abuso-autoridade',
  'lit': 'lei-interceptacao-telefonica',
  'l8112': 'lei-servidor',
  'lia': 'lei-improbidade',
  'nll': 'lei-licitacoes',
  'lms': 'lei-mandado-seguranca',
  'lacp': 'lei-acao-civil-publica',
  'lgpd': 'lei-lgpd',
  'mci': 'lei-marco-civil',
  'lf': 'lei-falencia',
  'la': 'lei-arbitragem',
  'li': 'lei-inquilinato',
  'lrp': 'lei-registros-publicos',
  'loman': 'lc-loman',
  'lat': 'lei-antiterrorismo',
  'lindb': 'lei-lindb',
  'lch': 'lei-crimes-hediondos',
  'ltort': 'lei-tortura',
  'lca': 'lei-crimes-ambientais',
  'llav': 'lei-lavagem-dinheiro',
  'lpaf': 'lei-processo-administrativo',
  'lrf': 'lei-lrf',
  'lai': 'lei-acesso-informacao',
  'lap': 'lei-acao-popular',
  'lcp': 'lei-contravencoes',
  'lsa': 'lei-sa',
  'lpi': 'cpi',
  'lace': 'lei-anticorrupcao',
  'lcon': 'lei-concessoes',
  'lppp': 'lei-ppp',
  'lhd': 'lei-habeas-data',
  'lfl': 'lei-ficha-limpa',
  'lcsf': 'lei-crimes-financeiro',
  'line': 'lc-inelegibilidades',
  'ces': 'decreto-etica',
  'lbps': 'lei-beneficios',
  'lcss': 'lei-custeio',
  'lpc': 'complementar',
  'ced2015': 'codigo-etica-oab-2015',
  'ced1995': 'codigo-etica-oab-1995',
  'reg_oab': 'regulamento-geral-oab',
  'prov205': 'provimento-205-2021-oab',
  'prov188': 'provimento-188-2018-oab',
  'prov112': 'provimento-112-2006-oab',
  'prov144': 'provimento-144-2011-oab',
  'res02': 'resolucao-02-2015-oab',
  'res01': 'resolucao-01-2011-oab',
};

String slugBancoLeiEstudos(String slug, {String tabela = ''}) {
  final id = slug.trim().toLowerCase();
  final mapeado = slugBancoPorCodigoLeiEstudos[id];
  if (mapeado != null) return mapeado;
  final tabelaLimpa = tabela.trim().toLowerCase();
  // Tabela antiga do catalogo, como CPC_CODIGO_PROCESSO_CIVIL,
  // nao e slug do banco. So aceita tabela que ja nasce em
  // formato de slug, como cf e constituicao-1969.
  if (RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$').hasMatch(tabelaLimpa) &&
      tabelaLimpa != id &&
      tabela.trim() == tabelaLimpa) {
    return tabelaLimpa;
  }
  return id;
}

bool _chaveSeguraConsulta(String valor) =>
    RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(valor);

/// Artigos de uma lei em vade_mecum_artigos, texto no
/// Supabase e cache local por lei no aparelho. Resolve a lei
/// em vade_mecum_leis pelo slug do catalogo, pela tabela do
/// catalogo ou pelo id, nesta ordem, sem inventar lei. Sem
/// rede e sem cache devolve lista vazia, e a tela avisa que
/// nao carregou em vez de mostrar amostra como lei completa.
/// Cache presente volta na hora e atualiza em segundo plano
/// para a proxima abertura.
Future<List<Map<String, dynamic>>> buscarArtigosLeiRemota({
  required String slug,
  String tabela = '',
  String nome = '',
}) async {
  final id = slug.trim().toLowerCase();
  if (!_chaveSeguraConsulta(id)) return const [];
  final slugBanco = slugBancoLeiEstudos(id, tabela: tabela);
  final chaveCache = 'vade_mecum_artigos_v2/$slugBanco';
  final doAparelho = await CacheConteudoRemoto.lerJsonCache(chaveCache);
  if (doAparelho is List && doAparelho.isNotEmpty) {
    // TTL curto: cache fresco abre sem rede, vencido abre do
    // cache e revalida em segundo plano para a proxima vez.
    if (await CacheConteudoRemoto.jsonCacheVencido(chaveCache)) {
      unawaited(
        _atualizarArtigosLeiRemota(slugBanco, tabela: tabela, nome: nome),
      );
    }
    return doAparelho
        .whereType<Map>()
        .map((l) => Map<String, dynamic>.from(l))
        .toList();
  }
  return _atualizarArtigosLeiRemota(slugBanco, tabela: tabela, nome: nome);
}

/// Numeros dos artigos de uma lei, consulta leve regra 673:
/// lista de Pilulas so precisa numero e capitulo, baixar o
/// texto integral de todos os artigos travava a abertura.
/// Cache proprio, nao mistura com o cache completo do Vade.
Future<List<Map<String, dynamic>>> buscarNumerosArtigosLeiRemota({
  required String slug,
}) async {
  final id = slug.trim().toLowerCase();
  if (!_chaveSeguraConsulta(id)) return const [];
  final slugBanco = slugBancoLeiEstudos(id);
  final chaveCache = 'vade_mecum_numeros_v1/$slugBanco';
  final doAparelho = await CacheConteudoRemoto.lerJsonCache(chaveCache);
  if (doAparelho is List && doAparelho.isNotEmpty) {
    return doAparelho
        .whereType<Map>()
        .map((l) => Map<String, dynamic>.from(l))
        .toList();
  }
  final db = clienteSupabaseConteudo();
  if (db == null) return const [];
  try {
    String leiId = '';
    for (final valor in {slugBanco, id}) {
      if (!_chaveSeguraConsulta(valor)) continue;
      try {
        final linha = await db
            .from('vade_mecum_leis')
            .select('id')
            .eq('slug', valor)
            .limit(1)
            .maybeSingle()
            .timeout(const Duration(seconds: 8));
        leiId = '${linha?['id'] ?? ''}'.trim();
      } catch (_) {
        leiId = '';
      }
      if (leiId.isNotEmpty) break;
    }
    if (leiId.isEmpty) return const [];
    final linhas = <Map<String, dynamic>>[];
    const tamanhoPagina = 1000;
    for (var inicio = 0; ; inicio += tamanhoPagina) {
      final pagina = await db
          .from('vade_mecum_artigos')
          .select('numero,epigrafe,ordem')
          .eq('lei_id', leiId)
          .order('ordem', ascending: true)
          .range(inicio, inicio + tamanhoPagina - 1)
          .timeout(const Duration(seconds: 20));
      final lote = pagina.cast<Map<String, dynamic>>();
      linhas.addAll(lote);
      if (lote.length < tamanhoPagina) break;
    }
    final numeros = linhas
        .map(
          (l) => <String, dynamic>{
            'numero': '${l['numero'] ?? ''}',
            'epigrafe': '${l['epigrafe'] ?? ''}',
            'ordem': l['ordem'] ?? 0,
          },
        )
        .toList();
    if (numeros.isNotEmpty) {
      await CacheConteudoRemoto.gravarJsonCache(chaveCache, numeros);
    }
    return numeros;
  } catch (_) {
    return const [];
  }
}

/// Texto de UM artigo, regra 679: abrir licao nao baixa a
/// lei inteira. Antes a licao chamava buscarArtigosLeiRemota,
/// que pagina de 400 em 400 o texto e o estudo de todos os
/// artigos, CC com 2.083 artigos sao 6 paginas em fila so
/// para usar 1 texto. Agora cache por artigo, consulta leve
/// so numero e texto daquele numero, numero repetido vale o
/// texto oficial mais completo. Cache presente volta na
/// hora, abertura do ja visto instantanea.
final _leiIdPorSlug = <String, String>{};
final _textoArtigoEmVoo = <String, Future<String>>{};

String normalizarNumeroArtigoEstudos(String valor) =>
    valor.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]'), '');

Future<String> buscarTextoArtigoLeiRemota({
  required String slug,
  required String numero,
  String nome = '',
}) {
  final id = slug.trim().toLowerCase();
  final numeroNorm = normalizarNumeroArtigoEstudos(numero);
  if (!_chaveSeguraConsulta(id) || numeroNorm.isEmpty) {
    return Future.value('');
  }
  final slugBanco = slugBancoLeiEstudos(id);
  final chaveCache = 'vade_mecum_artigo_texto_v1/$slugBanco/$numeroNorm';
  return _textoArtigoEmVoo.putIfAbsent(chaveCache, () async {
    try {
      final doAparelho = await CacheConteudoRemoto.lerJsonCache(chaveCache);
      if (doAparelho is Map &&
          '${doAparelho['texto'] ?? ''}'.trim().isNotEmpty) {
        return '${doAparelho['texto']}';
      }
      final db = clienteSupabaseConteudo();
      if (db == null) return '';
      var leiId = _leiIdPorSlug[slugBanco] ?? '';
      if (leiId.isEmpty) {
        for (final valor in {slugBanco, id}) {
          if (!_chaveSeguraConsulta(valor)) continue;
          try {
            final linha = await db
                .from('vade_mecum_leis')
                .select('id')
                .eq('slug', valor)
                .limit(1)
                .maybeSingle()
                .timeout(const Duration(seconds: 8));
            leiId = '${linha?['id'] ?? ''}'.trim();
          } catch (_) {
            leiId = '';
          }
          if (leiId.isNotEmpty) break;
        }
        if (leiId.isEmpty && nome.trim().isNotEmpty) {
          final linha = await db
              .from('vade_mecum_leis')
              .select('id')
              .ilike('nome', nome.trim())
              .limit(1)
              .maybeSingle()
              .timeout(const Duration(seconds: 8));
          leiId = '${linha?['id'] ?? ''}'.trim();
        }
        if (leiId.isNotEmpty) _leiIdPorSlug[slugBanco] = leiId;
      }
      if (leiId.isEmpty) return '';
      final variantes = <String>{
        numero.trim(),
        numeroNorm,
        numeroNorm.toUpperCase(),
      }..removeWhere((v) => v.isEmpty || v.contains(','));
      final filtro = variantes.map((v) => 'numero.eq.$v').join(',');
      final linhas = await db
          .from('vade_mecum_artigos')
          .select('numero,texto')
          .eq('lei_id', leiId)
          .or(filtro)
          .limit(10)
          .timeout(const Duration(seconds: 12));
      var texto = '';
      for (final linha in linhas.cast<Map<String, dynamic>>()) {
        if (normalizarNumeroArtigoEstudos('${linha['numero'] ?? ''}') !=
            numeroNorm) {
          continue;
        }
        final candidato = '${linha['texto'] ?? ''}'.trim();
        if (candidato.length > texto.length) texto = candidato;
      }
      if (texto.isNotEmpty) {
        await CacheConteudoRemoto.gravarJsonCache(chaveCache, {
          'numero': numeroNorm,
          'texto': texto,
        });
      }
      return texto;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'vade_mecum_artigo_texto');
      return '';
    } finally {
      _textoArtigoEmVoo.remove(chaveCache);
    }
  });
}

Future<List<Map<String, dynamic>>> _atualizarArtigosLeiRemota(
  String slug, {
  String tabela = '',
  String nome = '',
}) async {
  final db = clienteSupabaseConteudo();
  if (db == null) return const [];
  try {
    String leiId = '';
    // vade_mecum_leis real tem slug e nome, nao tem
    // tabela_nome e id e uuid. Consultar coluna que nao
    // existe so gastava tempo e escondia o slug certo.
    final candidatos = <(String, String)>[
      ('slug', slugBancoLeiEstudos(slug, tabela: tabela)),
      ('slug', slug),
    ];
    for (final (coluna, valor) in candidatos) {
      if (!_chaveSeguraConsulta(valor)) continue;
      try {
        final linha = await db
            .from('vade_mecum_leis')
            .select('id')
            .eq(coluna, valor)
            .limit(1)
            .maybeSingle()
            .timeout(const Duration(seconds: 8));
        leiId = '${linha?['id'] ?? ''}'.trim();
      } catch (_) {
        // Coluna que nao existe nesta VPS nao derruba as
        // outras tentativas de resolver a mesma lei.
        leiId = '';
      }
      if (leiId.isNotEmpty) break;
    }
    if (leiId.isEmpty && nome.trim().isNotEmpty) {
      final linha = await db
          .from('vade_mecum_leis')
          .select('id')
          .ilike('nome', nome.trim())
          .limit(1)
          .maybeSingle()
          .timeout(const Duration(seconds: 8));
      leiId = '${linha?['id'] ?? ''}'.trim();
    }
    if (leiId.isEmpty) return const [];
    // Paginado de 400 em 400 com range, so colunas usadas.
    // Antes select aberto com limite 5000 trazia transcricao
    // e estudo de todos os artigos, estourava tempo no
    // celular e o teto do PostgREST cortava lei grande.
    final linhas = <Map<String, dynamic>>[];
    const tamanhoPagina = 400;
    for (var inicio = 0; ; inicio += tamanhoPagina) {
      final pagina = await db
          .from('vade_mecum_artigos')
          .select(
            'id,numero,epigrafe,texto,ordem,audio_url,audio_duracao_segundos,audio_transcricao,audio_roteiro,audio_ideia_titulo,audio_ideia_central,audio_ideia_complemento,audio_resumo_cornell,audio_formula,audio_termos,audio_exemplo',
          )
          .eq('lei_id', leiId)
          .order('ordem', ascending: true)
          .range(inicio, inicio + tamanhoPagina - 1)
          .timeout(const Duration(seconds: 20));
      final lote = pagina.cast<Map<String, dynamic>>();
      linhas.addAll(lote);
      if (lote.length < tamanhoPagina) break;
    }
    final artigos = linhas
        .cast<Map<String, dynamic>>()
        .map(
          (l) => <String, dynamic>{
            'id': '${l['id'] ?? ''}',
            'numero': '${l['numero'] ?? ''}',
            'epigrafe': '${l['epigrafe'] ?? l['titulo'] ?? ''}',
            'texto': '${l['texto'] ?? ''}',
            'ordem': l['ordem'] ?? 0,
            'capitulo': '',
            // Audioaula Lei Seca do artigo, pilotos codigos
            // artigos 1 a 3 ordem Wesley 2026-12-23: audio e
            // estudo vem do banco, nada embutido na abertura.
            'audio_url': '${l['audio_url'] ?? ''}',
            'audio_duracao_segundos': l['audio_duracao_segundos'],
            'audio_transcricao': l['audio_transcricao'],
            'audio_roteiro': '${l['audio_roteiro'] ?? ''}',
            'audio_ideia_titulo': '${l['audio_ideia_titulo'] ?? ''}',
            'audio_ideia_central': '${l['audio_ideia_central'] ?? ''}',
            'audio_ideia_complemento': '${l['audio_ideia_complemento'] ?? ''}',
            'audio_resumo_cornell': l['audio_resumo_cornell'],
            'audio_formula': l['audio_formula'],
            'audio_termos': l['audio_termos'],
            'audio_exemplo': l['audio_exemplo'],
          },
        )
        .where((l) => '${l['texto']}'.trim().isNotEmpty)
        .toList();
    if (artigos.isNotEmpty) {
      await CacheConteudoRemoto.gravarJsonCache(
        'vade_mecum_artigos_v2/$slug',
        artigos,
      );
    }
    return artigos;
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'vade_mecum_artigos_remoto');
    return const [];
  }
}

/// Catalogo de leis em vade_mecum_leis, com cache local.
/// Vazio sem rede e sem cache, sem fingir catalogo.
Future<List<Map<String, dynamic>>> buscarCatalogoLeisRemoto() async {
  const chaveCache = 'vade_mecum_leis/catalogo';
  final doAparelho = await CacheConteudoRemoto.lerJsonCache(chaveCache);
  final emCache = doAparelho is List
      ? doAparelho
            .whereType<Map>()
            .map((l) => Map<String, dynamic>.from(l))
            .toList()
      : const <Map<String, dynamic>>[];
  final db = clienteSupabaseConteudo();
  if (db == null) return emCache;
  if (emCache.isNotEmpty &&
      !await CacheConteudoRemoto.jsonCacheVencido(chaveCache)) {
    return emCache;
  }
  try {
    final linhas = await db
        .from('vade_mecum_leis')
        .select()
        .order('nome', ascending: true)
        .limit(500)
        .timeout(const Duration(seconds: 12));
    final leis = linhas.cast<Map<String, dynamic>>();
    if (leis.isNotEmpty) {
      await CacheConteudoRemoto.gravarJsonCache(chaveCache, leis);
      return leis;
    }
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'vade_mecum_leis_remoto');
  }
  return emCache;
}

/// Linhas de mapas_conteudo, a tabela dos mapas mentais e
/// das coordenadas no Supabase. Leitura tolerante ao desenho
/// final da tabela: select aberto e filtro pela chave que
/// existir, item_key, chave ou lei_slug com artigo. Tabela
/// ainda nao aplicada, sem rede ou sem linha devolve vazio e
/// quem chamou cai para visuais_juridicos ou aviso honesto,
/// nunca mapa inventado.
Future<List<Map<String, dynamic>>> buscarMapasConteudo({
  String itemKey = '',
  String leiSlug = '',
  int limite = 0,
}) async {
  final db = clienteSupabaseConteudo();
  if (db == null) return const [];
  final filtros = <(String, String)>[
    if (itemKey.trim().isNotEmpty) ('item_key', itemKey.trim()),
    if (itemKey.trim().isNotEmpty) ('chave', itemKey.trim()),
    if (leiSlug.trim().isNotEmpty) ('lei_slug', leiSlug.trim()),
  ];
  if (filtros.isEmpty) {
    try {
      // Paginado de 1000 em 1000 ate acabar: o PostgREST corta
      // consulta grande e o acervo de mapas passa de 11 mil
      // visuais. Sem teto silencioso, limite positivo so quando
      // quem chamou pede corte nomeado.
      final todas = <Map<String, dynamic>>[];
      while (limite <= 0 || todas.length < limite) {
        final linhas = await db
            .from('mapas_conteudo')
            .select()
            .range(
              todas.length,
              limite > 0 && todas.length + 999 >= limite
                  ? limite - 1
                  : todas.length + 999,
            )
            .timeout(const Duration(seconds: 20));
        final lote = linhas.cast<Map<String, dynamic>>();
        if (lote.isEmpty) break;
        todas.addAll(lote);
        if (lote.length < 1000) break;
      }
      return todas;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'mapas_conteudo');
      return const [];
    }
  }
  for (final (coluna, valor) in filtros) {
    try {
      // Paginado de 1000 em 1000 igual ao caminho sem filtro:
      // limite disfarcado cortava visual alem de 1000 calado.
      final resultado = <Map<String, dynamic>>[];
      for (var inicio = 0; ; inicio += 1000) {
        final fim = limite > 0 && inicio + 999 >= limite
            ? limite - 1
            : inicio + 999;
        final linhas = await db
            .from('mapas_conteudo')
            .select()
            .eq(coluna, valor)
            .range(inicio, fim)
            .timeout(const Duration(seconds: 12));
        final lote = linhas.cast<Map<String, dynamic>>();
        resultado.addAll(lote);
        if (lote.length < fim - inicio + 1) break;
        if (limite > 0 && resultado.length >= limite) break;
      }
      if (resultado.isNotEmpty) return resultado;
    } catch (_) {
      // Coluna de outro desenho da tabela: tenta a proxima
      // chave conhecida sem derrubar a tela.
    }
  }
  return const [];
}
