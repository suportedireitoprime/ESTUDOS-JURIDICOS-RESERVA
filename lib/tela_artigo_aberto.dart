import 'anotacoes.dart';
import 'dart:ui' as ui;
import 'tela_todas_funcoes.dart' show FormulaVadeMecumCp;
import 'meu_espaco.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'fase2_conta_local.dart';
import 'inicializacao.dart';
import 'tema_estudos.dart';
import 'biblioteca_modelo.dart';
import 'modelos_lei.dart';
import 'splash.dart';
import 'transicoes_pagina.dart';
import 'rolagem_fluida.dart';
import 'artigo_texto_vacatio.dart';
import 'formula_artefato.dart';
import 'motion_studio_estudos.dart';
import 'formula_cp1a5.dart';
import 'offline_downloads.dart'
    show ServicoDownloadsOfflineVacatio;
import 'constituicoes_antigas.dart';
import 'artigo_lista_animacao_vacatio.dart';
import 'artigo_micro_animacao.dart';
import 'catalogo_rotas.dart';
import 'google_servicos.dart';
import 'google_leitura.dart';
import 'google_lugares.dart';
import 'videoaula_artigo.dart';
import 'busca_buraco_negro.dart';
import 'busca_universal.dart';
import 'conteudo_remoto.dart';
import 'deep_links.dart';
import 'compartilhado.dart';
import 'inicio.dart';
import 'pdf_abertura_progressiva.dart';
import 'player_global.dart';
import 'player_notificacao.dart';
import 'numero_artigo_helper.dart';
import 'conta_servicos.dart';
import 'desktop_promo.dart';
import 'desktop_vacatio.dart';
import 'ferramentas_carrossel.dart';
import 'design_vacatio.dart';
import 'login.dart';
import 'onboarding.dart';
import 'player_audio.dart';
import 'notificacoes_central.dart';
import 'r2_compartilhado.dart';
import 'url_estrategia.dart';
import 'rotas_deferred.dart';
import 'filmes_capas.dart';
import 'icones_lei_pilulas.dart';
import 'versao_app.dart';
import 'captura_audio.dart';
import 'voz_vacatio.dart';
import 'main.dart';
import 'rotas_deferred.dart';

import 'artigo_estudo_conteudo.dart';
import 'aula_artigo_paginas.dart';
import 'artigo_grifo_pronto_cp.dart';
import 'artigo_piloto_cp_1_20.dart';
import 'artigo_piloto_cp_art1.dart';
import 'artigo_resumos.dart';


class Pilula {
  const Pilula(
      this.artigo, this.titulo, this.audio, this.pergunta, this.resposta);
  final String artigo;
  final String titulo;
  final String audio;
  final String pergunta;
  final String resposta;
}

const pilulasPenal = <Pilula>[
  Pilula(
      'Art. 1',
      'Anterioridade da lei',
      '$r2Pilulas/codigo-penal/artigo-1.mp3',
      'Pode haver crime sem lei anterior?',
      'Nao. Crime e pena exigem lei anterior.'),
  Pilula(
      'Art. 4',
      'Tempo do crime',
      '$r2Pilulas/codigo-penal/artigo-4.mp3',
      'Qual momento conta como tempo do crime?',
      'O momento da acao ou da omissao.'),
  Pilula(
      'Art. 5',
      'Territorialidade',
      '$r2Pilulas/codigo-penal/artigo-5.mp3',
      'Qual lei vale para crime no Brasil?',
      'A lei brasileira, respeitados tratados internacionais.'),
  Pilula(
      'Art. 6',
      'Lugar do crime',
      '$r2Pilulas/codigo-penal/artigo-6.mp3',
      'Onde o crime e considerado praticado?',
      'Onde ocorreu a acao ou omissao e onde se produziu o resultado.'),
  Pilula(
      'Art. 14',
      'Crime consumado e tentado',
      '$r2Pilulas/codigo-penal/artigo-14.mp3',
      'Quando o crime e tentado?',
      'Quando a execucao comeca e nao se consuma por circunstancias alheias a vontade do agente.'),
  Pilula(
      'Art. 121',
      'Homicídio',
      '$r2Pilulas/codigo-penal/artigo-121.mp3',
      'Qual e a pena base do homicidio simples?',
      'Reclusao de seis a vinte anos.'),
  Pilula('Art. 155', 'Furto', '$r2Pilulas/codigo-penal/artigo-155.mp3',
      'O que e furto?', 'Subtrair coisa alheia movel, para si ou para outrem.'),
];

class TelaPilulas extends StatefulWidget {
  const TelaPilulas({super.key});
  @override
  State<TelaPilulas> createState() => _TelaPilulasState();
}

class _TelaPilulasState extends State<TelaPilulas> {
  String _busca = '';
  Lei? _lei;
  List<Artigo> _artigos = const [];
  bool _carregando = false;
  int _limite = 100;
  static const _slugs = <String, String>{
    'cp': 'codigo-penal',
    'cc': 'codigo-civil',
    'cf88': 'constituicao-federal',
    'cpc': 'codigo-processo-civil',
    'cpp': 'codigo-processo-penal',
    'clt': 'consolidacao-leis-trabalho',
    'ctn': 'codigo-tributario-nacional',
    'cdc': 'codigo-defesa-consumidor',
    'eca': 'estatuto-crianca-adolescente',
    'l8112': 'estatuto-servidores-federais',
  };

  Future<void> _abrirLei(Lei lei) async {
    setState(() {
      _lei = lei;
      _carregando = true;
      _limite = 100;
    });
    final artigos = await LeisEmbutidas.carregar(lei);
    if (mounted) {
      setState(() {
        _artigos = artigos.where((a) => a.numero.startsWith('Art.')).toList();
        _carregando = false;
      });
    }
  }

  void _tocar(Artigo a) {
    final lei = _lei!;
    final numero = a.numero
        .replaceAll('Art.', '')
        .trim()
        .replaceAll('º', '')
        .replaceAll('.', '');
    abrirPlayerAudioVacatio(
      context,
      FaixaAudioVacatio(
        titulo: '${a.numero} · ${a.titulo}',
        subtitulo: 'Pílulas · ${lei.nome}',
        url: '$r2Pilulas/${_slugs[lei.id]}/artigo-$numero.mp3',
        cor: lei.cor,
        pergunta: 'O que diz o ${a.numero} de ${lei.nome}?',
        resposta: a.texto,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final leis = catalogoInicial
        .where((l) => _slugs.containsKey(l.id))
        .where((l) => leiCasaBusca(l, _busca))
        .toList();
    final artigos = _artigos
        .where((a) =>
            _busca.isEmpty ||
            normalizarBuscaLei('${a.numero} ${a.titulo} ${a.texto}')
                .contains(normalizarBuscaLei(_busca)))
        .toList();
    return PaginaRolavelVacatio(
      titulo: 'Pílulas',
      icone: Icons.medication_outlined,
      children: [
        Text(
            _lei == null
                ? 'Encontre a lei da sua pílula'
                : '${_lei!.nome}, toque e o player sobe reproduzindo',
            style: const TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 20,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        const Text('Entender hoje, lembrar amanhã',
            style: TextStyle(color: corMutedTexto)),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
              hintText: 'Digite lei, sigla ou tema…',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder()),
          onChanged: (v) => setState(() => _busca = v),
        ),
        const SizedBox(height: 16),
        if (_lei != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.arrow_back),
              label: const Text('Todas as leis'),
              onPressed: () => setState(() {
                _lei = null;
                _busca = '';
              }),
            ),
          ),
        if (_carregando)
          // Esqueleto imediato do catalogo, sem spinner solto.
          Column(
            key: const Key('vade-esqueleto-catalogo'),
            children: [
              for (var i = 0; i < 5; i++)
                Container(
                  height: 76,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E3036),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
            ],
          )
        else if (_lei == null) ...[
          const TituloSecaoVacatio('Explorar Catálogo'),
          const SizedBox(height: 12),
          for (final lei in leis) ...[
            Card(
              child: ListTile(
                leading: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      lei.cor,
                      shadeVacatio(lei.cor, -.45),
                    ]),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(lei.sigla,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w400,
                          fontSize: 12)),
                ),
                title: Text(lei.nome,
                    style: const TextStyle(fontWeight: FontWeight.w400)),
                subtitle: Text(descricaoNumeroAnoLei(lei)),
                trailing: const Icon(Icons.chevron_right, color: corMutedTexto),
                onTap: () => _abrirLei(lei),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (leis.isEmpty) const Text('Nenhuma lei encontrada'),
        ] else ...[
          for (final a in artigos.take(_limite)) ...[
            Card(
              child: ListTile(
                leading:
                    Icon(Icons.play_circle_outline, color: _lei!.cor, size: 32),
                title: Text('${a.numero} - ${a.titulo}'),
                subtitle: Text(_lei!.nome),
                trailing:
                    const Icon(Icons.keyboard_arrow_up, color: corMutedTexto),
                onTap: () => _tocar(a),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (artigos.length > _limite)
            FilledButton(
              onPressed: () => setState(() => _limite += 100),
              child: Text(
                  'Mostrar mais pílulas (${_limite} de ${artigos.length})'),
            ),
        ],
      ],
    );
  }
}

/// Filmes Juridicos, rota /filmes-juridicos. A rota antiga
/// /tematica-juridica e so apelido para o catalogo novo.
List<dynamic> decodificarLista(String corpo) {
  final valor = jsonDecode(corpo);
  return valor is List ? valor : const [];
}


/// Abertura do PDF: livro pulsando so ate as primeiras paginas.
/// Sem bytes, porcentagem ou aviso de download, o restante segue
/// em segundo plano sem a pessoa ver.
class _CarregandoPdf extends StatefulWidget {
  const _CarregandoPdf({required this.baixados, required this.total});
  final int baixados;
  final int? total;
  @override
  State<_CarregandoPdf> createState() => _CarregandoPdfState();
}

class _CarregandoPdfState extends State<_CarregandoPdf>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulso = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulso.stop();
      _pulso.value = .5;
    } else if (!_pulso.isAnimating) {
      _pulso.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ScaleTransition(
            scale: Tween(begin: .92, end: 1.08).animate(
                CurvedAnimation(parent: _pulso, curve: Curves.easeInOut)),
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: corPrincipalVacatio.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Icon(Icons.menu_book_rounded,
                  size: 52, color: corPrincipalVacatio),
            ),
          ),
          const SizedBox(height: 22),
          const Text('Abrindo o livro',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('Preparando as primeiras páginas',
              style: TextStyle(fontSize: 14)),
          const SizedBox(height: 18),
          const SizedBox(
            width: 180,
            child: LinearProgressIndicator(
              minHeight: 4,
              borderRadius: BorderRadius.all(Radius.circular(999)),
              color: corPrincipalVacatio,
            ),
          ),
        ]),
      ),
    );
  }
}


class TelaPdf extends StatefulWidget {
  const TelaPdf(
      {super.key,
      required this.titulo,
      required this.url,
      this.livro,
      this.heroTagCapa});
  final String titulo;
  final String url;

  /// Livro quando vem da Biblioteca, para ficha e capitulos do
  /// leitor e para a miniatura da capa na barra.
  final LivroBiblioteca? livro;

  /// Tag da capa que voa do detalhe para a miniatura do leitor.
  /// Sem tag, usa a tag propria do detalhe do mesmo livro.
  final Object? heroTagCapa;
  @override
  State<TelaPdf> createState() => _TelaPdfState();
}

class _TelaPdfState extends State<TelaPdf> {
  final _controle = PdfViewerController();
  bool _folhear = true;
  int _pagina = 1;
  int _total = 0;
  int _marcador = 0;
  int _paginaSalva = 1;
  bool _perguntaContinuarPendente = false;
  bool _perguntaContinuarRespondida = false;
  Completer<bool>? _decisaoContinuar;
  PdfDocument? _documento;
  bool _fonteResolvida = false;
  bool _trabalhoSecundarioPedido = false;
  late final Future<void> _estadoInicial;
  String? _urlLocal;
  // Tentar de novo recria o leitor. Na segunda tentativa abre sem
  // range progressivo, para servidor que recusa leitura parcial.
  int _tentativa = 0;
  // Leitor desktop completo, pedido de Mason em 2026-12-18:
  // painel esquerdo de capitulos linkados e miniaturas, busca no
  // texto com lupa, zoom, marcador e tela cheia.
  bool _painelAberto = true;
  int? _abaPainel;
  bool _buscaAberta = false;
  bool _telaCheia = false;
  List<({String titulo, int pagina, int nivel})> _capitulos = const [];
  late final _buscador = PdfTextSearcher(_controle); 
  final _controleBusca = TextEditingController();
  final _miniaturas = <int, Future<ui.Image?>>{};
  // Orcamento proprio das imagens do PDF: pagina inteira em alta
  // resolucao e recorte visivel do zoom cabem juntos, e pagina
  // longe da leitura sai da memoria antes de apertar o aparelho.
  final _orcamentoImagensPdf =
      PdfImageCacheBudget(maximumBytes: cacheMemoriaPdf);

  /// URL pronta para o leitor: bucket novo, caminho de classico
  /// corrigido e endereco codificado, venha do banco, do cache
  /// antigo ou da reserva da Biblioteca.
  String get _url => normalizarUrlR2Compartilhado(widget.url);

  @override
  void initState() {
    super.initState();
    _buscador.addListener(_aoMudarBusca);
    _estadoInicial = _carregarEstadoInicial();
    unawaited(_estadoInicial.then((_) {
      if (mounted) setState(() => _fonteResolvida = true);
    }));
  }

  Future<void> _carregarEstadoInicial() async {
    // Fonte e pagina salva resolvem antes de montar o leitor. Antes
    // ele abria pela rede e, ao descobrir o arquivo local, trocava a
    // chave e recomecava do zero, com pagina branca no meio. O prazo
    // curto impede a consulta local de segurar a abertura.
    final prefsFuture = SharedPreferences.getInstance();
    final localFuture = _url.startsWith('http')
        ? ServicoDownloadsOfflineVacatio.instancia
            .uriLocalPorUrl(_url)
            .timeout(const Duration(milliseconds: 1200),
                onTimeout: () => null)
            .catchError((_) => null)
        : Future<String?>.value(null);
    final prefs = await prefsFuture;
    final local = await localFuture;
    if (!mounted) return;
    final salva = prefs.getInt('pdf_pagina_${widget.url}') ?? 1;
    _urlLocal = local;
    _marcador = prefs.getInt('pdf_marcador_${widget.url}') ?? 0;
    _paginaSalva = salva;
    _perguntaContinuarPendente = salva > 1;
    if (_perguntaContinuarPendente) {
      _decisaoContinuar = Completer<bool>();
    }
  }

