// Blog Juridico convertido do Vacatio real: pages/Blog.tsx.
// Painel roxo com filosofo, busca pill, Em Alta, trilhas, nao lidos,
// artigo em folha com narracao. Sem data no card, minutos no rodape.
import 'registro_erros.dart';
import 'tema_estudos.dart' show BotaoVoltarEstudos;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';

import 'auth_config.dart';
import 'fase2_conta_local.dart';
import 'design_vacatio.dart'
    show
        BrilhoAmbiente,
        BrilhoDiscretoVacatio,
        BuscaVacatio,
        DesignVacatioTokens;
import 'artigo_micro_animacao.dart' show OndasSonorasNarracao;
import 'zoom_entrada_capa.dart';
import 'blog_casos.dart';
import 'blog_senado_cronologia.dart';
import 'conteudo_remoto.dart';
import 'paginacao_postgrest.dart';
import 'motion_cenas_estudos.dart';
import 'r2_compartilhado.dart';

const _roxo = Color(0xFFE61942);

/// Regra 631, ordem de Wesley em 2026-12-25: brilho subindo de
/// baixo para cima do painel do Blog roxo igual a capa do
/// filosofo, nao vermelho. So o brilho do painel muda, o
/// vermelho principal do Blog continua no resto da tela.
const _roxoPainelBlog = Color(0xFFA855F7);
const _violetaClaro = Color(0xFFFF8FA3);
const _principal = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _muted = Color(0xFF9E9E9E);

// Padroes de linha do markdown do artigo, criados uma vez e
// reusados em todo build, nunca recriados linha a linha.
final _blocoVisualMarkdownBlog =
    RegExp(r'^:::(fluxo|quadros|destaque|cenas|personagens)\s*(.*)$');
final _imagemMarkdownBlog =
    RegExp(r'^!\[([^\]]*)\]\(((?:https?://|assets/)[^)\s]+)\)$');
final _tituloMarkdownBlog = RegExp(r'^(#{1,6})\s+(.*)$');
final _itemMarkdownBlog = RegExp(r'^[-*•]\s+(.*)$');
final _numeradoMarkdownBlog = RegExp(r'^(\d+)[.)]\s+(.*)$');

/// Narracao gravada do piloto Platao, voz Placid Sandbar pt-BR a
/// 1,01x, no R2 com cache local, arquitetura de Mason em
/// 2026-12-21: nada pesado na build. Nunca voz sintetica do
/// aparelho, ordem de Mason em 2026-12-20.
const audioNarracaoPlataoBlog =
    '$r2BaseCompartilhado/audio/blog/platao-narracao.mp3';
const capaPlataoBlog = '$r2BaseCompartilhado/images/blog/platao-capa.webp';

/// Senado Federal, mesmo padrao do Platao: narracao gravada no
/// R2 com cache local, reconhecida pelo id do artigo mesmo se o
/// banco trouxer caminho vazio ou antigo.
const audioNarracaoSenadoBlog =
    '$r2BaseCompartilhado/audio/blog/senado-narracao.mp3';
const capaSenadoBlog = '$r2BaseCompartilhado/images/blog/senado-capa.webp';
const imagensInternasSenadoBlog = <String>[
  '$r2BaseCompartilhado/images/blog/senado-projeto-lei.webp',
  '$r2BaseCompartilhado/images/blog/senado-sabatina.webp',
  '$r2BaseCompartilhado/images/blog/senado-plenario.webp',
];

/// Som curto de virar tela do leitor do Blog, whoosh suave de
/// 4 KB que continua embutido de proposito, igual ao swoosh,
/// para tocar na hora a cada troca de tela sem esperar rede.
const audioTransicaoPaginaBlog = 'assets/audio/blog/transicao-pagina.mp3';

/// Fonte da narracao gravada do Blog. Platao, Senado e Suzane
/// sempre tocam do R2, mesmo se o banco trouxer audio_url vazio,
/// antigo ou invalido. Outros artigos usam o audio_url gravado.
String fonteAudioBlog({required Object? id, required String audio}) {
  if ('$id' == 'blog-filosofos-01-platao') {
    return audioNarracaoPlataoBlog;
  }
  if ('$id' == 'blog-senado-01-senado-federal') {
    return audioNarracaoSenadoBlog;
  }
  if ('$id' == idCasoSuzaneBlog) {
    return audioNarracaoSuzaneBlog;
  }
  return audio.trim();
}

/// Capa do Blog. Platao e Senado sempre usam a capa embutida,
/// reconhecida pelo id, mesmo se imagem_url vier vazio ou antigo.
/// Outros artigos usam a imagem_url gravada.
String fonteImagemBlog({required Object? id, required String imagem}) {
  if ('$id' == 'blog-filosofos-01-platao') {
    return capaPlataoBlog;
  }
  if ('$id' == 'blog-senado-01-senado-federal') {
    return capaSenadoBlog;
  }
  if ('$id' == idCasoSuzaneBlog) {
    return capaSuzaneBlog;
  }
  return imagem.trim();
}

/// URL publica do asset no Flutter Web. O preview serve os assets
/// em assets mais o caminho do asset. Tocar por URL evita o just_audio
/// transformar o MP3 inteiro em data URL base64 na web, que
/// segurava o play do Platao sem sair som.
String urlAssetAudioBlogWeb(String asset, Uri base) =>
    base.resolve('assets/$asset').toString();

String _txt(Object? v) => v?.toString().trim() ?? '';

/// formatTitleReadable do Blog real: titulo todo em caixa alta vira
/// frase legivel, sem gritar. Titulo normal fica como esta.
String tituloBlogLegivel(String titulo) {
  final limpo = titulo.trim();
  final caixaAlta =
      limpo == limpo.toUpperCase() && RegExp(r'[A-ZÀ-Ú]').hasMatch(limpo);
  if (!caixaAlta) return limpo;
  return limpo.toLowerCase().replaceAllMapped(
    RegExp(r'(^\p{L})|([:—–-]\s*\p{L})', unicode: true),
    (m) => m.group(0)!.toUpperCase(),
  );
}

/// Titulo do blog nunca sublinhado, igual ao real. Decoration explicita
/// para nenhum estilo herdado desenhar linha sob o titulo.
const estiloTituloBlogSemSublinhado = TextDecoration.none;

/// Altura real do cartao do Blog: capa 16:9, respiros e textos com
/// categoria, titulo de 2 linhas, resumo de 2 linhas e rodape.
/// Contexto de altura fixa, carrossel Em Alta e grade desktop, usa
/// esta conta com a escala da fonte para nunca estourar embaixo.
double alturaCartaoBlog({
  required double largura,
  required double escalaFonte,
}) {
  final escala = escalaFonte.clamp(1.0, 2.0);
  return largura * 9 / 16 + 64 + 100.5 * escala;
}

/// Quebra um bloco do artigo em trechos curtos de narracao, frase
/// por frase e, em frase longa, na virgula ou no espaco. E a mesma
/// quebra usada para falar e para destacar a linha no texto, entao
/// o destaque roxo nunca anda separado da voz.
List<String> trechosTextoNarracaoBlog(String texto) {
  final limpo = texto.trim();
  if (limpo.isEmpty) return const [];
  final trechos = <String>[];
  var inicio = 0;
  for (var i = 0; i < limpo.length; i++) {
    final c = limpo[i];
    final tamanho = i - inicio + 1;
    final fimFrase =
        '.!?;:'.contains(c) && (i + 1 == limpo.length || limpo[i + 1] == ' ');
    final quebraLonga =
        (c == ',' && tamanho >= 95) || (c == ' ' && tamanho >= 150);
    if ((fimFrase && tamanho >= 25) || quebraLonga) {
      final trecho = limpo.substring(inicio, i + 1).trim();
      if (trecho.isNotEmpty) trechos.add(trecho);
      inicio = i + 1;
      while (inicio < limpo.length && limpo[inicio] == ' ') {
        inicio++;
      }
      i = inicio - 1;
    }
  }
  if (inicio < limpo.length) {
    final trecho = limpo.substring(inicio).trim();
    if (trecho.isNotEmpty) trechos.add(trecho);
  }
  return trechos;
}

/// Tira marcacao do Markdown antes de falar, sem mudar as palavras.
String textoFaladoBlog(String trecho) => trecho
    .replaceAllMapped(
      RegExp(r'\[([^\]]*)\]\((?:https?://[^)\s]+)\)'),
      (m) => m.group(1)!.trim().isEmpty ? 'Abrir link' : m.group(1)!,
    )
    .replaceAll(RegExp(r'https?://[^\s)]+'), '')
    .replaceAll('**', '')
    .replaceAll('__', '')
    .replaceAll('~~', '')
    .replaceAll('`', '')
    .replaceAll(RegExp(r'(^|\s)\*([^*]+)\*'), r'$1$2')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Segmentos falados do artigo na ordem da tela: titulos, listas,
/// citacoes e paragrafos. Imagem, tabela, legenda e divisor nao
/// entram, igual ao destaque no Markdown.
List<String> segmentosNarracaoBlog(String markdown) {
  final segmentos = <String>[];
  var dentroBlocoVisual = false;
  for (final linha in markdown.replaceAll('\r\n', '\n').split('\n')) {
    var limpa = linha.trim();
    // Blocos visuais (fluxo, quadros, destaque) sao desenho da
    // tela e nao entram na narracao, igual tabela e imagem. Assim
    // o audio gravado e a sincronia linha por linha nao mudam.
    if (limpa.startsWith(':::')) {
      dentroBlocoVisual = limpa != ':::';
      continue;
    }
    if (dentroBlocoVisual) continue;
    if (limpa.isEmpty ||
        limpa.startsWith('![') ||
        limpa.startsWith('|') ||
        limpa == '---' ||
        limpa == '***' ||
        limpa.startsWith('Foto:') ||
        limpa.startsWith('Fonte:') ||
        limpa.startsWith('Legenda:') ||
        limpa.startsWith('Figura')) {
      continue;
    }
    limpa = limpa
        .replaceFirst(RegExp(r'^#{1,6}\s+'), '')
        .replaceFirst(RegExp(r'^[-*•]\s+'), '')
        .replaceFirst(RegExp(r'^\d+[.)]\s+'), '')
        .replaceFirst(RegExp(r'^>\s?'), '');
    for (final trecho in trechosTextoNarracaoBlog(limpa)) {
      final falado = textoFaladoBlog(trecho);
      if (falado.isNotEmpty) segmentos.add(falado);
    }
  }
  return segmentos;
}

/// Linha narrada de um audio gravado pela posicao, pesando cada
/// segmento pelo tamanho do texto. Sem timings do servidor, e a
/// melhor sincronia possivel e nunca volta para tras sozinha.
int indiceSegmentoNarracaoBlog(
  List<String> segmentos, {
  required Duration posicao,
  required Duration? duracao,
}) {
  if (segmentos.isEmpty) return -1;
  final totalMs = duracao?.inMilliseconds ?? 0;
  if (totalMs <= 0) return 0;
  final fracao = (posicao.inMilliseconds / totalMs).clamp(0.0, 0.999999);
  final pesos = [for (final s in segmentos) s.length + 12];
  final soma = pesos.fold<int>(0, (a, b) => a + b);
  var alvo = fracao * soma;
  for (var i = 0; i < pesos.length; i++) {
    alvo -= pesos[i];
    if (alvo < 0) return i;
  }
  return segmentos.length - 1;
}

