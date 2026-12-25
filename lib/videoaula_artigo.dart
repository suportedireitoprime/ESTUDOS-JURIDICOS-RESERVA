// Videoaula do artigo: tres opcoes do tema para a pessoa escolher.
//
// A busca ao vivo usa a YouTube Data API v3 somente no servidor,
// pela Edge Function videoaula-artigo-youtube do Supabase Estudos.
// A chave do Google nunca entra no aplicativo. Enquanto a funcao ou
// a chave nao estiverem ativadas na VPS, a tela cai para o catalogo
// real de Videoaulas do APP.PRIME, ja importado no Supabase Estudos,
// e para a reserva embutida. A fonte aparece na tela, sem fingir que
// o catalogo e a busca ao vivo.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'google_leitura.dart';
import 'metricas_supabase.dart';
import 'registro_erros.dart';
import 'tema_estudos.dart';
import 'videoaulas_catalogo.dart';

const _fundoVideoAulaArtigo = Color(0xFF181819);
const _cardVideoAulaArtigo = Color(0xFF2E3036);
const _bordaVideoAulaArtigo = Color(0xFF2A2A30);
const _mutedVideoAulaArtigo = Color(0xFFA1A1AA);

class VideoSugeridoArtigo {
  const VideoSugeridoArtigo({
    required this.videoId,
    required this.titulo,
    this.canal = '',
    this.thumb = '',
    this.duracaoSegundos = 0,
    this.publicadoEm,
    this.visualizacoes = 0,
  });

  final String videoId;
  final String titulo;
  final String canal;
  final String thumb;
  final int duracaoSegundos;
  final DateTime? publicadoEm;
  final int visualizacoes;

  String get capa => thumb.isNotEmpty
      ? thumb
      : 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg';

  String get duracao {
    if (duracaoSegundos <= 0) return '';
    final horas = duracaoSegundos ~/ 3600;
    final minutos = (duracaoSegundos % 3600) ~/ 60;
    final segundos = duracaoSegundos % 60;
    if (horas > 0) {
      return '$horas:${minutos.toString().padLeft(2, '0')}:'
          '${segundos.toString().padLeft(2, '0')}';
    }
    return '$minutos:${segundos.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toJson() => {
    'videoId': videoId,
    'titulo': titulo,
    'canal': canal,
    'thumb': thumb,
    'duracaoSegundos': duracaoSegundos,
    'publicadoEm': publicadoEm?.toIso8601String(),
    'visualizacoes': visualizacoes,
  };

  factory VideoSugeridoArtigo.fromJson(Map<String, dynamic> json) {
    final id = _texto(json['videoId'] ?? json['video_id'] ?? json['id']);
    var capa = _texto(json['thumb'] ?? json['thumbnail'] ?? json['capa']);
    final miniaturas = json['thumbnails'];
    if (capa.isEmpty && miniaturas is Map) {
      for (final tamanho in const ['high', 'medium', 'default']) {
        final item = miniaturas[tamanho];
        if (item is Map && _texto(item['url']).isNotEmpty) {
          capa = _texto(item['url']);
          break;
        }
      }
    }
    return VideoSugeridoArtigo(
      videoId: id,
      titulo: _decodificarEntidades(
        _texto(json['titulo'] ?? json['title'] ?? json['nome']),
      ),
      canal: _decodificarEntidades(
        _texto(json['canal'] ?? json['channelTitle'] ?? json['channel']),
      ),
      thumb: capa,
      duracaoSegundos: _inteiro(
        json['duracaoSegundos'] ?? json['duracao_segundos'] ?? json['duracao'],
      ),
      publicadoEm: DateTime.tryParse(
        _texto(json['publicadoEm'] ?? json['publishedAt']),
      ),
      visualizacoes: _inteiro(
        json['visualizacoes'] ?? json['viewCount'] ?? json['views'],
      ),
    );
  }

