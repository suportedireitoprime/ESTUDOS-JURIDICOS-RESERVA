// Parte de resumos.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar resumos.dart.

part of 'resumos.dart';

/// Tela de Resumos: areas, depois temas da area com folha de
/// subtemas e leitor, na mesma ordem de navegacao do real.
class TelaResumosJuridicos extends StatefulWidget {
  const TelaResumosJuridicos({
    super.key,
    this.onVoltar,
    this.carregarAreas,
    this.carregarTemas,
    this.carregarSubtemas,
    this.carregarMetodologias,
    this.carregarConteudoR2,
    this.metodoInicial,
    this.onAbrirLegislacao,
    this.onVerTodaLegislacao,
    this.contagensLegislacao = const {},
    this.leiSlugInicial,
    this.artigoInicial,
    this.leiNomeInicial,
    this.materiaInicial,
    this.termoInicial = '',
  });
  final VoidCallback? onVoltar;

  /// Funcao separada do carrossel Resumos, ordem de Mason em
  /// 2026-12-23: conceitos, cornell, feynman, sq3r, comparativas,
  /// fluxograma. O painel mostra o metodo e o leitor
  /// ja abre nele.
  final String? metodoInicial;
  final CarregadorAreasResumo? carregarAreas;
  final CarregadorTemasResumo? carregarTemas;
  final CarregadorSubtemasResumo? carregarSubtemas;
  final CarregadorMetodologiasResumo? carregarMetodologias;
  final CarregadorConteudoResumoR2? carregarConteudoR2;

  /// Explorar Catalogo de legislacao abaixo do carrossel de
  /// areas, igual aos Mapas Mentais, ordem de Mason em
  /// 2026-12-23: categorias de legislacao com contagem real e
  /// toque abrindo a categoria real no Vade Mecum, Sumulas na
  /// Jurisprudencia. Quem abre a tela liga o destino, para
  /// Resumos nao importar o main e criar ciclo novo.
  final void Function(String categoria)? onAbrirLegislacao;
  final VoidCallback? onVerTodaLegislacao;
  final Map<String, int> contagensLegislacao;
  final String? leiSlugInicial;
  final int? artigoInicial;
  final String? leiNomeInicial;
  final String? materiaInicial;
  final String termoInicial;

  @override
  State<TelaResumosJuridicos> createState() => _TelaResumosJuridicosState();
}

class _TelaResumosJuridicosState extends State<TelaResumosJuridicos> {
  static const _kCacheAreas = 'resumos_areas_cache_v1';
  static String _kCacheTemas(String area) => 'resumos_temas_cache_v1:$area';
  static String _kCacheSubtemas(String area, String tema) =>
      'resumos_subtemas_cache_v1:$area::$tema';

  List<AreaResumo> _areas = const [];
  List<TemaResumo> _temas = const [];
  List<AreaCatalogoPrime> _catalogo = const [];
  List<Map<String, dynamic>> _favoritos = const [];
  List<Map<String, dynamic>> _recentes = const [];
  List<ResultadoBuscaCatalogoPrime> _resultadosBusca = const [];
  Set<String> _favoritosConta = const {};
  String? _areaAberta;
  bool _carregando = true;
  bool _buscando = false;
  bool _abrindoResumo = false;
  bool _atlasTentouAbrir = false;
  String? _avisoAtlas;
  bool _erro = false;
  bool _avisoCache = false;
  String _busca = '';
  final _buscaController = TextEditingController();
  Timer? _timerBusca;

  // Campos novos em tela que pode ja estar aberta no preview:
  // nascem preguiçosos no getter, nunca no inicializador.
  ScrollController? _rolagemAreasCache;
  ScrollController get _rolagemAreas =>
      _rolagemAreasCache ??= ScrollController();
  FocusNode? _focoBuscaCache;
  FocusNode get _focoBusca => _focoBuscaCache ??= FocusNode();
  // Regra 647: busca da lista de temas com foco proprio.
  // Reusar o foco do painel ao trocar de layout na mesma
  // tela fazia o campo focado mudar de lugar na arvore,
  // mesmo risco do erro ancestor da regra 643.
  FocusNode? _focoBuscaTemasCache;
  FocusNode get _focoBuscaTemas => _focoBuscaTemasCache ??= FocusNode();
  // Filtro da lista aberta no padrao das Pilulas, Todos,
  // Concluidos e Favoritos. Preguicoso igual aos campos acima,
  // para a tela ja aberta no preview nao quebrar no hot reload.
  // Categoria do piloto Feynman regra 645, preguicosa igual aos
  // campos acima para a tela aberta no preview nao quebrar.
  String? _categoriaFeynmanCache;
  String get _categoriaFeynman => _categoriaFeynmanCache ??= 'materias';
  set _categoriaFeynman(String valor) => _categoriaFeynmanCache = valor;
  bool get _ehFeynman =>
      metodoCanonicoResumo(widget.metodoInicial) == 'feynman';
  String? _filtroTemasCache;
  String get _filtroTemas => _filtroTemasCache ??= 'todos';
  set _filtroTemas(String valor) => _filtroTemasCache = valor;

  // Progresso so deste metodo, servico generico da estrutura.
  Map<String, ProgressoEstruturaEstudos>? _progressoMetodoCache;
  Map<String, ProgressoEstruturaEstudos> get _progressoMetodo =>
      _progressoMetodoCache ??= const {};
  set _progressoMetodo(Map<String, ProgressoEstruturaEstudos> valor) =>
      _progressoMetodoCache = valor;
  // Regra 705: contagens do progresso prontas uma vez por
  // identidade do mapa. Antes cada card de tema varria o
  // progresso inteiro e decodificava cada chave de novo, ate
  // cerca de 327 mil decodificacoes num build da lista.
  Object? _fonteContagensProgresso;
  Map<String, int> _concluidosPorAreaCache = const {};
  Map<String, int> _concluidosPorTemaCache = const {};
  Map<String, int> _favoritosPorTemaCache = const {};
  Set<String> _idsConcluidosCache = const {};
  int? _limiteResultadosBuscaCache;
  int get _limiteResultadosBusca => _limiteResultadosBuscaCache ??= 30;
  set _limiteResultadosBusca(int valor) =>
      _limiteResultadosBuscaCache = valor;
  Future<List<Map<String, dynamic>>>? _emAltaFuturoCache;
  String get _funcaoMetodo => funcaoEstruturaResumo(widget.metodoInicial);
  bool get _ehConceituais =>
      metodoCanonicoResumo(widget.metodoInicial) == 'conceituais';

  List<Map<String, dynamic>> get _recentesDoMetodo => [
        for (final ref in _recentes)
          if (_txt(ref['metodo']).isEmpty
              ? _ehConceituais
              : metodoCanonicoResumo(_txt(ref['metodo'])) ==
                  metodoCanonicoResumo(widget.metodoInicial))
            ref,
      ];

  int get _totalResumos => _areas.fold(0, (total, a) => total + a.total);
  int get _totalTemas => _catalogo.fold(0, (total, a) => total + a.temas.length);

  @override
  void initState() {
    super.initState();
    if (widget.artigoInicial != null) {
      _busca = _buscaAtlas;
      _buscaController.text = _busca;
    }
    _carregarAreas();
    _carregarCatalogoEPrefs();
  }