/// Divide o artigo completo em telas de leitura, estilo Mapa:
/// uma tela por vez, descer para a proxima e voltar para a
/// anterior. Nenhum bloco e cortado nem perdido: paragrafo,
/// titulo, lista, citacao, imagem, tabela e bloco visual entram
/// inteiros, na ordem original, e a juncao das telas devolve o
/// texto completo. Titulo de secao abre tela nova quando a tela
/// atual ja tem conteudo de sobra. Bloco maior que o orcamento
/// fica inteiro na tela dele, que rola por dentro.
List<String> paginasLeitorBlog(String markdown, {int orcamentoPeso = 900}) {
  final linhas = markdown.replaceAll('\r\n', '\n').split('\n');
  final blocos = <String>[];
  var i = 0;
  while (i < linhas.length) {
    final limpa = linhas[i].trim();
    if (limpa.isEmpty) {
      i++;
      continue;
    }
    if (limpa.startsWith(':::') && limpa != ':::') {
      final bloco = <String>[linhas[i]];
      i++;
      while (i < linhas.length && linhas[i].trim() != ':::') {
        bloco.add(linhas[i]);
        i++;
      }
      if (i < linhas.length) {
        bloco.add(linhas[i]);
        i++;
      }
      blocos.add(bloco.join('\n'));
      continue;
    }
    if (limpa.startsWith('|')) {
      final bloco = <String>[];
      while (i < linhas.length && linhas[i].trim().startsWith('|')) {
        bloco.add(linhas[i]);
        i++;
      }
      blocos.add(bloco.join('\n'));
      continue;
    }
    blocos.add(linhas[i]);
    i++;
  }
  int peso(String bloco) {
    final limpo = bloco.trim();
    // Imagem com legenda nao pode nascer sozinha numa tela
    // vazia, erro visto no Caso Richthofen em 2026-12-21:
    // foto e legenda pesam o tamanho real que ocupam e a
    // proxima foto ou texto entra na mesma tela.
    if (RegExp(r'^!\[[^\]]*\]\([^)\s]+\)$').hasMatch(limpo)) return 300;
    if (limpo.startsWith('Foto:')) return 90;
    if (limpo.startsWith(':::cenas')) return 700;
    if (limpo.startsWith(':::personagens')) return 900;
    if (limpo.startsWith(':::')) return 300 + (limpo.length * .4).round();
    if (limpo.startsWith('|')) return 380 + (limpo.length * .5).round();
    if (RegExp(r'^#{1,6}\s').hasMatch(limpo)) return 150 + limpo.length;
    return limpo.length + 70;
  }

  final paginas = <String>[];
  var atual = <String>[];
  var pesoAtual = 0;
  void fechar() {
    if (atual.isEmpty) return;
    paginas.add(atual.join('\n\n'));
    atual = <String>[];
    pesoAtual = 0;
  }

  for (final bloco in blocos) {
    final ehTitulo = RegExp(r'^#{1,6}\s').hasMatch(bloco.trim());
    if (ehTitulo && pesoAtual > 300) fechar();
    final pesoBloco = peso(bloco);
    if (pesoAtual > 0 && pesoAtual + pesoBloco > orcamentoPeso) fechar();
    atual.add(bloco);
    pesoAtual += pesoBloco;
  }
  fechar();
  return paginas;
}

/// Tela do texto onde mora um segmento narrado, contando os
/// segmentos de cada tela na mesma ordem de
/// [segmentosNarracaoBlog]. Imagem, tabela e bloco visual nao
/// tem segmento e nunca recebem o destaque por engano.
int paginaDoSegmentoBlog(List<String> paginas, int segmentoTexto) {
  if (paginas.isEmpty || segmentoTexto < 0) return 0;
  var inicio = 0;
  for (var pagina = 0; pagina < paginas.length; pagina++) {
    final quantidade = segmentosNarracaoBlog(paginas[pagina]).length;
    if (segmentoTexto < inicio + quantidade) return pagina;
    inicio += quantidade;
  }
  return paginas.length - 1;
}

/// Imagem do Blog no R2 com cache local, regra de Mason em
/// 2026-12-21: midia pesada fora da build. Caminho antigo de
/// asset no texto gravado vira o mesmo caminho interno no
/// bucket. O heroi do Blog, visto toda vez que abre, continua
/// empacotado e nao passa por aqui.
Widget imagemPostBlog(String imagem, {int? cacheWidth}) {
  return ImagemConteudoRemoto(
    url: urlR2Conteudo(imagem),
    cacheWidth: cacheWidth,
    fit: BoxFit.cover,
    erro: Container(
      color: const Color(0xFF7F1D1D),
      alignment: Alignment.center,
      child: const Icon(
        Icons.broken_image_outlined,
        color: Colors.white,
        size: 40,
      ),
    ),
  );
}

class _Post {
  const _Post(
    this.id,
    this.titulo,
    this.resumo,
    this.imagem,
    this.categoria,
    this.minutos,
    this.audio,
  );
  final Object? id;
  final String titulo;
  final String resumo;
  final String imagem;
  final String categoria;
  final String minutos;
  final String audio;
  Map<String, dynamic> toJson() => {
    'id': id,
    'titulo': titulo,
    'resumo': resumo,
    'imagem_url': imagem,
    'categoria': categoria,
    'tempo_leitura_min': minutos,
    'audio_url': audio,
  };
  factory _Post.fromJson(Map<String, dynamic> j) => _Post(
    j['id'],
    _txt(j['titulo']),
    _txt(j['resumo']),
    fonteImagemBlog(id: j['id'], imagem: _txt(j['imagem_url'])),
    _txt(j['categoria']),
    _txt(j['tempo_leitura_min']),
    fonteAudioBlog(id: j['id'], audio: _txt(j['audio_url'])),
  );
}

const _postCasoSuzane = _Post(
  idCasoSuzaneBlog,
  tituloCasoSuzaneBlog,
  resumoCasoSuzaneBlog,
  capaSuzaneBlog,
  'Casos Jurídicos',
  '5',
  audioNarracaoSuzaneBlog,
);

/// Piloto local dos Casos Juridicos sempre presente, mesmo sem
/// cache e sem banco, para Mason conferir no preview. Quando o
/// banco trouxer o mesmo id, o local manda e nao duplica.
final _postsSenadoCronologia = [
  for (final artigo in artigosSenadoCronologiaBlog)
    _Post(
      artigo.id,
      artigo.titulo,
      artigo.resumo,
      artigo.capa,
      'Senado Federal',
      '4',
      artigo.audio,
    ),
];

/// Artigos locais novos sempre presentes, sem apagar os atuais
/// do banco, Platao, Senado Federal e Caso Richthofen.
List<_Post> _comCasoSuzane(List<_Post> posts) => [
  _postCasoSuzane,
  ..._postsSenadoCronologia,
  ...posts.where(
    (p) =>
        '${p.id}' != idCasoSuzaneBlog &&
        artigoSenadoCronologiaPorId(p.id) == null &&
        !ehCategoriaBlogAntigaApagada(p.categoria),
  ),
];

class TelaBlog extends StatefulWidget {
  const TelaBlog({super.key});
  @override
  State<TelaBlog> createState() => _TelaBlogState();
}

class _TelaBlogState extends State<TelaBlog> {
  // v3 em 2026-12-21: cache v2 guardava a lista antiga e o
  // preview abria o Caso Richthofen velho. Chave nova ignora
  // o cache anterior e o caso local novo manda desde o
  // primeiro quadro, sem depender de cache nem de banco.
  static const _kCache = 'blog_home_cache_v4';
  static const _kLidos = 'blog_lidos_v1';
  // Caso Suzane presente desde o primeiro quadro, sem depender
  // de cache nem de banco: o carrossel Casos Juridicos abre a
  // tela mesmo se a rede demorar ou falhar.
  List<_Post> _posts = [_postCasoSuzane, ..._postsSenadoCronologia];
  Set<String> _lidos = {};
  bool _carregando = true;
  bool _erroCarregar = false;
  bool _info = false;
  String _busca = '';
  final _buscaCtrl = TextEditingController();
  String _aba = 'todas';