  @override
  void dispose() {
    _buscador.removeListener(_aoMudarBusca);
    _buscador.dispose();
    _controleBusca.dispose();
    _orcamentoImagensPdf.dispose();
    if (_telaCheia) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    final decisao = _decisaoContinuar;
    if (decisao != null && !decisao.isCompleted) decisao.complete(false);
    super.dispose();
  }

  bool _cachePedido = false;

  /// Guarda o livro no aparelho em segundo plano, sem aviso na tela.
  /// So comeca depois das paginas prioritarias, para o arquivo inteiro
  /// nunca competir com a abertura. Da proxima vez abre local, na hora.
  void _guardarCache() {
    if (_cachePedido || kIsWeb || _urlLocal != null) return;
    if (!_url.startsWith('http')) return;
    _cachePedido = true;
    unawaited(ServicoDownloadsOfflineVacatio.instancia
        .baixarPdf(titulo: widget.titulo, url: _url)
        .then((_) {}, onError: (_) {}));
  }

  /// Capitulos e cache so depois da primeira imagem da pagina
  /// inicial. O pdfrx 3 ja prioriza a pagina visivel, mede sob
  /// demanda e busca por range; medir e renderizar paginas a mao
  /// na abertura so colocava trabalho concorrente na fila do
  /// PDFium e deixava a folha branca por mais tempo.
  void _agendarTrabalhoSecundario() {
    final documento = _documento;
    if (documento == null || _trabalhoSecundarioPedido) return;
    _trabalhoSecundarioPedido = true;
    unawaited(Future<void>.delayed(const Duration(milliseconds: 700), () {
      if (!mounted || !identical(documento, _documento)) return;
      if (documento.pages.length <= 80) _guardarCache();
      unawaited(_carregarCapitulos(documento));
    }));
  }

  Future<void> _carregarCapitulos(PdfDocument documento) async {
    try {
      final outline = await documento.loadOutline();
      final lista = <({String titulo, int pagina, int nivel})>[];
      void andar(List<PdfOutlineNode> nos, int nivel) {
        for (final no in nos) {
          final pagina = no.dest?.pageNumber ?? 0;
          if (no.title.trim().isNotEmpty && pagina >= 1) {
            lista.add((titulo: no.title.trim(), pagina: pagina, nivel: nivel));
          }
          andar(no.children, nivel + 1);
        }
      }

      andar(outline, 0);
      if (mounted && identical(documento, _documento)) {
        setState(() => _capitulos = lista);
      }
    } catch (_) {
      if (mounted) setState(() => _capitulos = const []);
    }
  }

  void _aoMudarBusca() {
    if (mounted) setState(() {});
  }