  @override
  void dispose() {
    _timerBusca?.cancel();
    _buscaController.dispose();
    _rolagemAreasCache?.dispose();
    _focoBuscaCache?.dispose();
    _focoBuscaTemasCache?.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _lerRefs(String chave) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(chave);
      if (bruto == null || bruto.isEmpty) return const [];
      return (jsonDecode(bruto) as List)
          .whereType<Map>()
          .map((item) => item.cast<String, dynamic>())
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _carregarCatalogoEPrefs() async {
    // Reserva primeiro, igual no celular e no desktop: favoritos da
    // conta ou preferencias lentas nao podem segurar materias e
    // topicos que ja estao embutidos no aplicativo.
    final catalogoFuturo = carregarCatalogoResumosPrime()
        .catchError((_) => const <AreaCatalogoPrime>[]);
    final favoritosFuturo = _lerRefs('resumos:favoritos');
    final recentesFuturo = _lerRefs('resumos:recentes');
    final favoritosContaFuturo =
        lerFavoritosConta('resumos').catchError((_) => const <String>{});
    final catalogo = await catalogoFuturo;
    if (!mounted) return;
    setState(() {
      _catalogo = catalogo;
      if (_areas.isEmpty && widget.carregarAreas == null && catalogo.isNotEmpty) {
        _areas = [
          for (final area in catalogo)
            AreaResumo(area: area.area, total: area.total),
        ];
        _carregando = false;
        _erro = false;
        _avisoCache = true;
      }
    });
    final favoritos = await favoritosFuturo;
    final recentes = await recentesFuturo;
    final favoritosConta = await favoritosContaFuturo;
    final progresso =
        await ServicoEstruturaProgressoEstudos.ler(_funcaoMetodo);
    if (!mounted) return;
    setState(() {
      _favoritos = favoritos;
      _recentes = recentes;
      _favoritosConta = favoritosConta;
      _progressoMetodo = progresso;
    });
    if (widget.artigoInicial != null) {
      await _tentarAbrirResumoAtlas();
    } else if (_busca.trim().isNotEmpty) {
      _executarBusca(_busca);
    }
  }

  Future<void> _recarregarPrefs() async {
    final favoritos = await _lerRefs('resumos:favoritos');
    final recentes = await _lerRefs('resumos:recentes');
    final favoritosConta = await lerFavoritosConta('resumos');
    final progresso =
        await ServicoEstruturaProgressoEstudos.ler(_funcaoMetodo);
    if (!mounted) return;
    setState(() {
      _favoritos = favoritos;
      _recentes = recentes;
      _favoritosConta = favoritosConta;
      _progressoMetodo = progresso;
    });
  }

  /// Concluidos e favoritos so deste metodo, pela estrutura
  /// generica, contados uma vez por identidade do progresso:
  /// area, area mais tema e ids concluidos prontos em mapas,
  /// card nenhum varre nem decodifica o progresso de novo.
  /// A deduplicacao por id do resumo e a mesma de antes.
  void _garantirContagensProgresso() {
    final fonte = _progressoMetodo;
    if (identical(_fonteContagensProgresso, fonte)) return;
    final concluidosArea = <String, Set<String>>{};
    final concluidosTema = <String, Set<String>>{};
    final favoritosTema = <String, Set<String>>{};
    final idsConcluidos = <String>{};
    for (final entrada in fonte.entries) {
      final progresso = entrada.value;
      if (!progresso.concluida && !progresso.favorito) continue;
      final resumo = resumoDaChaveEstruturaResumo(entrada.key);
      if (resumo == null) continue;
      final identidade =
          resumo.id.isEmpty ? chaveEstruturaResumo(resumo) : resumo.id;
      final area = normalizarCatalogoPrime(resumo.area);
      final tema = '$area\u0000${normalizarCatalogoPrime(resumo.tema)}';
      if (progresso.concluida) {
        (concluidosArea[area] ??= <String>{}).add(identidade);
        (concluidosTema[tema] ??= <String>{}).add(identidade);
        if (resumo.id.isNotEmpty) idsConcluidos.add(resumo.id);
      }
      if (progresso.favorito) {
        (favoritosTema[tema] ??= <String>{}).add(identidade);
      }
    }
    _fonteContagensProgresso = fonte;
    _concluidosPorAreaCache = {
      for (final e in concluidosArea.entries) e.key: e.value.length,
    };
    _concluidosPorTemaCache = {
      for (final e in concluidosTema.entries) e.key: e.value.length,
    };
    _favoritosPorTemaCache = {
      for (final e in favoritosTema.entries) e.key: e.value.length,
    };
    _idsConcluidosCache = idsConcluidos;
  }

  int _favoritosNoTema(String area, String tema) {
    _garantirContagensProgresso();
    final chave =
        '${normalizarCatalogoPrime(area)}\u0000${normalizarCatalogoPrime(tema)}';
    return _favoritosPorTemaCache[chave] ?? 0;
  }

  int _concluidosNaArea(String area) {
    _garantirContagensProgresso();
    return _concluidosPorAreaCache[normalizarCatalogoPrime(area)] ?? 0;
  }

  int _concluidosNoTema(String area, String tema) {
    _garantirContagensProgresso();
    final chave =
        '${normalizarCatalogoPrime(area)}\u0000${normalizarCatalogoPrime(tema)}';
    return _concluidosPorTemaCache[chave] ?? 0;
  }

  Future<List<T>?> _lerCache<T>(
      String chave, T Function(Map<String, dynamic>) deJson) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(chave);
      if (bruto == null || bruto.isEmpty) return null;
      final lista = (jsonDecode(bruto) as List)
          .cast<Map<String, dynamic>>()
          .map(deJson)
          .toList();
      return lista.isEmpty ? null : lista;
    } catch (_) {
      return null;
    }
  }

  Future<void> _guardarCache(
      String chave, List<Map<String, dynamic>> linhas) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(chave, jsonEncode(linhas));
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'resumos'); }
  }


  String get _buscaAtlas => [
        widget.leiNomeInicial,
        if (widget.artigoInicial != null) 'artigo ${widget.artigoInicial}',
        widget.materiaInicial,
        widget.termoInicial,
      ].where((e) => e != null && e.trim().isNotEmpty).join(' ');

  bool _resultadoResumoExatoAtlas(ResultadoBuscaCatalogoPrime r) {
    final artigo = widget.artigoInicial;
    if (artigo == null) return false;
    final texto = normalizarCatalogoPrime(
      '${r.area} ${r.tema ?? ''} ${r.subtema ?? ''} ${r.titulo}',
    );
    final artigoOk = RegExp('(?:art\\.?|artigo)\\s*$artigo(?![0-9])')
        .hasMatch(texto);
    if (!artigoOk) return false;
    final lei = normalizarCatalogoPrime(widget.leiNomeInicial ?? '');
    final materia = normalizarCatalogoPrime(widget.materiaInicial ?? '');
    return (lei.isNotEmpty && texto.contains(lei)) ||
        (materia.isNotEmpty && texto.contains(materia)) ||
        texto.contains(normalizarCatalogoPrime(widget.leiSlugInicial ?? ''));
  }

  /// Atlas, regra 588: Resumo procura a lei e o artigo reais.
  /// Só abre direto se o resultado citar o artigo exato. Sem
  /// resumo exato, mostra a contagem relacionada e o vazio
  /// honesto, sem abrir resumo genérico fingindo ser do artigo.
  Future<void> _tentarAbrirResumoAtlas() async {
    if (_atlasTentouAbrir || widget.artigoInicial == null) return;
    _atlasTentouAbrir = true;
    await _executarBusca(_buscaAtlas);
    if (!mounted) return;
    final exatos = _resultadosBusca.where(_resultadoResumoExatoAtlas).toList();
    if (exatos.isNotEmpty) {
      await _abrirResultadoBusca(exatos.first);
      return;
    }
    setState(() {
      _avisoAtlas =
          '0 resumos exatos do artigo ${widget.artigoInicial} de ${widget.leiNomeInicial ?? widget.leiSlugInicial}. '
          '${_resultadosBusca.length} resultado${_resultadosBusca.length == 1 ? '' : 's'} relacionado${_resultadosBusca.length == 1 ? '' : 's'} abaixo.';
    });
  }

  Future<void> _carregarAreas() async {
    final cache = await _lerCache(_kCacheAreas, AreaResumo.deJson);
    if (!mounted) return;
    if (cache != null) {
      setState(() {
        _areas = cache;
        _carregando = false;
      });
    }
    try {
      final areas = await (widget.carregarAreas ?? carregarAreasResumos)();
      if (!mounted) return;
      if (areas.isEmpty) throw StateError('Base de resumos vazia.');
      setState(() {
        _areas = areas;
        _carregando = false;
        _erro = false;
        _avisoCache = false;
      });
      await _guardarCache(
          _kCacheAreas, areas.map((a) => a.toJson()).toList());
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = _areas.isEmpty;
        _avisoCache = _areas.isNotEmpty;
      });
    }
  }

  Future<void> _abrirArea(String area) async {
    // Pre-busca da materia completa: ao tocar no topico, o Markdown
    // ja esta em memoria e o leitor abre sem espera perceptivel.
    if (widget.carregarConteudoR2 == null) {
      unawaited(carregarMateriaResumosR2(area));
    }
    _buscaController.clear();
    _focoBuscaCache?.unfocus();
    setState(() {
      _areaAberta = area;
      _temas = const [];
      _busca = '';
      _filtroTemas = 'todos';
      _carregando = true;
      _erro = false;
      _avisoCache = false;
    });
    final cache = await _lerCache(_kCacheTemas(area), TemaResumo.deJson);
    if (!mounted || _areaAberta != area) return;
    final reserva = widget.carregarTemas == null
        ? areaCatalogoPrime(_catalogo, area)
        : null;
    if (cache != null || reserva != null) {
      setState(() {
        _temas = cache ??
            [
              for (final tema in reserva!.temas)
                TemaResumo(tema: tema.tema, total: tema.total),
            ];
        _carregando = false;
        _avisoCache = cache == null;
      });
    }
    try {
      final temas =
          await (widget.carregarTemas ?? carregarTemasResumos)(area);
      if (!mounted || _areaAberta != area) return;
      if (temas.isEmpty) throw StateError('Temas vazios.');
      setState(() {
        _temas = temas;
        _carregando = false;
        _erro = false;
        _avisoCache = false;
      });
      await _guardarCache(
          _kCacheTemas(area), temas.map((t) => t.toJson()).toList());
    } catch (_) {
      if (!mounted || _areaAberta != area) return;
      setState(() {
        _carregando = false;
        _erro = _temas.isEmpty;
        _avisoCache = _temas.isNotEmpty;
      });
    }
  }

  void _fecharArea() {
    _buscaController.clear();
    _focoBuscaTemasCache?.unfocus();
    setState(() {
      _areaAberta = null;
      _busca = '';
      _filtroTemas = 'todos';
      _resultadosBusca = const [];
      _erro = false;
      _avisoCache = false;
      _carregando = false;
    });
  }

  void _aoBuscar(String valor) {
    _limiteResultadosBusca = 30;
    setState(() => _busca = valor);
    _timerBusca?.cancel();
    if (_areaAberta != null) return;
    if (valor.trim().isEmpty) {
      setState(() {
        _resultadosBusca = const [];
        _buscando = false;
      });
      return;
    }
    setState(() => _buscando = true);
    _timerBusca = Timer(const Duration(milliseconds: 280), () {
      _executarBusca(valor);
    });
  }

  Future<void> _executarBusca(String valor) async {
    final catalogo = buscarCatalogoResumosPrime(_catalogo, valor);
    final alvo = normalizarCatalogoPrime(valor);
    final areas = <ResultadoBuscaCatalogoPrime>[
      for (final area in _areas)
        if (normalizarCatalogoPrime(area.area).contains(alvo) &&
            !catalogo.any((r) =>
                r.tema == null &&
                r.subtema == null &&
                normalizarCatalogoPrime(r.area) ==
                    normalizarCatalogoPrime(area.area)))
          ResultadoBuscaCatalogoPrime(area: area.area, total: area.total),
    ];
    final locais = [...areas, ...catalogo];
    if (mounted && _busca == valor) {
      setState(() {
        _resultadosBusca = locais;
        _buscando = false;
      });
    }
    try {
      final banco = await buscarResumosBanco(valor);
      if (!mounted || _busca != valor || banco.isEmpty) return;
      final vistos = <String>{
        for (final r in locais)
          '${normalizarCatalogoPrime(r.area)}|${normalizarCatalogoPrime(r.tema ?? '')}|${normalizarCatalogoPrime(r.subtema ?? '')}',
      };
      final extras = <ResultadoBuscaCatalogoPrime>[];
      for (final resumo in banco) {
        final chave =
            '${normalizarCatalogoPrime(resumo.area)}|${normalizarCatalogoPrime(resumo.tema)}|${normalizarCatalogoPrime(resumo.subtema ?? '')}';
        if (vistos.add(chave)) {
          extras.add(ResultadoBuscaCatalogoPrime(
            area: resumo.area,
            tema: resumo.tema,
            subtema: resumo.subtema,
            id: resumo.id,
            total: 1,
          ));
        }
      }
      setState(() => _resultadosBusca = [...locais, ...extras].take(100).toList());
    } catch (_) {
      // Reserva local continua visível sem chave ou sem rede.
    }
  }


  Future<void> _abrirTema(String tema, {String? areaInformada}) async {
    final area = areaInformada ?? _areaAberta;
    if (area == null) return;
    final escolhido = await showModalBottomSheet<ResumoJuridico>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FolhaSubtemas(
        area: area,
        tema: tema,
        metodo: widget.metodoInicial,
        carregar: () async {
          try {
            final lista = await (widget.carregarSubtemas ??
                carregarSubtemasResumos)(area, tema);
            if (lista.isEmpty) throw StateError('Subtemas vazios.');
            await _guardarCache(_kCacheSubtemas(area, tema),
                lista.map((r) => r.toJson()).toList());
            return lista;
          } catch (_) {
            final cache = await _lerCache(
                _kCacheSubtemas(area, tema), ResumoJuridico.deLinha);
            if (cache != null) return cache;
            final reserva = widget.carregarSubtemas == null
                ? temaCatalogoPrime(_catalogo, area, tema)
                : null;
            if (reserva != null) {
              return [
                for (var i = 0; i < reserva.subtemas.length; i++)
                  ResumoJuridico(
                    id: reserva.subtemas[i].id,
                    area: area,
                    tema: tema,
                    subtema: reserva.subtemas[i].subtema,
                    ordemSubtema:
                        int.tryParse(reserva.subtemas[i].ordem) ?? i + 1,
                  ),
              ];
            }
            rethrow;
          }
        },
      ),
    );
    if (escolhido == null || !mounted) return;
    // A folha generica ja registrou a abertura deste metodo.
    await _abrirResumo(escolhido, registrarAberturaEstrutura: false);
  }

  Future<ResumoJuridico> _completarResumo(ResumoJuridico resumo) async {
    if (resumo.markdown != null && resumo.markdown!.trim().isNotEmpty) {
      return resumo;
    }
    // Fonte oficial primeiro: arquivo completo da materia no R2,
    // igual ao APP.PRIME. A tabela resumos_juridicos do Supabase
    // Estudos ainda nao existe, entao ela e so reserva.
    try {
      final carregador = widget.carregarConteudoR2;
      final conteudo = carregador != null
          ? await carregador(
              area: resumo.area,
              tema: resumo.tema,
              id: resumo.id,
              subtema: resumo.subtema,
            )
          : widget.carregarSubtemas == null
              ? await carregarConteudoResumoR2(
                  area: resumo.area,
                  tema: resumo.tema,
                  id: resumo.id,
                  subtema: resumo.subtema,
                )
              : null;
      if (conteudo != null && conteudo.temMarkdown) {
        return ResumoJuridico(
          id: resumo.id.isEmpty ? conteudo.id : resumo.id,
          area: resumo.area,
          tema: resumo.tema,
          subtema: resumo.subtema ?? conteudo.subtema,
          ordemSubtema: resumo.ordemSubtema ?? int.tryParse(conteudo.ordem),
          markdown: conteudo.markdown,
          exemplos: conteudo.exemplos ?? resumo.exemplos,
          termos: conteudo.termos ?? resumo.termos,
          audioUrl: conteudo.audioUrl ?? resumo.audioUrl,
          imageUrl: conteudo.imageUrl ?? resumo.imageUrl,
        );
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'resumos'); }
    if (widget.carregarSubtemas == null) {
      try {
        final doBanco = await carregarResumoCompleto(
          id: resumo.id,
          area: resumo.area,
          tema: resumo.tema,
          subtema: resumo.subtema ?? '',
        );
        if (doBanco != null &&
            doBanco.markdown != null &&
            doBanco.markdown!.trim().isNotEmpty) {
          return doBanco;
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'resumos'); }
    }
    return resumo;
  }

  Future<void> _abrirResumo(ResumoJuridico resumo,
      {bool registrarAberturaEstrutura = true}) async {
    if (_abrindoResumo) return;
    _abrindoResumo = true;
    var carregandoAberto = false;
    try {
      var completo = resumo;
      if (resumo.markdown == null || resumo.markdown!.trim().isEmpty) {
        // Retorno imediato ao toque: antes a folha fechava, a pessoa
        // esperava sem sinal e recebia so um aviso escondido.
        carregandoAberto = true;
        unawaited(showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => _DialogoCarregandoResumo(resumo: resumo),
        ));
        completo = await _completarResumo(resumo);
        if (mounted && carregandoAberto) {
          Navigator.of(context, rootNavigator: true).pop();
          carregandoAberto = false;
        }
      }
      if (!mounted) return;
      if (completo.markdown == null || completo.markdown!.trim().isEmpty) {
        final tentarDeNovo = await showDialog<bool>(
          context: context,
          builder: (_) => _DialogoErroResumo(resumo: resumo),
        );
        if (tentarDeNovo == true && mounted) {
          _abrindoResumo = false;
          await _abrirResumo(resumo,
              registrarAberturaEstrutura: registrarAberturaEstrutura);
        }
        return;
      }
      await _abrirLeitor(completo,
          registrarAberturaEstrutura: registrarAberturaEstrutura);
      await _recarregarPrefs();
    } finally {
      if (carregandoAberto && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      _abrindoResumo = false;
    }
  } 

  Future<void> _abrirReferencia(Map<String, dynamic> ref) async {
    final resumo = ResumoJuridico(
      id: _txt(ref['id']),
      area: _txt(ref['area']),
      tema: _txt(ref['tema']),
      subtema: _txt(ref['subtema']).isEmpty ? null : _txt(ref['subtema']),
    );
    if (resumo.area.isEmpty) return;
    if (resumo.tema.isEmpty) {
      await _abrirArea(resumo.area);
      return;
    }
    await _abrirResumo(resumo);
  }

  Future<void> _abrirResultadoBusca(ResultadoBuscaCatalogoPrime resultado) async {
    if (resultado.subtema != null && resultado.tema != null) {
      await _abrirResumo(ResumoJuridico(
        id: resultado.id,
        area: resultado.area,
        tema: resultado.tema!,
        subtema: resultado.subtema,
      ));
    } else if (resultado.tema != null) {
      await _abrirTema(resultado.tema!, areaInformada: resultado.area);
    } else {
      await _abrirArea(resultado.area);
    }
  }

  Future<void> _abrirLeitor(ResumoJuridico resumo,
      {bool registrarAberturaEstrutura = true}) async {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Fechar resumo',
      barrierColor: Colors.black.withValues(alpha: 0.8),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (contexto, _, __) => Align(
        alignment: desktop ? Alignment.center : Alignment.bottomCenter,
        child: LeitorResumoJuridico(
          resumo: resumo,
          metodoInicial: widget.metodoInicial,
          registrarAberturaEstrutura: registrarAberturaEstrutura,
          carregarMetodologias: widget.carregarMetodologias,
          onFechar: () => Navigator.of(contexto).pop(),
        ),
      ),
      transitionBuilder: (_, animacao, __, filho) => SlideTransition(
        position: Tween<Offset>(
                begin: const Offset(0, 1), end: Offset.zero)
            .animate(CurvedAnimation(
                parent: animacao, curve: const Cubic(0.32, 0.72, 0, 1))),
        child: filho,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final area = _areaAberta;
    return Container(
      color: _fundo,
      child: area == null ? _telaAreas(context) : _telaTemas(context, area),
    );
  }

  (String, String, String) _tituloPainelMetodo() =>
      switch (widget.metodoInicial) {
        'cornell' => (
            'Método',
            'Cornell',
            'Perguntas, anotações e síntese para revisar.'
          ),
        'feynman' => (
            'Método',
            'Feynman',
            'Explique simples e descubra as lacunas.'
          ),
        'sq3r' => (
            'Método',
            'SQ3R',
            'Explore, pergunte, leia, recite e revise.'
          ),
        'comparativas' => (
            'Tabelas',
            'Comparativas',
            'Compare lado a lado sem confundir.'
          ),
        'fluxograma' => (
            'Método',
            'Fluxogramas',
            'Se acontecer isso, o caminho é este.'
          ),
        'mapas' => (
            'Método',
            'Mapas Mentais',
            'O artigo inteiro em ramos, de uma vez.'
          ),
        'palacio' => (
            'Método',
            'Palácio da Memória',
            'Guarde cada regra num lugar do palácio.'
          ),
        _ => ('Método', 'Conceitual', 'Domine os conceitos. Fixe o essencial.'),
      };

  /// Painel, busca e atalhos no padrao de audio das Pilulas,
  /// ordem de Wesley em 2026-12-24: capa, cor, cor clara e
  /// titulo continuam os do metodo aberto, a busca continua a
  /// mesma, com o mesmo controller, foco e filtro, e os cinco
  /// atalhos dos Resumos continuam abrindo as mesmas telas
  /// dedicadas. Em Alta, Favoritos e Recentes vem do
  /// acoesPadraoAudioEstudos, nesta ordem; Concluidos e
  /// Estatisticas sao proprios dos Resumos e entram depois,
  /// sem trocar nome nem destino, no lugar do Desempenho das
  /// telas de audio. As chaves dos atalhos e do voltar sao as
  /// mesmas de antes, geradas pela chave resumos do painel.
  Widget _painelAreas(BuildContext context) {
    final visual = visualPainelMetodoResumo(widget.metodoInicial);
    final titulo = _tituloPainelMetodo();
    return PainelAprendaAudioEstudos(
      chave: 'resumos',
      tituloPrimeiraLinha: titulo.$1,
      tituloSegundaLinha: titulo.$2,
      descricao: titulo.$3,
      imagem: visual.$3,
      cor: visual.$1,
      corClara: visual.$2,
      buscaPlaceholder: 'Buscar matéria, tema ou tópico',
      buscaSubtitulo: 'Busque por matéria, tema ou tópico',
      buscaController: _buscaController,
      buscaFocusNode: _focoBusca,
      onBuscaChanged: _aoBuscar,
      onVoltar: () => voltarEstudos(context, onVoltar: widget.onVoltar),
      acoes: [
        ...acoesPadraoAudioEstudos(
          onEmAlta: _abrirEmAlta,
          onFavoritos: () => _abrirAtalhoReferencias('favoritos'),
          onRecentes: () => _abrirAtalhoReferencias('recentes'),
          onDesempenho: null,
        ).take(3),
        (
          Icons.check_circle_outline,
          'Concluídos',
          () => _abrirAtalhoReferencias('concluidos'),
          false,
        ),
        (
          Icons.bar_chart_outlined,
          'Estatísticas',
          _abrirEstatisticas,
          false,
        ),
      ],
    );
  }

  Color get _corMetodo => visualPainelMetodoResumo(widget.metodoInicial).$1;
  Color get _corClaraMetodo =>
      visualPainelMetodoResumo(widget.metodoInicial).$2;

  void _abrirAtalhoReferencias(String vista) {
    final (titulo, descricao, icone) = switch (vista) {
      'concluidos' => (
          'Concluídos',
          'Resumos concluídos neste método (${rotuloMetodoResumo(widget.metodoInicial)}).',
          Icons.check_circle_outline
        ),
      'recentes' => (
          'Recentes',
          'Resumos abertos por último neste método (${rotuloMetodoResumo(widget.metodoInicial)}).',
          Icons.history
        ),
      _ => (
          'Favoritos',
          'Resumos guardados neste método (${rotuloMetodoResumo(widget.metodoInicial)}).',
          Icons.bookmark_border
        ),
    };
    Navigator.of(context).push(
      RotaPaginaEstudos<void>(
        builder: (_) => _TelaAtalhoResumos(
          atalho: vista,
          titulo: titulo,
          descricao: descricao,
          icone: icone,
          cor: _corMetodo,
          conteudo: (contexto, busca, atualizar) => _listaReferencias(
            vista,
            busca: busca,
            aoAbrirReferencia: (ref) async {
              // Referencia so de area abre a area na tela de
              // tras: fecha a dedicada antes, senao a pessoa
              // toca e nada aparece na frente dela.
              if (_txt(ref['tema']).isEmpty) {
                Navigator.of(contexto).pop();
                await _abrirReferencia(ref);
                return;
              }
              await _abrirReferencia(ref);
              atualizar();
            },
          ),
        ),
      ),
    );
  }

  void _abrirEstatisticas() {
    Navigator.of(context).push(
      RotaPaginaEstudos<void>(
        builder: (_) => _TelaAtalhoResumos(
          atalho: 'estatisticas',
          titulo: 'Estatísticas',
          descricao:
              'Estatísticas do acervo e deste método (${rotuloMetodoResumo(widget.metodoInicial)}).',
          icone: Icons.bar_chart_outlined,
          cor: _corMetodo,
          comBusca: false,
          conteudo: (contexto, busca, atualizar) => Column(children: [
          Row(children: [
            _numeroEstatistica(Icons.menu_book_outlined, _totalResumos, 'Resumos'),
            const SizedBox(width: 10),
            _numeroEstatistica(Icons.library_books_outlined, _areas.length, 'Áreas'),
            const SizedBox(width: 10),
            _numeroEstatistica(Icons.layers_outlined, _totalTemas, 'Temas'),
          ]),
          const SizedBox(height: 14),
          Text(
            'Neste método (${rotuloMetodoResumo(widget.metodoInicial)}): '
            '${_progressoMetodo.values.where((p) => p.concluida).length} concluídos, '
            '${_progressoMetodo.values.where((p) => p.favorito).length} favoritos.',
            key: const Key('resumos-estatisticas-metodo'),
            style: const TextStyle(
                color: Colors.white, fontSize: 13, fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'O acervo de resumos jurídicos é atualizado constantemente com doutrina selecionada, jurisprudência recente e foco em aprovação.',
              style: TextStyle(color: _muted, fontSize: 12.5, height: 1.45),
            ),
          ),
          ]),
        ),
      ),
    );
  }

  Widget _numeroEstatistica(IconData icone, int numero, String rotulo) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF2E3036),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: [
            Icon(icone, color: const Color(0xFF34D399), size: 21),
            const SizedBox(height: 6),
            Text(formatarNumeroCatalogoPrime(numero),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700)),
            Text(rotulo.toUpperCase(),
                style: const TextStyle(
                    color: _muted, fontSize: 9.5, fontWeight: FontWeight.w400)),
          ]),
        ),
      );

  void _abrirEmAlta() {
    _emAltaFuturoCache =
        ServicoEstruturaProgressoEstudos.emAlta(_funcaoMetodo);
    const itens = <(String, String)>[
      ('Direito Constitucional', 'Direitos fundamentais, controle de constitucionalidade e poderes'),
      ('Direito Penal', 'Teoria do crime, tipicidade, penas e crimes em espécie'),
      ('Direito Administrativo', 'Atos, licitações, improbidade administrativa e agentes públicos'),
      ('Direito Processual Penal', 'Inquérito policial, provas, recursos e prisão'),
      ('Direito Civil', 'Parte geral, obrigações, contratos, responsabilidade e família'),
      ('Direito Processual Civil', 'Petição inicial, tutela provisória, recursos e execução'),
      ('Direito Tributário', 'Sistema tributário, competência, imunidades e CTN'),
      ('Direito do Trabalho', 'CLT, jornada, remuneração, estabilidade e rescisão'),
    ];
    Navigator.of(context).push(
      RotaPaginaEstudos<void>(
        builder: (_) => _TelaAtalhoResumos(
          atalho: 'em-alta',
          titulo: 'Em Alta',
          descricao:
              'Resumos em alta neste método (${rotuloMetodoResumo(widget.metodoInicial)}), das aberturas reais dos alunos.',
          icone: Icons.local_fire_department_outlined,
          cor: _corMetodo,
          conteudo: (contexto, busca, atualizar) {
            final termo = normalizarCatalogoPrime(busca);
            bool casa(String texto) =>
                termo.isEmpty ||
                normalizarCatalogoPrime(texto).contains(termo);
            final fundamentais = [
              for (final item in itens)
                if (casa('${item.$1} ${item.$2}')) item,
            ];
            return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _emAltaFuturoCache,
              builder: (contexto, snap) {
                final linhas = snap.data ?? const [];
                final reais = [
                  for (final linha in linhas)
                    if (resumoDaChaveEstruturaResumo(
                            _txt(linha['chave'])) !=
                        null)
                      if (casa(
                          '${resumoDaChaveEstruturaResumo(_txt(linha['chave']))!.titulo} ${resumoDaChaveEstruturaResumo(_txt(linha['chave']))!.area}'))
                        (linha, resumoDaChaveEstruturaResumo(_txt(linha['chave']))!),
                ];
                if (snap.connectionState != ConnectionState.done) {
                  return const EsqueletoListaAudioEstudos(linhas: 4);
                }
                if (reais.isEmpty) {
                  return Text(
                    termo.isNotEmpty
                        ? 'Nenhum resumo em alta com esse nome.'
                        : 'Ainda sem aberturas registradas em ${rotuloMetodoResumo(widget.metodoInicial)}. '
                            'Para começar, disciplinas fundamentais:',
                    key: const Key('resumos-em-alta-vazio'),
                    style: const TextStyle(color: _muted, fontSize: 12.5),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Mais abertos em ${rotuloMetodoResumo(widget.metodoInicial)}:',
                      style:
                          const TextStyle(color: _muted, fontSize: 12.5),
                    ),
                    const SizedBox(height: 12),
                    for (final (linha, resumo) in reais.take(10)) ...[
                      ItemListaAudioEstudos(
                        chaveItem: Key('resumos-em-alta-${resumo.id}'),
                        titulo: resumo.titulo,
                        subtitulo:
                            '${resumo.area} · ${linha['aberturas']} aberturas',
                        cor: const Color(0xFFF59E0B),
                        icone: Icons.local_fire_department_outlined,
                        rotuloAcao: 'Abrir',
                        onTap: () async {
                          await _abrirResumo(resumo);
                          atualizar();
                        },
                      ),
                      const SizedBox(height: 9),
                    ],
                    const SizedBox(height: 6),
                    const Text(
                      'Disciplinas fundamentais para estudo diário:',
                      style: TextStyle(color: _muted, fontSize: 12.5),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            for (final item in fundamentais) ...[
              ItemListaAudioEstudos(
                titulo: item.$1,
                subtitulo: item.$2,
                cor: const Color(0xFFF59E0B),
                icone: Icons.local_fire_department_outlined,
                rotuloAcao: 'Abrir',
                onTap: () {
                  Navigator.of(contexto).pop();
                  _abrirArea(item.$1);
                },
              ),
              const SizedBox(height: 9),
            ],
            if (fundamentais.isEmpty && termo.isNotEmpty)
              const Text('Nenhuma disciplina fundamental com esse nome.',
                  style: TextStyle(color: _muted, fontSize: 12.5)),
          ],
            );
          },
        ),
      ),
    );
  }

  Widget _folhaPrime(
    BuildContext contexto, {
    required String titulo,
    required IconData icone,
    required Widget filho,
    Color? cor,
    String? subtitulo,
  }) =>
      SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(contexto).height * 0.88),
          margin: const EdgeInsets.symmetric(horizontal: 8),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: const BoxDecoration(
            color: Color(0xFF2E3036),
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            border: Border(top: BorderSide(color: _borda)),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 48,
                    height: 6,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Container(
                    key: const Key('resumos-folha-risquinho'),
                    width: 4,
                    height: 22,
                    decoration: BoxDecoration(
                      color: cor ?? _corMetodo,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(icone, color: cor ?? _corMetodo, size: 21),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titulo,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700)),
                        if (subtitulo != null) ...[
                          const SizedBox(height: 2),
                          Text(subtitulo,
                              style: const TextStyle(
                                  color: _muted, fontSize: 12)),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(contexto),
                    icon: const Icon(Icons.close, color: _muted),
                  ),
                ]),
                const SizedBox(height: 10),
                filho,
              ],
            ),
          ),
        ),
      );

  Widget _estado(String texto, {VoidCallback? tentarDeNovo}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
        child: Column(children: [
          const Icon(Icons.menu_book_outlined,
              size: 40, color: Color(0x66FFFFFF)),
          const SizedBox(height: 10),
          Text(texto,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 14)),
          if (tentarDeNovo != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: tentarDeNovo,
              style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF6EE7B7),
                  side: const BorderSide(color: Color(0x6610B981))),
              child: const Text('Tentar de novo'),
            ),
          ],
        ]),
      );

  Widget _continuarEstudando() {
    final recente = _recentesDoMetodo.firstOrNull;
    final area = recente == null ? 'Direito Constitucional' : _txt(recente['area']);
    final titulo = recente == null
        ? 'Direitos e Garantias Fundamentais'
        : (_txt(recente['subtema']).isEmpty
            ? _txt(recente['tema'])
            : _txt(recente['subtema']));
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: const Key('resumos-continuar'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => recente == null ? _abrirArea(area) : _abrirReferencia(recente),
        child: Ink(
          height: 88,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _corMetodo.withValues(alpha: .20),
                _corMetodo.withValues(alpha: .05),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
              child: SizedBox(
                width: 76,
                height: 88,
                child: _CapaMateriaResumo(area: area),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.menu_book, size: 12, color: _corClaraMetodo),
                    const SizedBox(width: 5),
                    // Em tela estreita o rotulo encolhe em vez de
                    // estourar a largura do card para a direita.
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('CONTINUAR ESTUDANDO',
                            maxLines: 1,
                            style: TextStyle(
                                color: _corClaraMetodo,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.7)),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 3),
                  Text(titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontFamily: 'PlayfairDisplay',
                          fontStyle: FontStyle.italic,
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w400)),
                  const SizedBox(height: 3),
                  Row(children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                          color: _corClaraMetodo, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(area,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: _corClaraMetodo.withValues(alpha: .9),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400)),
                    ),
                  ]),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Icon(Icons.arrow_forward,
                  color: _corClaraMetodo, size: 28),
            ),
          ]),
        ),
      ),
    );
  }


  /// Piloto Feynman regra 645, ordem de Wesley em 2026-12-25:
  /// layout minimalista do meu jeito, clicou no metodo abre
  /// direto, menu de alternancia no topo Matérias, Lei Seca e
  /// Sumulas, card so com titulo sem descricao, organizado
  /// direto para clicar e ver. Busca e atalhos do painel ficam,
  /// sem poluir. So o Feynman muda, outros metodos como estao
  /// ate ele aprovar o piloto e mandar escalar.
  Widget _alternanciaFeynman() => FiltrosListaAudioEstudos(
        selecionado: _categoriaFeynman,
        cor: _corMetodo,
        chavePrefixo: 'resumos-feynman-categoria',
        rotulos: const [
          ('materias', 'Matérias'),
          ('lei-seca', 'Lei Seca'),
          ('sumulas', 'Súmulas'),
        ],
        onSelecionar: (valor) => setState(() => _categoriaFeynman = valor),
      );

  Widget _linhaTituloResumo({
    required String chave,
    required String titulo,
    required IconData icone,
    required Color cor,
    required VoidCallback? onTap,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: ItemListaAudioEstudos(
          chaveItem: Key(chave),
          titulo: titulo,
          cor: cor,
          icone: icone,
          alturaMinima: 64,
          onTap: onTap,
        ),
      );

  /// Lei Seca em lista: categorias reais do catalogo, sem
  /// Sumulas que tem aba propria, toque abrindo a categoria
  /// real pelo mesmo destino do Explorar Catalogo.
  Widget _listaLeiSecaFeynman() => Column(
        key: const Key('resumos-feynman-lei-seca'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in itensCatalogoVacatio)
            if (item.nome != 'Súmulas')
              _linhaTituloResumo(
                chave: 'resumos-feynman-lei-${item.nome}',
                titulo: item.nome,
                icone: item.icone,
                cor: item.cor,
                onTap: widget.onAbrirLegislacao == null
                    ? null
                    : () => widget.onAbrirLegislacao!(item.nome),
              ),
        ],
      );

  /// Sumulas em lista por colecao real, toque abrindo a
  /// Jurisprudencia pelo mesmo destino do catalogo.
  Widget _listaSumulasFeynman() => Column(
        key: const Key('resumos-feynman-sumulas'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final nome in const [
            'Súmulas Vinculantes',
            'STF',
            'STJ',
            'TST',
            'TSE',
            'STM',
          ])
            _linhaTituloResumo(
              chave: 'resumos-feynman-sumula-$nome',
              titulo: nome,
              icone: Icons.balance,
              cor: const Color(0xFF8B5CF6),
              onTap: widget.onAbrirLegislacao == null
                  ? null
                  : () => widget.onAbrirLegislacao!('Súmulas'),
            ),
        ],
      );

  Widget _telaAreas(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 32.0 : 16.0;
    final buscando = _busca.trim().isNotEmpty;
    return Stack(children: [
      ListView(
          controller: _rolagemAreas,
          padding: EdgeInsets.zero,
          children: [
      // Painel padrao ja traz busca encaixada e atalhos.
      _painelAreas(context),
      Padding(
        padding: EdgeInsets.fromLTRB(margem, 14, margem, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1024),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!buscando && _ehFeynman) ...[
                    _alternanciaFeynman(),
                    const SizedBox(height: 18),
                    if (_categoriaFeynman == 'materias') ...[
                      _continuarEstudando(),
                      const SizedBox(height: 22),
                    ],
                  ] else if (!buscando) ...[
                    _continuarEstudando(),
                    const SizedBox(height: 22),
                  ],
                  if (buscando)
                    _resultadosDaBusca()
                  else if (_ehFeynman && _categoriaFeynman == 'lei-seca')
                    _listaLeiSecaFeynman()
                  else if (_ehFeynman && _categoriaFeynman == 'sumulas')
                    _listaSumulasFeynman()
                  else if (_carregando && _areas.isEmpty)
                    const EsqueletoListaAudioEstudos()
                  else if (_erro)
                    _estado('Não foi possível carregar os resumos agora.',
                        tentarDeNovo: _carregarAreas)
                  else if (_areas.isEmpty)
                    _estado('Nenhum resumo importado ainda.')
                  else ...[
                    // Igual aos Mapas Mentais, com correcao de
                    // Mason em 2026-12-23: carrossel de areas do
                    // Direito com Ver todos abrindo todas as
                    // materias de baixo para cima, depois Explorar
                    // Catalogo com a legislacao. Sem lista Materias
                    // de Resumos embaixo, porque as areas ja estao
                    // no carrossel e na folha do Ver todos.
                    if (!buscando) ...[
                      _secaoAreasCarrosselResumos(),
                      // Regra 646, correcao de Wesley em 2026-12-25
                      // as 22h55 pelo print: Explorar Catalogo
                      // continua fora do piloto Feynman de verdade,
                      // nem o respiro dele fica. So os outros
                      // metodos mostram o catalogo, como estavam.
                      if (!_ehFeynman) ...[
                        const SizedBox(height: 24),
                        ExplorarCatalogoVacatio(
                          contagens: widget.contagensLegislacao,
                          corDestaque: _corMetodo,
                          onVerTodos: widget.onVerTodaLegislacao,
                          onItem: widget.onAbrirLegislacao == null
                              ? null
                              : (item) =>
                                  widget.onAbrirLegislacao!(item.nome),
                        ),
                      ],
                      if (_ehConceituais) ...[
                        const SizedBox(height: 24),
                        _secaoConceituaisCodigoPenal(),
                      ],
                      if (metodoCanonicoResumo(widget.metodoInicial) == 'cornell') ...[
                        const SizedBox(height: 24),
                        const SecaoCornellCodigoPenal(),
                      ],
                      if (metodoCanonicoResumo(widget.metodoInicial) == 'feynman') ...[
                        const SizedBox(height: 24),
                        const SecaoFeynmanCodigoPenal(),
                      ],
                      if (metodoCanonicoResumo(widget.metodoInicial) == 'fluxograma') ...[
                        const SizedBox(height: 24),
                        const SecaoFluxogramaCodigoPenal(),
                      ],
                      if (metodoCanonicoResumo(widget.metodoInicial) == 'sq3r') ...[
                        const SizedBox(height: 24),
                        const SecaoSq3rCodigoPenal(),
                      ],
                      if (metodoCanonicoResumo(widget.metodoInicial) == 'comparativas') ...[
                        const SizedBox(height: 24),
                        const SecaoComparativasCodigoPenal(),
                      ],
                      // Lei Seca por artigo em todos os formatos,
                      // regra 656: secao propria com alternancia
                      // dos 8 formatos, lei e artigo publicados
                      // em resumos_lei_seca_metodos, vazio
                      // honesto e sem Gerar com IA. O piloto CP
                      // 1 a 5 acima continua como estava.
                      const SizedBox(height: 24),
                      SecaoResumosLeiSeca(
                          metodoInicial: widget.metodoInicial),
                    ],
                  ],
              ],
            ),
          ),
        ),
      ),
          ]),
      // Ao rolar para baixo: voltar flutuante e, abaixo dele,
      // pesquisar, padrao das listas. Pesquisar sobe ate a
      // busca original da tela e foca nela, sem segunda barra.
      BotoesFlutuantesVoltarPesquisarColunaEstudos(
        rolagem: _rolagemAreas,
        cor: _corMetodo,
        chavePrefixo: 'resumos',
        onPesquisar: () =>
            subirEFocarBuscaEstudos(_rolagemAreas, _focoBusca),
      ),
    ]);
  }


  /// Piloto Conceituais do Codigo Penal, artigos 1 a 5, igual
  /// as secoes piloto dos outros metodos: conteudo conceitual
  /// real do artigo, marca de concluido e favorito so deste
  /// metodo e toque abrindo o leitor ja nos Conceituais.
  Widget _secaoConceituaisCodigoPenal() {
    final artigos = [
      for (var numero = 1; numero <= 5; numero++)
        if (resumoConceitualCpResumo(numero) != null)
          resumoConceitualCpResumo(numero)!,
    ];
    final concluidos = artigos
        .where((r) =>
            _progressoMetodo[chaveEstruturaResumo(r)]?.concluida == true)
        .length;
    final fracao = artigos.isEmpty ? 0.0 : concluidos / artigos.length;
    return Column(
      key: const Key('conceituais-codigo-penal-secao'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TituloSecaoAudioEstudos(
          titulo: 'Código Penal, artigos 1 a 5',
          subtitulo: 'Conceituais do piloto, um artigo por vez',
          icone: Icons.menu_book_outlined,
          cor: _corMetodo,
        ),
        const SizedBox(height: 12),
        ProgressoListaAudioEstudos(
          key: const Key('conceituais-cp-progresso'),
          texto: '$concluidos de ${artigos.length} concluídos',
          fracao: fracao,
          percentual: (fracao * 100).round(),
          cor: _corMetodo,
          chaveBarra: const Key('conceituais-cp-barra'),
        ),
        const SizedBox(height: 12),
        for (final artigo in artigos) ...[
          Builder(builder: (contexto) {
            final progresso = _progressoMetodo[chaveEstruturaResumo(artigo)];
            return ItemListaAudioEstudos(
              chaveItem: Key('conceituais-cp-artigo-${artigo.ordemSubtema}'),
              titulo: artigo.titulo,
              subtitulo: 'Art. ${artigo.ordemSubtema}º · Código Penal',
              cor: _corMetodo,
              icone: Icons.menu_book_outlined,
              concluido: progresso?.concluida == true,
              rotuloAcao: 'Abrir',
              trailing: progresso?.favorito == true
                  ? const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.favorite, color: _vermelho, size: 19),
                      SizedBox(width: 8),
                      Text('Abrir',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w400)),
                      Icon(Icons.chevron_right, size: 16, color: Colors.white),
                    ])
                  : null,
              onTap: () => _abrirResumo(artigo),
            );
          }),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  /// Carrossel de areas do Direito igual ao dos Mapas Mentais:
  /// card vertical de 148 no celular e 176 no desktop, altura
  /// 164, capa da materia ao fundo, titulo e topicos embaixo.
  Widget _secaoAreasCarrosselResumos() {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TituloSecaoVacatio('Áreas do Direito',
            corRisquinho: _corMetodo,
            acao: FilledButton(
              key: const Key('resumos-areas-ver-todos'),
              style: FilledButton.styleFrom(
                backgroundColor: _corMetodo,
                foregroundColor: _corMetodo.computeLuminance() > .45
                    ? const Color(0xFF181819)
                    : Colors.white,
                minimumSize: const Size(48, 44),
                tapTargetSize: MaterialTapTargetSize.padded,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
                textStyle:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
              ),
              onPressed: _mostrarTodasAreasResumos,
              child: const Text('Ver todos'),
            )),
        const SizedBox(height: 12),
        SizedBox(
          height: 164,
          child: ListView.separated(
            key: const Key('resumos-areas-carrossel'),
            scrollDirection: Axis.horizontal,
            physics: fisicaCarrosselEstudos,
            cacheExtent: 180,
            itemCount: _areas.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _capaAreaCarrosselResumos(_areas[i]),
          ),
        ),
      ],
    );
  }

  /// Ver todos das Areas do Direito, ordem de Mason em
  /// 2026-12-23: abre de baixo para cima com todas as materias,
  /// no lugar da lista Materias de Resumos que ficava embaixo do
  /// Explorar Catalogo duplicando o carrossel. Tocar numa materia
  /// fecha a folha e abre a area real.
  void _mostrarTodasAreasResumos() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (contexto) => _folhaPrime(
        contexto,
        titulo: 'Áreas do Direito',
        subtitulo:
            '${formatarNumeroCatalogoPrime(_totalResumos)} tópicos em ${_areas.length} matérias',
        icone: Icons.grid_view_rounded,
        cor: _corMetodo,
        filho: LayoutBuilder(builder: (contexto, restricoes) {
          final colunas = restricoes.maxWidth >= 768 ? 2 : 1;
          return GridView.builder(
            key: const Key('resumos-areas-todas'),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _areas.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: colunas,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 78,
            ),
            itemBuilder: (_, i) => _cartaoArea(
              _areas[i],
              i,
              aoTocar: () {
                Navigator.pop(contexto);
                _abrirArea(_areas[i].area);
              },
            ),
          );
        }),
      ),
    );
  }

  Widget _capaAreaCarrosselResumos(AreaResumo area) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final visual = _visualMateriaResumo(area.area);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key(
            'resumos-area-carrossel-${slugCatalogoPrime(area.area)}'),
        borderRadius: BorderRadius.circular(18),
        onTap: () => _abrirArea(area.area),
        child: Container(
          width: desktop ? 176 : 148,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 16,
                  offset: Offset(0, 8)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(fit: StackFit.expand, children: [
            _CapaMateriaResumo(area: area.area),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0xD9000000)],
                  stops: [.42, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),
                  // Regra 701: nome da area em uma linha.
                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                    child: Text(area.area, maxLines: 1, softWrap: false,
                      style: const TextStyle(color: Colors.white, fontSize: 16,
                        height: 1.12, fontWeight: FontWeight.w400,
                        shadows: [Shadow(color: Colors.black, blurRadius: 8)]))),
                  const SizedBox(height: 4),
                  Text(
                    '${formatarNumeroCatalogoPrime(area.total)} ${area.total == 1 ? 'tópico' : 'tópicos'}',
                    maxLines: 1,
                    style: const TextStyle(
                        color: Color(0xE6FFFFFF), fontSize: 10.5),
                  ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// Conteudo da tela dedicada de Favoritos, Concluidos e
  /// Recentes: so as referencias deste metodo, filtradas pela
  /// busca propria da tela dedicada.
  Widget _listaReferencias(String vista,
      {String busca = '',
      Future<void> Function(Map<String, dynamic> ref)?
          aoAbrirReferencia}) {
    final favoritos = vista == 'favoritos';
    final concluidos = vista == 'concluidos';
    // Favoritos e Concluidos vem da estrutura so deste metodo.
    // Favorito antigo sem metodo continua visivel nos
    // Conceituais, onde ele nasceu, sem vazar para os outros.
    final doMetodo = <Map<String, dynamic>>[
      for (final entrada in _progressoMetodo.entries)
        if ((favoritos && entrada.value.favorito) ||
            (concluidos && entrada.value.concluida))
          if (resumoDaChaveEstruturaResumo(entrada.key) case final resumo?)
            {
              'id': resumo.id,
              'area': resumo.area,
              'tema': resumo.tema,
              'subtema': resumo.subtema,
            },
    ];
    final idsDoMetodo = doMetodo.map((r) => _txt(r['id'])).toSet();
    final refs = concluidos
        ? doMetodo
        : favoritos
            ? [
                ...doMetodo,
                if (_ehConceituais)
                  for (final ref in _favoritos)
                    if (!idsDoMetodo.contains(_txt(ref['id']))) ref,
              ]
            : _recentesDoMetodo;
    final idsConta = _ehConceituais ? _favoritosConta : const <String>{};
    final termo = normalizarCatalogoPrime(busca);
    final visiveis = termo.isEmpty
        ? refs
        : [
            for (final ref in refs)
              if (normalizarCatalogoPrime(
                      '${_txt(ref['area'])} ${_txt(ref['tema'])} ${_txt(ref['subtema'])}')
                  .contains(termo))
                ref,
          ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (refs.isEmpty && !(favoritos && idsConta.isNotEmpty))
        _estado(concluidos
            ? 'Nenhum resumo concluído neste método ainda. Abra um tópico e toque em Concluir.'
            : favoritos
                ? 'Nenhum resumo favoritado neste método ainda.'
                : 'Nenhum resumo aberto neste método ainda.')
      else if (visiveis.isEmpty)
        _estado('Nenhum resumo com esse nome aqui.')
      else
        for (final ref in visiveis) ...[
          _cartaoReferencia(ref,
              favorito: favoritos,
              concluido: concluidos,
              aoAbrir: aoAbrirReferencia),
          const SizedBox(height: 9),
        ],
      if (favoritos && idsConta.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${idsConta.length} favorito${idsConta.length == 1 ? '' : 's'} sincronizado${idsConta.length == 1 ? '' : 's'} na conta.',
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
        ),
    ]);
  }

  Widget _cartaoReferencia(Map<String, dynamic> ref,
      {required bool favorito,
      bool concluido = false,
      Future<void> Function(Map<String, dynamic> ref)? aoAbrir}) {
    final area = _txt(ref['area']);
    final titulo = _txt(ref['subtema']).isEmpty
        ? _txt(ref['tema'])
        : _txt(ref['subtema']);
    // Item padrao das Pilulas, sem contorno, com a capa da
    // materia no fim para a referencia continuar reconhecivel.
    // Favorito e concluido sao estado, nao botao: favoritar e
    // concluir continuam no leitor, como antes.
    return ItemListaAudioEstudos(
      titulo: titulo,
      subtitulo: '$area · ${_txt(ref['tema'])}',
      cor: _corMetodo,
      icone: concluido
          ? Icons.check_circle_outline
          : favorito
              ? Icons.favorite_border
              : Icons.history,
      concluido: concluido,
      rotuloAcao: 'Abrir',
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
              width: 34, height: 44, child: _CapaMateriaResumo(area: area)),
        ),
        const SizedBox(width: 8),
        const Text('Abrir',
            style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w400)),
        const Icon(Icons.chevron_right, size: 16, color: Colors.white),
      ]),
      onTap: () => aoAbrir != null ? aoAbrir(ref) : _abrirReferencia(ref),
    );
  }

  Widget _resultadosDaBusca() {
    if (_buscando && _resultadosBusca.isEmpty) {
      return const EsqueletoListaAudioEstudos();
    }
    if (_resultadosBusca.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_avisoAtlas != null) ...[
            Text(_avisoAtlas!,
                key: const Key('resumos-atlas-vazio'),
                style: const TextStyle(color: _muted, height: 1.4)),
            const SizedBox(height: 12),
          ],
          _estado('Nenhuma matéria, tema ou tópico com esse nome.'),
        ],
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_avisoAtlas != null) ...[
        Text(_avisoAtlas!,
            key: const Key('resumos-atlas-vazio'),
            style: const TextStyle(color: _muted, height: 1.4)),
        const SizedBox(height: 10),
      ],
      Text('${_resultadosBusca.length} resultado${_resultadosBusca.length == 1 ? '' : 's'}',
          style: const TextStyle(color: _muted, fontSize: 12.5)),
      const SizedBox(height: 10),
      // Regra 705: teto inicial de 30 cards na Column, o resto
      // entra pelo botao abaixo. Concluido vem do conjunto
      // pronto, sem varrer o progresso por resultado.
      for (final resultado
          in _resultadosBusca.take(_limiteResultadosBusca)) ...[
        Builder(builder: (contexto) {
          _garantirContagensProgresso();
          final concluido = resultado.id.isNotEmpty &&
              _idsConcluidosCache.contains(resultado.id);
          return ItemListaAudioEstudos(
            titulo: resultado.titulo,
            subtitulo:
                '${resultado.tipo} · ${resultado.area}${resultado.tema == null ? '' : ' · ${resultado.tema}'} · ${rotuloMetodoResumo(widget.metodoInicial)}',
            cor: _corMetodo,
            icone: Icons.menu_book_outlined,
            concluido: concluido,
            rotuloAcao: 'Abrir',
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                    width: 34,
                    height: 44,
                    child: _CapaMateriaResumo(area: resultado.area)),
              ),
              const SizedBox(width: 8),
              const Text('Abrir',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w400)),
              const Icon(Icons.chevron_right, size: 16, color: Colors.white),
            ]),
            onTap: () => _abrirResultadoBusca(resultado),
          );
        }),
        const SizedBox(height: 9),
      ],
      if (_resultadosBusca.length > _limiteResultadosBusca)
        OutlinedButton(
          key: const Key('resumos-busca-mostrar-mais'),
          onPressed: () =>
              setState(() => _limiteResultadosBusca += 30),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: _borda),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          child: Text(
              'Mostrar mais resultados (${_resultadosBusca.length - _limiteResultadosBusca} restantes)'),
        ),
    ]);
  }

  Widget _cartaoArea(AreaResumo area, int indice,
      {VoidCallback? aoTocar}) {
    final lidos = _concluidosNaArea(area.area);
    final fracao =
        area.total == 0 ? 0.0 : (lidos / area.total).clamp(0, 1).toDouble();
    // Lista de areas no item padrao, sem contorno, com a
    // contagem de topicos, os concluidos deste metodo e a
    // barra fina de progresso que o cartao ja mostrava.
    return ItemListaAudioEstudos(
      chaveItem: Key('resumos-area-${slugCatalogoPrime(area.area)}'),
      titulo: area.area,
      subtitulo:
          '${(indice + 1).toString().padLeft(2, '0')} · ${formatarNumeroCatalogoPrime(area.total)} ${area.total == 1 ? 'tópico disponível' : 'tópicos disponíveis'}'
          '${lidos == 0 ? '' : ' · $lidos de ${area.total} concluídos neste método · ${(fracao * 100).round()}%'}',
      cor: _corMetodo,
      icone: _visualMateriaResumo(area.area).$2,
      progresso: fracao,
      rotuloAcao: 'Abrir',
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
              width: 34,
              height: 44,
              child: _CapaMateriaResumo(area: area.area)),
        ),
        const SizedBox(width: 8),
        const Text('Abrir',
            style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w400)),
        const Icon(Icons.chevron_right, size: 16, color: Colors.white),
      ]),
      onTap: aoTocar ?? () => _abrirArea(area.area),
    );
  }


  /// Lista aberta da area no padrao das Pilulas: titulo da
  /// secao, progresso da area neste metodo, busca da lista,
  /// filtros Todos, Concluidos e Favoritos e item sem
  /// contorno. A busca continua a mesma, com o mesmo
  /// controller e o mesmo filtro por nome de tema; Concluidos
  /// e Favoritos contam so os subtemas deste metodo, pela
  /// estrutura generica, sem vazar de outro metodo.
  Widget _telaTemas(BuildContext context, String area) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 32.0 : 16.0;
    final q = normalizarTextoResumo(_busca.trim());
    final filtrados = _temas.where((t) {
      if (q.isNotEmpty && !normalizarTextoResumo(t.tema).contains(q)) {
        return false;
      }
      return switch (_filtroTemas) {
        'concluidos' => _concluidosNoTema(area, t.tema) > 0,
        'favoritos' => _favoritosNoTema(area, t.tema) > 0,
        _ => true,
      };
    }).toList();
    final totalTopicos = _temas.fold(0, (total, t) => total + t.total);
    final concluidosArea = _concluidosNaArea(area);
    final fracaoArea = totalTopicos == 0
        ? 0.0
        : (concluidosArea / totalTopicos).clamp(0, 1).toDouble();
    return Column(children: [
      Container(
        color: _fundo,
        padding: EdgeInsets.fromLTRB(margem, 12, margem, 12),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1024),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  BotaoVoltarEstudos(onPressed: _fecharArea),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TituloSecaoAudioEstudos(
                      titulo: area,
                      subtitulo:
                          'Área · ${rotuloMetodoResumo(widget.metodoInicial)} · ${_temas.length} ${_temas.length == 1 ? 'tema' : 'temas'} · ${formatarNumeroCatalogoPrime(totalTopicos)} ${totalTopicos == 1 ? 'tópico' : 'tópicos'}',
                      icone: _visualMateriaResumo(area).$2,
                      cor: _corMetodo,
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                ProgressoListaAudioEstudos(
                  key: const Key('resumos-temas-progresso'),
                  texto:
                      '$concluidosArea de ${formatarNumeroCatalogoPrime(totalTopicos)} concluídos neste método',
                  fracao: fracaoArea,
                  percentual: (fracaoArea * 100).round(),
                  cor: _corMetodo,
                  chaveBarra: const Key('resumos-temas-progresso-barra'),
                ),
                const SizedBox(height: 12),
                BuscaListaAudioEstudos(
                  controller: _buscaController,
                  dica: 'Buscar tema ou tópico',
                  cor: _corMetodo,
                  focusNode: _focoBuscaTemas,
                  onChanged: _aoBuscar,
                  chaveCampo: const Key('resumos-busca'),
                ),
                const SizedBox(height: 12),
                FiltrosListaAudioEstudos(
                  selecionado: _filtroTemas,
                  cor: _corMetodo,
                  chavePrefixo: 'resumos-temas-filtro',
                  onSelecionar: (filtro) =>
                      setState(() => _filtroTemas = filtro),
                ),
              ],
            ),
          ),
        ),
      ),
      Expanded(
        child: (_carregando && _temas.isEmpty) ||
                _erro ||
                filtrados.isEmpty
            ? ListView(
                padding: EdgeInsets.fromLTRB(margem, 16, margem, 48),
                children: [
                  Center(
                    child: SizedBox(
                      width: 1024,
                      child: _carregando && _temas.isEmpty
                          ? const EsqueletoListaAudioEstudos()
                          : _erro
                              ? _estado(
                                  'Não foi possível carregar os temas agora.',
                                  tentarDeNovo: () => _abrirArea(area))
                              : _estado(q.isNotEmpty
                                  ? 'Nenhum tema com esse nome.'
                                  : _filtroTemas == 'concluidos'
                                      ? 'Nenhum tema com resumo concluído neste método ainda.'
                                      : _filtroTemas == 'favoritos'
                                          ? 'Nenhum tema com resumo favoritado neste método ainda.'
                                          : 'Nenhum tema nesta área.'),
                    ),
                  ),
                ],
              )
            // Regra 705: temas em lista preguiçosa, monta so o
            // perto da tela em vez dos ate 49 cards de uma vez.
            : ListView.builder(
                padding: EdgeInsets.fromLTRB(margem, 16, margem, 48),
                itemCount: filtrados.length,
                itemBuilder: (_, i) => Center(
                  child: SizedBox(
                    width: 1024,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: _cartaoTema(filtrados[i], area: area, indice: i),
                    ),
                  ),
                ),
              ),
      ),
    ]);
  }

  Widget _cartaoTema(TemaResumo tema, {String? area, int indice = 0}) {
    final areaTema = area ?? _areaAberta ?? '';
    final lidos = _concluidosNoTema(areaTema, tema.tema);
    final favoritos = _favoritosNoTema(areaTema, tema.tema);
    final fracao =
        tema.total == 0 ? 0.0 : (lidos / tema.total).clamp(0, 1).toDouble();
    // Item padrao, sem contorno: circulo do tema, contagem de
    // subtemas, concluidos e favoritos deste metodo, barra
    // fina de progresso e capa da materia no fim.
    return ItemListaAudioEstudos(
      chaveItem: Key('resumos-tema-${slugCatalogoPrime(tema.tema)}'),
      titulo: tema.tema,
      subtitulo:
          '${(indice + 1).toString().padLeft(2, '0')} · ${tema.total} ${tema.total == 1 ? 'subtema' : 'subtemas'}'
          '${lidos == 0 ? '' : ' · $lidos concluídos neste método'}'
          '${favoritos == 0 ? '' : ' · $favoritos ${favoritos == 1 ? 'favorito' : 'favoritos'}'}',
      cor: _corMetodo,
      icone: _visualMateriaResumo(areaTema).$2,
      concluido: tema.total > 0 && lidos >= tema.total,
      progresso: fracao,
      rotuloAcao: 'Abrir',
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (favoritos > 0) ...[
          const Icon(Icons.favorite, color: _vermelho, size: 19),
          const SizedBox(width: 8),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
              width: 34,
              height: 44,
              child: _CapaMateriaResumo(area: areaTema)),
        ),
        const SizedBox(width: 8),
        const Text('Abrir',
            style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w400)),
        const Icon(Icons.chevron_right, size: 16, color: Colors.white),
      ]),
      onTap: () => _abrirTema(tema.tema, areaInformada: areaTema),
    );
  }
}