  @override
  void initState() {
    super.initState();
    _abrir();
  }

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  Future<void> _abrir() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _lidos = (prefs.getStringList(_kLidos) ?? []).toSet();
      final raw = prefs.getString(_kCache);
      if (raw != null && raw.isNotEmpty && mounted) {
        setState(() {
          _posts = _comCasoSuzane(
            (jsonDecode(raw) as List)
                .cast<Map<String, dynamic>>()
                .map(_Post.fromJson)
                .toList(),
          );
          _carregando = false;
        });
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'blog');
    }
    // Cache fresco abre e nao volta a rede nesta abertura.
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheEm = prefs.getInt('${_kCache}_em') ?? 0;
      final raw = prefs.getString(_kCache);
      if (raw != null &&
          raw.isNotEmpty &&
          DateTime.now().millisecondsSinceEpoch - cacheEm <
              const Duration(hours: 6).inMilliseconds) {
        return;
      }
    } catch (_) {}
    if (supabaseAnonKeyVacatio.isEmpty) {
      if (mounted) {
        setState(() {
          _posts = _comCasoSuzane(_posts);
          _carregando = false;
        });
      }
      return;
    }
    try {
      // A grade mostra no maximo 60: baixar o catalogo inteiro
      // de posts para listar era peso sem uso. 120 recentes
      // cobrem grade, categorias e busca local da abertura.
      final data = await paginarPostgrest(
        (inicio, fim) => Supabase.instance.client
            .from('blog_edicao_posts')
            .select(
              'id, titulo, resumo, imagem_url, categoria, tempo_leitura_min, audio_url',
            )
            .eq('publicado', true)
            .order('data_publicacao', ascending: false)
            .order('id', ascending: false)
            .range(inicio, fim)
            .timeout(const Duration(seconds: 12)),
        limiteTotal: 120,
      );
      final posts = (data as List)
          .cast<Map<String, dynamic>>()
          .map(_Post.fromJson)
          .where((p) => p.titulo.isNotEmpty)
          .toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kCache,
        jsonEncode(posts.map((p) => p.toJson()).toList()),
      );
      await prefs.setInt(
        '${_kCache}_em',
        DateTime.now().millisecondsSinceEpoch,
      );
      if (mounted) {
        setState(() {
          _posts = _comCasoSuzane(posts);
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _posts = _comCasoSuzane(_posts);
          _carregando = false;
          _erroCarregar = false;
        });
      }
    }
  }

  List<String> get _categorias {
    final set = <String>{};
    for (final p in _posts) {
      if (p.categoria.isNotEmpty) set.add(p.categoria);
    }
    return set.toList()..sort();
  }

  List<_Post> get _filtrados {
    final q = _busca.trim().toLowerCase();
    return _posts.where((p) {
      if (_aba == 'nao-lidos' && _lidos.contains('${p.id}')) return false;
      if (_aba != 'todas' && _aba != 'nao-lidos' && _aba != 'em-alta') {
        if (p.categoria != _aba) return false;
      }
      if (q.isEmpty) return true;
      return p.titulo.toLowerCase().contains(q) ||
          p.resumo.toLowerCase().contains(q) ||
          p.categoria.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _abrirPost(_Post post) async {
    _lidos.add('${post.id}');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kLidos, _lidos.toList());
    if (!mounted) return;
    setState(() {});
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2E3036),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _FolhaArtigo(post),
    );
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 32.0 : 16.0;
    // Painel grudado no topo igual ao real: min-h 250 + safe area, inset
    // por dentro. Busca encaixada atras do painel, -mt-8 e pt-11.
    final insetTopo = desktop ? 0.0 : MediaQuery.paddingOf(context).top;
    final alturaPainel = desktop ? 225.0 : 250.0 + insetTopo;
    final filtrados = _filtrados;
    return Container(
      color: _fundo,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Stack(
              children: [
                // Busca 100% igual ao Inicio, ordem de Mason em
                // 2026-12-20 pelo print contra print: componente
                // real BuscaVacatio, sem copia manual. Mesma faixa
                // grafite clara, brilho prata e icones subindo,
                // titulo leve, barra preta altura 60, borda e
                // respiros. Encaixada 32 atras do painel no
                // celular e sem encaixe no desktop, igual main.
                Padding(
                  padding: EdgeInsets.only(
                    top: desktop ? alturaPainel : alturaPainel - 32,
                  ),
                  child: BuscaVacatio(
                    key: const Key('blog-busca-padrao-inicio'),
                    placeholder: 'Digite artigo, tema ou palavra-chave…',
                    corDestaque: _principal,
                    controller: _buscaCtrl,
                    chaveCampo: const Key('blog-busca-campo'),
                    onChanged: (v) => setState(() => _busca = v),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: alturaPainel,
                    decoration: const BoxDecoration(
                      color: Color(0xFF050505),
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(DesignVacatioTokens.raioPainel),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ZoomEntradaCapa(
                            alinhamento: const Alignment(0.44, 0),
                            child: Image.asset(
                              'assets/images/blog/blog-filosofo-roxo.webp',
                              cacheWidth: 1080,
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                              alignment: const Alignment(0.44, 0),
                            ),
                          ),
                        ),
                        // Veus do real: preto de baixo e violeta da esquerda
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  Colors.black.withValues(alpha: .85),
                                  Colors.black.withValues(alpha: .25),
                                  Colors.black.withValues(alpha: .10),
                                ],
                                stops: const [0, .5, 1],
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFF4C1D95)
                                      .withValues(alpha: .85),
                                  Colors.transparent,
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                        // HeroAnimatedWave roxo do real, icones subindo em onda
                        const Positioned.fill(
                          child: BrilhoAmbiente(
                            corDestaque: _roxoPainelBlog,
                            veuLeitura: true,
                            protegerTituloEsquerda: true,
                          ),
                        ),
                        const Positioned.fill(
                          child: BrilhoDiscretoVacatio(
                            alfa: .10,
                            repetir: false,
                          ),
                        ),
                        // Fatia decorativa motion: vagalumes na
                        // capa, sem toque e pausando fora de vista.
                        const Positioned.fill(
                          child: IgnorePointer(
                            child: CenaPausavelMotion(
                              filho: VagalumesMotion(
                                quantidade: 34,
                                cor: Color(0xFFC4B5FD),
                                filho: SizedBox.expand(),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: insetTopo + 20,
                          left: 16,
                          right: 16,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              if (!desktop)
                                BotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context))
                              else
                                const SizedBox(width: 48),
                              GestureDetector(
                                onTap: () => setState(() => _info = !_info),
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _info
                                        ? _principal
                                        : Colors.black.withValues(alpha: 0.40),
                                    border: Border.all(
                                      color: _info
                                          ? _principal
                                          : Colors.white.withValues(
                                              alpha: 0.10,
                                            ),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.info_outline,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: desktop ? 40 : 20,
                          right: desktop ? 40 : 20,
                          bottom: 36,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Blog Jurídico',
                                style: TextStyle(
                                  fontFamily: 'PlayfairDisplay',
                                  fontStyle: FontStyle.italic,
                                  fontSize: desktop ? 34 : 26,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -.4,
                                  decoration: estiloTituloBlogSemSublinhado,
                                  color: Colors.white,
                                  height: 1.05,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 448,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 2,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.40,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: RichText(
                                        text: TextSpan(
                                          style: TextStyle(
                                            fontFamily: 'PlayfairDisplay',
                                            fontStyle: FontStyle.italic,
                                            fontSize: 12,
                                            decoration:
                                                estiloTituloBlogSemSublinhado,
                                            color: Colors.white.withValues(
                                              alpha: 0.90,
                                            ),
                                            height: 1.25,
                                          ),
                                          children: [
                                            const TextSpan(
                                              text: 'Artigos, conceitos e bastidores do Direito, em ',
                                            ),
                                            TextSpan(
                                              text:
                                                  '${_categorias.length} trilhas',
                                              style: const TextStyle(
                                                color: _violetaClaro,
                                                fontWeight: FontWeight.w400,
                                                fontStyle: FontStyle.normal,
                                              ),
                                            ),
                                            const TextSpan(text: ' e '),
                                            TextSpan(
                                              text: '${_posts.length} artigos',
                                              style: const TextStyle(
                                                color: _violetaClaro,
                                                fontWeight: FontWeight.w400,
                                                fontStyle: FontStyle.normal,
                                              ),
                                            ),
                                            const TextSpan(
                                              text: ' com narração.',
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_info)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(margem, 16, margem, 0),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E3036),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _principal.withValues(alpha: 0.30),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.auto_awesome, size: 16, color: _principal),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Como funciona o Blog Jurídico',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Artigos profundos, didáticos e sem juridiquês, divididos em trilhas fundamentais. Cada trilha reúne artigos com tabelas comparativas, exemplos práticos e análises dos bastidores do poder.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.55,
                          color: Colors.white.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_posts.isNotEmpty && _busca.isEmpty)
            for (final tipo in tiposBlog)
              if (_posts.any((p) => tipo.contem(p.categoria)))
                SliverToBoxAdapter(
                  child: _carrosselTipoBlog(tipo, margem),
                ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(margem, 24, margem, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final aba in [
                          ('todas', 'Todas'),
                          ('em-alta', 'Em Alta'),
                          ('nao-lidos', 'Não lidos'),
                          for (final c in _categorias) (c, c),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () => setState(() => _aba = aba.$1),
                              child: Container(
                                constraints:
                                    const BoxConstraints(minHeight: 48),
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: _aba == aba.$1
                                      ? _principal
                                      : const Color(0xFF1C1C1E),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.10),
                                  ),
                                ),
                                child: Text(
                                  aba.$2,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w400,
                                    color: _aba == aba.$1
                                        ? Colors.white
                                        : _muted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          if (_carregando && _posts.isEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margem, 0, margem, 110),
              sliver: SliverList.builder(
                itemCount: 3,
                itemBuilder: (context, i) => Container(
                  height: 220,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            )
          else if (_erroCarregar && _posts.isEmpty)
            SliverToBoxAdapter(child: ErroTentarDeNovo(onTentar: _abrir))
          else if (filtrados.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  // Fatia decorativa motion: estado vazio nasce
                  // em tinta, uma vez so, sem loop.
                  child: RevelacaoTintaMotion(
                    visivel: true,
                    filho: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      child: Text(
                        'Nenhum artigo publicado na base agora.',
                        style: TextStyle(color: _muted),
                      ),
                    ),
                  ),
                ),
              ),
            )
          else if (desktop)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margem, 0, margem, 110),
              sliver: SliverGrid.builder(
                itemCount: filtrados.length > 60 ? 60 : filtrados.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  mainAxisExtent: alturaCartaoBlog(
                    largura:
                        (MediaQuery.sizeOf(context).width - margem * 2 - 28) /
                        3,
                    escalaFonte: MediaQuery.textScalerOf(context).scale(1),
                  ),
                ),
                itemBuilder: (context, i) => _cartao(filtrados[i]),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margem, 0, margem, 110),
              sliver: SliverList.separated(
                itemCount: filtrados.length > 60 ? 60 : filtrados.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, i) => _cartao(filtrados[i]),
              ),
            ),
        ],
      ),
    );
  }


  /// Carrossel por tipo editorial, ordem de Mason em 2026-12-21:
  /// Casos Juridicos, Tutoriais, Filosofos, Instituicoes e
  /// Direitos, cada um com capa de cabecalho, cor e icone
  /// proprios. Um componente so desenha todos os tipos, entao a
  /// autocorrecao vale para todos os carrosseis do Blog.
  Widget _carrosselTipoBlog(TipoBlog tipo, double margem) {
    final posts = _posts.where((p) => tipo.contem(p.categoria)).toList();
    if (posts.isEmpty) return const SizedBox.shrink();
    final largura = tipo.id == 'casos-juridicos' ? 248.0 : 228.0;
    return Column(
      key: Key('carrossel-blog-${tipo.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(margem, 24, margem, 0),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  tipo.cor.withValues(alpha: .92),
                  const Color(0xFF111113),
                ],
              ),
              border: Border.all(color: tipo.corClara.withValues(alpha: .45)),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: tipo.cor.withValues(alpha: .35),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .32),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .35),
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(tipo.icone, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tipo.titulo,
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.3,
                          decoration: estiloTituloBlogSemSublinhado,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        tipo.subtitulo,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: Colors.white.withValues(alpha: .82),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () => setState(() => _aba = posts.first.categoria),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${posts.length} ${posts.length == 1 ? 'artigo' : 'artigos'}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: tipo.cor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: alturaCartaoBlog(
            largura: largura,
            escalaFonte: MediaQuery.textScalerOf(context).scale(1),
          ),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            scrollCacheExtent: const ScrollCacheExtent.pixels(180),
            padding: EdgeInsets.only(left: margem),
            itemCount: posts.take(10).length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, i) =>
                _cartao(posts[i], largura: largura, posicao: i + 1),
          ),
        ),
      ],
    );
  }

  Widget _cartao(_Post post, {double? largura, int? posicao}) {
    final tipo = tipoBlogDaCategoria(post.categoria);
    final ehCaso = tipo.id == 'casos-juridicos';
    return GestureDetector(
        onTap: () => _abrirPost(post),
        child: Container(
          width: largura,
          decoration: BoxDecoration(
            color: const Color(0xFF2E3036),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: ehCaso
                  ? tipo.cor.withValues(alpha: .85)
                  : Colors.white.withValues(alpha: 0.10),
              width: ehCaso ? 1.6 : 1,
            ),
            boxShadow: ehCaso
                ? [
                    BoxShadow(
                      color: tipo.cor.withValues(alpha: .38),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (post.imagem.isNotEmpty)
                      imagemPostBlog(post.imagem, cacheWidth: 720)
                    else
                      Container(color: const Color(0xFF450A0A)),
                    if (ehCaso) ...[
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: .18),
                                const Color(0xFF450A0A).withValues(alpha: .88),
                              ],
                              stops: const [0, .55, 1],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: Transform.rotate(
                          angle: -.04,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDC2626),
                              borderRadius: BorderRadius.circular(4),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: .45),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Text(
                              'CASO REAL',
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.6,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (posicao != null)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 28,
                          ),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626)
                                .withValues(alpha: .90),
                            border: Border.all(
                              color: const Color(0xFFFF8FA3)
                                  .withValues(alpha: .40),
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$posicao',
                            style: const TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              decoration: estiloTituloBlogSemSublinhado,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    if (_lidos.contains('${post.id}'))
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _roxo,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Lido',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (post.categoria.isNotEmpty)
                      Text(
                        post.categoria.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                          color: tipo.corClara,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      tituloBlogLegivel(post.titulo),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.3,
                        decoration: estiloTituloBlogSemSublinhado,
                        height: 1.25,
                        color: Colors.white,
                      ),
                    ),
                    if (post.resumo.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        post.resumo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: Colors.white.withValues(alpha: 0.60),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (post.minutos.isNotEmpty) ...[
                          const Icon(Icons.schedule, size: 14, color: _muted),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '${post.minutos} min',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (post.audio.isNotEmpty) ...[
                          const Icon(
                            Icons.headphones_outlined,
                            size: 16,
                            color: _violetaClaro,
                          ),
                          const SizedBox(width: 8),
                        ],
                        const Flexible(
                          child: Text(
                            'Ler artigo',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              decoration: estiloTituloBlogSemSublinhado,
                              color: _principal,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          size: 14,
                          color: _principal,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }
}

class _FolhaArtigo extends StatefulWidget {
  const _FolhaArtigo(this.post);
  final _Post post;
  @override
  State<_FolhaArtigo> createState() => _FolhaArtigoState();
}

class _FolhaArtigoState extends State<_FolhaArtigo> {
  String _texto = '';
  bool _carregando = true;
  final _player = AudioPlayer();
  bool _tocando = false;
  bool _audioCarregado = false;
  int _linhaNarrada = -1;
  StreamSubscription<Duration>? _assinaturaPosicao;
  StreamSubscription<PlayerState>? _assinaturaEstado;
  final _chaveLinhaNarrada = GlobalKey();
  final _paginasCtrl = PageController();
  final _playerTransicao = AudioPlayer();
  bool _transicaoPronta = false;
  int _tela = 0;
  double _acumuloVirada = 0;
  DateTime? _ultimaVirada;
  bool _favorito = false;
  int _nota = 0;
  List<String> _comentarios = const [];
  String? _avisoFolha;
  Timer? _avisoFolhaTimer;

  bool get _ehCasoSuzane => '${widget.post.id}' == idCasoSuzaneBlog;
  ArtigoSenadoCronologia? get _artigoLocal =>
      artigoSenadoCronologiaPorId(widget.post.id);
  bool get _ehLocal => _ehCasoSuzane || _artigoLocal != null;

  /// Titulo primeiro, depois o artigo inteiro, na ordem da tela.
  /// No Caso Suzane a narracao le 100 por cento do texto da capa
  /// e das telas: titulo, resumo e depois cada titulo e paragrafo.
  List<String>? _segmentosCache;
  String? _segmentosTextoCache;

  /// Segmentos prontos uma vez por texto: o aviso de posicao
  /// recalculava a divisao do artigo inteiro a cada tick.
  List<String> get _segmentos {
    final base = _texto.isEmpty ? widget.post.resumo : _texto;
    if (_segmentosCache != null && _segmentosTextoCache == base) {
      return _segmentosCache!;
    }
    _segmentosTextoCache = base;
    return _segmentosCache = [
      widget.post.titulo,
      if (_ehLocal) widget.post.resumo,
      ...segmentosNarracaoBlog(base),
    ];
  }

  @override
  void initState() {
    super.initState();
    // Caso local novo desde o primeiro quadro, sem tela de
    // carregando nem texto velho de cache: o conteudo mora
    // no aplicativo e entra antes da primeira pintura.
    if (_ehLocal) {
      _texto = _artigoLocal?.conteudo ?? conteudoCasoSuzaneBlog;
      _carregando = false;
    }
    unawaited(_prepararTransicao());
    _assinaturaPosicao = _player.positionStream.listen((posicao) {
      if (!_audioCarregado || !_tocando || !mounted) return;
      final linha = indiceSegmentoNarracaoBlog(
        _segmentos,
        posicao: posicao,
        duracao: _player.duration,
      );
      if (linha >= 0 && linha != _linhaNarrada) {
        setState(() => _linhaNarrada = linha);
        _acompanharNarracao(linha);
      }
    });
    _assinaturaEstado = _player.playerStateStream.listen((estado) {
      if (!mounted || !_audioCarregado) return;
      if (estado.processingState == ProcessingState.completed) {
        setState(() {
          _tocando = false;
          _linhaNarrada = -1;
        });
      }
    });
    _carregar();
    _carregarPessoal();
  }

  @override
  void dispose() {
    _avisoFolhaTimer?.cancel();
    unawaited(_assinaturaPosicao?.cancel());
    unawaited(_assinaturaEstado?.cancel());
    _paginasCtrl.dispose();
    _playerTransicao.dispose();
    _player.dispose();
    super.dispose();
  }

  void _rolarParaLinhaNarrada() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _chaveLinhaNarrada.currentContext;
      if (ctx == null || !mounted) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: .32,
        duration: (context.getInheritedWidgetOfExactType<MediaQuery>()?.data.disableAnimations ?? false)
            ? Duration.zero
            : const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
  }

  /// Telas do texto completo, sem a capa. Recalcula do texto
  /// carregado, entao artigo longo vira varias telas e nenhum
  /// trecho some na divisao.
  List<String> get _paginasTexto =>
      _carregando ? const [] : paginasLeitorBlog(_texto);

  int get _totalTelas => 1 + _paginasTexto.length;

  Future<void> _prepararTransicao() async {
    if (_transicaoPronta) return;
    try {
      if (kIsWeb) {
        await _playerTransicao.setUrl(
          urlAssetAudioBlogWeb(audioTransicaoPaginaBlog, Uri.base),
          preload: false,
        );
      } else {
        await _playerTransicao.setAsset(
          audioTransicaoPaginaBlog,
          preload: false,
        );
      }
      await _playerTransicao.setVolume(.32);
      _transicaoPronta = true;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'blog-transicao-pagina');
    }
  }

  /// Audio curto de virar tela. Falha de audio nunca trava a
  /// leitura nem a troca de tela.
  Future<void> _tocarTransicao() async {
    await _prepararTransicao();
    if (!_transicaoPronta) return;
    try {
      await _playerTransicao.seek(Duration.zero);
      await _playerTransicao.setVolume(.32);
      unawaited(
        _playerTransicao.play().catchError((Object erro, StackTrace stack) {
          registrarErroEstudos(erro, stack, 'blog-transicao-pagina-play');
        }),
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'blog-transicao-pagina-play');
    }
  }

  void _irParaTela(int tela) {
    final destino = tela.clamp(0, _totalTelas - 1);
    if (destino == _tela || !_paginasCtrl.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _paginasCtrl.jumpToPage(destino);
    } else {
      unawaited(
        _paginasCtrl.animateToPage(
          destino,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  void _aoVirarTela(int tela) {
    if (tela == _tela) return;
    setState(() => _tela = tela);
    unawaited(_tocarTransicao());
  }

  /// Narracao guiando a leitura, estilo Mapa: o trecho grifado
  /// manda na tela. Se o segmento esta em outra tela, vira para
  /// ela com o som de transicao; se ja esta na tela, rola por
  /// dentro ate o trecho.
  void _acompanharNarracao(int linha) {
    final deslocamento = _ehLocal ? 2 : 1;
    final destino = linha < deslocamento
        ? 0
        : 1 + paginaDoSegmentoBlog(_paginasTexto, linha - deslocamento);
    if (destino != _tela) {
      _irParaTela(destino);
    } else {
      _rolarParaLinhaNarrada();
    }
  }

  /// Arrastar alem da borda da tela atual vira para a proxima ou
  /// volta para a anterior, mesmo com a rolagem interna da tela.
  bool _aoRolarTela(ScrollNotification notificacao) {
    if (notificacao is ScrollEndNotification) {
      _acumuloVirada = 0;
      return false;
    }
    if (notificacao is OverscrollNotification) {
      _acumuloVirada += notificacao.overscroll;
      final agora = DateTime.now();
      final podeVirar =
          _ultimaVirada == null ||
          agora.difference(_ultimaVirada!) > const Duration(milliseconds: 650);
      if (podeVirar && _acumuloVirada > 48) {
        _ultimaVirada = agora;
        _acumuloVirada = 0;
        _irParaTela(_tela + 1);
      } else if (podeVirar && _acumuloVirada < -48) {
        _ultimaVirada = agora;
        _acumuloVirada = 0;
        _irParaTela(_tela - 1);
      }
    }
    return false;
  }

  Future<void> _carregar() async {
    if (_ehLocal) {
      _texto = _artigoLocal?.conteudo ?? conteudoCasoSuzaneBlog;
      if (mounted) setState(() => _carregando = false);
      return;
    }
    try {
      final row = await Supabase.instance.client
          .from('blog_edicao_posts')
          .select('conteudo_md')
          .eq('id', widget.post.id as Object)
          .maybeSingle()
          .timeout(const Duration(seconds: 12));
      _texto = _txt(row?['conteudo_md']);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'blog');
    }
    if (mounted) {
      setState(() {
        if (_texto.isEmpty) _texto = widget.post.resumo;
        _carregando = false;
      });
    }
  }

  Future<Map<String, dynamic>> _mapaPessoal(String chave) async {
    final bruto = await lerTextoComDono(chave);
    if (bruto == null || bruto.isEmpty) return {};
    try {
      final decodificado = jsonDecode(bruto);
      return decodificado is Map ? Map<String, dynamic>.from(decodificado) : {};
    } catch (_) {
      return {};
    }
  }

  Future<void> _carregarPessoal() async {
    final favs = await lerListaComDono('blog_favoritos_v1');
    final notas = await _mapaPessoal('blog_avaliacoes_v1');
    final comentarios = await _mapaPessoal('blog_comentarios_v1');
    if (mounted) {
      setState(() {
        _favorito = favs.contains('${widget.post.id}');
        _nota = (notas['${widget.post.id}'] as num?)?.toInt() ?? 0;
        final lista = comentarios['${widget.post.id}'];
        _comentarios = lista is List
            ? lista.map((e) => '$e').toList()
            : const [];
      });
    }
  }

  Future<void> _avaliar(int nota) async {
    final notas = await _mapaPessoal('blog_avaliacoes_v1');
    notas['${widget.post.id}'] = nota.clamp(1, 5);
    await gravarTextoComDono('blog_avaliacoes_v1', jsonEncode(notas));
    if (mounted) setState(() => _nota = nota.clamp(1, 5));
  }

  Future<void> _comentar(String texto) async {
    final limpo = texto.trim();
    if (limpo.isEmpty) return;
    final todos = await _mapaPessoal('blog_comentarios_v1');
    final atuais = [..._comentarios, limpo];
    todos['${widget.post.id}'] = atuais;
    await gravarTextoComDono('blog_comentarios_v1', jsonEncode(todos));
    if (mounted) setState(() => _comentarios = atuais);
  }

  void _abrirAvaliacao() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: _violetaClaro.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Avaliar artigo',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: _violetaClaro,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _nota == 0
                      ? 'Toque nas estrelas, de 1 a 5.'
                      : 'Sua nota: $_nota de 5.',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var estrela = 1; estrela <= 5; estrela++)
                      IconButton(
                        key: Key('avaliar-blog-$estrela'),
                        tooltip: '$estrela de 5',
                        iconSize: 38,
                        onPressed: () async {
                          await _avaliar(estrela);
                          setSheetState(() {});
                        },
                        icon: Icon(
                          estrela <= _nota ? Icons.star : Icons.star_border,
                          color: estrela <= _nota
                              ? _violetaClaro
                              : Colors.white54,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _abrirComentarios() {
    final controller = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              14,
              24,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .72,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: _violetaClaro.withValues(alpha: .55),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Comentários',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _violetaClaro,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: _comentarios.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 18),
                            child: Text(
                              'Nenhum comentário seu ainda. Escreva o primeiro.',
                              style: TextStyle(color: Colors.white70),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: _comentarios.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, i) => Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _roxo.withValues(alpha: .16),
                                border: Border.all(
                                  color: _roxo.withValues(alpha: .35),
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                _comentarios[i],
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('campo-comentario-blog'),
                          controller: controller,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (texto) async {
                            await _comentar(texto);
                            controller.clear();
                            setSheetState(() {});
                          },
                          decoration: InputDecoration(
                            hintText: 'Escreva seu comentário...',
                            filled: true,
                            fillColor: const Color(0xFF2E3036),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: BorderSide(
                                color: _roxo.withValues(alpha: .45),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: BorderSide(
                                color: _roxo.withValues(alpha: .45),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: const BorderSide(
                                color: _violetaClaro,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.filled(
                        key: const Key('enviar-comentario-blog'),
                        tooltip: 'Enviar comentário',
                        onPressed: () async {
                          await _comentar(controller.text);
                          controller.clear();
                          setSheetState(() {});
                        },
                        style: IconButton.styleFrom(backgroundColor: _roxo),
                        icon: const Icon(Icons.send, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  /// Aviso dentro da propria folha do artigo. SnackBar do
  /// Scaffold nasce atras da folha modal, fora da vista, e
  /// ainda fica na fila ou na saida do aviso anterior, como
  /// no toque em voltar logo depois do aviso do play. Aqui
  /// o aviso novo substitui o anterior na hora, sem fila.
  void _mostrarAvisoFolha(String texto) {
    if (!mounted) return;
    _avisoFolhaTimer?.cancel();
    setState(() => _avisoFolha = texto);
    _avisoFolhaTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _avisoFolha = null);
    });
  }

  Future<void> _favoritar() async {
    final favs = (await lerListaComDono('blog_favoritos_v1')).toSet();
    _favorito
        ? favs.remove('${widget.post.id}')
        : favs.add('${widget.post.id}');
    await gravarListaComDono('blog_favoritos_v1', favs.toList());
    if (mounted) {
      setState(() => _favorito = !_favorito);
      _mostrarAvisoFolha(
        _favorito ? 'Artigo favoritado.' : 'Artigo removido dos favoritos.',
      );
    }
  }

  Future<void> _compartilhar() async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: '${widget.post.titulo}\n\n${widget.post.resumo}',
          subject: widget.post.titulo,
        ),
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'blog-compartilhar');
      if (mounted) {
        _mostrarAvisoFolha(
          'Não foi possível abrir o compartilhamento agora.',
        );
      }
    }
  }
  Widget _botaoMenuBlog(
    IconData icone,
    String rotulo,
    VoidCallback acao, {
    bool ativo = false,
  }) => Tooltip(
    message: rotulo,
    child: InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: acao,
      child: SizedBox(
        height: 58,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icone, size: 23, color: ativo ? _violetaClaro : Colors.white),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                rotulo,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.1,
                  fontWeight: ativo ? FontWeight.w400 : FontWeight.w400,
                  color: ativo ? _violetaClaro : Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// Botoes descer e voltar de tela, sempre visiveis acima do
  /// menu: descer vira para a proxima tela do artigo e voltar
  /// retorna para a tela anterior. Na primeira e na ultima tela
  /// o botao sem destino fica esmaecido, nunca morto sem aviso.
  Widget _botaoTelaBlog({
    required Key chave,
    required String rotulo,
    required IconData icone,
    required bool ativo,
    required VoidCallback acao,
    required String avisoInativo,
  }) => Tooltip(
    message: rotulo,
    child: Material(
      color: ativo ? _roxo : _roxo.withValues(alpha: .35),
      shape: const CircleBorder(),
      elevation: ativo ? 8 : 0,
      shadowColor: _roxo.withValues(alpha: .5),
      child: InkWell(
        key: chave,
        customBorder: const CircleBorder(),
        onTap: ativo ? acao : () => _mostrarAvisoFolha(avisoInativo),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(
            icone,
            color: Colors.white.withValues(alpha: ativo ? 1 : .45),
            size: 22,
          ),
        ),
      ),
    ),
  );

  Widget _botoesDescerVoltarBlog() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _botaoTelaBlog(
        chave: const Key('voltar-tela-blog'),
        rotulo: 'Voltar tela',
        icone: Icons.arrow_upward,
        ativo: _tela > 0,
        acao: () => _irParaTela(_tela - 1),
        avisoInativo: 'Você já está na primeira tela do artigo.', 
      ),
      const SizedBox(height: 10),
      _botaoTelaBlog(
        chave: const Key('descer-tela-blog'),
        rotulo: 'Descer tela',
        icone: Icons.arrow_downward,
        ativo: _tela < _totalTelas - 1,
        acao: () => _irParaTela(_tela + 1),
        avisoInativo: 'Você já está na última tela do artigo.', 
      ),
    ],
  );

  /// Fonte da narracao gravada: Platao e Senado sempre do asset
  /// embutido, outros artigos do audio_url do banco. Sem audio
  /// gravado, nada de voz sintetica do aparelho.
  String get _fonteAudio =>
      fonteAudioBlog(id: widget.post.id, audio: widget.post.audio);

  int _geracaoNarracao = 0;

  Future<void> _alternarNarracao() async {
    if (_tocando) {
      _geracaoNarracao++;
      await _player.pause();
      if (mounted) {
        setState(() {
          _tocando = false;
        });
      }
      return;
    }
    final fonte = _fonteAudio;
    if (fonte.isEmpty) {
      _mostrarAvisoFolha(
        'A narração gravada deste artigo ainda está sendo gerada.',
      );
      return;
    }
    final geracao = ++_geracaoNarracao;
    // Resposta imediata no botao: antes o estado so mudava depois
    // do setAsset com preload, e no preview web o play ficava
    // preso atras do carregamento sem sair som.
    if (mounted) {
      setState(() {
        _tocando = true;
        if (_linhaNarrada < 0) _linhaNarrada = 0;
      });
      _acompanharNarracao(_linhaNarrada);
    }
    try {
      if (!_audioCarregado) {
        // preload false igual ao player global: registra a fonte
        // na hora e o play dispara o carregamento tocando assim
        // que o primeiro trecho estiver pronto.
        if (fonte.startsWith('assets/') && kIsWeb) {
          await _player.setUrl(
            urlAssetAudioBlogWeb(fonte, Uri.base),
            preload: false,
          );
        } else if (fonte.startsWith('assets/')) {
          await _player.setAsset(fonte, preload: false);
        } else {
          // Audio do R2: cache local quando ja baixou, senao
          // toca em fluxo da URL e baixa para o cache em
          // segundo plano para a proxima abertura. Sem rede e
          // sem cache o play falha e o aviso honesto aparece,
          // nunca voz sintetica fingindo a narracao gravada.
          final emCache = kIsWeb
              ? null
              : await CacheConteudoRemoto.caminhoAudioSeEmCache(fonte)
                    .timeout(
                      const Duration(milliseconds: 350),
                      onTimeout: () => null,
                    );
          if (emCache != null) {
            await _player.setFilePath(emCache, preload: false);
          } else {
            await _player.setUrl(fonte, preload: false);
            unawaited(
              CacheConteudoRemoto.baixarBytes(
                fonte,
                guardarMemoria: false,
              ),
            );
          }
        }
        _audioCarregado = true;
      }
      if (geracao != _geracaoNarracao || !mounted) return;
      await _player.setVolume(1);
      await _player.setSpeed(1);
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      if (geracao != _geracaoNarracao || !mounted) return;
      // play() so completa ao pausar ou terminar, por isso nao
      // se aguarda aqui. Erro de reproducao volta o botao e avisa.
      unawaited(
        _player.play().catchError((Object erro, StackTrace stack) {
          registrarErroEstudos(erro, stack, 'blog-narracao-play');
          _audioCarregado = false;
          if (mounted && geracao == _geracaoNarracao) {
            setState(() => _tocando = false);
            _mostrarAvisoFolha('A narração não conseguiu começar agora.');
          }
        }),
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'blog-narracao');
      _audioCarregado = false;
      if (mounted && geracao == _geracaoNarracao) {
        setState(() => _tocando = false);
        _mostrarAvisoFolha('A narração não conseguiu começar agora.');
      }
    }
  }

  /// Menu flutuante de rodape igual ao do artigo, em roxo: pilula
  /// descolada das bordas, Ouvir central elevado com ondas, e
  /// favoritar, avaliar de 1 a 5, compartilhar e comentar ao lado, sem baixar
  /// arquivo e sem fechar no topo. Mesmo tamanho do menu do
  /// artigo, responsivo ate 440, ordem de Mason em 2026-12-20.
  Widget _menuFlutuanteBlog() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.only(top: 48),
          child: Container(
          key: const Key('menu-flutuante-blog'),
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 14),
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          decoration: BoxDecoration(
            color: const Color(0xFF2E3036).withValues(alpha: .97),
            border: Border.all(color: _roxo.withValues(alpha: .45)),
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: _roxo.withValues(alpha: .35),
                blurRadius: 34,
                offset: const Offset(0, 12),
              ),
              const BoxShadow(
                color: Color(0xBF000000),
                blurRadius: 40,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: _botaoMenuBlog(
                    _favorito ? Icons.favorite : Icons.favorite_border,
                    'Favoritar',
                    _favoritar,
                    ativo: _favorito,
                  ),
                ),
                Expanded(
                  child: _botaoMenuBlog(
                    _nota > 0 ? Icons.star : Icons.star_border,
                    'Avaliar',
                    _abrirAvaliacao,
                    ativo: _nota > 0,
                  ),
                ),
                Expanded(
                  child: Tooltip(
                    message: _tocando ? 'Pausar narração' : 'Ouvir narração',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: _alternarNarracao,
                      child: SizedBox(
                        width: 92,
                        height: 58,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              top: -56,
                              child: OndasSonorasNarracao(
                                ativa: _tocando,
                                cor: _roxo,
                                tamanho: 72,
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFFF6B81),
                                        _roxo,
                                        Color(0xFF991B1B),
                                      ],
                                    ),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFF2E3036),
                                      width: 4,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: _roxo.withValues(alpha: .55),
                                        blurRadius: 22,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 220),
                                    child: Icon(
                                      _tocando ? Icons.pause : Icons.play_arrow,
                                      key: ValueKey(_tocando),
                                      color: Colors.white,
                                      size: 34,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: -56,
                              left: 0,
                              right: 0,
                              height: 116,
                              child: GestureDetector(
                                key: const Key('area-toque-ouvir-blog'),
                                behavior: HitTestBehavior.opaque,
                                onTap: _alternarNarracao,
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              child: Text(
                                _tocando ? 'Pausar' : 'Ouvir',
                                style: const TextStyle(
                                  fontSize: 11,
                                  height: 1.1,
                                  fontWeight: FontWeight.w400,
                                  color: _violetaClaro,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _botaoMenuBlog(
                    Icons.share_outlined,
                    'Compartilhar',
                    _compartilhar,
                  ),
                ),
                Expanded(
                  child: _botaoMenuBlog(
                    Icons.chat_bubble_outline,
                    'Comentar',
                    _abrirComentarios,
                    ativo: _comentarios.isNotEmpty,
                  ),
                ),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }


  /// Capa chamativa padrao dos Casos Juridicos, ordem de Mason em
  /// 2026-12-21: foto real em tela cheia, fita vermelha de caso,
  /// papel recortado com titulo e resumo, clima de processo sem
  /// gore. Titulo e resumo sao os dois primeiros trechos da
  /// narracao e ganham grifo com brilho quando falados.
  Widget _telaCapaCasoSuzane() {
    Widget grifado(int segmento, Widget filho) => Container(
      key: _linhaNarrada == segmento ? _chaveLinhaNarrada : null,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: _linhaNarrada == segmento
            ? const Color(0xFFF59E0B).withValues(alpha: .42)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        boxShadow: _linhaNarrada == segmento
            ? [
                BoxShadow(
                  color: const Color(0xFFF59E0B).withValues(alpha: .55),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: filho,
    );
    return NotificationListener<ScrollNotification>(
      onNotification: _aoRolarTela,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColorFiltered(
            colorFilter: const ColorFilter.matrix([
              .72, .18, .08, 0, 0,
              .18, .72, .08, 0, 0,
              .18, .18, .62, 0, 0,
              0, 0, 0, 1, 0,
            ]),
            child: ImagemConteudoRemoto(
              url: capaSuzaneBlog,
              fit: BoxFit.cover,
              cacheWidth: (MediaQuery.sizeOf(context).width *
                      MediaQuery.devicePixelRatioOf(context))
                  .round()
                  .clamp(720, 1600),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x99000000),
                  Color(0x22000000),
                  Color(0xE6070707),
                ],
                stops: [0, .42, 1],
              ),
            ),
          ),
          SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 74, 20, 150),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.rotate(
                  angle: -.035,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626),
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .5),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Text(
                      'CASO JURÍDICO · HISTÓRIA REAL',
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.8,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: MediaQuery.sizeOf(context).height * .24),
                Transform.rotate(
                  angle: -.012,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFAF3DF), Color(0xFFF1E5C8)],
                      ),
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .55),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'PROCESSO · JÚRI · MEMÓRIA DAS VÍTIMAS',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.5,
                            color: Color(0xFFB91C1C),
                          ),
                        ),
                        const SizedBox(height: 12),
                        grifado(
                          0,
                          Text(
                            widget.post.titulo,
                            style: const TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 34,
                              height: 1.08,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -.5,
                              decoration: estiloTituloBlogSemSublinhado,
                              color: Color(0xFF241D3D),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        grifado(
                          1,
                          Text(
                            widget.post.resumo,
                            style: const TextStyle(
                              fontSize: 16,
                              height: 1.6,
                              color: Color(0xFF3A3257),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Row(
                          children: [
                            Icon(
                              Icons.headphones_outlined,
                              size: 18,
                              color: Color(0xFFB91C1C),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Ouça a narração e desça tela por tela.',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFF7F1D1D),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Foto real: Suzane escoltada. Fonte: Murderpedia.',
                          style: TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: Color(0xFF6B5D43),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _telaCapaBlog() => _ehCasoSuzane
      ? _telaCapaCasoSuzane()
      : NotificationListener<ScrollNotification>(
    onNotification: _aoRolarTela,
    child: SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.post.imagem.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: imagemPostBlog(widget.post.imagem, cacheWidth: 1080),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 150),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.post.categoria.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w600,
                    color: _violetaClaro,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  key: _linhaNarrada == 0 ? _chaveLinhaNarrada : null,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _linhaNarrada == 0
                        ? _roxo.withValues(alpha: .42)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    widget.post.titulo,
                    style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.4,
                      decoration: estiloTituloBlogSemSublinhado,
                      height: 1.15,
                      color: _violetaClaro,
                    ),
                  ),
                ),
                if (widget.post.minutos.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${widget.post.minutos} min de leitura',
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
                ],
                if (widget.post.resumo.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    widget.post.resumo,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.65,
                      color: Colors.white.withValues(alpha: .82),
                    ),
                  ),
                ],
                const SizedBox(height: 26),
                if (_carregando)
                  for (var i = 0; i < 6; i++)
                    Container(
                      height: 16,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    )
                else if (_totalTelas > 1)
                  Row(
                    children: [
                      const Icon(
                        Icons.keyboard_arrow_down,
                        color: _violetaClaro,
                        size: 22,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Desça para ler o artigo completo, tela por tela.',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: .75),
                          ),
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
  );

  Widget _telaTextoBlog(int indice, List<String> paginas) {
    var segmentoInicial = 0;
    for (var i = 0; i < indice; i++) {
      segmentoInicial += segmentosNarracaoBlog(paginas[i]).length;
    }
    final quantidade = segmentosNarracaoBlog(paginas[indice]).length;
    final segmentoTexto = _linhaNarrada - (_ehCasoSuzane ? 2 : 1);
    final contemNarrado =
        segmentoTexto >= segmentoInicial &&
        segmentoTexto < segmentoInicial + quantidade;
    return NotificationListener<ScrollNotification>(
      onNotification: _aoRolarTela,
      child: Container(
        decoration: _ehCasoSuzane
            ? const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFAF3DF), Color(0xFFF1E5C8)],
                ),
              )
            : null,
        child: Stack(
          children: [
            if (_ehCasoSuzane)
              Positioned.fill(child: FioInvestigacaoCaso(tela: indice)),
            SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        // Respiro simetrico e topo abaixo do botao de abaixar
        // e do indicador de tela, para nenhum texto nascer
        // cortado na borda, erro da tela 3 em 2026-12-21.
        padding: const EdgeInsets.fromLTRB(24, 88, 24, 150),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.post.categoria.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w600,
                color: _ehCasoSuzane
                    ? const Color(0xFFB91C1C)
                    : _violetaClaro,
              ),
            ),
            const SizedBox(height: 6),
            MarkdownArtigoBlog(
              paginas[indice],
              temaCaso: _ehCasoSuzane,
              linhaNarrada: segmentoTexto,
              segmentoInicial: segmentoInicial,
              chaveLinhaNarrada: contemNarrado ? _chaveLinhaNarrada : null,
              aoAvisar: _mostrarAvisoFolha,
            ),
          ],
        ),
            ),
          ],
        ),
      ),
    );
  }

  /// Leitor por telas estilo Mapa: capa na primeira tela e o
  /// texto completo nas telas seguintes, uma por vez, com
  /// descer e voltar, indicador de tela, som curto ao virar e
  /// o menu de favoritar, avaliar, ouvir, compartilhar e
  /// comentar sempre no rodape.
  @override
  Widget build(BuildContext context) {
    final paginas = _paginasTexto;
    final total = 1 + paginas.length;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height,
      child: Stack(
        children: [
          PageView.builder(
            key: const Key('leitor-blog-por-telas'),
            controller: _paginasCtrl,
            scrollDirection: Axis.vertical,
            onPageChanged: _aoVirarTela,
            itemCount: total,
            itemBuilder: (context, tela) =>
                tela == 0 ? _telaCapaBlog() : _telaTextoBlog(tela - 1, paginas),
          ),
          Positioned(
            top: 52,
            right: 16,
            child: Container(
              key: const Key('indicador-tela-blog'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .55),
                border: Border.all(color: _roxo.withValues(alpha: .55)),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Tela ${_tela + 1} de $total',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: _violetaClaro,
                ),
              ),
            ),
          ),
          Positioned(right: 16, bottom: 118, child: _botoesDescerVoltarBlog()),
          // Botao de abaixar a folha em cima, pontas arredondadas,
          // nao e download de arquivo, ordem de Mason em 2026-12-20.
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: Center(
              child: Tooltip(
                message: 'Abaixar artigo',
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    key: const Key('abaixar-folha-blog'),
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => Navigator.pop(context),
                    child: SizedBox(
                      width: 64,
                      height: 48,
                      child: Center(
                        child: Container(
                          width: 64,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: .45),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Icon(
                            Icons.keyboard_arrow_down,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: _menuFlutuanteBlog()),
          if (_avisoFolha != null)
            Positioned(
              left: 16,
              right: 76,
              bottom: 132,
              child: IgnorePointer(
                child: Semantics(
                  liveRegion: true,
                  child: Container(
                    key: const Key('aviso-folha-blog'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E3036).withValues(alpha: .97),
                      border: Border.all(
                        color: _roxo.withValues(alpha: .55),
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x66000000),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Text(
                      _avisoFolha!,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.35,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}


/// Fio vermelho de investigacao no fundo do papel do caso,
/// ordem de Mason em 2026-12-21: documentario investigativo,
/// elegante e respeitoso, sem gore. Um fio liga provas com
/// alfinetes na borda esquerda, mancha e escorrimento sutil
/// nas bordas, movimento lento, nunca cobrindo o texto.
/// Reducao de movimento nasce parado.
class FioInvestigacaoCaso extends StatefulWidget {
  const FioInvestigacaoCaso({super.key, required this.tela});
  final int tela;
  @override
  State<FioInvestigacaoCaso> createState() => _FioInvestigacaoCasoState();
}

class _FioInvestigacaoCasoState extends State<FioInvestigacaoCaso>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => CustomPaint(
          key: const Key('fio-investigacao-caso'),
          painter: _FioInvestigacaoPainter(_ctrl.value, widget.tela),
          size: Size.infinite,
        ),
        ),
      ),
    );
  }
}

class _FioInvestigacaoPainter extends CustomPainter {
  const _FioInvestigacaoPainter(this.t, this.tela);
  final double t;
  final int tela;
  @override
  void paint(Canvas canvas, Size size) {
    final vermelho = const Color(0xFFB91C1C);
    // Grade de quadro de investigacao e carimbo de processo,
    // bem atras do texto, preenchendo a tela sem poluir.
    final grade = Paint()..color = const Color(0xFF7F1D1D).withValues(alpha: .045);
    for (var x = 34.0; x < size.width; x += 34) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grade);
    }
    for (var y = 34.0; y < size.height; y += 34) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grade);
    }
    final carimbo = Paint()
      ..color = vermelho.withValues(alpha: .10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset(size.width - 58, size.height - 150), 42, carimbo);
    canvas.drawCircle(Offset(size.width - 58, size.height - 150), 31, carimbo);
    // Manchas sutis nas bordas, longe do texto.
    final mancha = Paint()..color = vermelho.withValues(alpha: .05);
    canvas.drawCircle(Offset(size.width - 6, 70), 54, mancha);
    canvas.drawCircle(Offset(2, size.height - 90), 64, mancha);
    // Escorrimento fino e lento no canto superior direito.
    final gota = Paint()..color = vermelho.withValues(alpha: .16);
    final comprimento = 46 + 26 * t;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width - 13, 0, 3.5, comprimento),
        const Radius.circular(2),
      ),
      gota,
    );
    canvas.drawCircle(
      Offset(size.width - 11.2, comprimento + 3),
      3.4,
      gota,
    );
    // Segundo escorrimento, mais curto, na borda esquerda.
    final comprimento2 = 28 + 18 * (1 - t);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(2, 0, 3, comprimento2), const Radius.circular(2)), gota);
    canvas.drawCircle(Offset(3.5, comprimento2 + 3), 2.8, gota);
    // Fios cruzados ligando provas nas bordas, quadro de
    // investigador, sem passar por cima do texto central.
    final fioCruzado = Paint()..color = vermelho.withValues(alpha: .22)..strokeWidth = 1.2..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(12, 120), Offset(size.width - 12, 210), fioCruzado);
    canvas.drawLine(Offset(size.width - 12, size.height - 260), Offset(12, size.height - 170), fioCruzado);
    // Fio ligando alfinetes de prova na borda esquerda.
    final fio = Paint()
      ..color = vermelho.withValues(alpha: .5)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final pontos = <Offset>[
      for (var i = 0; i < 5; i++)
        Offset(
          11 + ((i + tela) % 2 == 0 ? 0 : 5),
          90 + i * (size.height - 220) / 4,
        ),
    ];
    final caminho = Path()..moveTo(pontos.first.dx, 0);
    for (final ponto in pontos) {
      caminho.lineTo(ponto.dx, ponto.dy);
    }
    caminho.lineTo(pontos.last.dx, size.height);
    canvas.drawPath(caminho, fio);
    for (var i = 0; i < pontos.length; i++) {
      final pulso = .75 + .25 * (i % 2 == 0 ? t : 1 - t);
      canvas.drawCircle(
        pontos[i],
        5 * pulso,
        Paint()..color = vermelho.withValues(alpha: .28),
      );
      canvas.drawCircle(pontos[i], 2.6, Paint()..color = vermelho);
    }
  }

  @override
  bool shouldRepaint(_FioInvestigacaoPainter old) =>
      old.t != t || old.tela != tela;
}