  Future<void> _alternarTelaCheia() async {
    final novo = !_telaCheia;
    setState(() => _telaCheia = novo);
    await SystemChrome.setEnabledSystemUIMode(
        novo ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
  }

  Future<ui.Image?> _miniatura(int pagina) {
    return _miniaturas.putIfAbsent(pagina, () async {
      final documento = _documento;
      if (documento == null || pagina < 1 || pagina > documento.pages.length) {
        return null;
      }
      try {
        final folha = documento.pages[pagina - 1];
        // Miniatura em 384 pixels: no painel ela aparece com cerca
        // de 130 pontos de largura, entao 160 pixels borravam em
        // tela de alta densidade.
        final altura =
            (larguraMiniaturaPdf * folha.height / folha.width).round();
        return await folha.renderForDisplay(
            width: larguraMiniaturaPdf, height: altura);
      } catch (_) {
        return null;
      }
    });
  }

  Future<void> _responderContinuar(bool continuar) async {
    if (_perguntaContinuarRespondida) return;
    setState(() {
      _perguntaContinuarRespondida = true;
      _perguntaContinuarPendente = false;
    });
    final decisao = _decisaoContinuar;
    if (decisao != null && !decisao.isCompleted) decisao.complete(continuar);
    if (continuar) {
      await _controle.goToPage(pageNumber: _paginaSalva);
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('pdf_pagina_${widget.url}', _pagina);
      _paginaSalva = _pagina;
    }
  }

  // Pagina inicial sem apagar a leitura salva antes da escolha.
  int get _paginaInicialPdf {
    if (_perguntaContinuarPendente) return 1;
    if (_total > 0 && _paginaSalva > _total) return 1;
    return _paginaSalva < 1 ? 1 : _paginaSalva;
  }

  Widget _leitorPdf(bool folhear) {
    if (!_fonteResolvida) {
      return const _CarregandoPdf(baixados: 0, total: null);
    }
    final params = PdfViewerParams(
      backgroundColor: corFundo,
      layoutStrategy: SequentialPagesLayout(
        scrollDirection: folhear ? Axis.horizontal : Axis.vertical,
        margin: 12,
        spacing: 12,
      ),
      // Qualidade maxima de leitura, pedido de Mason em 2026-12-18.
      // Erro detalhado: sem estes parametros o pdfrx usava o padrao
      // de 200 dpi com teto de 2000 pixels no maior lado. Numa A4 a
      // pagina inteira nascia com cerca de 171 dpi e a letra ficava
      // lavada ao abrir, rolar e comecar o zoom, ate o recorte
      // visivel em tamanho real terminar de renderizar. Agora a
      // pagina inteira mira 360 dpi com teto seguro de 4096 pixels
      // e 12 megapixels, o zoom vai ate 12 vezes e o recorte
      // visivel refina sem espera, na resolucao fisica da tela.
      // A primeira pintura nasce na escala menor abaixo e o recorte
      // visivel refina em seguida ate a qualidade final. Antes a
      // primeira imagem ja era a pagina inteira em 360 dpi, entao a
      // folha ficava branca ate esse bitmap gigante ficar pronto.
      sizeDelegateProvider: const PdfViewerSizeDelegateProviderLegacy(
        maxScale: zoomMaximoPdf,
        onePassRenderingScaleThreshold: escalaPrimeiraPinturaPdf,
      ),
      onePassRenderingSizeThreshold: maiorLadoRenderizacaoPdf.toDouble(),
      getPageRenderingScale: (context, page, controller, estimatedScale) =>
          escalaPaginaPdf(
        larguraPagina: page.width,
        alturaPagina: page.height,
        escalaEstimada: estimatedScale,
      ),
      maxImageBytesCachedOnMemory: cacheMemoriaPdf,
      imageCacheBudget: _orcamentoImagensPdf,
      behaviorControlParams: const PdfViewerBehaviorControlParams(
        trailingPageLoadingDelay: Duration(milliseconds: 150),
        pageImageCachingDelay: Duration(milliseconds: 120),
        partialImageLoadingDelay: Duration(milliseconds: 60),
      ),
      // Rolagem rapida: o padrao do pdfrx multiplica a roda do mouse
      // por 0,2, cada giro andava so 20% do delta. 1,0 anda o giro
      // inteiro. Atrito menor desliza mais longe no dedo e cache de
      // paginas maior pre-renderiza a proxima antes de ela aparecer.
      scrollByMouseWheel: 1.0,
      scrollByArrowKey: 80,
      interactionEndFrictionCoefficient: 0.000008,
      // Cache curto na abertura: a pagina visivel vem primeiro e a
      // vizinha entra sem roubar CPU, rede nem memoria dela. Cache
      // de 0,8 tela renderizava pagina grande demais antes da hora.
      verticalCacheExtent: 0.35,
      horizontalCacheExtent: 0.35,
      pagePaintCallbacks: [_buscador.pageTextMatchPaintCallback],
      matchTextColor: const Color(0x66FFC107),
      activeMatchTextColor: const Color(0x99E61942),
      panAxis: folhear ? PanAxis.horizontal : PanAxis.free,
      onPageChanged: (pagina) {
        if (mounted && pagina != null) {
          setState(() => _pagina = pagina);
          // Enquanto a pergunta de continuar esta aberta, rolar as
          // primeiras paginas nao apaga a pagina salva da leitura.
          if (!_perguntaContinuarPendente) {
            _paginaSalva = pagina;
            SharedPreferences.getInstance().then(
                (prefs) => prefs.setInt('pdf_pagina_${widget.url}', pagina));
          }
        }
      },
      onDocumentChanged: (doc) {
        if (!mounted || doc == null || identical(doc, _documento)) return;
        _documento = doc;
        _trabalhoSecundarioPedido = false;
        if (!devePerguntarContinuarPdf(
            paginaSalva: _paginaSalva, total: doc.pages.length)) {
          _perguntaContinuarPendente = false;
          final decisao = _decisaoContinuar;
          if (decisao != null && !decisao.isCompleted) {
            decisao.complete(false);
          }
        }
        setState(() => _total = doc.pages.length);
      },
      onDocumentLoadFinished: (ref, succeeded) {
        if (succeeded) _agendarTrabalhoSecundario();
      },
      // So ate as primeiras paginas, sem mostrar download nenhum.
      loadingBannerBuilder: (context, baixados, total) =>
          _CarregandoPdf(baixados: baixados, total: total),
      errorBannerBuilder: (context, erro, stack, ref) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.picture_as_pdf_outlined,
                size: 56, color: corPrincipalVacatio),
            const SizedBox(height: 14),
            const Text('Não foi possível abrir este PDF agora.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Confira sua conexão e toque em tentar de novo.',
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: () => setState(() => _tentativa++),
                child: const Text('Tentar de novo')),
          ]),
        ),
      ),
    );
    // Livro baixado abre do arquivo local, sem rede. Online segue URI
    // normalizada para o bucket novo.
    final alvo = _urlLocal ?? _url;
    if (alvo.startsWith('file://')) {
      return PdfViewer.file(
        Uri.parse(alvo).toFilePath(),
        key: ValueKey('pdf-local-$_tentativa-$alvo'),
        controller: _controle,
        params: params,
        initialPageNumber: _paginaInicialPdf,
      );
    }
    return PdfViewer.uri(
      Uri.parse(alvo),
      key: ValueKey('pdf-$_tentativa-$alvo'),
      controller: _controle,
      params: params,
      initialPageNumber: _paginaInicialPdf,
      // Abertura progressiva: baixa so as partes necessarias da
      // primeira pagina, sem esperar o livro inteiro. Se falhar,
      // tentar de novo abre o arquivo inteiro, sem range.
      preferRangeAccess: _tentativa == 0,
      useProgressiveLoading: _tentativa == 0,
    );
  }


  Future<void> _irParaPagina() async {
    final controle = TextEditingController(text: '$_pagina');
    final destino = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ir para página'),
        content: TextField(
          controller: controle,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
              hintText: _total > 0 ? '1 a $_total' : 'Número da página'),
          onSubmitted: (v) => Navigator.pop(context, int.tryParse(v)),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () =>
                  Navigator.pop(context, int.tryParse(controle.text)),
              child: const Text('Ir')),
        ],
      ),
    );
    controle.dispose();
    if (destino != null && destino >= 1 && (_total == 0 || destino <= _total)) {
      await _controle.goToPage(pageNumber: destino);
    }
  }

  int get _capituloAtual {
    var atual = -1;
    for (var i = 0; i < _capitulos.length; i++) {
      if (_capitulos[i].pagina <= _pagina) atual = i;
    }
    return atual;
  }

  Widget _painelEsquerdo() {
    final atual = _capituloAtual;
    return Container(
      key: const Key('pdf-painel-esquerdo'),
      width: 300,
      color: corDock,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.format_list_bulleted, size: 16),
                  label: Text('Capítulos')),
              ButtonSegment(
                  value: 1,
                  icon: Icon(Icons.grid_view_outlined, size: 16),
                  label: Text('Miniaturas')),
            ],
            selected: {_abaPainel ?? 0},
            onSelectionChanged: (v) => setState(() => _abaPainel = v.first),
          ),
        ),
        Expanded(
          child: (_abaPainel ?? 0) == 0
              ? _capitulos.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                          'Este PDF não traz capítulos marcados. Use as miniaturas para navegar pelas páginas.',
                          style: TextStyle(color: Colors.white70)),
                    )
                  : ListView.builder(
                      itemCount: _capitulos.length,
                      itemBuilder: (context, i) {
                        final c = _capitulos[i];
                        final selecionado = i == atual;
                        return ListTile(
                          key: ValueKey('pdf-capitulo-${c.pagina}-$i'),
                          dense: true,
                          selected: selecionado,
                          selectedTileColor:
                              corPrincipal.withValues(alpha: .16),
                          contentPadding: EdgeInsets.only(
                              left: 16.0 + c.nivel * 16, right: 12),
                          title: Text(c.titulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: selecionado
                                      ? Colors.white
                                      : Colors.white70,
                                  fontWeight: selecionado
                                      ? FontWeight.w400
                                      : FontWeight.w400,
                                  fontSize: 13)),
                          trailing: Text('${c.pagina}',
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 12)),
                          onTap: () =>
                              _controle.goToPage(pageNumber: c.pagina),
                        );
                      },
                    )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                  itemCount: _total,
                  itemBuilder: (context, i) {
                    final pagina = i + 1;
                    final selecionada = pagina == _pagina;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: GestureDetector(
                        key: ValueKey('pdf-miniatura-$pagina'),
                        onTap: () =>
                            _controle.goToPage(pageNumber: pagina),
                        child: Column(children: [
                          Container(
                            width: 160,
                            constraints: const BoxConstraints(minHeight: 200),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: selecionada
                                      ? corPrincipal
                                      : Colors.white24,
                                  width: selecionada ? 3 : 1),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: FutureBuilder<ui.Image?>(
                              future: _miniatura(pagina),
                              builder: (context, snap) {
                                final imagem = snap.data;
                                if (imagem == null) {
                                  return const SizedBox(
                                      height: 200,
                                      child: Center(
                                          child: Icon(
                                              Icons.picture_as_pdf_outlined,
                                              color: Colors.black38)));
                                }
                                return RawImage(
                                    image: imagem,
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.high);
                              },
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text('Página $pagina',
                              style: TextStyle(
                                  color: selecionada
                                      ? Colors.white
                                      : Colors.white60,
                                  fontWeight: selecionada
                                      ? FontWeight.w400
                                      : FontWeight.w400,
                                  fontSize: 12)),
                        ]),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }

  Widget _barraBuscaPdf() {
    final total = _buscador.matches.length;
    final atual = (_buscador.currentIndex ?? -1) + 1;
    return Container(
      key: const Key('pdf-barra-busca'),
      color: corDock,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: _controleBusca,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Buscar no livro',
              prefixIcon: Icon(Icons.search),
              isDense: true,
              border: OutlineInputBorder(),
            ),
            onChanged: (v) {
              if (v.trim().isEmpty) {
                _buscador.resetTextSearch();
              } else {
                _buscador.startTextSearch(v.trim(),
                    startPageNumber: _pagina);
              }
            },
            onSubmitted: (_) => _buscador.goToNextMatch(),
          ),
        ),
        const SizedBox(width: 8),
        Text(_buscador.isSearching
            ? 'Buscando…'
            : total == 0
                ? '0 resultados'
                : '$atual de $total'),
        IconButton(
          tooltip: 'Resultado anterior',
          onPressed: total == 0 ? null : () => _buscador.goToPrevMatch(),
          icon: const Icon(Icons.keyboard_arrow_up),
        ),
        IconButton(
          tooltip: 'Próximo resultado',
          onPressed: total == 0 ? null : () => _buscador.goToNextMatch(),
          icon: const Icon(Icons.keyboard_arrow_down),
        ),
        IconButton(
          tooltip: 'Fechar busca',
          onPressed: () => setState(() {
            _buscaAberta = false;
            _controleBusca.clear();
            _buscador.resetTextSearch();
          }),
          icon: const Icon(Icons.close),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Leitor real: desktop largo folheia pagina a pagina, mobile so
    // rola, sem opcao de folhear. Pagina em tamanho responsivo, nunca
    // gigante ocupando a largura toda do desktop.
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final folhear = desktop && _folhear;
    final mostrarPainel = desktop && _painelAberto && !_telaCheia;
    return Scaffold(
      appBar: _telaCheia
          ? null
          : AppBar(
            leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
            leading: Navigator.canPop(context)
                ? leadingBotaoVoltarEstudos(
                    onPressed: () => Navigator.maybePop(context))
                : null,
              // Miniatura da capa recebendo o voo do Hero que vem
              // do detalhe. So livro da Biblioteca tem capa aqui,
              // PDF avulso continua so com o titulo.
              title: Row(children: [
                if (widget.livro != null) ...[
                  SizedBox(
                    width: 28,
                    height: 40,
                    child: CapaHeroBiblioteca(widget.livro!,
                        tag: widget.heroTagCapa ??
                            tagHeroCapaBiblioteca(
                                'detalhe', widget.livro!),
                        raio: 4),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(widget.titulo,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ]), 
              actions: [
                if (desktop)
                  IconButton(
                    key: const Key('pdf-botao-painel'),
                    tooltip: _painelAberto
                        ? 'Fechar capítulos e miniaturas'
                        : 'Capítulos e miniaturas',
                    onPressed: () =>
                        setState(() => _painelAberto = !_painelAberto),
                    icon: const Icon(Icons.view_sidebar_outlined),
                  ),
                IconButton(
                  key: const Key('pdf-botao-busca'),
                  tooltip: 'Buscar no livro',
                  onPressed: () =>
                      setState(() => _buscaAberta = !_buscaAberta),
                  icon: const Icon(Icons.search),
                ),
                IconButton(
                  tooltip: 'Diminuir zoom',
                  onPressed: () => _controle.zoomDown(),
                  icon: const Icon(Icons.zoom_out_outlined),
                ),
                IconButton(
                  tooltip: 'Aumentar zoom',
                  onPressed: () => _controle.zoomUp(),
                  icon: const Icon(Icons.zoom_in_outlined),
                ),
                if (desktop)
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('Folhear')),
                      ButtonSegment(value: false, label: Text('Rolar')),
                    ],
                    selected: {_folhear},
                    onSelectionChanged: (v) =>
                        setState(() => _folhear = v.first),
                  ),
                IconButton(
                  key: const Key('pdf-botao-tela-cheia'),
                  tooltip: 'Tela cheia',
                  onPressed: _alternarTelaCheia,
                  icon: const Icon(Icons.fullscreen),
                ),
                const SizedBox(width: 12),
              ],
            ),
      body: Stack(children: [
        Column(children: [
          if (_buscaAberta && !_telaCheia) _barraBuscaPdf(),
          Expanded(
            child: Row(children: [
              if (mostrarPainel) _painelEsquerdo(),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: desktop && !_telaCheia
                            ? 860
                            : double.infinity),
                    child: _leitorPdf(folhear),
                  ),
                ),
              ),
            ]),
          ),
        ]),
        if (_telaCheia)
          Positioned(
            top: 12,
            right: 12,
            child: IconButton.filled(
              key: const Key('pdf-sair-tela-cheia'),
              tooltip: 'Sair da tela cheia',
              onPressed: _alternarTelaCheia,
              icon: const Icon(Icons.fullscreen_exit),
            ),
          ),
        if (folhear) ...[
          Positioned(
            left: mostrarPainel ? 316 : 16,
            top: 0,
            bottom: 0,
            child: Center(
              child: IconButton.filled(
                tooltip: 'Página anterior',
                onPressed: _pagina <= 1
                    ? null
                    : () => _controle.goToPage(pageNumber: _pagina - 1),
                icon: const Icon(Icons.chevron_left),
              ),
            ),
          ),
          Positioned(
            right: 16,
            top: 0,
            bottom: 0,
            child: Center(
              child: IconButton.filled(
                tooltip: 'Próxima página',
                onPressed: _total > 0 && _pagina >= _total
                    ? null
                    : () => _controle.goToPage(pageNumber: _pagina + 1),
                icon: const Icon(Icons.chevron_right),
              ),
            ),
          ),
        ],
        if (_perguntaContinuarPendente &&
            devePerguntarContinuarPdf(
                paginaSalva: _paginaSalva, total: _total))
          Positioned(
            left: 12,
            right: 12,
            bottom: 104,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  decoration: BoxDecoration(
                    color: corDock,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: .15)),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0xBF000000),
                          blurRadius: 32,
                          offset: Offset(0, 12)),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Continuar da página $_paginaSalva?',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w400)),
                      const SizedBox(height: 4),
                      const Text(
                        'Você parou nessa página na última leitura.',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _responderContinuar(false),
                            child: const Text('Começar do início'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => _responderContinuar(true),
                            child: const Text('Continuar'),
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        // Barra do leitor igual ao real em todo modo: pagina atual,
        // progresso, anterior, proxima, marcador, ir para pagina e
        // zoom. No mobile tambem, nao so no folhear.
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                    color: corDock,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: .15)),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0xBF000000),
                          blurRadius: 32,
                          offset: Offset(0, 12)),
                    ]),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 2, 8, 4),
                    child: Row(children: [
                      Expanded(
                        // Piloto flutter_motion_studio regra 655.
                        child: BarraProgressoMotionEstudos(
                          valor: _total > 0 ? _pagina / _total : 0,
                          cor: corPrincipal,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                          _total > 0
                              ? 'Página $_pagina de $_total, ${(_pagina * 100 / _total).round()}%'
                              : 'Página $_pagina',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12)),
                    ]),
                  ),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          tooltip: 'Página anterior',
                          onPressed: _pagina <= 1
                              ? null
                              : () =>
                                  _controle.goToPage(pageNumber: _pagina - 1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        // Piloto flutter_motion_studio regra 655:
                        // marcador animado do pacote, mesma
                        // gravacao de antes.
                        BotaoMarcadorMotionEstudos(
                          salvo: _marcador == _pagina,
                          cor: corPrincipal,
                          rotulo: _marcador == _pagina
                              ? 'Remover marcador'
                              : 'Marcar esta página',
                          onChanged: (salvo) async {
                            final novo = salvo ? _pagina : 0;
                            setState(() => _marcador = novo);
                            final prefs =
                                await SharedPreferences.getInstance();
                            if (novo == 0) {
                              await prefs
                                  .remove('pdf_marcador_${widget.url}');
                            } else {
                              await prefs.setInt(
                                  'pdf_marcador_${widget.url}', novo);
                            }
                          },
                        ),
                        if (_marcador > 0 && _marcador != _pagina)
                          IconButton(
                            tooltip: 'Ir para o marcador, página $_marcador',
                            onPressed: () =>
                                _controle.goToPage(pageNumber: _marcador),
                            icon: const Icon(Icons.bookmark_added_outlined),
                          ),
                        IconButton(
                          tooltip: 'Ir para página',
                          onPressed: _irParaPagina,
                          icon: const Icon(Icons.input_outlined),
                        ),
                        IconButton(
                          tooltip: 'Diminuir zoom',
                          onPressed: () => _controle.zoomDown(),
                          icon: const Icon(Icons.zoom_out_outlined),
                        ),
                        IconButton(
                          tooltip: 'Aumentar zoom',
                          onPressed: () => _controle.zoomUp(),
                          icon: const Icon(Icons.zoom_in_outlined),
                        ),
                        IconButton(
                          tooltip: 'Próxima página',
                          onPressed: _total > 0 && _pagina >= _total
                              ? null
                              : () =>
                                  _controle.goToPage(pageNumber: _pagina + 1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ]),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Etapa 7: aula do artigo. Artigo na integra, pergunta, explicacao para
/// leigo, pilula tocando quando existe e recapitulando. Midia completa da
/// aula de 6 a 8 minutos entra por artigo, sem fingir video pronto.
/// Artigo aberto convertido do ArtigoBottomSheet real: texto na
/// integra, favorito, copiar, compartilhar, anotacao, fonte,
/// anterior e proximo, pilula, aula, jurisprudencia e Horus.
class TelaArtigoAberto extends StatefulWidget {
  const TelaArtigoAberto(
      {super.key, required this.lei, required this.artigo, this.artigos});
  final Lei lei;
  final Artigo artigo;
  final List<Artigo>? artigos;
  @override
  State<TelaArtigoAberto> createState() => _TelaArtigoAbertoState();
}

class _TelaArtigoAbertoState extends State<TelaArtigoAberto> {
  late Artigo _artigo = widget.artigo;
  Set<String> _favoritos = {};
  double _fonte = 17;
  String _anotacao = '';
  String _abaArtigo = 'Artigo';
  ConteudoEstudoArtigo? _conteudoEstudo;
  bool _buscandoConteudoEstudo = true;
  Set<String> _grifos = {};
  List<GrifoTrechoVacatio> _trechosGrifo = const [];
  ({int linha, int inicio, int fim, String trecho})? _selecaoGrifo;
  bool _modoGrifo = false;
  bool _modoVozGrifo = false;
  bool _ouvindoGrifo = false;
  bool _corVozEscolhida = false;
  String _corGrifo = 'amarelo';
  String _transcricaoGrifo = '';
  List<GrifoTrechoVacatio> _pendentesVozGrifo = const [];
  final DitadoVozVacatio _ditadoGrifo = DitadoVozAparelho();
  bool _mostrarRedacao = false;
  // Grifo pronto e escolha da pessoa e fica salvo no aparelho:
  // ativou uma vez, continua ativado nos arts. 1 a 5 do CP ate
  // ela desativar no interruptor que fica no lugar do Planalto.
  bool _grifoProntoAtivo = false;
  bool _mostrarControlesFonte = false;
  // Lupa do artigo, acima do botao de fonte: busca palavra dentro
  // do texto aberto, destaca ocorrencias e navega entre elas sem
  // tocar no grifo salvo da pessoa.
  bool _buscaArtigoAberta = false;
  final _controleBuscaArtigo = TextEditingController();
  final _focoBuscaArtigo = FocusNode();
  final _chaveLinhaBusca = GlobalKey();
  List<OcorrenciaBuscaArtigoVacatio> _ocorrenciasBusca = const [];
  int _ocorrenciaBuscaAtual = -1;
  Timer? _esperaBuscaArtigo;
  // So o botao de voltar ao topo reconstrói ao cruzar 600px,
  // nunca a tela do artigo inteira.
  final _mostrarVoltarTopo = ValueNotifier<bool>(false);
  final _rolagemArtigo = ScrollController();

  // Narracao acompanhando o texto: player global flutuante acima do
  // rodape do artigo e grifo na linha sendo narrada, igual ao
  // karaoke do Vacatio e do APP.PRIME. Sem folha subindo de baixo.
  int _linhaNarrada = -1;
  // A folha do artigo ja mostra a propria capsula da narracao acima
  // do rodape. Sem esconder a capsula global do overlay, as duas
  // ficavam sobrepostas quase no mesmo lugar e piscavam a cada tick
  // de posicao do player, print de Mason em 2026-12-21. Mesmo padrao
  // do Dicionario: tela com player proprio esconde o global.
  bool _ocultandoMiniplayerGlobal = false;
  Object? _ocultacaoMiniplayer;
  final _chaveLinhaNarrada = GlobalKey();
  List<({double inicio, double fim})> _timingsNarracao = const [];

  // ADCT repete a numeracao da CF depois do art. 250, sem
  // registro estrutural proprio na lei embutida. A posicao do
  // objeto na lista e o que distingue o art. 1 do ADCT do
  // art. 1 do texto principal, para a narracao nao trocar.
  bool get _ehAdct {
    if (widget.lei.id != 'cf88') return false;
    final artigos = widget.artigos ?? const <Artigo>[];
    final atual = artigos.indexWhere((a) => identical(a, _artigo));
    final fimTextoPrincipal =
        artigos.indexWhere((a) => a.numero == 'Art. 250');
    return atual >= 0 && fimTextoPrincipal >= 0 && atual > fimTextoPrincipal;
  }

  String get _idFaixaNarracao =>
      'narracao-artigo:${widget.lei.tabela}:${_ehAdct ? 'adct:' : ''}${_artigo.numero}';
  String get _idFaixaPilula =>
      'pilula-artigo:${widget.lei.tabela}:${_artigo.numero}';

  /// Esconde a capsula global so enquanto a faixa tocando e a
  /// narracao ou a pilula deste artigo, que ja tem capsula propria
  /// na folha. Faixa de outra funcao continua na capsula global.
  /// A trava de estado evita chamar ocultar a cada tick de posicao
  /// e evita laco, porque ocultar notifica este mesmo ouvinte.
  void _sincronizarOcultacaoMiniplayerGlobal() {
    final faixa = PlayerGlobalVacatio.instancia.faixaAtual;
    final deveOcultar = !_somenteArtigoHistorico &&
        faixa != null &&
        (faixa.id == _idFaixaNarracao || faixa.id == _idFaixaPilula);
    if (deveOcultar == _ocultandoMiniplayerGlobal) return;
    _ocultandoMiniplayerGlobal = deveOcultar;
    if (deveOcultar) {
      _ocultacaoMiniplayer =
          PlayerGlobalVacatio.instancia.ocultarMiniplayerGlobal();
    } else {
      PlayerGlobalVacatio.instancia
          .mostrarMiniplayerGlobal(_ocultacaoMiniplayer);
      _ocultacaoMiniplayer = null;
    }
  }

  void _aoMudarPlayerNarracao() {
    if (!mounted) return;
    _sincronizarOcultacaoMiniplayerGlobal();
    final player = PlayerGlobalVacatio.instancia;
    final faixa = player.faixaAtual;
    if (faixa == null || faixa.id != _idFaixaNarracao) {
      if (_linhaNarrada != -1) setState(() => _linhaNarrada = -1);
      return;
    }
    final total = player.duracao?.inMilliseconds ?? 0;
    final fracao = total > 0 ? player.posicao.inMilliseconds / total : 0.0;
    final linha = linhaNarradaArtigoVacatio(
      _artigo.texto,
      fracao: fracao,
      posicaoSegundos: player.posicao.inMilliseconds / 1000,
      timings: _timingsNarracao,
      mostrarRedacao: _mostrarRedacao,
    );
    if (linha == _linhaNarrada) return;
    setState(() => _linhaNarrada = linha);
    if (player.tocando && _abaArtigo == 'Artigo') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _chaveLinhaNarrada.currentContext;
        if (ctx != null && mounted) {
          Scrollable.ensureVisible(ctx,
              alignment: .32,
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOut);
        }
      });
    }
  }

  Future<void> _buscarTimingsNarracao() async {
    if (supabaseAnonKey.isEmpty || _timingsNarracao.isNotEmpty) return;
    try {
      final candidatos = <String>{
        widget.lei.tabela.toLowerCase(),
        widget.lei.id.toLowerCase(),
        widget.lei.sigla.toLowerCase(),
        widget.lei.tabela.toLowerCase().replaceAll(RegExp(r'_.*$'), ''),
      }..remove('');
      // So o artigo aberto: antes desciam 60 linhas com o JSON de
      // timings inteiro da lei e o filtro era no aparelho.
      final baseNumero = _artigo.numero
          .replaceAll(RegExp(r'^Art\.?\s*', caseSensitive: false), '')
          .trim();
      final variantesNumero = <String>{
        _artigo.numero,
        baseNumero,
        baseNumero.replaceAll('.', ''),
        'Art. $baseNumero',
        'Art.$baseNumero',
        '$baseNumeroº',
      }..remove('');
      final linhas = await Supabase.instance.client
          .from('narracoes_artigos')
          .select('word_timings, artigo_numero, tabela_nome')
          .inFilter('tabela_nome', candidatos.toList())
          .inFilter('artigo_numero', variantesNumero.toList())
          .limit(8);
      String chave(String numero) =>
          numero.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      for (final linha in linhas as List) {
        if (linha is! Map) continue;
        if (chave('${linha['artigo_numero'] ?? ''}') != chave(_artigo.numero)) {
          continue;
        }
        final brutos = linha['word_timings'];
        if (brutos is List && brutos.isNotEmpty) {
          _timingsNarracao = [
            for (final t in brutos)
              if (t is Map)
                (
                  inicio: (t['start'] as num?)?.toDouble() ?? 0,
                  fim: (t['end'] as num?)?.toDouble() ?? 0,
                )
          ];
          _aoMudarPlayerNarracao();
        }
        return;
      }
    } catch (_) {
      // Sem tabela de timings neste backend: grifo proporcional.
    }
  }

  @override
  void dispose() {
    PlayerGlobalVacatio.instancia.removeListener(_aoMudarPlayerNarracao);
    // Fechou o artigo, a capsula global volta se o audio continuar.
    if (_ocultandoMiniplayerGlobal) {
      _ocultandoMiniplayerGlobal = false;
      PlayerGlobalVacatio.instancia
          .mostrarMiniplayerGlobal(_ocultacaoMiniplayer);
      _ocultacaoMiniplayer = null;
    }
    _ditadoGrifo.parar();
    _esperaBuscaArtigo?.cancel();
    _controleBuscaArtigo.dispose();
    _focoBuscaArtigo.dispose();
    _mostrarVoltarTopo.dispose();
    _rolagemArtigo.dispose();
    super.dispose();
  }

  Future<void> _ajustarFonte(double delta) async {
    // Igual ao real: fonte do artigo entre 10 e 24px, padrao 18.
    final nova = (_fonte + delta).clamp(9.0, 23.0);
    setState(() => _fonte = nova);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('fonte_leitura', nova);
  }

  List<GrifoTrechoVacatio> get _destaquesBuscaArtigo => [
        for (var i = 0; i < _ocorrenciasBusca.length; i++)
          GrifoTrechoVacatio(
            linha: _ocorrenciasBusca[i].linha,
            inicio: _ocorrenciasBusca[i].inicio,
            fim: _ocorrenciasBusca[i].fim,
            cor: i == _ocorrenciaBuscaAtual ? 'busca-atual' : 'busca',
            origem: i == _ocorrenciaBuscaAtual ? 'busca-atual' : 'busca',
          ),
      ];

  void _abrirBuscaArtigo() {
    setState(() {
      _buscaArtigoAberta = true;
      _mostrarControlesFonte = false;
      _abaArtigo = 'Artigo';
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focoBuscaArtigo.requestFocus();
    });
  }

  void _fecharBuscaArtigo() {
    _esperaBuscaArtigo?.cancel();
    _focoBuscaArtigo.unfocus();
    setState(() {
      _buscaArtigoAberta = false;
      _controleBuscaArtigo.clear();
      _ocorrenciasBusca = const [];
      _ocorrenciaBuscaAtual = -1;
    });
  }

  void _buscarNoArtigo(String termo) {
    final ocorrencias = ocorrenciasBuscaArtigoVacatio(
      _artigo.texto,
      termo,
      mostrarRedacao: _mostrarRedacao,
    );
    setState(() {
      _ocorrenciasBusca = ocorrencias;
      _ocorrenciaBuscaAtual = ocorrencias.isEmpty ? -1 : 0;
    });
    _esperaBuscaArtigo?.cancel();
    if (ocorrencias.isNotEmpty) {
      _esperaBuscaArtigo = Timer(
        const Duration(milliseconds: 350),
        _rolarParaOcorrenciaBusca,
      );
    }
  }

  void _moverOcorrenciaBusca(int delta) {
    if (_ocorrenciasBusca.isEmpty) return;
    setState(() {
      _ocorrenciaBuscaAtual =
          (_ocorrenciaBuscaAtual + delta) % _ocorrenciasBusca.length;
      if (_ocorrenciaBuscaAtual < 0) {
        _ocorrenciaBuscaAtual += _ocorrenciasBusca.length;
      }
    });
    _rolarParaOcorrenciaBusca();
  }

  void _rolarParaOcorrenciaBusca() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _chaveLinhaBusca.currentContext;
      if (ctx == null || !mounted) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: .30,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
  }

  String get _idFavorito => '${widget.lei.nome}-${_artigo.numero}';
  String get _chaveAnotacao =>
      'anotacao_${widget.lei.tabela}_${_artigo.numero}';

  bool get _somenteArtigoHistorico => ehConstituicaoAntiga(
        id: widget.lei.id,
        tabela: widget.lei.tabela,
        sigla: widget.lei.sigla,
      );

  bool get _formulaNoLugarPegadinhas =>
      widget.lei.sigla.toUpperCase() == 'CP' &&
      formulasVadeMecumCp1a5.containsKey(numeroArtigoCp(_artigo.numero));

  bool get _temGrifoPronto =>
      !_somenteArtigoHistorico &&
      temGrifoPronto(widget.lei.sigla, _artigo.numero);

  List<GrifoProntoResolvido> get _grifosProntos =>
      !_somenteArtigoHistorico && _grifoProntoAtivo
      ? resolverGrifoPronto(
          siglaLei: widget.lei.sigla,
          numeroArtigo: _artigo.numero,
          textoArtigo: _artigo.texto,
          mostrarRedacao: _mostrarRedacao,
        )
      : const [];

  Future<void> _alternarGrifoPronto() async {
    final novo = !_grifoProntoAtivo;
    setState(() {
      _grifoProntoAtivo = novo;
      if (novo) {
        // Ativar mostra o texto grifado na hora, mesmo se a pessoa
        // estava em Ideia, Entenda, Exemplo ou Pegadinhas. A
        // canetinha fecha para o toque abrir a anotacao pronta.
        _abaArtigo = 'Artigo';
        _modoGrifo = false;
        _modoVozGrifo = false;
        _selecaoGrifo = null;
        _pendentesVozGrifo = const [];
        _transcricaoGrifo = '';
      }
    });
    if (novo && _ouvindoGrifo) {
      await _ditadoGrifo.parar();
      if (mounted) setState(() => _ouvindoGrifo = false);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('grifo_pronto_ativo', novo);
    if (mounted) {
      _aviso(novo
          ? 'Grifo pronto ativado. A quantidade fica no Grifar, embaixo.'
          : 'Grifo pronto desativado. Seus grifos continuam salvos.');
    }
  }
  int get _indice => (widget.artigos ?? const [])
      .indexWhere((a) => a.numero == _artigo.numero);

  Pilula? get _pilula {
    if (widget.lei.sigla != 'CP') return null;
    for (final p in pilulasPenal) {
      if (normalizarBuscaLei(p.artigo) == normalizarBuscaLei(_artigo.numero)) {
        return p;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    PlayerGlobalVacatio.instancia.addListener(_aoMudarPlayerNarracao);
    // Reabriu o artigo com a narracao ja tocando: esconde a global
    // na hora, sem esperar o proximo tick de posicao.
    _sincronizarOcultacaoMiniplayerGlobal();
    _rolagemArtigo.addListener(() {
      _mostrarVoltarTopo.value =
          _rolagemArtigo.hasClients && _rolagemArtigo.offset > 600;
    });
    _carregar();
  }

  Future<void> _buscarConteudoEstudo() async {
    if (_somenteArtigoHistorico) {
      _conteudoEstudo = null;
      _buscandoConteudoEstudo = false;
      return;
    }
    // Ideia, Entenda, Exemplo e Pegadinhas vem da tabela
    // artigo_estudo_conteudo ativada na VPS, por slug da lei
    // e numero do artigo, ADCT separado. Sem linha, a folha
    // usa a reserva local aprovada ou aviso honesto, nunca
    // texto generico fingindo conteudo do artigo.
    final conteudo = await buscarConteudoEstudoArtigo(
      leiSlug: widget.lei.id,
      artigoNumero: _artigo.numero,
      ehAdct: _ehAdct,
    );
    if (!mounted) return;
    setState(() {
      _conteudoEstudo = conteudo;
      _buscandoConteudoEstudo = false;
    });
  }

  Future<void> _carregar() async {
    if (!_somenteArtigoHistorico) {
      unawaited(carregarGrifoProntoCpc(widget.lei.id).then((_) { if (mounted) setState(() {}); }));
    }
    unawaited(_buscarConteudoEstudo());
    final favoritos = await Favoritos.ler();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _favoritos = favoritos;
      _fonte = prefs.getDouble('fonte_leitura') ?? 17;
      _anotacao = prefs.getString(_chaveAnotacao) ?? '';
      _grifoProntoAtivo = prefs.getBool('grifo_pronto_ativo') ?? false;
      if (prefs.getBool('grifo_${widget.lei.tabela}_${_artigo.numero}') ??
          false) {
        _grifos = {_artigo.numero};
      }
      final trechosBrutos = prefs.getString(
          'grifos_trechos_${widget.lei.tabela}_${_artigo.numero}');
      if (trechosBrutos != null && trechosBrutos.isNotEmpty) {
        try {
          _trechosGrifo = [
            for (final d in jsonDecode(trechosBrutos) as List)
              if (d is Map)
                GrifoTrechoVacatio.deJson(Map<String, dynamic>.from(d))
          ].where((g) => g.fim > g.inicio).toList();
          if (_trechosGrifo.isNotEmpty) _grifos = {_artigo.numero};
        } catch (erro, stack) { registrarErroEstudos(erro, stack, 'main'); }
      }
    });
    final favoritoConta =
        await artigoFavoritadoNaContaVacatio(widget.lei, _artigo);
    final grifoConta = await artigoGrifadoNaContaVacatio(widget.lei, _artigo);
    if (mounted && (favoritoConta != null || grifoConta != null)) {
      setState(() {
        if (favoritoConta == true) _favoritos = {..._favoritos, _idFavorito};
        if (favoritoConta == false) {
          _favoritos = {..._favoritos}..remove(_idFavorito);
        }
        if (grifoConta == true) _grifos = {_artigo.numero};
        if (grifoConta == false) _grifos = {};
      });
    }
    final trechosConta =
        await lerTrechosGrifoContaVacatio(widget.lei, _artigo);
    if (mounted && trechosConta != null) {
      if (trechosConta.isEmpty && _trechosGrifo.isNotEmpty) {
        // Grifo feito sem sincronizar nao some: sobe para a conta.
        await sincronizarTrechosGrifoVacatio(
            widget.lei, _artigo, _trechosGrifo);
      } else {
        setState(() {
          _trechosGrifo = trechosConta;
          _grifos = trechosConta.isEmpty ? {} : {_artigo.numero};
        });
        await prefs.setString(
            'grifos_trechos_${widget.lei.tabela}_${_artigo.numero}',
            jsonEncode([for (final g in trechosConta) g.paraJson()]));
        await prefs.setBool('grifo_${widget.lei.tabela}_${_artigo.numero}',
            trechosConta.isNotEmpty);
      }
    }
    final daConta = await lerAnotacaoArtigoContaVacatio(widget.lei, _artigo);
    if (mounted && daConta != null && daConta.isNotEmpty) {
      setState(() => _anotacao = daConta);
      await prefs.setString(_chaveAnotacao, daConta);
    }
  }

  void _aviso(String texto) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(texto)));

  Future<void> _copiar(String texto, String aviso) async {
    await Clipboard.setData(ClipboardData(text: texto));
    if (mounted) _aviso(aviso);
  }

  Future<void> _editarAnotacao() async {
    final controle = TextEditingController(text: _anotacao);
    final salvar = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Anotação do artigo',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          TextField(
            controller: controle,
            autofocus: true,
            minLines: 4,
            maxLines: 8,
            decoration: const InputDecoration(
                hintText: 'Escreva sua anotação sobre este artigo...'),
          ),
          const SizedBox(height: 12),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Salvar anotação')),
          if (_anotacao.isNotEmpty)
            TextButton(
                onPressed: () {
                  controle.clear();
                  Navigator.pop(context, true);
                },
                child: const Text('Apagar anotação',
                    style: TextStyle(color: Color(0xFFF87171)))),
        ]),
      ),
    );
    final textoAnotacao = controle.text.trim();
    controle.dispose();
    if (salvar != true) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chaveAnotacao, textoAnotacao);
    final sincronizou = await sincronizarAnotacaoArtigoVacatio(
        widget.lei, _artigo, textoAnotacao);
    if (!mounted) return;
    setState(() => _anotacao = textoAnotacao);
    _aviso(textoAnotacao.isEmpty
        ? 'Anotação apagada.'
        : sincronizou
            ? 'Anotação salva na sua conta.'
            : 'Anotação salva neste aparelho.');
  }

  Widget _funcao(IconData icone, String rotulo, String descricao, Color cor,
          VoidCallback aoTocar) =>
      Material(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: aoTocar,
          child: Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
            ),
            child: Row(
              children: [
                Icon(icone, color: cor, size: 24),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rotulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w400,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        descricao,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.35), size: 20),
              ],
            ),
          ),
        ),
      );

  void _abrirFuncoes() {
    if (_somenteArtigoHistorico) return;
    final pilula = _pilula;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.90,
        child: Container(
          key: const Key('funcoes-artigo-tela-toda'),
          decoration: const BoxDecoration(
            color: Color(0xFF0F0F13),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Row(children: [
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Funções',
                                style: TextStyle(
                                    fontSize: 26, fontWeight: FontWeight.w900)),
                            Text(
                                '${rotuloArtigoVacatio(_artigo.numero)} · ${widget.lei.nome}',
                                style: const TextStyle(
                                    color: corMutedTexto, fontSize: 13)),
                          ]),
                    ),
                    IconButton(
                      tooltip: 'Fechar funções',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, size: 26),
                    ),
                  ]),
                  const SizedBox(height: 16),
              // Ordem por uso provavel, opiniao pedida por Mason
              // em 2026-12-20: primeiro aprender rapido do
              // proprio artigo, ouvir a pilula, assistir a aula
              // e ver o mapa; depois tirar duvida em Perguntar;
              // depois aprofundar em Jurisprudencia e no Grafo;
              // Copiar fica por ultimo por ser utilidade. Funcao
              // nova entra nessa logica, nunca no fim por acaso.
              if (pilula != null) ...[
                _funcao(Icons.play_arrow, 'Escutar pílula do artigo',
                    'Áudio do artigo no player', corPrincipal, () {
                  Navigator.pop(context);
                  abrirPlayerAudioVacatio(
                    this.context,
                    FaixaAudioVacatio(
                      titulo: '${pilula.artigo} · ${pilula.titulo}',
                      subtitulo: 'Pílula do artigo · ${widget.lei.nome}',
                      url: pilula.audio,
                      cor: corPrincipal,
                      pergunta: pilula.pergunta,
                      resposta: pilula.resposta,
                    ),
                  );
                }),
                const SizedBox(height: 10),
              ],
              // Fazer aula abre a aula guiada em paginas do
              // proprio artigo, JSON no Supabase e midia no R2,
              // com reserva local do CP artigos 1 a 10. Fica
              // antes da Videoaula porque e a aula nossa do
              // artigo, a Videoaula e video de fora do tema.
              _funcao(Icons.school_outlined, 'Fazer aula',
                  'Aula guiada em páginas deste artigo',
                  const Color(0xFF10B981), () {
                Navigator.pop(context);
                Navigator.push(
                    this.context,
                    MaterialPageRoute(
                        builder: (_) => TelaAulaArtigoPaginas(
                              leiNome: widget.lei.nome,
                              leiSlug: widget.lei.id,
                              artigoNumero: _artigo.numero,
                              artigoTitulo: _artigo.titulo,
                              ehAdct: _ehAdct,
                            )));
              }),
              const SizedBox(height: 10),
              // Videoaula substitui Aula do artigo em Funcoes,
              // ordem de Mason em 2026-12-20: tres videos do tema
              // buscados no YouTube para a pessoa escolher.
              _funcao(Icons.smart_display_outlined, 'Videoaula',
                  '3 vídeos do tema para você escolher', corPrincipal, () {
                Navigator.pop(context);
                Navigator.push(
                    this.context,
                    MaterialPageRoute(
                        builder: (_) => TelaVideoAulaArtigo(
                              leiNome: widget.lei.nome,
                              siglaLei: widget.lei.sigla,
                              numeroArtigo: _artigo.numero,
                              tituloArtigo: _artigo.titulo,
                              capitulo: _artigo.capitulo,
                              textoArtigo: _artigo.texto,
                            )));
              }),
              const SizedBox(height: 10),
              // Mapa ja gerado nos Mapas Mentais reaproveitado aqui,
              // ordem de Mason em 2026-12-19: dentro de Funcoes
              // fica Mapa Mental e abre direto so o principal,
              // sem folha de escolha de formato.
              _funcao(Icons.psychology_outlined, 'Mapa Mental',
                  'Mapa principal deste artigo, abre direto',
                  const Color(0xFFA855F7), () async {
                Navigator.pop(context);
                final abriu = await abrirMapaMentalArtigoPrimeDeferred(
                  this.context,
                  leiId: widget.lei.id,
                  numeroArtigo: _artigo.numero,
                );
                if (!abriu && mounted) {
                  _aviso('Mapa mental deste artigo ainda não está pronto.');
                }
              }),
              const SizedBox(height: 10),
              // Resumo do artigo em Funcoes, ordem de Mason em
              // 2026-12-20: a pessoa toca e escolhe Conceitual,
              // Feynman ou Cornell, cada um com estilo proprio.
              // Cornell usa a folha branca do Mapa Mental, com
              // perguntas e pistas, anotacoes e resumo no rodape.
              _funcao(Icons.summarize_outlined, 'Resumo',
                  'Conceitual, Feynman e Cornell',
                  const Color(0xFFF59E0B), () {
                Navigator.pop(context);
                Navigator.push(
                    this.context,
                    MaterialPageRoute(
                        builder: (_) => TelaResumosArtigo(
                              leiNome: widget.lei.nome,
                              siglaLei: widget.lei.sigla,
                              numeroArtigo: _artigo.numero,
                              tituloArtigo: _artigo.titulo,
                              capitulo: _artigo.capitulo,
                              textoArtigo: _artigo.texto,
                            )));
              }),
              const SizedBox(height: 10),
              _funcao(Icons.chat_bubble_outline, 'Perguntar',
                  'Tire dúvidas com a IA', const Color(0xFFA855F7), () {
                Navigator.pop(context);
                // Chat Juridico saiu do rodape para Ferramentas.
                // A aba 4 agora e Tutoriais, entao Perguntar abre
                // a conversa direto, sem trocar de aba.
                abrirChatJuridicoDeferred(
                  this.context,
                  onAbrirPremium: () => Navigator.of(this.context).push(
                      MaterialPageRoute(
                          builder: (_) => const TelaPlanosVacatio())),
                );
              }),
              const SizedBox(height: 10),
              _funcao(
                  Icons.gavel_outlined,
                  'Jurisprudência',
                  'Súmulas, temas e acórdãos do STF/STJ',
                  const Color(0xFFD4AF37), () {
                Navigator.pop(context);
                Navigator.push(
                    this.context,
                    MaterialPageRoute(
                        builder: (_) => TelaJurisprudenciaArtigoDeferred(
                              slugLei: widget.lei.tabela,
                              numeroArtigo: _artigo.numero,
                              nomeLei: widget.lei.nome,
                              siglaLei: widget.lei.sigla,
                              idLei: widget.lei.id,
                              descricaoLei: descricaoNumeroAnoLei(widget.lei),
                            )));
              }),
              const SizedBox(height: 10),
              _funcao(Icons.hub_outlined, 'Grafo de conexões',
                  'Ver relações do artigo', const Color(0xFF10B981), () {
                Navigator.pop(context);
                Navigator.push(
                    this.context,
                    MaterialPageRoute(
                        builder: (_) => TelaGrafoArtigosDeferred(
                              leiId: widget.lei.sigla.isNotEmpty
                                  ? widget.lei.sigla
                                  : widget.lei.id,
                              tabelaNome: widget.lei.tabela,
                              leiNome: widget.lei.nome,
                              artigoNumero: _artigo.numero,
                              artigosIniciais: [
                                for (final a in widget.artigos ??
                                    [_artigo])
                                  (numero: a.numero, texto: a.texto),
                              ],
                            )));
              }),
              const SizedBox(height: 10),
              _funcao(
                  Icons.copy_outlined,
                  'Copiar artigo',
                  'Texto para a área de transferência',
                  const Color(0xFF8B5CF6), () {
                Navigator.pop(context);
                _copiar(
                    '${_artigo.numero} ${_artigo.texto}', 'Artigo copiado.');
              }),
              // Anotacao fica so no rodape e Diferencas saiu de
              // Funcoes, ordem de Mason em 2026-12-20.
                ]),
          ),
        ),
      ),
    );
  }

  void _abrirPraticar() {
    if (_somenteArtigoHistorico) return;
    // Piloto CP arts. 1º a 5º: Questões, Flashcards e Lição são do
    // artigo aberto, no mesmo acervo das funções gerais, com
    // histórico e nota. Antes, Questões era genérica, Flashcards
    // caía na lista geral de opções e Lições era só a aula guiada.
    final numeroLimpo = _artigo.numero
        .replaceAll(RegExp(r'Art\.?', caseSensitive: false), '')
        .replaceAll('º', '')
        .trim();
    final numeroCp = int.tryParse(numeroLimpo);
    final ehCp =
        widget.lei.sigla == 'CP' ||
        widget.lei.id == 'cp' ||
        widget.lei.tabela == 'CP_CODIGO_PENAL';
    if (ehCp && numeroCp != null && numeroCp >= 1 && numeroCp <= 5) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TelaPraticarArtigoCp(numero: numeroCp),
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.90,
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0F0F13),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Praticar',
                            style: TextStyle(
                                fontSize: 26, fontWeight: FontWeight.w900)),
                        Text(
                            '${rotuloArtigoVacatio(_artigo.numero)} · ${widget.lei.nome}',
                            style: const TextStyle(
                                color: corMutedTexto, fontSize: 13)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar praticar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 26),
                  ),
                ]),
                const SizedBox(height: 16),
                _funcao(Icons.quiz_outlined, 'Questões',
                    'Só questões deste artigo', corPrincipal, () {
                  Navigator.pop(context);
                  Navigator.push(
                      this.context,
                      MaterialPageRoute(
                          builder: (_) => TelaPraticarArtigo(
                              lei: widget.lei, artigo: _artigo, modo: 0)));
                }),
                const SizedBox(height: 10),
                _funcao(Icons.style_outlined, 'Flashcards',
                    'Só cards deste artigo', const Color(0xFF38BDF8), () {
                  Navigator.pop(context);
                  Navigator.push(
                      this.context,
                      MaterialPageRoute(
                          builder: (_) => TelaPraticarArtigo(
                              lei: widget.lei, artigo: _artigo, modo: 1)));
                }),
                const SizedBox(height: 10),
                _funcao(Icons.school_outlined, 'Lições',
                    'Aula guiada só deste artigo', const Color(0xFF10B981),
                    () {
                  Navigator.pop(context);
                  Navigator.push(
                      this.context,
                      MaterialPageRoute(
                          builder: (_) => TelaPraticarArtigo(
                              lei: widget.lei, artigo: _artigo, modo: 2)));
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _ouvir() {
    if (_somenteArtigoHistorico) return;
    // Ouvir nao abre folha de baixo para cima: toca no player global
    // flutuante acima do rodape e o grifo acompanha a linha narrada
    // no proprio texto, igual ao Vacatio e ao APP.PRIME. Tocar de
    // novo na mesma faixa pausa e retoma, sem recomecar.
    final player = PlayerGlobalVacatio.instancia;
    final atual = player.faixaAtual;
    if (atual != null &&
        (atual.id == _idFaixaNarracao || atual.id == _idFaixaPilula)) {
      unawaited(player.alternarPlayPause());
      return;
    }
    final narracao = resolverNarracaoArtigoR2(
      narracaoUrlBanco: _artigo.narracaoUrl,
      idLei: widget.lei.id,
      tabelaLei: widget.lei.tabela,
      numeroArtigo: _artigo.numero,
      adct: _ehAdct,
    );
    if (narracao != null) {
      if (_abaArtigo != 'Artigo') setState(() => _abaArtigo = 'Artigo');
      unawaited(_buscarTimingsNarracao());
      unawaited(player.tocarFaixa(FaixaPlayerGlobal(
        id: _idFaixaNarracao,
        titulo: '${_artigo.numero} · ${widget.lei.nome}',
        subtitulo: 'Narração do artigo · ${widget.lei.sigla}',
        url: narracao,
        cor: corPrincipal,
        icone: Icons.gavel,
        rotuloArtigo: rotuloArtigoVacatio(_artigo.numero),
      )));
      return;
    }
    final pilula = _pilula;
    if (pilula == null) {
      _aviso('Narração deste artigo ainda não está no acervo.');
    } else {
      unawaited(player.tocarFaixa(FaixaPlayerGlobal(
        id: _idFaixaPilula,
        titulo: '${pilula.artigo} · ${pilula.titulo}',
        subtitulo: 'Pílula do artigo · ${widget.lei.nome}',
        url: pilula.audio,
        cor: corPrincipal,
        cornell: [ParCornellVacatio(pilula.pergunta, pilula.resposta)],
      )));
    }
  }

  Future<bool> _salvarTrechosGrifo(
      List<GrifoTrechoVacatio> trechos, String aviso,
      {bool mostrarAviso = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'grifos_trechos_${widget.lei.tabela}_${_artigo.numero}',
        jsonEncode([for (final g in trechos) g.paraJson()]));
    await prefs.setBool(
        'grifo_${widget.lei.tabela}_${_artigo.numero}', trechos.isNotEmpty);
    if (!mounted) return false;
    setState(() {
      _trechosGrifo = trechos;
      _grifos = trechos.isEmpty ? {} : {_artigo.numero};
      _selecaoGrifo = null;
    });
    final sincronizou =
        await sincronizarTrechosGrifoVacatio(widget.lei, _artigo, trechos);
    if (!mounted) return sincronizou;
    if (mostrarAviso) {
      _aviso(sincronizou ? '$aviso na sua conta.' : '$aviso neste aparelho.');
    }
    return sincronizou;
  }

  bool _mesmoGrifo(GrifoTrechoVacatio a, GrifoTrechoVacatio b) =>
      a.linha == b.linha && a.inicio == b.inicio && a.fim == b.fim;

  GrifoTrechoVacatio _preservarAnotacao(GrifoTrechoVacatio novo) {
    for (final antigo in _trechosGrifo) {
      if (antigo.linha == novo.linha &&
          antigo.inicio < novo.fim &&
          novo.inicio < antigo.fim &&
          (antigo.anotacao.isNotEmpty || antigo.tags.isNotEmpty)) {
        return novo.copiarCom(
            anotacao: antigo.anotacao, tags: antigo.tags);
      }
    }
    return novo;
  }

  Future<void> _abrirGavetaGrifo(GrifoTrechoVacatio grifo) async {
    final resultado = await abrirGavetaAnotacaoGrifoVacatio(context, grifo);
    if (!mounted || resultado == null) return;
    if (resultado.acao == AcaoGavetaGrifoVacatio.remover) {
      await _salvarTrechosGrifo(
          _trechosGrifo
              .where((g) => !_mesmoGrifo(g, resultado.grifo))
              .toList(),
          'Grifo removido');
      return;
    }
    setState(() => _corGrifo = resultado.grifo.cor);
    await _salvarTrechosGrifo(
        [
          for (final g in _trechosGrifo)
            _mesmoGrifo(g, resultado.grifo) ? resultado.grifo : g
        ],
        resultado.grifo.anotacao.isEmpty && resultado.grifo.tags.isEmpty
            ? 'Grifo salvo'
            : 'Anotação do grifo salva');
  }

  List<GrifoTrechoVacatio> _mesclarGrifos(
      List<GrifoTrechoVacatio> novos) {
    final trechos = [
      for (final g in _trechosGrifo)
        if (!novos.any((n) =>
            n.linha == g.linha && g.inicio < n.fim && n.inicio < g.fim))
          g,
      ...novos,
    ]..sort((a, b) => a.linha != b.linha
        ? a.linha.compareTo(b.linha)
        : a.inicio.compareTo(b.inicio));
    return trechos;
  }

  Future<void> _aplicarGrifo(String cor, {bool abrirGaveta = true}) async {
    final sel = _selecaoGrifo;
    if (sel == null || sel.trecho.trim().isEmpty) return;
    final novo = _preservarAnotacao(GrifoTrechoVacatio(
        linha: sel.linha,
        inicio: sel.inicio,
        fim: sel.fim,
        cor: cor,
        texto: sel.trecho));
    await _salvarTrechosGrifo(_mesclarGrifos([novo]), 'Trecho grifado',
        mostrarAviso: false);
    if (mounted && abrirGaveta) await _abrirGavetaGrifo(novo);
  }

  /// Canetinha: passou o dedo, soltou, grifou e salvou, sem gaveta
  /// interrompendo e sem sair do modo, para continuar grifando.
  /// Anotar continua tocando no grifo ja feito.
  Future<void> _aplicarGrifosCaneta(
      List<({int linha, int inicio, int fim, String trecho})> trechos) async {
    final novos = [
      for (final sel in trechos)
        if (sel.trecho.trim().isNotEmpty)
          _preservarAnotacao(GrifoTrechoVacatio(
              linha: sel.linha,
              inicio: sel.inicio,
              fim: sel.fim,
              cor: _corGrifo,
              texto: sel.trecho))
    ];
    if (novos.isEmpty) return;
    await _salvarTrechosGrifo(_mesclarGrifos(novos), 'Trecho grifado',
        mostrarAviso: false);
  }

  Future<void> _aplicarGrifosVoz(
      List<GrifoTrechoVacatio> trechos, String cor) async {
    final comCor = [
      for (final g in trechos)
        _preservarAnotacao(GrifoTrechoVacatio(
            linha: g.linha,
            inicio: g.inicio,
            fim: g.fim,
            cor: cor,
            texto: g.texto,
            origem: 'voz'))
    ];
    await _salvarTrechosGrifo(
        _mesclarGrifos(comCor),
        comCor.length == 1
            ? 'Trecho grifado por voz'
            : 'Trechos grifados por voz',
        mostrarAviso: comCor.length != 1);
    if (mounted && comCor.length == 1) {
      await _abrirGavetaGrifo(comCor.single);
    }
  }

  void _aoTocarPalavraGrifo(
      int linha, int inicio, int fim, String trecho) {
    final existente = _trechosGrifo.where((g) =>
        g.linha == linha && inicio < g.fim && g.inicio < fim);
    if (existente.isNotEmpty) {
      _abrirGavetaGrifo(existente.first);
      return;
    }
    // Sem grifo manual naquele toque, o termo do grifo pronto
    // abre a anotacao dele. No modo canetinha quem manda continua
    // sendo o grifo da pessoa.
    if (_grifoProntoAtivo && !_modoGrifo) {
      final pronto = _grifosProntos.where((r) =>
          r.grifo.linha == linha &&
          inicio < r.grifo.fim &&
          r.grifo.inicio < fim);
      if (pronto.isNotEmpty) {
        abrirDetalheGrifoPronto(context, pronto.first);
        return;
      }
    }
    if (!_modoGrifo) return;
    _selecaoGrifo =
        (linha: linha, inicio: inicio, fim: fim, trecho: trecho);
    // Toque da canetinha grifa a palavra sem abrir gaveta.
    _aplicarGrifo(_corGrifo, abrirGaveta: false);
  }

  Future<void> _alternarVozGrifo() async {
    if (_ouvindoGrifo) {
      await _ditadoGrifo.parar();
      if (mounted) setState(() => _ouvindoGrifo = false);
      return;
    }
    setState(() {
      _modoGrifo = true;
      _modoVozGrifo = true;
      _ouvindoGrifo = true;
      _transcricaoGrifo = '';
      _pendentesVozGrifo = const [];
    });
    try {
      await _ditadoGrifo.alternar(
        aoParcial: (parcial) {
          if (mounted) setState(() => _transcricaoGrifo = parcial);
        },
        aoFinal: (textoFinal) {
          if (!mounted) return;
          setState(() {
            _ouvindoGrifo = false;
            _transcricaoGrifo = textoFinal;
          });
          _processarFalaGrifo(textoFinal);
        },
        aoErro: (mensagem) {
          if (!mounted) return;
          setState(() => _ouvindoGrifo = false);
          _aviso('$mensagem. Confira a permissao do microfone.');
        },
      );
    } on VozVacatioException catch (e) {
      if (!mounted) return;
      setState(() => _ouvindoGrifo = false);
      _aviso('${e.mensagem}. Confira a permissao do microfone.');
    } catch (_) {
      if (!mounted) return;
      setState(() => _ouvindoGrifo = false);
      _aviso('Reconhecimento de voz indisponivel neste aparelho ou navegador.');
    }
  }

  void _processarFalaGrifo(String fala) {
    final resultado = localizarGrifoPorVozVacatio(_artigo.texto, fala,
        mostrarRedacao: _mostrarRedacao);
    if (resultado.trechos.isEmpty) {
      _aviso('Nao consegui identificar o trecho. Fale o trecho como esta no artigo.');
      return;
    }
    final cor = resultado.cor ?? (_corVozEscolhida ? _corGrifo : null);
    if (cor == null) {
      setState(() => _pendentesVozGrifo = resultado.trechos);
      _aviso('Entendi o trecho. Escolha a cor na barra do grifo.');
      return;
    }
    _aplicarGrifosVoz(resultado.trechos, cor);
  }

  void _fecharModoGrifo() {
    if (_ouvindoGrifo) _ditadoGrifo.parar();
    setState(() {
      _modoGrifo = false;
      _modoVozGrifo = false;
      _ouvindoGrifo = false;
      _selecaoGrifo = null;
      _pendentesVozGrifo = const [];
      _transcricaoGrifo = '';
    });
  }

  void _abrirGrifo() {
    // O grifo pronto mora aqui dentro, como se a pessoa tivesse
    // feito: nada de painel embaixo do texto do artigo. A lista
    // so entra com o interruptor ligado.
    final prontos = _grifosProntos;
    final contextoFolha = context;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2E3036),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .86),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Grifar',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            _funcao(Icons.highlight_outlined, 'Grifo manual',
                'Passe a canetinha sobre o trecho, sem menu de seleção',
                const Color(0xFFEC4899), () {
              Navigator.pop(context);
              setState(() {
                _modoGrifo = true;
                _modoVozGrifo = false;
              });
            }),
            const SizedBox(height: 10),
            _funcao(Icons.mic_outlined, 'Grifar por voz',
                'Fale o trecho e a cor, por exemplo: grifa de amarelo...',
                const Color(0xFFF59E0B), () {
              Navigator.pop(context);
              _alternarVozGrifo();
            }),
            if (prontos.isNotEmpty) ...[
              const SizedBox(height: 18),
              ListaGrifoPronto(
                resolvidos: prontos,
                aoTocar: (pronto) {
                  Navigator.pop(context);
                  Future.microtask(() {
                    if (contextoFolha.mounted) {
                      abrirDetalheGrifoPronto(contextoFolha, pronto);
                    }
                  });
                },
              ),
            ],
            if (_trechosGrifo.isNotEmpty) ...[
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Grifos deste artigo (${_trechosGrifo.length})',
                    style: const TextStyle(fontWeight: FontWeight.w400)),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: ListView(shrinkWrap: true, children: [
                  for (final g in _trechosGrifo)
                    ListTile(
                      dense: true,
                      leading: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                            color: GrifoTrechoVacatio.cores[g.cor]
                                ?.withValues(alpha: .95),
                            shape: BoxShape.circle),
                      ),
                      title: Text(g.texto.isEmpty ? 'Trecho grifado' : g.texto,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text([
                        g.origem == 'voz' ? 'Por voz' : 'Manual',
                        if (g.anotacao.isNotEmpty) g.anotacao,
                        if (g.tags.isNotEmpty)
                          g.tags.map((t) => '#$t').join(' '),
                      ].join(' · '),
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      onTap: () {
                        Navigator.pop(context);
                        Future.microtask(() => _abrirGavetaGrifo(g));
                      },
                      trailing: IconButton(
                        tooltip: 'Remover este grifo',
                        icon: const Icon(Icons.delete_outline,
                            color: Color(0xFFF87171)),
                        onPressed: () {
                          Navigator.pop(context);
                          _salvarTrechosGrifo(
                              _trechosGrifo.where((x) => x != g).toList(),
                              'Grifo removido');
                        },
                      ),
                    ),
                ]),
              ),
              Wrap(spacing: 8, children: [
                for (final cor in _trechosGrifo.map((g) => g.cor).toSet())
                  TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _salvarTrechosGrifo(
                            _trechosGrifo.where((g) => g.cor != cor).toList(),
                            'Grifos $cor apagados');
                      },
                      child: Text('Apagar $cor')),
                TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _salvarTrechosGrifo(const [], 'Grifos apagados');
                    },
                    child: const Text('Apagar todos',
                        style: TextStyle(color: Color(0xFFF87171)))),
              ]),
            ],
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final favorito = _favoritos.contains(_idFavorito);
    // Resolvido uma vez por desenho: texto grifado e selo do
    // Grifar leem a mesma lista, sem varrer o artigo de novo.
    final grifosProntos = _grifosProntos;
    final altura = MediaQuery.sizeOf(context).height * .90;
    // Folha completa colada nas bordas, ordem de Mason em
    // 2026-12-20 a partir do print do art. 2 na Explicacao:
    // Entenda e Exemplo dos arts. 1 a 20 do CP nao tem margem
    // lateral externa, a folha encosta nos dois lados da tela.
    // O respiro interno do texto continua dentro da folha.
    // Artigo, Ideia e Pegadinhas mantem a margem lateral.
    // Folha mapa mental colada nas bordas tambem quando o
    // conteudo vem da tabela, restauracao de 2026-12-20: trocar
    // a fonte nao troca o formato aprovado nem a margem da folha.
    final abaArtigo =
        _somenteArtigoHistorico ? 'Artigo' : _abaArtigo;
    final folhaColadaNasBordas = !_somenteArtigoHistorico &&
        (_conteudoEstudo != null ||
                ehPilotoCp1a20(widget.lei.sigla, _artigo.numero)) &&
            const {'Entenda', 'Exemplo'}.contains(abaArtigo);
    return Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        color: const Color(0xFF2E3036),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: altura,
          child: Stack(clipBehavior: Clip.none, children: [
            // Brasão único e fixo atrás da folha: a rolagem passa por
            // cima dele, sem uma segunda cópia acompanhando o texto.
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Image.asset(
                    'assets/images/brasao-republica.webp',
                    key: const Key('brasao-fixo-artigo'),
                    width: 240,
                    height: 240,
                    cacheWidth: 480,
                    fit: BoxFit.contain,
                    opacity: const AlwaysStoppedAnimation(0.07),
                  ),
                ),
              ),
            ),
            Column(children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .28),
                    borderRadius: BorderRadius.circular(999)),
              ),
              Expanded(
                child: ListView(
                  controller: _rolagemArtigo,
                  // Canetinha manual trava a rolagem para o dedo pintar
                  // o texto, inclusive descendo entre linhas. Fechar o
                  // grifo devolve a rolagem da pagina.
                  physics: _modoGrifo && !_modoVozGrifo
                      ? const NeverScrollableScrollPhysics()
                      : const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
                      child: Row(children: [
                        // Piloto flutter_motion_studio regra 655:
                        // coracao de favorito animado do pacote,
                        // mesma gravacao de antes.
                        BotaoFavoritoMotionEstudos(
                          favorito: favorito,
                          corParado: corMutedTexto,
                          onChanged: (_) async {
                            // Regra 660, interface otimista: o
                            // coracao muda no toque, salvar e
                            // sincronizar vem depois. Erro volta.
                            final antes = _favoritos;
                            final otimista = {...antes};
                            if (!otimista.remove(_idFavorito)) {
                              otimista.add(_idFavorito);
                            }
                            setState(() => _favoritos = otimista);
                            try {
                              final v =
                                  await Favoritos.alternar(_idFavorito);
                              if (mounted) {
                                setState(() => _favoritos = v);
                              }
                              await sincronizarFavoritoArtigoVacatio(
                                  widget.lei,
                                  _artigo,
                                  v.contains(_idFavorito));
                            } catch (_) {
                              if (mounted) {
                                setState(() => _favoritos = antes);
                              }
                            }
                          },
                        ),
                        IconButton(
                          icon: Icon(
                              _mostrarRedacao
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: _mostrarRedacao
                                  ? corPrincipal
                                  : corMutedTexto,
                              size: 26),
                          tooltip: _mostrarRedacao
                              ? 'Ocultar redações'
                              : 'Mostrar redações',
                          onPressed: () => setState(
                              () => _mostrarRedacao = !_mostrarRedacao),
                        ),
                        const Spacer(),
                        // Espaco reservado do fechar flutuante. O botao
                        // em si fica fora da rolagem, no Stack da folha,
                        // para continuar na mesma posicao ao scrollar.
                        const SizedBox(width: 44, height: 44),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 16, 12),
                      child: Row(children: [
                        Expanded(
                          child: Text(rotuloArtigoVacatio(_artigo.numero),
                              style: const TextStyle(
                                  fontFamily: 'PlusJakartaSans',
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white)),
                        ),
                        // Grifo pronto no lugar do Ver no Planalto,
                        // correcao de Mason em 2026-12-20: chavinha
                        // de ativar e desativar ao lado do numero do
                        // artigo, so onde ja existe conteudo conferido,
                        // CP arts. 1 a 5 e CPC arts. 1 a 12. Fora deles, o
                        // Ver no Planalto continua no mesmo lugar.
                        if (_temGrifoPronto)
                          InterruptorGrifoPronto(
                            ativo: _grifoProntoAtivo,
                            aoTocar: _alternarGrifoPronto,
                          )
                        else if (widget.lei.urlPlanalto.isNotEmpty)
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => _copiar(widget.lei.urlPlanalto,
                                'Endereço oficial copiado.'),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(14, 9, 16, 9),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2E3036),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: .12)),
                              ),
                              child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.open_in_new,
                                        size: 16, color: Colors.white),
                                    SizedBox(width: 8),
                                    Text('Ver no Planalto',
                                        style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w400,
                                            color: Colors.white)),
                                  ]),
                            ),
                          ),
                      ]),
                    ),
                    if (!_somenteArtigoHistorico)
                      Container(
                        margin: const EdgeInsets.only(left: 20),
                        height: 44,
                      decoration: const BoxDecoration(
                        color: Color(0xFF2E3036),
                        borderRadius:
                            BorderRadius.horizontal(left: Radius.circular(16)),
                      ),
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.all(4),
                        children: [
                          // Opiniao aplicada em 2026-12-20: cinco
                          // abas, uma pergunta por aba. Artigo e o
                          // texto, Ideia e a frase central, Entenda
                          // junta explicacao, anatomia e palavras,
                          // Exemplo mostra a cena e Pegadinhas
                          // guarda o erro de prova. Diferencas e
                          // Jurisprudencia moram em Funcoes.
                          for (final aba in [
                            'Artigo',
                            'Ideia',
                            'Entenda',
                            'Exemplo',
                            if (_formulaNoLugarPegadinhas)
                              'Fórmula'
                            else
                              'Pegadinhas'
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  // Fora da aba Artigo o rodape sai e a
                                  // canetinha fecha junto, para a folha
                                  // nao ficar travada sem o botao Grifar.
                                  if (aba != 'Artigo' && _modoGrifo) {
                                    _fecharModoGrifo();
                                  }
                                  setState(() => _abaArtigo = aba);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _abaArtigo == aba
                                        ? corPrincipal
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(aba,
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w400,
                                          color: _abaArtigo == aba
                                              ? Colors.white
                                              : corMutedTexto)),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      // Sem rodape nas outras abas, o respiro final
                      // encolhe e sobra tela para o conteudo.
                      padding: EdgeInsets.fromLTRB(
                          folhaColadaNasBordas ? 0 : 20,
                          24,
                          folhaColadaNasBordas ? 0 : 20,
                          abaArtigo == 'Artigo'
                              ? (_somenteArtigoHistorico ? 104 : 140)
                              : 84),
                      child: abaArtigo == 'Artigo'
                          ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (_artigo.titulo.isNotEmpty) ...[
                                      Text(_artigo.titulo.toUpperCase(),
                                          style: const TextStyle(
                                              fontSize: 20,
                                              height: 1.25,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: .4,
                                              color: corPrincipal)),
                                      const SizedBox(height: 14),
                                      Container(
                                        height: 1,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(colors: [
                                            corPrincipal.withValues(alpha: .35),
                                            corPrincipal.withValues(alpha: .08),
                                            Colors.transparent,
                                          ]),
                                        ),
                                      ),
                                      const SizedBox(height: 28),
                                    ],
                                    TextoArtigoVacatio(
                                      texto: _artigo.texto,
                                      rotulo: rotuloArtigoVacatio(_artigo.numero),
                                      fonte: _fonte + 1,
                                      mostrarRedacao: _mostrarRedacao,
                                      // Pronto embaixo, manual da
                                      // pessoa por cima na pintura.
                                      grifos: [
                                        for (final pronto in grifosProntos)
                                          pronto.grifo,
                                        ..._trechosGrifo,
                                      ],
                                      linhaNarrada: _linhaNarrada,
                                      chaveLinhaNarrada: _chaveLinhaNarrada,
                                      destaquesBusca: _destaquesBuscaArtigo,
                                      linhaBuscaAtual: _ocorrenciaBuscaAtual >= 0
                                          ? _ocorrenciasBusca[
                                                  _ocorrenciaBuscaAtual]
                                              .linha
                                          : -1,
                                      chaveLinhaBusca: _chaveLinhaBusca,
                                      modoGrifo: _modoGrifo,
                                      aoTocarPalavra: _aoTocarPalavraGrifo,
                                      corGrifo: _corGrifo,
                                      aoPassarCaneta: _aplicarGrifosCaneta,
                                    ),
                                    if (_anotacao.isNotEmpty) ...[
                                      const SizedBox(height: 24),
                                      Card(
                                        child: ListTile(
                                          leading: const Icon(
                                              Icons.sticky_note_2_outlined,
                                              color: Color(0xFF38BDF8)),
                                          title: const Text('Sua anotação',
                                              style: TextStyle(
                                                  fontWeight: FontWeight.w400)),
                                          subtitle: Text(_anotacao),
                                          onTap: _editarAnotacao,
                                        ),
                                      ),
                                    ],
                                  ])
                          : abaArtigo == 'Fórmula' &&
                                  _formulaNoLugarPegadinhas
                              ? FormulaVadeMecumCp(
                                  formula: formulasVadeMecumCp1a5[
                                      numeroArtigoCp(_artigo.numero)]!,
                                  fonte: _fonte + 1,
                                )
                              : _conteudoEstudo != null
                              ? ConteudoEstudoArtigoView(
                                  conteudo: _conteudoEstudo!,
                                  aba: abaArtigo,
                                  fonte: _fonte + 1,
                                  leiSlug: widget.lei.id,
                                  leiNome: widget.lei.nome,
                                  artigoNumero: _artigo.numero,
                                  ehAdct: _ehAdct,
                                )
                              : ehPilotoCp1a20(
                                      widget.lei.sigla, _artigo.numero) &&
                                  const {
                                    'Ideia',
                                    'Entenda',
                                    'Exemplo',
                                    'Pegadinhas'
                                  }.contains(abaArtigo)
                                  ? ConteudoPilotoCp1a20(
                                      numeroArtigo: _artigo.numero,
                                      aba: abaArtigo,
                                      fonte: _fonte + 1,
                                    )
                                  : AvisoConteudoEstudoArtigo(
                                      aba: abaArtigo,
                                      carregando: _buscandoConteudoEstudo,
                                      fonte: _fonte + 1,
                                    ),
                    ),
                  ],
                ),
              ),
              // Rodape do artigo flutuante igual ao dock do inicio:
              // pilula descolada das bordas e da base, Ouvir central
              // elevado como estava. Ele so aparece na aba Artigo:
              // em Ideia, Entenda, Exemplo e Pegadinhas ele sai
              // encolhendo, para organizar a tela e
              // deixar o conteudo respirar. Voltando para Artigo,
              // ele aparece de novo no mesmo lugar.
              AnimatedSize(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: Alignment.bottomCenter,
                child: abaArtigo == 'Artigo'
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                child: Align(
                  alignment: Alignment.center,
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Container(
                      key: const Key('menu-rodape-artigo'),
                      decoration: BoxDecoration(
                        color: corDock,
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.15)),
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0xBF000000),
                              blurRadius: 40,
                              offset: Offset(0, 14)),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 8),
                child: SafeArea(
                  top: false,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (!_somenteArtigoHistorico) ...[
                        Expanded(
                            child: _botaoBarra('grade',
                                'Funções', _abrirFuncoes)),
                      Expanded(
                          child:
                              _botaoBarra('alvo', 'Praticar', _abrirPraticar)),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: _ouvir,
                          child: SizedBox(
                            width: 76,
                            height: 58,
                            child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  Positioned(
                                    top: -34,
                                    // Ondas sonoras saindo da parte
                                    // vermelha enquanto a narracao
                                    // deste artigo carrega ou toca,
                                    // ordem de Mason em 2026-12-20.
                                    child: ListenableBuilder(
                                      listenable:
                                          PlayerGlobalVacatio.instancia,
                                      builder: (contexto, circulo) {
                                        final tocador =
                                            PlayerGlobalVacatio.instancia;
                                        final faixa = tocador.faixaAtual;
                                        final narrando = faixa != null &&
                                            (faixa.id == _idFaixaNarracao ||
                                                faixa.id == _idFaixaPilula) &&
                                            (tocador.tocando ||
                                                tocador.carregando);
                                        return OndasSonorasNarracao(
                                          ativa: narrando,
                                          cor: corPrincipal,
                                          tamanho: 72,
                                          child: circulo!,
                                        );
                                      },
                                      child: Container(
                                      width: 72,
                                      height: 72,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFFF2E55),
                                      corPrincipal,
                                      Color(0xFFB30F31),
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: const Color(0xFF2E3036), width: 4),
                                  boxShadow: [
                                    BoxShadow(
                                        color:
                                            corPrincipal.withValues(alpha: .45),
                                        blurRadius: 20,
                                        offset: const Offset(0, 6)),
                                  ],
                                ),
                                      child: const Center(
                                          child: IconeLucideArtigoVacatio(
                                              'volume',
                                              tamanho: 32)),
                                      ),
                                    ),
                                  ),
                                  const Positioned(
                                    bottom: 0,
                                    child: Text('Ouvir',
                                        style: TextStyle(
                                            fontSize: 11,
                                            height: 1.1,
                                            fontWeight: FontWeight.w400,
                                            color: corPrincipal)),
                                  ),
                                ]),
                          ),
                        ),
                        ),
                      ],
                      Expanded(
                          child: _botaoBarra('nota',
                              'Anotações', _editarAnotacao)),
                      Expanded(
                          child: _botaoBarra(
                              'pena', 'Grifar', _abrirGrifo,
                              ativo: _modoGrifo ||
                                  _trechosGrifo.isNotEmpty ||
                                  grifosProntos.isNotEmpty ||
                                  _grifos.contains(_artigo.numero),
                              selo: _trechosGrifo.length +
                                  grifosProntos.length)),
                    ],
                  ),
                ),
                    ),
                  ),
                ),
                      )
                    : const SizedBox.shrink(
                        key: Key('rodape-artigo-oculto')),
              ),
            ]),
            // Fechar flutuante na mesma posicao do topo direito,
            // ordem de Mason em 2026-12-20 a partir do print do
            // art. 2 na Entenda: ao scrollar a folha, o botao nao
            // sobe junto com o conteudo. Ele fica fora do ListView,
            // preso no Stack, para a pessoa fechar de onde estiver.
            // O X e branco sobre o circulo vermelho, nunca preto.
            Positioned(
              top: 24,
              right: 16,
              child: Semantics(
                button: true,
                label: 'Fechar artigo',
                child: Material(
                  color: corPrincipal,
                  shape: const CircleBorder(),
                  elevation: 8,
                  shadowColor: corPrincipal.withValues(alpha: .45),
                  child: InkWell(
                    key: const Key('botao-fechar-artigo-flutuante'),
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.pop(context),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.close,
                          color: Colors.white, size: 22),
                    ),
                  ),
                ),
              ),
            ),
            // Botao de fonte flutuante fora do menu de rodape, igual
            // ao real: circulo vermelho a direita, acima do rodape,
            // abrindo mais, tamanho e menos. Voltar ao topo acima dele.
            // Player flutuante da narracao, acima do rodape do artigo.
            Positioned(
              left: 0,
              right: 0,
              // Sem rodape fora da aba Artigo, o player desce.
              bottom: abaArtigo == 'Artigo' ? 104 : 20,
              child: ListenableBuilder(
                listenable: PlayerGlobalVacatio.instancia,
                builder: (context, _) {
                  final faixa = PlayerGlobalVacatio.instancia.faixaAtual;
                  if (_somenteArtigoHistorico ||
                      faixa == null ||
                      (faixa.id != _idFaixaNarracao &&
                          faixa.id != _idFaixaPilula)) {
                    return const SizedBox.shrink();
                  }
                  return MiniplayerGlobalVacatio(
                    // Capsula propria do artigo: ignora a ocultacao
                    // que esconde a global duplicada do overlay.
                    ignorarOcultacaoGlobal: true,
                    aoAbrirFolha: () {
                      final ctx = _chaveLinhaNarrada.currentContext;
                      if (ctx != null) {
                        Scrollable.ensureVisible(ctx,
                            alignment: .32,
                            duration: const Duration(milliseconds: 450),
                            curve: Curves.easeOut);
                      }
                    },
                  );
                },
              ),
            ),
            Positioned(
              right: 16,
              // Sem rodape fora da aba Artigo, a fonte desce junto.
              bottom: (abaArtigo == 'Artigo'
                      ? (!_somenteArtigoHistorico && _linhaNarrada >= 0
                          ? 188
                          : 108)
                      : 24) +
                  // Com a lupa aberta, a barra sobe junto do teclado
                  // para o campo nunca ficar escondido atras dele.
                  (_buscaArtigoAberta
                      ? MediaQuery.viewInsetsOf(context).bottom
                      : 0),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ValueListenableBuilder<bool>(
                      valueListenable: _mostrarVoltarTopo,
                      builder: (context, mostrar, _) => mostrar
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Material(
                                  color: const Color(0xFF2E3036),
                                  shape: CircleBorder(
                                      side: BorderSide(
                                          color: corPrincipalClara
                                              .withValues(alpha: .55))),
                                  elevation: 6,
                                  child: IconButton(
                                    tooltip: 'Voltar ao topo',
                                    onPressed: () =>
                                        _rolagemArtigo.animateTo(0,
                                            duration: const Duration(
                                                milliseconds: 450),
                                            curve: Curves.easeOut),
                                    icon: const Icon(Icons.arrow_upward,
                                        color: corPrincipalClara, size: 20),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                            )
                          : const SizedBox.shrink(),
                    ),
                    // Lupa acima do botao de fonte: abre expandindo
                    // para a esquerda com campo, contagem, anterior,
                    // proxima e fechar. Fechar limpa o destaque.
                    AnimatedSize(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.centerRight,
                      child: _buscaArtigoAberta
                          ? Container(
                              key: const Key('barra-busca-artigo'),
                              width: (MediaQuery.sizeOf(context).width - 32)
                                  .clamp(280.0, 420.0),
                              padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2E3036),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                    color: corPrincipalClara
                                        .withValues(alpha: .55)),
                                boxShadow: const [
                                  BoxShadow(
                                      color: Color(0x66000000),
                                      blurRadius: 18,
                                      offset: Offset(0, 6)),
                                ],
                              ),
                              child: Row(children: [
                                const Icon(Icons.search,
                                    color: corPrincipalClara, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    key: const Key('campo-busca-artigo'),
                                    controller: _controleBuscaArtigo,
                                    focusNode: _focoBuscaArtigo,
                                    autofocus: true,
                                    textInputAction: TextInputAction.search,
                                    onChanged: _buscarNoArtigo,
                                    onSubmitted: (_) =>
                                        _moverOcorrenciaBusca(1),
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 15),
                                    decoration: const InputDecoration(
                                      hintText: 'Buscar neste artigo',
                                      hintStyle:
                                          TextStyle(color: corMutedTexto),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding:
                                          EdgeInsets.symmetric(vertical: 10),
                                    ),
                                  ),
                                ),
                                Text(
                                  _controleBuscaArtigo.text.trim().isEmpty
                                      ? ''
                                      : _ocorrenciasBusca.isEmpty
                                          ? '0'
                                          : '${_ocorrenciaBuscaAtual + 1}/${_ocorrenciasBusca.length}',
                                  key: const Key('contagem-busca-artigo'),
                                  style: const TextStyle(
                                      color: corMutedTexto,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400),
                                ),
                                IconButton(
                                  key: const Key('busca-artigo-anterior'),
                                  tooltip: 'Ocorrência anterior',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: _ocorrenciasBusca.isEmpty
                                      ? null
                                      : () => _moverOcorrenciaBusca(-1),
                                  icon: const Icon(Icons.keyboard_arrow_up,
                                      color: Colors.white, size: 22),
                                ),
                                IconButton(
                                  key: const Key('busca-artigo-proxima'),
                                  tooltip: 'Próxima ocorrência',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: _ocorrenciasBusca.isEmpty
                                      ? null
                                      : () => _moverOcorrenciaBusca(1),
                                  icon: const Icon(Icons.keyboard_arrow_down,
                                      color: Colors.white, size: 22),
                                ),
                                IconButton(
                                  key: const Key('busca-artigo-fechar'),
                                  tooltip: 'Fechar busca',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: _fecharBuscaArtigo,
                                  icon: const Icon(Icons.close,
                                      color: Colors.white, size: 20),
                                ),
                              ]),
                            )
                          : Semantics(
                              button: true,
                              label: 'Buscar palavra neste artigo',
                              child: Material(
                                color: const Color(0xFF2E3036),
                                shape: CircleBorder(
                                    side: BorderSide(
                                        color: corPrincipalClara
                                            .withValues(alpha: .55))),
                                elevation: 6,
                                child: InkWell(
                                  key: const Key('botao-busca-artigo'),
                                  customBorder: const CircleBorder(),
                                  onTap: _abrirBuscaArtigo,
                                  child: const SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: Icon(Icons.search,
                                        color: corPrincipalClara, size: 21),
                                  ),
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(height: 10),
                    if (_mostrarControlesFonte) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E3036),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: .12)),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x66000000),
                                blurRadius: 18,
                                offset: Offset(0, 6)),
                          ],
                        ),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            key: const Key('fonte-mais'),
                            tooltip: 'Aumentar fonte',
                            onPressed: () => _ajustarFonte(1),
                            icon: const Icon(Icons.add,
                                color: Colors.white, size: 20),
                          ),
                          Text('${(_fonte + 1).round()}px',
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white)),
                          IconButton(
                            key: const Key('fonte-menos'),
                            tooltip: 'Diminuir fonte',
                            onPressed: () => _ajustarFonte(-1),
                            icon: const Icon(Icons.remove,
                                color: Colors.white, size: 20),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Semantics(
                      button: true,
                      label: 'Aumentar a fonte do texto',
                      child: Material(
                        color: corPrincipal,
                        shape: const CircleBorder(),
                        elevation: 8,
                        shadowColor: corPrincipal.withValues(alpha: .5),
                        child: InkWell(
                          key: const Key('botao-fonte-artigo'),
                          customBorder: const CircleBorder(),
                          onTap: () => setState(() =>
                              _mostrarControlesFonte = !_mostrarControlesFonte),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: Text('T',
                                  style: TextStyle(
                                      fontFamily: 'PlayfairDisplay',
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ]),
            ),
            if (_modoGrifo && abaArtigo == 'Artigo')
              Positioned(
                left: 12,
                right: 12,
                bottom: 104,
                child: Material(
                  color: const Color(0xFF2E3036),
                  elevation: 12,
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                          color: const Color(0xFFF59E0B)
                              .withValues(alpha: .55)),
                    ),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Icon(
                                _modoVozGrifo
                                    ? Icons.mic
                                    : Icons.highlight_outlined,
                                color: const Color(0xFFF59E0B),
                                size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _pendentesVozGrifo.isNotEmpty
                                    ? 'Entendi o trecho. Escolha a cor.'
                                    : _modoVozGrifo
                                        ? (_ouvindoGrifo
                                            ? 'Ouvindo... fale o trecho e a cor.'
                                            : 'Toque no microfone e fale o trecho.')
                                        : 'Canetinha ativa: passe o dedo sobre o trecho. Toque num grifo para anotar. Feche para rolar.',
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w400),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Fechar grifo',
                              onPressed: _fecharModoGrifo,
                              icon: const Icon(Icons.close, size: 20),
                            ),
                          ]),
                          if (_ouvindoGrifo)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: MedidorNivelVoz(
                                  cor: Color(0xFFF59E0B),
                                  rotulo: 'Ouvindo o grifo por voz'),
                            ),
                          if (_transcricaoGrifo.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text('"${_transcricaoGrifo}"',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: corMutedTexto, fontSize: 13)),
                            ),
                          Row(children: [
                            for (final e in GrifoTrechoVacatio.cores.entries)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: InkWell(
                                  key: Key('grifo-cor-${e.key}'),
                                  customBorder: const CircleBorder(),
                                  onTap: () {
                                    setState(() {
                                      _corGrifo = e.key;
                                      _corVozEscolhida = true;
                                    });
                                    if (_pendentesVozGrifo.isNotEmpty) {
                                      final pendentes = _pendentesVozGrifo;
                                      setState(
                                          () => _pendentesVozGrifo = const []);
                                      _aplicarGrifosVoz(pendentes, e.key);
                                    } else if (_selecaoGrifo != null &&
                                        !_modoVozGrifo) {
                                      _aplicarGrifo(e.key);
                                    }
                                  },
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                        color:
                                            e.value.withValues(alpha: .95),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: _corGrifo == e.key
                                                ? Colors.white
                                                : Colors.white
                                                    .withValues(alpha: .35),
                                            width: _corGrifo == e.key ? 3 : 1)),
                                    child: _corGrifo == e.key
                                        ? const Icon(Icons.check,
                                            size: 18,
                                            color: Color(0xFF1C1917))
                                        : null,
                                  ),
                                ),
                              ),
                            const Spacer(),
                            IconButton(
                              tooltip: _ouvindoGrifo
                                  ? 'Parar de ouvir'
                                  : 'Grifar por voz',
                              onPressed: _alternarVozGrifo,
                              icon: Icon(
                                  _ouvindoGrifo
                                      ? Icons.stop_circle
                                      : Icons.mic,
                                  color: _ouvindoGrifo
                                      ? const Color(0xFFEF4444)
                                      : const Color(0xFFF59E0B)),
                            ),
                            if (_trechosGrifo.isNotEmpty)
                              IconButton(
                                tooltip: 'Apagar grifos',
                                onPressed: _abrirGrifo,
                                icon: const Icon(Icons.delete_outline,
                                    color: Color(0xFFF87171)),
                              ),
                          ]),
                        ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _botaoBarra(String icone, String rotulo, VoidCallback aoTocar,
          {bool ativo = false, int selo = 0}) =>
      InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(clipBehavior: Clip.none, children: [
              IconeLucideArtigoVacatio(icone,
                  tamanho: 28,
                  cor: ativo
                      ? corPrincipal
                      : Colors.white.withValues(alpha: .92)),
              // Numero flutuante no Grifar, correcao de Mason em
              // 2026-12-20: a quantidade de grifos do artigo fica
              // aqui, como se a pessoa tivesse feito, sem painel
              // embaixo do texto.
              if (selo > 0)
                Positioned(
                  top: -7,
                  right: -11,
                  child: Container(
                    key: const Key('selo-grifar-quantidade'),
                    constraints:
                        const BoxConstraints(minWidth: 19, minHeight: 19),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE68A),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                          color: const Color(0xFF2E3036), width: 2),
                    ),
                    child: Text('$selo',
                        style: const TextStyle(
                            fontSize: 10.5,
                            height: 1,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF3A2E05))),
                  ),
                ),
            ]),
            const SizedBox(height: 6),
            Text(rotulo,
                maxLines: 1,
                style: TextStyle(
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: FontWeight.w400,
                    color: ativo
                        ? corPrincipal
                        : Colors.white.withValues(alpha: .86))),
          ]),
        ),
      );
}