/// Visual proprio de cada materia: cor, icone e sigla. A capa nao
/// usa imagem fotografica; o fundo nasce em codigo, igual em card,
/// busca, favoritos, recentes, continuar e tema.
(Color, IconData, String) _visualMateriaResumo(String area) {
  final nome = normalizarCatalogoPrime(area);
  if (nome.contains('lei penal especial')) {
    return (const Color(0xFFDC2626), Icons.gavel_outlined, 'LPE');
  }
  if (nome.contains('processual penal')) {
    return (const Color(0xFF7C3AED), Icons.account_balance_outlined, 'PP');
  }
  if (nome.contains('penal')) {
    return (const Color(0xFF991B1B), Icons.shield_outlined, 'PEN');
  }
  if (nome.contains('processual civil')) {
    return (const Color(0xFF2563EB), Icons.description_outlined, 'PC');
  }
  if (nome.contains('civil')) {
    return (const Color(0xFF0F766E), Icons.handshake_outlined, 'CIV');
  }
  if (nome.contains('constitucional')) {
    return (const Color(0xFF15803D), Icons.account_balance_outlined, 'CF');
  }
  if (nome.contains('administrativo')) {
    return (const Color(0xFF0369A1), Icons.apartment_outlined, 'ADM');
  }
  if (nome.contains('tributario')) {
    return (const Color(0xFFB45309), Icons.receipt_long_outlined, 'TRIB');
  }
  if (nome.contains('processual do trabalho')) {
    return (const Color(0xFFC2410C), Icons.work_history_outlined, 'PT');
  }
  if (nome.contains('trabalho')) {
    return (const Color(0xFFEA580C), Icons.engineering_outlined, 'TRAB');
  }
  if (nome.contains('empresarial')) {
    return (const Color(0xFF334155), Icons.business_center_outlined, 'EMP');
  }
  if (nome.contains('financeiro')) {
    return (const Color(0xFF047857), Icons.trending_up_outlined, 'FIN');
  }
  if (nome.contains('previdenciario')) {
    return (const Color(0xFF0E7490), Icons.health_and_safety_outlined, 'PREV');
  }
  if (nome.contains('ambiental')) {
    return (const Color(0xFF16A34A), Icons.eco_outlined, 'AMB');
  }
  if (nome.contains('urbanistico')) {
    return (const Color(0xFF475569), Icons.location_city_outlined, 'URB');
  }
  if (nome.contains('humanos')) {
    return (const Color(0xFFDB2777), Icons.diversity_3_outlined, 'DH');
  }
  if (nome.contains('internacional')) {
    return (const Color(0xFF1D4ED8), Icons.public_outlined, 'INT');
  }
  if (nome.contains('desportivo')) {
    return (const Color(0xFF65A30D), Icons.sports_soccer_outlined, 'DESP');
  }
  if (nome.contains('portugues')) {
    return (const Color(0xFF9333EA), Icons.translate_outlined, 'PORT');
  }
  if (nome.contains('politicas publicas')) {
    return (const Color(0xFFBE185D), Icons.campaign_outlined, 'POL');
  }
  if (nome.contains('formacao')) {
    return (const Color(0xFF0891B2), Icons.school_outlined, 'FORM');
  }
  if (nome.contains('teoria') || nome.contains('filosofia')) {
    return (const Color(0xFF6D28D9), Icons.psychology_outlined, 'TEO');
  }
  if (nome.contains('concorrencial')) {
    return (const Color(0xFF0F766E), Icons.storefront_outlined, 'CONC');
  }
  return (corPainelResumos, Icons.menu_book_outlined, 'RES');
}