/// Grampo de quadro de investigador, ordem de Mason em
/// 2026-12-21: foto e cartao grampeados no papel, com respeito
/// as vitimas, sem gore e sem cobrir texto.
class GrampoCasoBlog extends StatelessWidget {
  const GrampoCasoBlog({super.key, this.angulo = -.12});
  final double angulo;
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Transform.rotate(
          angle: angulo,
          child: Container(
            key: const Key('grampo-caso-blog'),
            width: 34,
            height: 9,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFD6D3D1), Color(0xFF78716C), Color(0xFFE7E5E4)]),
              borderRadius: BorderRadius.circular(4),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 3, offset: const Offset(0, 2))],
            ),
          ),
        ),
      );
}

/// Surgimento documentario dos blocos do caso, ordem de Mason
/// em 2026-12-21: cada texto, imagem, tabela e quadro nasce
/// um depois do outro, subindo e assentando, como prova sendo
/// colocada no quadro de investigacao. Referencias mescladas
/// sem copiar: Carta Roubada, Oblicza Zbrodni, Deceptive
/// Security e scrollytelling de redacao. Reducao de movimento
/// nasce pronto, sem atraso.
class SurgimentoCasoBlog extends StatelessWidget {
  const SurgimentoCasoBlog({super.key, required this.indice, required this.child});
  final int indice;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final atraso = (indice.clamp(0, 8)) * 90;
    return TweenAnimationBuilder<double>(
      key: Key('surgimento-caso-blog-$indice'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 620 + atraso),
      curve: Curves.easeOutCubic,
      builder: (_, v, filho) {
        final progresso = ((v * (620 + atraso) - atraso) / 620).clamp(0.0, 1.0);
        return Opacity(
          opacity: progresso,
          child: Transform.translate(
            offset: Offset(0, 26 * (1 - progresso)),
            child: Transform.scale(scale: .985 + .015 * progresso, child: filho),
          ),
        );
      },
      child: child,
    );
  }
}