class TelaAulaArtigo extends StatefulWidget {
  const TelaAulaArtigo({super.key, required this.lei, required this.artigo});
  final Lei lei;
  final Artigo artigo;
  @override
  State<TelaAulaArtigo> createState() => _TelaAulaArtigoState();
}

class _TelaAulaArtigoState extends State<TelaAulaArtigo> {
  Pilula? get _pilula {
    if (widget.lei.sigla != 'CP') return null;
    for (final p in pilulasPenal) {
      if (p.artigo == widget.artigo.numero) return p;
    }
    return null;
  }

  Widget _bloco(String titulo, String texto, IconData icone) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icone, color: corPrincipal, size: 22),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(titulo,
                      style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 17,
                          fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 10),
            SelectableText(texto,
                style: const TextStyle(fontSize: 17, height: 1.55)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final pilula = _pilula;
    return Scaffold(
      appBar:
          AppBar(
            leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
            leading: Navigator.canPop(context)
                ? leadingBotaoVoltarEstudos(
                    onPressed: () => Navigator.maybePop(context))
                : null,title: Text('${widget.lei.nome} · ${widget.artigo.numero}')),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  shadeVacatio(widget.lei.cor, -.15),
                  shadeVacatio(widget.lei.cor, -.62),
                ],
              ),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.artigo.numero,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: .85),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1)),
              const SizedBox(height: 8),
              Text(
                  widget.artigo.titulo.isEmpty
                      ? widget.lei.nome
                      : widget.artigo.titulo,
                  style: const TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontStyle: FontStyle.italic,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 8),
              Text('Aula do artigo, um exemplo só e artigo na íntegra.',
                  style: TextStyle(color: Colors.white.withValues(alpha: .9))),
              if (pilula != null) ...[
                const SizedBox(height: 18),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: corPrincipal),
                  onPressed: () => abrirPlayerAudioVacatio(
                    context,
                    FaixaAudioVacatio(
                      titulo: '${pilula.artigo} · ${pilula.titulo}',
                      subtitulo: 'Pílula do artigo · ${widget.lei.nome}',
                      url: pilula.audio,
                      cor: corPrincipal,
                      pergunta: pilula.pergunta,
                      resposta: pilula.resposta,
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Escutar pílula do artigo'),
                ),
              ],
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
                margemSeguranca, 16, margemSeguranca, 32),
            child: Column(children: [
              _bloco(
                  'O que este artigo quer dizer?',
                  pilula?.pergunta ??
                      'Leia o texto da lei e veja, em linguagem simples, o que ele manda, proíbe ou permite.',
                  Icons.help_outline),
              const SizedBox(height: 14),
              _bloco('Artigo na íntegra', widget.artigo.texto,
                  Icons.menu_book_outlined),
              const SizedBox(height: 14),
              _bloco(
                  'Explicando para leigo',
                  pilula?.resposta ??
                      'A regra está no texto acima. Guarde quem é atingido, qual conduta importa e qual consequência a lei prevê.',
                  Icons.lightbulb_outline),
              const SizedBox(height: 14),
              _bloco(
                  'Recapitulando',
                  '${widget.artigo.numero} do ${widget.lei.nome}: ${widget.artigo.titulo.isEmpty ? widget.artigo.texto : widget.artigo.titulo}. Volte ao texto sempre que bater a dúvida.',
                  Icons.check_circle_outline),
            ]),
          ),
        ],
      ),
    );
  }
}

/// Registro das rotas do aluno do Vacatio real, auditadas em App.tsx.