  factory VideoSugeridoArtigo.deAula(AulaVideo aula) => VideoSugeridoArtigo(
    videoId: aula.videoId,
    titulo: aula.titulo,
    canal: aula.canal,
    thumb: aula.thumb,
    duracaoSegundos: aula.duracaoSegundos,
  );
}

class ResultadoVideoAulaArtigo {
  const ResultadoVideoAulaArtigo({
    required this.videos,
    required this.consulta,
    required this.fonte,
    this.aviso = '',
  });

  final List<VideoSugeridoArtigo> videos;
  final String consulta;
  final String fonte;
  final String aviso;

  bool get buscaAoVivo => fonte == 'youtube_api';
  String get rotuloFonte =>
      buscaAoVivo ? 'Busca no YouTube' : 'Catálogo de Videoaulas';
}

class VideoAulaArtigoException implements Exception {
  const VideoAulaArtigoException(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

String _texto(Object? valor) => valor?.toString().trim() ?? '';

int _inteiro(Object? valor) {
  if (valor is num) return valor.toInt();
  return int.tryParse(_texto(valor).replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;
}

String _decodificarEntidades(String texto) => texto
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String normalizarVideoAulaArtigo(String texto) {
  const mapa = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ç': 'c',
    'ñ': 'n',
  };
  var saida = texto.toLowerCase();
  mapa.forEach((origem, destino) => saida = saida.replaceAll(origem, destino));
  return saida
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

const _palavrasParadaVideoAula = {
  'a',
  'ao',
  'aos',
  'as',
  'com',
  'da',
  'das',
  'de',
  'do',
  'dos',
  'e',
  'em',
  'na',
  'nas',
  'no',
  'nos',
  'o',
  'os',
  'para',
  'pela',
  'pelas',
  'pelo',
  'pelos',
  'por',
  'que',
  'se',
  'um',
  'uma',
  'art',
  'artigo',
  'lei',
  'codigo',
  'direito',
  'videoaula',
  'aula',
};

List<String> termosVideoAulaArtigo(String texto, {int limite = 8}) {
  final vistos = <String>{};
  final termos = <String>[];
  for (final termo in normalizarVideoAulaArtigo(texto).split(' ')) {
    if (termo.length < 3 || _palavrasParadaVideoAula.contains(termo)) {
      continue;
    }
    if (vistos.add(termo)) termos.add(termo);
    if (termos.length >= limite) break;
  }
  return termos;
}

String _limparTema(String texto) =>
    _decodificarEntidades(texto)
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[.\-–—:;,\s]+|[.\-–—:;,\s]+$'), '')
        .trim();

/// Consulta unica da tela e da Edge Function. O tema manda, o numero
/// e a lei entram para nao trazer video de outro artigo com o mesmo
/// nome, e videoaula evita noticia, debate e corte solto.
String consultaVideoAulaArtigo({
  required String leiNome,
  required String siglaLei,
  required String numeroArtigo,
  required String tituloArtigo,
  String capitulo = '',
  String textoArtigo = '',
}) {
  var tema = _limparTema(tituloArtigo);
  if (tema.isEmpty || termosVideoAulaArtigo(tema).isEmpty) {
    tema = _limparTema(capitulo);
  }
  if (tema.isEmpty || termosVideoAulaArtigo(tema).isEmpty) {
    tema = termosVideoAulaArtigo(textoArtigo, limite: 6).join(' ');
  }
  final numero = _limparTema(numeroArtigo);
  final lei = _limparTema(leiNome.isNotEmpty ? leiNome : siglaLei);
  final partes = <String>[
    if (numero.isNotEmpty) numero,
    if (lei.isNotEmpty) lei,
    if (tema.isNotEmpty) tema,
    'videoaula',
  ];
  return partes.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
}

int pontuarVideoAulaArtigo(
  VideoSugeridoArtigo video, {
  required String consulta,
  required String numeroArtigo,
  required String leiNome,
  required String siglaLei,
  required String tituloArtigo,
}) {
  final titulo = normalizarVideoAulaArtigo(video.titulo);
  final canal = normalizarVideoAulaArtigo(video.canal);
  final tema = normalizarVideoAulaArtigo(tituloArtigo);
  var pontos = 0;

  if (tema.length >= 5 && titulo.contains(tema)) pontos += 45;
  for (final termo in termosVideoAulaArtigo(consulta)) {
    if (titulo.contains(termo)) pontos += 9;
    if (canal.contains(termo)) pontos += 2;
  }

  final numero = RegExp(r'\d+').firstMatch(numeroArtigo)?.group(0) ?? '';
  if (numero.isNotEmpty &&
      RegExp('(^| )(art|artigo) ?$numero( |\$)').hasMatch(titulo)) {
    pontos += 28;
  }
  final lei = normalizarVideoAulaArtigo(leiNome);
  if (lei.length >= 5 && titulo.contains(lei)) pontos += 16;
  final sigla = normalizarVideoAulaArtigo(siglaLei);
  if (sigla.length >= 2 &&
      RegExp('(^| )${RegExp.escape(sigla)}( |\$)').hasMatch(titulo)) {
    pontos += 8;
  }
  if (titulo.contains('videoaula') || titulo.contains('aula')) pontos += 5;
  if (video.duracaoSegundos >= 180) pontos += 6;
  if (video.duracaoSegundos > 0 && video.duracaoSegundos < 60) pontos -= 25;
  if (video.visualizacoes >= 100000) pontos += 4;
  if (video.visualizacoes >= 10000) pontos += 2;
  return pontos;
}

/// Deduplica por video, ordena pela ligacao com o artigo e corta em
/// tres. A ordem original da API entra como desempate, porque ela ja
/// vem por relevancia do YouTube.
List<VideoSugeridoArtigo> selecionarTresVideosArtigo(
  Iterable<VideoSugeridoArtigo> videos, {
  required String consulta,
  required String numeroArtigo,
  required String leiNome,
  required String siglaLei,
  required String tituloArtigo,
  int pontuacaoMinima = -1000,
}) {
  final unicos = <String, VideoSugeridoArtigo>{};
  for (final video in videos) {
    if (video.videoId.isEmpty || video.titulo.isEmpty) continue;
    unicos.putIfAbsent(video.videoId, () => video);
  }
  final ordenados = unicos.values.toList().asMap().entries.toList()
    ..sort((a, b) {
      final pontosA = pontuarVideoAulaArtigo(
        a.value,
        consulta: consulta,
        numeroArtigo: numeroArtigo,
        leiNome: leiNome,
        siglaLei: siglaLei,
        tituloArtigo: tituloArtigo,
      );
      final pontosB = pontuarVideoAulaArtigo(
        b.value,
        consulta: consulta,
        numeroArtigo: numeroArtigo,
        leiNome: leiNome,
        siglaLei: siglaLei,
        tituloArtigo: tituloArtigo,
      );
      final porPontos = pontosB.compareTo(pontosA);
      return porPontos != 0 ? porPontos : a.key.compareTo(b.key);
    });
  return [
    for (final item in ordenados)
      if (pontuarVideoAulaArtigo(
            item.value,
            consulta: consulta,
            numeroArtigo: numeroArtigo,
            leiNome: leiNome,
            siglaLei: siglaLei,
            tituloArtigo: tituloArtigo,
          ) >=
          pontuacaoMinima)
        item.value,
  ].take(3).toList(growable: false);
}

SupabaseClient? get _dbVideoAulaArtigo {
  if (supabaseAnonKeyVacatio.isEmpty) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}

String _chaveCacheVideoAula(String consulta) {
  var hash = 2166136261;
  for (final unidade in normalizarVideoAulaArtigo(consulta).codeUnits) {
    hash ^= unidade;
    hash = (hash * 16777619) & 0xffffffff;
  }
  return 'videoaula_artigo_${hash.toRadixString(16)}';
}

Future<ResultadoVideoAulaArtigo?> _lerCacheVideoAula(String consulta) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveCacheVideoAula(consulta));
    if (bruto == null || bruto.isEmpty) return null;
    final dados = jsonDecode(bruto);
    if (dados is! Map) return null;
    final salvoEm = DateTime.tryParse(_texto(dados['salvoEm']));
    final fonte = _texto(dados['fonte']);
    final validade = fonte == 'youtube_api'
        ? const Duration(days: 7)
        : const Duration(days: 1);
    if (salvoEm == null || DateTime.now().difference(salvoEm) > validade) {
      return null;
    }
    final videos = <VideoSugeridoArtigo>[];
    final lista = dados['videos'];
    if (lista is List) {
      for (final item in lista) {
        if (item is Map) {
          videos.add(
            VideoSugeridoArtigo.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    if (videos.isEmpty) return null;
    return ResultadoVideoAulaArtigo(
      videos: videos.take(3).toList(growable: false),
      consulta: consulta,
      fonte: fonte.isEmpty ? 'catalogo' : fonte,
      aviso: _texto(dados['aviso']),
    );
  } catch (_) {
    return null;
  }
}

Future<void> _salvarCacheVideoAula(ResultadoVideoAulaArtigo resultado) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _chaveCacheVideoAula(resultado.consulta),
      jsonEncode({
        'salvoEm': DateTime.now().toIso8601String(),
        'fonte': resultado.fonte,
        'aviso': resultado.aviso,
        'videos': [for (final video in resultado.videos) video.toJson()],
      }),
    );
  } catch (_) {
    // Cache e so economia de cota. Falhar nele nao derruba a tela.
  }
}

List<VideoSugeridoArtigo> _videosDaRespostaServidor(Object? dados) {
  Object? bruto = dados;
  if (bruto is String) {
    try {
      bruto = jsonDecode(bruto);
    } catch (_) {
      return const [];
    }
  }
  final lista = bruto is Map ? bruto['videos'] : bruto;
  if (lista is! List) return const [];
  return [
    for (final item in lista)
      if (item is Map)
        VideoSugeridoArtigo.fromJson(Map<String, dynamic>.from(item)),
  ].where((video) => video.videoId.isNotEmpty).toList();
}

Future<List<VideoSugeridoArtigo>> _buscarNaApiYouTube({
  required String leiNome,
  required String siglaLei,
  required String numeroArtigo,
  required String tituloArtigo,
  required String capitulo,
  required String consulta,
}) async {
  final db = _dbVideoAulaArtigo;
  final sessao = db?.auth.currentSession;
  if (db == null || sessao == null) return const [];
  final resposta = await db.functions
      .invoke(
        'videoaula-artigo-youtube',
        headers: {'Authorization': 'Bearer ${sessao.accessToken}'},
        body: {
          'leiNome': leiNome,
          'siglaLei': siglaLei,
          'numeroArtigo': numeroArtigo,
          'tituloArtigo': tituloArtigo,
          'capitulo': capitulo,
          'consulta': consulta,
          'limite': 3,
        },
      )
      .timeout(const Duration(seconds: 25));
  return _videosDaRespostaServidor(resposta.data);
}

String _termoSeguroPostgrest(String termo) => termo
    .replaceAll(RegExp(r'[^A-Za-zÀ-ÖØ-öø-ÿ0-9 ]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

Future<List<VideoSugeridoArtigo>> _buscarCatalogoBanco(
  String consulta,
  String tituloArtigo,
) async {
  final db = _dbVideoAulaArtigo;
  if (db == null) return const [];
  final termos = <String>{
    ...termosVideoAulaArtigo(tituloArtigo, limite: 5),
    ...termosVideoAulaArtigo(consulta, limite: 5),
  }.map(_termoSeguroPostgrest).where((termo) => termo.length >= 4).take(5);
  if (termos.isEmpty) return const [];
  final filtro = termos.map((termo) => 'titulo.ilike.%$termo%').join(',');

  Future<List<VideoSugeridoArtigo>> ler(CatalogoVideoaulas catalogo) async {
    final thumbCol = catalogo.id == 'areas' ? 'thumb' : 'thumbnail';
    final colunas = [
      'id',
      'video_id',
      'titulo',
      'sobre_aula',
      'duracao_segundos',
      'ordem',
      thumbCol,
      if (catalogo.temAreas) 'area',
    ].join(',');
    try {
      final linhas = await db
          .from(catalogo.tabela)
          .select(colunas)
          .or(filtro)
          .limit(120)
          .timeout(const Duration(seconds: 12));
      return [
        for (final linha in linhas)
          VideoSugeridoArtigo.deAula(
            AulaVideo.fromJson(catalogo.id, Map<String, dynamic>.from(linha)),
          ),
      ];
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'videoaula_artigo_catalogo');
      return const [];
    }
  }

  final listas = await Future.wait([
    for (final catalogo in catalogosVideoaulas) ler(catalogo),
  ]);
  return [for (final lista in listas) ...lista];
}

Future<List<VideoSugeridoArtigo>> _buscarCatalogoReserva() async {
  try {
    final bruto = await rootBundle.loadString(
      'assets/videoaulas/catalogo_reserva.json',
    );
    final dados = jsonDecode(bruto);
    if (dados is! List) return const [];
    return [
      for (final item in dados)
        if (item is Map)
          VideoSugeridoArtigo.deAula(
            AulaVideo.fromJson('', Map<String, dynamic>.from(item)),
          ),
    ];
  } catch (_) {
    return const [];
  }
}

/// Busca principal da tela. API do YouTube primeiro, catalogo real do
/// APP.PRIME como reserva honesta, cache curto para nao gastar cota
/// do Google toda vez que a pessoa abre o mesmo artigo.
Future<ResultadoVideoAulaArtigo> buscarVideosArtigo({
  required String leiNome,
  required String siglaLei,
  required String numeroArtigo,
  required String tituloArtigo,
  String capitulo = '',
  String textoArtigo = '',
  bool forcarAtualizar = false,
}) async {
  final consulta = consultaVideoAulaArtigo(
    leiNome: leiNome,
    siglaLei: siglaLei,
    numeroArtigo: numeroArtigo,
    tituloArtigo: tituloArtigo,
    capitulo: capitulo,
    textoArtigo: textoArtigo,
  );
  if (!forcarAtualizar) {
    final cache = await _lerCacheVideoAula(consulta);
    if (cache != null) return cache;
  }

  Object? erroApi;
  try {
    final daApi = await _buscarNaApiYouTube(
      leiNome: leiNome,
      siglaLei: siglaLei,
      numeroArtigo: numeroArtigo,
      tituloArtigo: tituloArtigo,
      capitulo: capitulo,
      consulta: consulta,
    );
    final tres = selecionarTresVideosArtigo(
      daApi,
      consulta: consulta,
      numeroArtigo: numeroArtigo,
      leiNome: leiNome,
      siglaLei: siglaLei,
      tituloArtigo: tituloArtigo,
    );
    if (tres.isNotEmpty) {
      final resultado = ResultadoVideoAulaArtigo(
        videos: tres,
        consulta: consulta,
        fonte: 'youtube_api',
      );
      await _salvarCacheVideoAula(resultado);
      return resultado;
    }
  } catch (erro, stack) {
    erroApi = erro;
    registrarErroEstudos(erro, stack, 'videoaula_artigo_youtube');
  }

  final doBancoFuture = _buscarCatalogoBanco(consulta, tituloArtigo);
  final daReservaFuture = _buscarCatalogoReserva();
  final doBanco = await doBancoFuture;
  final daReserva = await daReservaFuture;
  final tresCatalogo = selecionarTresVideosArtigo(
    [...doBanco, ...daReserva],
    consulta: consulta,
    numeroArtigo: numeroArtigo,
    leiNome: leiNome,
    siglaLei: siglaLei,
    tituloArtigo: tituloArtigo,
    pontuacaoMinima: 12,
  );
  if (tresCatalogo.isNotEmpty) {
    final resultado = ResultadoVideoAulaArtigo(
      videos: tresCatalogo,
      consulta: consulta,
      fonte: 'catalogo',
      aviso: erroApi == null
          ? 'Opções do catálogo de Videoaulas para este tema.'
          : 'A busca ao vivo do YouTube ainda não respondeu. '
                'Mostrando o catálogo de Videoaulas deste tema.',
    );
    await _salvarCacheVideoAula(resultado);
    return resultado;
  }

  throw const VideoAulaArtigoException(
    'Não encontrei videoaula deste tema agora. '
    'Confira a conexão e toque em tentar de novo.',
  );
}

typedef BuscadorVideoAulaArtigo = Future<ResultadoVideoAulaArtigo> Function();

class TelaVideoAulaArtigo extends StatefulWidget {
  const TelaVideoAulaArtigo({
    super.key,
    required this.leiNome,
    required this.siglaLei,
    required this.numeroArtigo,
    required this.tituloArtigo,
    this.capitulo = '',
    this.textoArtigo = '',
    this.buscador,
  });

  final String leiNome;
  final String siglaLei;
  final String numeroArtigo;
  final String tituloArtigo;
  final String capitulo;
  final String textoArtigo;
  final BuscadorVideoAulaArtigo? buscador;

  @override
  State<TelaVideoAulaArtigo> createState() => _TelaVideoAulaArtigoState();
}

class _TelaVideoAulaArtigoState extends State<TelaVideoAulaArtigo> {
  ResultadoVideoAulaArtigo? _resultado;
  Object? _erro;
  bool _carregando = true;
  int _geracao = 0;

  String get _tema {
    final titulo = _limparTema(widget.tituloArtigo);
    if (titulo.isNotEmpty) return titulo;
    final capitulo = _limparTema(widget.capitulo);
    return capitulo.isNotEmpty ? capitulo : 'Tema deste artigo';
  }

  @override
  void initState() {
    super.initState();
    unawaited(_carregar());
    unawaited(
      registrarUsoFuncao(
        'videoaula_artigo',
        referencia: '${widget.siglaLei}:${widget.numeroArtigo}',
      ),
    );
  }

  Future<void> _carregar({bool forcarAtualizar = false}) async {
    final geracao = ++_geracao;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final resultado =
          await (widget.buscador?.call() ??
              buscarVideosArtigo(
                leiNome: widget.leiNome,
                siglaLei: widget.siglaLei,
                numeroArtigo: widget.numeroArtigo,
                tituloArtigo: widget.tituloArtigo,
                capitulo: widget.capitulo,
                textoArtigo: widget.textoArtigo,
                forcarAtualizar: forcarAtualizar,
              ));
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _resultado = resultado;
        _carregando = false;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'videoaula_artigo_tela');
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _erro = erro;
        _carregando = false;
      });
    }
  }

  void _assistir(VideoSugeridoArtigo video) {
    unawaited(
      registrarUsoFuncao(
        'videoaula_artigo_assistir',
        referencia: video.videoId,
      ),
    );
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => TelaYouTubeInternoEstudos(
          videoId: video.videoId,
          titulo: video.titulo,
        ),
      ),
    );
  }

  Widget _cabecalho(ResultadoVideoAulaArtigo? resultado) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${widget.numeroArtigo} · ${widget.leiNome}',
          style: const TextStyle(
            color: corPrincipalClara,
            fontSize: 13,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _tema,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            height: 1.15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Três videoaulas sobre este tema. '
          'Escolha a que combina com o seu jeito de estudar.',
          style: TextStyle(
            color: _mutedVideoAulaArtigo,
            fontSize: 15,
            height: 1.4,
          ),
        ),
        if (resultado != null) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _selo(
                resultado.buscaAoVivo
                    ? Icons.smart_display_outlined
                    : Icons.video_library_outlined,
                resultado.rotuloFonte,
              ),
              _selo(
                Icons.format_list_numbered,
                '${resultado.videos.length} opções',
              ),
            ],
          ),
          if (resultado.aviso.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              resultado.aviso,
              style: const TextStyle(
                color: _mutedVideoAulaArtigo,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _selo(IconData icone, String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: _cardVideoAulaArtigo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _bordaVideoAulaArtigo),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 16, color: corPrincipalClara),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardVideo(VideoSugeridoArtigo video, int indice) {
    final detalhes = <String>[
      if (video.canal.isNotEmpty) video.canal,
      if (video.duracao.isNotEmpty) video.duracao,
      if (video.publicadoEm != null) '${video.publicadoEm!.year}',
    ].join(' · ');
    return Semantics(
      button: true,
      label: 'Assistir videoaula ${indice + 1}: ${video.titulo}',
      child: Material(
        color: _cardVideoAulaArtigo,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('videoaula-artigo-${video.videoId}'),
          onTap: () => _assistir(video),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _bordaVideoAulaArtigo),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        video.capa,
                        cacheWidth: 720,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const ColoredBox(
                          color: Color(0xFF24262B),
                          child: Center(
                            child: Icon(
                              Icons.smart_display_outlined,
                              color: Colors.white54,
                              size: 44,
                            ),
                          ),
                        ),
                      ),
                      const ColoredBox(color: Color(0x26000000)),
                      Center(
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: const BoxDecoration(
                            color: corPrincipal,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        top: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xCC111114),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Opção ${indice + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.titulo,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (detalhes.isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Text(
                          detalhes,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _mutedVideoAulaArtigo,
                            fontSize: 13.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Row(
                        children: [
                          Icon(
                            Icons.play_circle_outline,
                            color: corPrincipalClara,
                            size: 20,
                          ),
                          SizedBox(width: 7),
                          Text(
                            'Assistir agora',
                            style: TextStyle(
                              color: corPrincipalClara,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _estadoCarregando() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 56),
      child: Column(
        children: [
          CircularProgressIndicator(color: corPrincipal),
          SizedBox(height: 18),
          Text(
            'Buscando três videoaulas deste tema...',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          SizedBox(height: 6),
          Text(
            'A primeira busca pode levar alguns segundos.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _mutedVideoAulaArtigo, fontSize: 13.5),
          ),
        ],
      ),
    );
  }

  Widget _estadoErro() {
    final mensagem = _erro is VideoAulaArtigoException
        ? (_erro! as VideoAulaArtigoException).mensagem
        : 'Não consegui buscar as videoaulas agora. '
              'Confira a conexão e tente de novo.';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            color: corPrincipalClara,
            size: 46,
          ),
          const SizedBox(height: 16),
          Text(
            mensagem,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            key: const Key('videoaula-artigo-tentar-de-novo'),
            onPressed: () => _carregar(forcarAtualizar: true),
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar de novo'),
            style: FilledButton.styleFrom(
              backgroundColor: corPrincipal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resultado = _resultado;
    return Scaffold(
      key: const Key('videoaula-artigo-tela'),
      backgroundColor: _fundoVideoAulaArtigo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _fundoVideoAulaArtigo,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Videoaula',
          style: TextStyle(fontWeight: FontWeight.w400),
        ),
        actions: [
          IconButton(
            tooltip: 'Atualizar videoaulas',
            onPressed: _carregando
                ? null
                : () => _carregar(forcarAtualizar: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: RefreshIndicator(
              color: corPrincipal,
              onRefresh: () => _carregar(forcarAtualizar: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
                children: [
                  _cabecalho(resultado),
                  const SizedBox(height: 22),
                  if (_carregando)
                    _estadoCarregando()
                  else if (_erro != null)
                    _estadoErro()
                  else if (resultado != null)
                    for (var i = 0; i < resultado.videos.length; i++) ...[
                      _cardVideo(resultado.videos[i], i),
                      if (i < resultado.videos.length - 1)
                        const SizedBox(height: 16),
                    ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