/// Markdown do artigo do Blog: titulos e negritos sempre em vermelho,
/// destaque da narracao em vermelho linha por linha,
/// ordem de Mason em 2026-12-20. Paragrafo com altura 1.75,
/// citacao com barra roxa, tabela, imagem arredondada com legenda.
class MarkdownArtigoBlog extends StatefulWidget {
  const MarkdownArtigoBlog(
    this.texto, {
    super.key,
    this.linhaNarrada = -1,
    this.segmentoInicial = 0,
    this.chaveLinhaNarrada,
    this.temaCaso = false,
    this.aoAvisar,
  });
  final String texto;

  /// Primeiro segmento narrado desta tela dentro do artigo
  /// inteiro, para o grifo continuar certo tela apos tela.
  final int segmentoInicial;

  /// Segmento sendo narrado, na mesma ordem de
  /// [segmentosNarracaoBlog]. -1 sem narracao.
  final int linhaNarrada;
  final GlobalKey? chaveLinhaNarrada;

  /// Papel recortado dos Casos Juridicos: texto escuro sobre
  /// papel claro, titulo vermelho e grifo ambar com brilho.
  final bool temaCaso;

  /// Aviso dentro da folha que hospeda o texto, quando ela
  /// tem um. Sem ele, o aviso de link cai no SnackBar.
  final void Function(String)? aoAvisar;
  @override
  State<MarkdownArtigoBlog> createState() => _MarkdownArtigoBlogState();
}

