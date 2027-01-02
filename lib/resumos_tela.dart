// Parte de resumos.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar resumos.dart.
part of 'resumos.dart';

/// Lei Seca por artigo, regra 656, mantida abaixo.
/// Regra 707, print de Wesley em 2027-01-02 da tela do metodo
/// no APP.PRIME: verde esmeralda unico da tela do metodo nos 6
/// metodos conceituais, so o nome do metodo muda. O deck de
/// metodos do APP.PRIME tem cor por metodo, mas a tela do print
/// do Feynman e verde, entao o print manda nesta tela.
const _verdeResumos707 = Color(0xFF10B981);
const _verdeClaroResumos707 = Color(0xFF6EE7B7);
const _verdeTextoResumos707 = Color(0xFF34D399);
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
  // Regra 707: aba da materia e categoria da tela do metodo,
  // preguiçosos igual aos campos acima para a tela ja aberta no
  // preview nao quebrar no hot reload.
  String? _abaAreaCache;
  String get _abaArea => _abaAreaCache ??= 'Todas';
  set _abaArea(String valor) => _abaAreaCache = valor;
  String? _categoriaMetodoCache;
  String get _categoriaMetodo => _categoriaMetodoCache ??= 'materias';
  set _categoriaMetodo(String valor) => _categoriaMetodoCache = valor;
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
  /// Regra 707, print de Wesley em 2027-01-02: nome curto e
  /// subtitulo de cada metodo na tela do metodo. So o nome e o
  /// subtitulo mudam entre os 6 metodos conceituais, o desenho
  /// e o verde esmeralda sao os mesmos do print do Feynman.
  (String, String) _nomeSubtituloMetodo() =>
      switch (metodoCanonicoResumo(widget.metodoInicial)) {
        'cornell' => (
            'Cornell',
            'Perguntas, anotações e síntese para revisar sem reler tudo.'
          ),
        'feynman' => (
            'Feynman',
            'Aprenda qualquer instituto jurídico como se fosse ensinar a uma criança.'
          ),
        'sq3r' => (
            'SQ3R',
            'Explore, pergunte, leia, recite e revise cada tema.'
          ),
        'comparativas' => (
            'Comparativas',
            'Compare institutos lado a lado sem confundir as regras.'
          ),
        'fluxograma' => (
            'Fluxograma',
            'Se acontecer isso, o caminho da regra é este.'
          ),
        'mapas' => (
            'Mapas Mentais',
            'O tema inteiro em ramos, de uma vez.'
          ),
        'palacio' => (
            'Palácio da Memória',
            'Guarde cada regra num lugar do palácio.'
          ),
        _ => (
            'Conceitual',
            'Domine os conceitos e fixe o essencial de cada matéria.'
          ),
      };

  /// Topo do print: voltar em circulo cinza a esquerda e titulo
  /// do metodo centralizado em caixa alta.
  Widget _cabecalhoMetodo(BuildContext context) {
    final nome = _nomeSubtituloMetodo().$1;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(children: [
          Material(
            color: const Color(0xFF2A2A2E),
            shape: const CircleBorder(),
            child: InkWell(
              key: const Key('resumos-voltar-metodo'),
              customBorder: const CircleBorder(),
              onTap: () =>
                  voltarEstudos(context, onVoltar: widget.onVoltar),
              child: const SizedBox(
                width: 52,
                height: 52,
                child: Icon(Icons.chevron_left, color: Colors.white, size: 26),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'MÉTODO ${nome.toUpperCase()}',
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 52),
        ]),
      ),
    );
  }

  /// Hero verde escuro do print com icone de livro, selo do
  /// metodo, RESUMOS branco com o metodo em verde claro fino,
  /// subtitulo em uma linha e a faixa preta de numeros reais
  /// do Estudos, resumos, materias e temas. Tocar nos numeros
  /// abre as Estatisticas que ja existiam no painel antigo.
  Widget _heroMetodo() {
    final (nome, subtitulo) = _nomeSubtituloMetodo();
    final carregandoNumeros = _carregando && _areas.isEmpty;
    String numero(int valor) =>
        carregandoNumeros ? '...' : formatarNumeroCatalogoPrime(valor);
    Widget estatistica(String rotulo, String valor) => Expanded(
          child: InkWell(
            key: Key('resumos-numero-${slugCatalogoPrime(rotulo)}'),
            onTap: _abrirEstatisticas,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(children: [
                FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(rotulo,
                        maxLines: 1,
                        style: const TextStyle(
                        color: Color(0xFF9E9E9E),
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0.6))),
                const SizedBox(height: 5),
                FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(valor,
                        maxLines: 1,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w400))),
              ]),
            ),
          ),
        );
    return ClipRRect(
      borderRadius:
          const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Column(children: [
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFF06231A),
                Color(0xFF0B3D2A),
                Color(0xFF082A1E),
              ],
            ),
          ),
          child: Stack(children: [
            const Positioned(
              right: -18,
              bottom: -26,
              child: Icon(Icons.layers_outlined,
                  size: 120, color: Color(0x1A34D399)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
              child: Row(children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: _verdeResumos707.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: _verdeResumos707.withValues(alpha: 0.45)),
                  ),
                  child: const Icon(Icons.menu_book_outlined,
                      color: _verdeClaroResumos707, size: 36),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                              color: _verdeResumos707
                                  .withValues(alpha: 0.4)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                                color: _verdeTextoResumos707,
                                shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'MÉTODO ${nome.toUpperCase()}',
                            style: const TextStyle(
                                color: _verdeClaroResumos707,
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0.5),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: RichText(
                          maxLines: 1,
                          text: TextSpan(children: [
                            const TextSpan(
                              text: 'RESUMOS ',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3),
                            ),
                            TextSpan(
                              text: nome.toUpperCase(),
                              style: const TextStyle(
                                  color: _verdeClaroResumos707,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w300,
                                  letterSpacing: 0.3),
                            ),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFFC9C9C9), fontSize: 14.5),
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ]),
        ),
        Container(
          color: const Color(0xFF101012),
          child: Row(children: [
            estatistica('RESUMOS', numero(_totalResumos)),
            Container(
                width: 1, height: 46, color: Colors.white.withValues(alpha: 0.08)),
            estatistica('MATÉRIAS', numero(_areas.length)),
            Container(
                width: 1, height: 46, color: Colors.white.withValues(alpha: 0.08)),
            estatistica('TEMAS', numero(_totalTemas)),
          ]),
        ),
      ]),
    );
  }

  /// Migalhas em pilulas verdes do print, metodo e categoria.
  /// A pilula da categoria troca entre Materias, Lei Seca e
  /// Sumulas, a alternancia da regra 645 agora nos 6 metodos.
  Widget _migalhasMetodo() {
    final nome = _nomeSubtituloMetodo().$1;
    final categoria = switch (_categoriaMetodo) {
      'lei-seca' => 'Lei Seca',
      'sumulas' => 'Súmulas',
      _ => 'Matérias',
    };
    Widget pilula(String chave, String texto, VoidCallback onTap) =>
        Material(
          color: _verdeResumos707.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            key: Key(chave),
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                    color: _verdeResumos707.withValues(alpha: 0.55)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                      color: _verdeTextoResumos707, shape: BoxShape.circle),
                ),
                const SizedBox(width: 7),
                Text(texto,
                    style: const TextStyle(
                        color: _verdeTextoResumos707,
                        fontSize: 14,
                        fontWeight: FontWeight.w400)),
              ]),
            ),
          ),
        );
    // Nome longo, Comparativas, encolhe a fileira em vez de
    // estourar a largura do celular.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
      pilula('resumos-migalha-metodo', nome, () {
        setState(() {
          _categoriaMetodo = 'materias';
          _abaArea = 'Todas';
        });
      }),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8),
        child: Icon(Icons.chevron_right, color: Color(0xFF9E9E9E), size: 18),
      ),
      pilula('resumos-migalha-categoria', categoria,
          _mostrarCategoriasMetodo),
      ]),
    );
  }

  void _mostrarCategoriasMetodo() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (contexto) => _folhaPrime(
        contexto,
        titulo: 'Categorias',
        subtitulo: 'Matérias, Lei Seca e Súmulas neste método.',
        icone: Icons.layers_outlined,
        cor: _verdeResumos707,
        filho: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final opcao in const [
              ('materias', 'Matérias'),
              ('lei-seca', 'Lei Seca'),
              ('sumulas', 'Súmulas'),
            ])
              ListTile(
                key: Key('resumos-categoria-${opcao.$1}'),
                title: Text(opcao.$2,
                    style: const TextStyle(color: Colors.white)),
                trailing: _categoriaMetodo == opcao.$1
                    ? const Icon(Icons.check,
                        color: _verdeTextoResumos707)
                    : null,
                onTap: () {
                  Navigator.pop(contexto);
                  setState(() => _categoriaMetodo = opcao.$1);
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Secao do print com barra verde, titulo em caixa alta,
  /// subtitulo, busca verde e abas de pasta das materias.
  Widget _secaoMateriasMetodo() {
    final titulo = _abaArea == 'Todas'
        ? 'MATÉRIAS DE RESUMOS'
        : _nomeCurtoArea(_abaArea).toUpperCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Container(
            width: 5,
            height: 26,
            decoration: BoxDecoration(
              color: _verdeTextoResumos707,
              borderRadius: BorderRadius.circular(999),
              boxShadow: const [
                BoxShadow(color: Color(0x6610B981), blurRadius: 10),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(titulo,
                  maxLines: 1,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.5)),
            ),
          ),
        ]),
        const Padding(
          padding: EdgeInsets.only(left: 15, top: 5),
          child: Text(
            'Acervo completo de temas e tópicos organizados.',
            style: TextStyle(color: Color(0xFF9E9E9E), fontSize: 13.5),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('resumos-busca-preta-padrao'),
          controller: _buscaController,
          focusNode: _focoBusca,
          onChanged: _aoBuscar,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          decoration: InputDecoration(
            hintText: 'Buscar matéria, tema ou tópico',
            hintStyle:
                const TextStyle(color: Color(0xFF9E9E9E), fontSize: 15),
            prefixIcon: const Icon(Icons.search,
                color: _verdeTextoResumos707, size: 24),
            suffixIcon: _busca.isEmpty
                ? null
                : IconButton(
                    key: const Key('resumos-busca-limpar'),
                    tooltip: 'Limpar busca',
                    icon: const Icon(Icons.close,
                        color: Color(0xFF9E9E9E), size: 20),
                    onPressed: () {
                      _buscaController.clear();
                      _aoBuscar('');
                    },
                  ),
            filled: true,
            fillColor: _verdeResumos707.withValues(alpha: 0.08),
            contentPadding: const EdgeInsets.symmetric(vertical: 17),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(
                  color: _verdeResumos707.withValues(alpha: 0.4)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: _verdeTextoResumos707),
            ),
          ),
        ),
        if (_busca.trim().isEmpty) ...[
          const SizedBox(height: 16),
          _abasMateriasMetodo(),
        ],
      ],
    );
  }

  String _nomeCurtoArea(String area) => area.replaceFirst(
      RegExp(r'^Direito\s+(do\s+|da\s+|de\s+)?', caseSensitive: false), '');

  /// Abas de pasta do print, Todas com o total e cada materia
  /// com a contagem real, rolando na horizontal. Tocar numa
  /// materia lista os temas dela, tocar em Todas volta as
  /// materias, igual a mecanica do APP.PRIME.
  Widget _abasMateriasMetodo() {
    final abas = <(String, String, int)>[
      ('Todas', 'TODAS', _totalResumos),
      for (final area in _areas)
        (area.area, _nomeCurtoArea(area.area).toUpperCase(), area.total),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 46,
          child: ListView.builder(
            key: const Key('resumos-abas-materias'),
            scrollDirection: Axis.horizontal,
            itemCount: abas.length,
            itemBuilder: (_, i) {
              final aba = abas[i];
              final ativa = _abaArea == aba.$1;
              return Align(
                alignment: Alignment.centerLeft,
                widthFactor: i == abas.length - 1 ? 1 : 0.96,
                child: Material(
                  color: ativa
                      ? const Color(0xFF12271E)
                      : const Color(0xFF141416),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(16)),
                  child: InkWell(
                    key: Key(
                        'resumos-aba-${slugCatalogoPrime(aba.$1)}'),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16)),
                    onTap: () => setState(() => _abaArea = aba.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(16)),
                        border: Border(
                          top: BorderSide(
                              color: ativa
                                  ? _verdeResumos707.withValues(alpha: 0.6)
                                  : Colors.white.withValues(alpha: 0.06)),
                          left: BorderSide(
                              color: ativa
                                  ? _verdeResumos707.withValues(alpha: 0.6)
                                  : Colors.white.withValues(alpha: 0.06)),
                          right: BorderSide(
                              color: ativa
                                  ? _verdeResumos707.withValues(alpha: 0.6)
                                  : Colors.white.withValues(alpha: 0.06)),
                        ),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(aba.$2,
                            style: TextStyle(
                                color: ativa
                                    ? _verdeTextoResumos707
                                    : const Color(0xFF9E9E9E),
                                fontSize: 12,
                                fontWeight: ativa
                                    ? FontWeight.w400
                                    : FontWeight.w400,
                                letterSpacing: 0.4)),
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: ativa
                                ? _verdeResumos707.withValues(alpha: 0.22)
                                : Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(999),
                            border: ativa
                                ? Border.all(
                                    color: _verdeResumos707
                                        .withValues(alpha: 0.4))
                                : null,
                          ),
                          child: Text('${aba.$3}',
                              style: TextStyle(
                                  color: ativa
                                      ? _verdeClaroResumos707
                                      : const Color(0xFF9E9E9E),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w400)),
                        ),
                      ]),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Container(
            height: 1, color: _verdeResumos707.withValues(alpha: 0.35)),
      ],
    );
  }

  /// Linha numerada do print, quadrado verde com o numero,
  /// nome, contagem e seta, para materia e para tema.
  Widget _linhaNumeradaMetodo({
    required String chave,
    required int indice,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
  }) =>
      Material(
        color: const Color(0xFF202024),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          key: Key(chave),
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _verdeResumos707.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: _verdeResumos707.withValues(alpha: 0.4)),
                ),
                child: Text(
                  (indice + 1).toString().padLeft(2, '0'),
                  style: const TextStyle(
                      color: _verdeTextoResumos707,
                      fontSize: 16,
                      fontWeight: FontWeight.w400),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w400)),
                    const SizedBox(height: 4),
                    Text(subtitulo,
                        style: const TextStyle(
                            color: Color(0xFF9E9E9E), fontSize: 13)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right,
                  color: Color(0xFF9E9E9E), size: 22),
            ]),
          ),
        ),
      );

  /// Atalhos que moravam no painel antigo, Em Alta, Favoritos,
  /// Recentes, Concluidos e Estatisticas, sem perder funcao na
  /// troca para o desenho do print. Ficam depois da lista de
  /// materias, fora da primeira tela do print.
  Widget _atalhosMetodo() {
    final atalhos = <(String, IconData, String, VoidCallback)>[
      ('em-alta', Icons.local_fire_department_outlined, 'Em Alta',
          _abrirEmAlta),
      ('favoritos', Icons.bookmark_border, 'Favoritos',
          () => _abrirAtalhoReferencias('favoritos')),
      ('recentes', Icons.history, 'Recentes',
          () => _abrirAtalhoReferencias('recentes')),
      ('concluidos', Icons.check_circle_outline, 'Concluídos',
          () => _abrirAtalhoReferencias('concluidos')),
      ('estatisticas', Icons.bar_chart_outlined, 'Estatísticas',
          _abrirEstatisticas),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Seus resumos',
            style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w400)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final atalho in atalhos)
              Material(
                color: _verdeResumos707.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  key: Key('resumos-atalho-${atalho.$1}'),
                  borderRadius: BorderRadius.circular(999),
                  onTap: atalho.$4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                          color: _verdeResumos707.withValues(alpha: 0.45)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(atalho.$2,
                          color: _verdeTextoResumos707, size: 18),
                      const SizedBox(width: 7),
                      Text(atalho.$3,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400)),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Color get _corMetodo => visualPainelMetodoResumo(widget.metodoInicial).$1;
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

  /// Card Continuar Estudando do print, regra 707: imagem da
  /// materia com selo TOPICO, rotulo verde, titulo italico,
  /// materia com ponto verde, camadas decorativas e seta.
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
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: const Key('resumos-continuar'),
        borderRadius: BorderRadius.circular(18),
        onTap: () => recente == null ? _abrirArea(area) : _abrirReferencia(recente),
        child: Ink(
          height: 104,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0B3D2A), Color(0xFF06231A)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: _verdeResumos707.withValues(alpha: 0.4)),
          ),
          child: Stack(children: [
            const Positioned(
              right: -14,
              top: 6,
              child: Icon(Icons.layers_outlined,
                  size: 96, color: Color(0x2E34D399)),
            ),
            Row(children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.horizontal(left: Radius.circular(18)),
                child: SizedBox(
                  width: 80,
                  height: 104,
                  child: Stack(fit: StackFit.expand, children: [
                    _CapaMateriaResumo(area: area),
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: ColoredBox(
                        color: Color(0xFF059669),
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 3),
                          child: Text(
                            'TÓPICO',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0.6),
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.menu_book,
                          size: 13, color: _verdeTextoResumos707),
                      const SizedBox(width: 6),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: const Text('CONTINUAR ESTUDANDO',
                              maxLines: 1,
                              style: TextStyle(
                                  color: _verdeTextoResumos707,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0.7)),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 5),
                    Text(titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontStyle: FontStyle.italic,
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w400)),
                    const SizedBox(height: 5),
                    Row(children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                            color: _verdeTextoResumos707,
                            shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(area,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: _verdeClaroResumos707,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w400)),
                      ),
                    ]),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 16),
                child: Icon(Icons.arrow_forward,
                    color: _verdeTextoResumos707, size: 30),
              ),
            ]),
          ]),
        ),
      ),
    );
  }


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
  Widget _listaLeiSecaMetodo() => Column(
        key: const Key('resumos-categoria-lei-seca-lista'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in itensCatalogoVacatio)
            if (item.nome != 'Súmulas')
              _linhaTituloResumo(
                chave: 'resumos-categoria-lei-${item.nome}',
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
  Widget _listaSumulasMetodo() => Column(
        key: const Key('resumos-categoria-sumulas-lista'),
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
              chave: 'resumos-categoria-sumula-$nome',
              titulo: nome,
              icone: Icons.balance,
              cor: const Color(0xFF8B5CF6),
              onTap: widget.onAbrirLegislacao == null
                  ? null
                  : () => widget.onAbrirLegislacao!('Súmulas'),
            ),
        ],
      );

  /// Tela do metodo no desenho do print, regra 707: topo com
  /// voltar e titulo, hero verde com numeros reais, migalhas,
  /// Continuar Estudando, secao Materias de Resumos com busca,
  /// abas de pasta e lista numerada preguiçosa com builder,
  /// sem shrinkWrap novo, regra 705 mantida. Abaixo da lista
  /// ficam atalhos, Explorar Catalogo, piloto do Codigo Penal
  /// do metodo e Lei Seca por artigo, funcoes que ja existiam.
  Widget _telaAreas(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 32.0 : 16.0;
    final buscando = _busca.trim().isNotEmpty;
    final temasAba = _abaArea == 'Todas'
        ? const <TemaCatalogoPrime>[]
        : (areaCatalogoPrime(_catalogo, _abaArea)?.temas ??
            const <TemaCatalogoPrime>[]);
    Widget conteudo(Widget filho) => Padding(
          padding: EdgeInsets.symmetric(horizontal: margem),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1024),
              child: filho,
            ),
          ),
        );
    final itens = <Widget>[
      _cabecalhoMetodo(context),
      _heroMetodo(),
      const SizedBox(height: 22),
    ];
    if (!buscando) {
      itens.add(conteudo(_migalhasMetodo()));
      itens.add(const SizedBox(height: 20));
      if (_categoriaMetodo == 'materias') {
        itens.add(conteudo(_continuarEstudando()));
        itens.add(const SizedBox(height: 28));
      }
    }
    if (buscando) {
      itens.add(conteudo(_secaoMateriasMetodo()));
      itens.add(const SizedBox(height: 18));
      itens.add(conteudo(_resultadosDaBusca()));
    } else if (_categoriaMetodo == 'lei-seca') {
      itens.add(conteudo(_listaLeiSecaMetodo()));
    } else if (_categoriaMetodo == 'sumulas') {
      itens.add(conteudo(_listaSumulasMetodo()));
    } else if (_carregando && _areas.isEmpty) {
      itens.add(conteudo(_secaoMateriasMetodo()));
      itens.add(const SizedBox(height: 18));
      itens.add(conteudo(const EsqueletoListaAudioEstudos()));
    } else if (_erro) {
      itens.add(conteudo(_secaoMateriasMetodo()));
      itens.add(conteudo(_estado(
          'Não foi possível carregar os resumos agora.',
          tentarDeNovo: _carregarAreas)));
    } else if (_areas.isEmpty) {
      itens.add(conteudo(_secaoMateriasMetodo()));
      itens.add(conteudo(_estado('Nenhum resumo importado ainda.')));
    } else {
      itens.add(conteudo(_secaoMateriasMetodo()));
      itens.add(const SizedBox(height: 18));
      if (_abaArea == 'Todas') {
        for (var i = 0; i < _areas.length; i++) {
          final area = _areas[i];
          itens.add(conteudo(Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _linhaNumeradaMetodo(
              chave: 'resumos-area-${slugCatalogoPrime(area.area)}',
              indice: i,
              titulo: area.area,
              subtitulo:
                  '${formatarNumeroCatalogoPrime(area.total)} ${area.total == 1 ? 'resumo' : 'resumos'}',
              onTap: () => _abrirArea(area.area),
            ),
          )));
        }
      } else if (temasAba.isEmpty) {
        itens.add(conteudo(_estado(
          'Nenhum tema listado nesta matéria ainda.',
          tentarDeNovo: () => _abrirArea(_abaArea),
        )));
      } else {
        for (var i = 0; i < temasAba.length; i++) {
          final tema = temasAba[i];
          itens.add(conteudo(Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _linhaNumeradaMetodo(
              chave:
                  'resumos-tema-aba-${slugCatalogoPrime(_abaArea)}-${slugCatalogoPrime(tema.tema)}',
              indice: i,
              titulo: tema.tema,
              subtitulo:
                  '${formatarNumeroCatalogoPrime(tema.total)} ${tema.total == 1 ? 'tópico' : 'tópicos'}',
              onTap: () => _abrirTema(tema.tema, areaInformada: _abaArea),
            ),
          )));
        }
      }
      itens.add(const SizedBox(height: 12));
      itens.add(conteudo(Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _atalhosMetodo(),
          const SizedBox(height: 24),
          ExplorarCatalogoVacatio(
            contagens: widget.contagensLegislacao,
            corDestaque: _verdeResumos707,
            onVerTodos: widget.onVerTodaLegislacao,
            onItem: widget.onAbrirLegislacao == null
                ? null
                : (item) => widget.onAbrirLegislacao!(item.nome),
          ),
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
                      const SizedBox(height: 24),
                      SecaoResumosLeiSeca(
                          metodoInicial: widget.metodoInicial),
        ],
      )));
    }
    itens.add(const SizedBox(height: 48));
    return Stack(children: [
      ListView.builder(
        controller: _rolagemAreas,
        padding: EdgeInsets.zero,
        itemCount: itens.length,
        itemBuilder: (_, i) => itens[i],
      ),
      BotoesFlutuantesVoltarPesquisarColunaEstudos(
        rolagem: _rolagemAreas,
        cor: _verdeResumos707,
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