class _MarkdownArtigoBlogState extends State<MarkdownArtigoBlog> {
  static const _roxoTitulo = Color(0xFFFF8FA3);
  static const _roxoNegrito = Color(0xFFFF8FA3);
  static const _roxoCaixaAlta = Color(0xFFFF6B81);
  static const _base = TextStyle(
    fontSize: 17,
    height: 1.75,
    decoration: estiloTituloBlogSemSublinhado,
    color: Color(0xE6FFFFFF),
  );

  TextStyle get _baseTema => widget.temaCaso
      ? const TextStyle(
          fontSize: 17,
          height: 1.75,
          decoration: estiloTituloBlogSemSublinhado,
          color: Color(0xFF3A3257),
        )
      : _base;

  static String limparMarkdownBlog(String conteudo) => conteudo
      .replaceAllMapped(
        RegExp(r'\*\*([^\*\n]+?)\s+\*\*'),
        (m) => '**${m.group(1)}** ',
      )
      .replaceAllMapped(
        RegExp(r'\*\*([^\*\n]+?)\*\*(?=[a-zA-Z0-9À-ÿ])'),
        (m) => '**${m.group(1)}** ',
      )
      .replaceAllMapped(
        RegExp(r'(^|[^\*])\*([^\*\n]+?)\s+\*(?!\*)'),
        (m) => '${m.group(1)}*${m.group(2)}* ',
      )
      .replaceAllMapped(RegExp(r'[ \t]+([.,;:!?])'), (m) => m.group(1)!);

  static bool caixaAltaBlog(String texto) {
    final letras = texto.replaceAll(RegExp(r'[^a-zA-ZÀ-ÿ]'), '');
    return letras.length >= 3 && letras == letras.toUpperCase();
  }

  Future<void> _abrir(String url) async {
    final uri = Uri.tryParse(url);
    var abriu = false;
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      try {
        abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'blog-link');
      }
    }
    if (!abriu && mounted) {
      const aviso = 'Não foi possível abrir este link agora.';
      if (widget.aoAvisar != null) {
        widget.aoAvisar!(aviso);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(aviso)),
        );
      }
    }
  }

  static final _inlinePadrao = RegExp(
    r'\[([^\]]*)\]\((https?://[^)\s]+)\)'
    r'|\*\*([^*]+)\*\*'
    r'|__([^_]+)__'
    r'|~~([^~\n]+)~~'
    r'|\*([^*\n]+)\*'
    r'|`([^`\n]+)`'
    r'|(https?://[^\s)]+)',
  );

  List<InlineSpan> _inline(String texto, TextStyle base) {
    final spans = <InlineSpan>[];
    var resto = texto;
    while (resto.isNotEmpty) {
      final m = _inlinePadrao.firstMatch(resto);
      if (m == null) {
        spans.add(TextSpan(text: resto, style: base));
        break;
      }
      if (m.start > 0) {
        spans.add(TextSpan(text: resto.substring(0, m.start), style: base));
      }
      if (m.group(1) != null) {
        final url = m.group(2)!;
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: GestureDetector(
              onTap: () => _abrir(url),
              child: Text(
                m.group(1)!.trim().isEmpty ? 'Abrir link' : m.group(1)!,
                style: base.copyWith(
                  color: _violetaClaro,
                  decoration: estiloTituloBlogSemSublinhado,
                ),
              ),
            ),
          ),
        );
      } else if (m.group(3) != null || m.group(4) != null) {
        final conteudo = m.group(3) ?? m.group(4)!;
        spans.add(
          TextSpan(
            text: conteudo,
            style: base.copyWith(
              fontWeight: FontWeight.w400,
              color: caixaAltaBlog(conteudo) ? _roxoCaixaAlta : _roxoNegrito,
            ),
          ),
        );
      } else if (m.group(5) != null) {
        spans.add(
          TextSpan(
            text: m.group(5),
            style: base.copyWith(decoration: TextDecoration.lineThrough),
          ),
        );
      } else if (m.group(6) != null) {
        spans.add(
          TextSpan(
            text: m.group(6),
            style: base.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      } else if (m.group(7) != null) {
        spans.add(
          TextSpan(
            text: m.group(7),
            style: base.copyWith(
              fontFamily: 'monospace',
              fontSize: 14,
              backgroundColor: const Color(0xFF242424),
            ),
          ),
        );
      } else if (m.group(8) != null) {
        final url = m.group(8)!;
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: GestureDetector(
              onTap: () => _abrir(url),
              child: Text(
                url,
                style: base.copyWith(
                  color: _violetaClaro,
                  decoration: estiloTituloBlogSemSublinhado,
                ),
              ),
            ),
          ),
        );
      }
      resto = resto.substring(m.end);
    }
    return spans;
  }

  Widget _rico(String texto, TextStyle base) =>
      Text.rich(TextSpan(children: _inline(texto, base)), style: base);

  int _proximoSegmento = 0;

  /// Texto com destaque vermelho no trecho narrado e o resto
  /// sempre legivel, sem esmaecer, ordem de Mason em 2026-12-21.
  /// Devolve tambem se o bloco contem a linha ativa, para a chave
  /// de rolagem ficar no bloco certo.
  ({Widget widget, bool ativo}) _ricoNarrado(String texto, TextStyle base) {
    final trechos = trechosTextoNarracaoBlog(texto);
    if (trechos.isEmpty) return (widget: _rico(texto, base), ativo: false);
    final inicio = _proximoSegmento;
    _proximoSegmento += trechos.length;
    final ativo =
        widget.linhaNarrada >= inicio &&
        widget.linhaNarrada < inicio + trechos.length;
    final spans = <InlineSpan>[];
    for (var t = 0; t < trechos.length; t++) {
      final indice = inicio + t;
      final ehAtivo = indice == widget.linhaNarrada;
      final estilo = base.copyWith(
        color: widget.linhaNarrada < 0 || ehAtivo
            ? base.color
            : base.color,
        backgroundColor: ehAtivo
            ? (widget.temaCaso
                  ? const Color(0xFFF59E0B).withValues(alpha: .45)
                  : _roxo.withValues(alpha: .48))
            : null,
        shadows: ehAtivo
            ? [
                Shadow(
                  color: (widget.temaCaso
                          ? const Color(0xFFF59E0B)
                          : _violetaClaro)
                      .withValues(alpha: .85),
                  blurRadius: 12,
                ),
              ]
            : null,
      );
      spans.addAll(_inline(trechos[t], estilo));
      if (t < trechos.length - 1) spans.add(TextSpan(text: ' ', style: estilo));
    }
    return (
      widget: Text.rich(TextSpan(children: spans), style: base),
      ativo: ativo,
    );
  }

  Widget _comChaveNarrada(({Widget widget, bool ativo}) bloco) =>
      bloco.ativo && widget.chaveLinhaNarrada != null
      ? KeyedSubtree(key: widget.chaveLinhaNarrada, child: bloco.widget)
      : bloco.widget;

  bool _linhaTabela(String l) =>
      l.trim().startsWith('|') && l.trim().endsWith('|') && l.contains('|', 1);
  bool _separadorTabela(String l) =>
      RegExp(r'^\|[\s:\-|]+\|$').hasMatch(l.trim());
  List<String> _celulas(String l) => l
      .trim()
      .substring(1, l.trim().length - 1)
      .split('|')
      .map((c) => c.trim())
      .toList();

  /// Blocos visuais do artigo do Blog, ordem de Mason em
  /// 2026-12-20: artigo nunca so texto, tabelas, fluxogramas com
  /// setas e quadros roxos entre os paragrafos, dinamico e
  /// responsivo em 360 com fonte ampliada, sem overflow.
  Widget _blocoVisualBlog(
    String tipo,
    String titulo,
    List<String> itens,
    int indice,
  ) {
    Widget cabecalho(IconData icone) => Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFFF6B81), _roxo]),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icone, color: Colors.white, size: 19),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            titulo,
            style: const TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 16,
              height: 1.25,
              fontWeight: FontWeight.w400,
              color: _roxoTitulo,
            ),
          ),
        ),
      ],
    );
    Widget moldura(Widget filho) => Container(
      // Indice da ocorrencia: artigo com varios fluxos, quadros ou
      // destaques nao repete chave na mesma Column, que foi o
      // Duplicate keys do Platao em 2026-12-20.
      key: Key('bloco-visual-blog-$tipo-$indice'),
      margin: const EdgeInsets.symmetric(vertical: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: widget.temaCaso
              ? const [Color(0xFFFFFBEB), Color(0xFFFDE8D7)]
              : const [Color(0xFF2A1A4E), Color(0xFF1B1233)],
        ),
        border: Border.all(
          color: (widget.temaCaso ? const Color(0xFFB91C1C) : _roxo)
              .withValues(alpha: .55),
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _roxo.withValues(alpha: .25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: widget.temaCaso
          ? Stack(clipBehavior: Clip.none, children: [
              filho,
              const Positioned(top: -20, left: 18, child: GrampoCasoBlog()),
              const Positioned(top: -20, right: 18, child: GrampoCasoBlog(angulo: .12)),
            ])
          : filho,
    );


    if (tipo == 'personagens') {
      return moldura(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        cabecalho(Icons.people_outline),
        const SizedBox(height: 14),
        for (var n = 0; n < itens.length; n++)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 450 + n * 140),
            curve: Curves.easeOutCubic,
            builder: (_, v, filho) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 18 * (1 - v)), child: filho)),
            child: Builder(builder: (_) {
              final partes = itens[n].split('|');
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .55), borderRadius: BorderRadius.circular(16), border: Border.all(color: _roxo.withValues(alpha: .35))),
                child: Row(children: [
                  ClipRRect(borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)), child: SizedBox(width: 104, height: 124, child: imagemPostBlog(partes[0].trim(), cacheWidth: 312))),
                  const SizedBox(width: 14),
                  Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(partes.length > 1 ? partes[1].trim() : '', style: _baseTema.copyWith(fontSize: 17, height: 1.3, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(partes.length > 2 ? partes[2].trim() : '', style: _baseTema.copyWith(fontSize: 14, height: 1.45)),
                    if (partes.length > 3) Text(partes[3].trim(), style: _baseTema.copyWith(fontSize: 11, height: 1.35)),
                  ]))),
                  const SizedBox(width: 10),
                ]),
              );
            }),
          ),
      ]));
    }
    if (tipo == 'cenas') {
      // Carrossel de cenas reais do caso, ordem de Mason em
      // 2026-12-21: foto real, legenda e fonte em cada cartao,
      // arrastando para o lado, proxima cena cortada na direita.
      return moldura(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            cabecalho(Icons.photo_library_outlined),
            const SizedBox(height: 6),
            Text(
              'Arraste para o lado e veja as cenas reais',
              style: _baseTema.copyWith(fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 292,
              child: ListView.separated(
                key: Key('carrossel-cenas-blog-$indice'),
                scrollDirection: Axis.horizontal,
                itemCount: itens.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, n) {
                  final partes = itens[n].split('|');
                  final imagem = partes.isNotEmpty ? partes[0].trim() : '';
                  final legenda = partes.length > 1 ? partes[1].trim() : '';
                  final fonte = partes.length > 2 ? partes[2].trim() : '';
                  return SizedBox(
                    width: 248,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            width: 248,
                            height: 176,
                            child: imagemPostBlog(imagem, cacheWidth: 720),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          legenda,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: _baseTema.copyWith(
                            fontSize: 13.5,
                            height: 1.4,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        if (fonte.isNotEmpty)
                          Text(
                            fonte,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: _baseTema.copyWith(
                              fontSize: 11,
                              height: 1.35,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }
    if (tipo == 'destaque') {
      return moldura(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            cabecalho(Icons.auto_awesome),
            const SizedBox(height: 12),
            for (final item in itens)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _rico(item, _baseTema.copyWith(fontSize: 16, height: 1.55)),
              ),
          ],
        ),
      );
    }
    if (tipo == 'quadros') {
      return moldura(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            cabecalho(Icons.grid_view_rounded),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, c) {
                final colunas = c.maxWidth >= 520 ? 3 : 2;
                final largura = (c.maxWidth - (colunas - 1) * 10) / colunas;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var n = 0; n < itens.length; n++)
                      SizedBox(
                        width: largura,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .06),
                            border: Border.all(
                              color: _roxo.withValues(alpha: .45),
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: _roxo,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${n + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              _rico(
                                itens[n],
                                _baseTema.copyWith(fontSize: 14, height: 1.45),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      );
    }
    // fluxo: caixas ligadas por seta roxa para baixo, passo a passo.
    return moldura(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          cabecalho(Icons.account_tree_outlined),
          const SizedBox(height: 14),
          for (var n = 0; n < itens.length; n++) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: n == itens.length - 1
                    ? _roxo.withValues(alpha: .38)
                    : Colors.white.withValues(alpha: .06),
                border: Border.all(
                  color: n == itens.length - 1
                      ? _violetaClaro
                      : _roxo.withValues(alpha: .45),
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFFF6B81), _roxo],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${n + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _rico(
                      itens[n],
                      _baseTema.copyWith(fontSize: 15, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
            if (n < itens.length - 1)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 3),
                  child: Icon(
                    Icons.arrow_downward_rounded,
                    color: _violetaClaro,
                    size: 22,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _proximoSegmento = widget.segmentoInicial;
    final linhas = limparMarkdownBlog(widget.texto.replaceAll('\r\n', '\n'))
        .split('\n');
    final blocos = <Widget>[];
    var indiceBlocoVisual = 0;
    var indiceTabela = 0;
    var i = 0;
    while (i < linhas.length) {
      final limpa = linhas[i].trim();
      if (limpa.isEmpty) {
        i++;
        continue;
      }
      final blocoVisual = _blocoVisualMarkdownBlog.firstMatch(limpa);
      if (blocoVisual != null) {
        final tipo = blocoVisual.group(1)!;
        final tituloBloco = blocoVisual.group(2)!.trim();
        i++;
        final itens = <String>[];
        while (i < linhas.length && linhas[i].trim() != ':::') {
          final item = linhas[i].trim();
          if (item.isNotEmpty) itens.add(item);
          i++;
        }
        i++; // fecha :::
        blocos.add(
          _blocoVisualBlog(tipo, tituloBloco, itens, indiceBlocoVisual++),
        );
        continue;
      }
      final imagem = _imagemMarkdownBlog.firstMatch(limpa);
      if (imagem != null) {
        final alt = imagem.group(1)!.trim();
        blocos.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.all(widget.temaCaso ? 6 : 0),
                  decoration: widget.temaCaso
                      ? BoxDecoration(
                          color: Colors.white.withValues(alpha: .72),
                          border: Border.all(color: const Color(0xFFB91C1C).withValues(alpha: .55)),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: const Color(0xFF7F1D1D).withValues(alpha: .18), blurRadius: 18, offset: const Offset(0, 8))],
                        )
                      : null,
                  child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Semantics(
                    image: true,
                    label: alt.isEmpty ? 'Imagem do artigo' : alt,
                    // Altura limitada obrigatoria: imagem remota
                    // pede altura infinita e, dentro da rolagem
                    // da tela, colapsava para zero. A tela 3 do
                    // Caso Richthofen nascia vazia, so com a
                    // legenda cortada no topo, em 2026-12-21.
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: imagemPostBlog(
                        imagem.group(2)!,
                        cacheWidth: 1080,
                      ),
                    ),
                  ),
                  ),
                ),
                if (alt.isNotEmpty && alt != 'imagem' && alt != 'ilustracao')
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      alt,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        decoration: estiloTituloBlogSemSublinhado,
                        color: _muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
        i++;
        continue;
      }
      if (_linhaTabela(linhas[i]) &&
          i + 1 < linhas.length &&
          _separadorTabela(linhas[i + 1])) {
        final cabecalho = _celulas(linhas[i]);
        i += 2;
        final corpo = <List<String>>[];
        while (i < linhas.length && _linhaTabela(linhas[i])) {
          corpo.add(_celulas(linhas[i]));
          i++;
        }
        blocos.add(
          Container(
            // Mesma protecao dos blocos visuais: tabela repetida
            // no artigo ganha chave unica pelo indice.
            key: Key('tabela-blog-${indiceTabela++}'),
            margin: const EdgeInsets.symmetric(vertical: 24),
            decoration: BoxDecoration(
              color: widget.temaCaso ? const Color(0xFFFFFBEB) : const Color(0xFF211638),
              border: Border.all(color: _roxo.withValues(alpha: .55)),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: _roxo.withValues(alpha: .22),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Table(
                defaultColumnWidth: const IntrinsicColumnWidth(),
                border: TableBorder.all(color: _roxo.withValues(alpha: .35)),
                children: [
                  TableRow(
                    decoration: BoxDecoration(color: widget.temaCaso ? const Color(0xFF7F1D1D) : const Color(0xFF3B1D73)),
                    children: [
                      for (final c in cabecalho)
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: _rico(
                            c,
                            _baseTema.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: _roxoTitulo,
                            ),
                          ),
                        ),
                    ],
                  ),
                  for (final linhaCorpo in corpo)
                    TableRow(
                      children: [
                        for (var c = 0; c < cabecalho.length; c++)
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: _rico(
                              c < linhaCorpo.length ? linhaCorpo[c] : '',
                              _baseTema.copyWith(fontSize: 13, height: 1.45),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
        continue;
      }
      final titulo = _tituloMarkdownBlog.firstMatch(limpa);
      if (titulo != null) {
        final nivel = titulo.group(1)!.length;
        final conteudo = titulo.group(2)!;
        final caixaAlta = caixaAltaBlog(conteudo);
        blocos.add(
          Padding(
            padding: EdgeInsets.only(
              top: nivel == 1
                  ? 24
                  : nivel == 2
                  ? 20
                  : 16,
              bottom: 10,
            ),
            child: _comChaveNarrada(
              _ricoNarrado(
                conteudo,
                _baseTema.copyWith(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: nivel == 1
                      ? 24
                      : nivel == 2
                      ? 20
                      : 18,
                  height: 1.25,
                  fontWeight: FontWeight.w600,
                  letterSpacing: caixaAlta ? .4 : 0,
                  decoration: estiloTituloBlogSemSublinhado,
                  color: widget.temaCaso
                      ? const Color(0xFF8A1C28)
                      : nivel == 1
                      ? _roxoTitulo
                      : nivel == 2
                      ? _roxoCaixaAlta
                      : _violetaClaro,
                ),
              ),
            ),
          ),
        );
        i++;
        continue;
      }
      final item = _itemMarkdownBlog.firstMatch(limpa);
      final numerado = _numeradoMarkdownBlog.firstMatch(limpa);
      if (item != null || numerado != null) {
        final marcador = item != null ? '•' : '${numerado!.group(1)}.';
        final conteudo = item?.group(1) ?? numerado!.group(2)!;
        blocos.add(
          Padding(
            padding: const EdgeInsets.only(left: 8, top: 4, bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    marcador,
                    style: _baseTema.copyWith(
                      color: _violetaClaro,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                Expanded(
                  child: _comChaveNarrada(_ricoNarrado(conteudo, _baseTema)),
                ),
              ],
            ),
          ),
        );
        i++;
        continue;
      }
      if (limpa.startsWith('> ')) {
        blocos.add(
          Container(
            margin: const EdgeInsets.symmetric(vertical: 16),
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            decoration: BoxDecoration(
              color: _roxo.withValues(alpha: .10),
              border: const Border(left: BorderSide(color: _roxo, width: 4)),
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(4),
              ),
            ),
            child: _comChaveNarrada(_ricoNarrado(limpa.substring(2), _baseTema)),
          ),
        );
        i++;
        continue;
      }
      if (limpa == '---' || limpa == '***') {
        blocos.add(const Divider(color: Color(0xFF333333), height: 32));
        i++;
        continue;
      }
      final legenda =
          limpa.startsWith('Foto:') ||
          limpa.startsWith('Fonte:') ||
          limpa.startsWith('Legenda:') ||
          limpa.startsWith('Figura');
      blocos.add(
        Padding(
          padding: EdgeInsets.only(top: legenda ? 0 : 16, bottom: 16),
          child: legenda
              ? Center(
                  child: _rico(
                    limpa,
                    _baseTema.copyWith(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: _muted,
                    ),
                  ),
                )
              : _comChaveNarrada(_ricoNarrado(limpa, _baseTema)),
        ),
      );
      i++;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widget.temaCaso
          ? [
              for (var n = 0; n < blocos.length; n++)
                SurgimentoCasoBlog(indice: n, child: blocos[n]),
            ]
          : blocos,
    );
  }
}
