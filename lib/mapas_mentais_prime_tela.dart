// Parte de mapas_mentais_prime.dart, regra 598: arquivo gigante quebrado por

part of 'mapas_mentais_prime.dart';

class TelaMapasMentaisPrime extends StatefulWidget {
  const TelaMapasMentaisPrime({
    super.key,
    this.onVoltar,
    this.carregarCatalogo,
    this.carregarLeis,
    this.carregarArtigos,
    this.carregarProntos,
    this.gerarVisual,
    this.podeGerar,
  });

  final VoidCallback? onVoltar;
  final CarregadorCatalogoMapa? carregarCatalogo;
  final CarregadorLeisMapa? carregarLeis;
  final CarregadorArtigosMapa? carregarArtigos;
  final CarregadorProntosMapa? carregarProntos;
  final GeradorVisualMapa? gerarVisual;
  final bool? podeGerar;

  @override
  State<TelaMapasMentaisPrime> createState() => _TelaMapasMentaisPrimeState();
}

class _TelaMapasMentaisPrimeState extends State<TelaMapasMentaisPrime> {
  List<AreaCatalogoPrime> _catalogo = const [];
  List<ItemMapaPrime> _leis = const [];
  Map<String, VisualMapaPrime> _prontos = const {};
  int? _totalMapasDisponiveis;
  List<String> _favoritos = const [];
  List<String> _recentes = const [];
  List<String> _sugeridosBanco = const [];
  List<ItemSobreMapaPrime> _sobreBanco = const [];
  Map<String, Map<String, dynamic>> _metadados = const {};
  String _categoria = 'constituicoes';
  String _filtro = 'todos';
  String _busca = '';
  String _buscaDetalhe = '';
  int _limite = 30;
  int _limiteArtigosMapa = 60;

  String _abaArtigosLei = 'todos';

  Map<String, ProgressoEstruturaEstudos>? _progressoEstruturaCache;
  Map<String, ProgressoEstruturaEstudos> get _progressoEstrutura =>
      _progressoEstruturaCache ??= const {};
  set _progressoEstrutura(Map<String, ProgressoEstruturaEstudos> valor) =>
      _progressoEstruturaCache = valor;
  String _chaveAlturaArtigosMapa = '';
  double _alturaCardArtigosMapa = 76;
  ItemMapaPrime? _item;
  TemaCatalogoPrime? _tema;
  List<TemaCatalogoPrime> _temas = const [];
  List<SubtemaCatalogoPrime> _subtemas = const [];
  List<ArtigoMapaPrime> _artigos = const [];
  bool _carregando = true;
  bool _carregandoDetalhe = false;

  int _geracaoDetalhe = 0;
  bool _gerando = false;
  bool? _podeGerar;
  String? _erroCatalogo;
  final _buscaController = TextEditingController();
  final _buscaDetalheController = TextEditingController();
  Timer? _timerBuscaGlobal;
  // Regra 705: indice normalizado da busca global, pronto uma
  // vez por identidade do catalogo e das leis. Antes cada
  // tecla normalizava os cerca de 3.942 itens de novo.
  List<AreaCatalogoPrime>? _catalogoIndiceCache;
  List<ItemMapaPrime>? _leisIndiceCache;
  List<(String, String, ItemMapaPrime, bool)> _indiceBuscaGlobalCache =
      const [];
  // Favoritos em conjunto memoizado por identidade da lista:
  // contains em lista era varredura por card.
  List<String>? _fonteFavoritosSet;
  Set<String> _favoritosSetCache = const {};
  Set<String> get _favoritosSet {
    if (!identical(_fonteFavoritosSet, _favoritos)) {
      _fonteFavoritosSet = _favoritos;
      _favoritosSetCache = _favoritos.toSet();
    }
    return _favoritosSetCache;
  }
  // Concluidos por item da folha de categoria, mapa pronto uma
  // vez por identidade do progresso.
  Map<String, ProgressoEstruturaEstudos>? _fonteConcluidosItem;
  Map<String, int> _concluidosPorItemCache = const {};
  Map<String, int> get _concluidosPorItem {
    final fonte = _progressoEstrutura;
    if (identical(_fonteConcluidosItem, fonte)) {
      return _concluidosPorItemCache;
    }
    final contagens = <String, int>{};
    for (final entrada in fonte.entries) {
      if (!entrada.value.concluida) continue;
      contagens[entrada.key] = (contagens[entrada.key] ?? 0) + 1;
      var corte = entrada.key.indexOf('#');
      while (corte >= 0) {
        final prefixo = entrada.key.substring(0, corte);
        contagens[prefixo] = (contagens[prefixo] ?? 0) + 1;
        corte = entrada.key.indexOf('#', corte + 1);
      }
    }
    _fonteConcluidosItem = fonte;
    _concluidosPorItemCache = contagens;
    return contagens;
  }

  @override
  void initState() {
    super.initState();
    _podeGerar = widget.podeGerar;
    _carregar();
  }

  @override
  void dispose() {
    _timerBuscaGlobal?.cancel();
    _buscaController.dispose();
    _buscaDetalheController.dispose();
    super.dispose();
  }

  List<ItemMapaPrime> get _materias {
    if (_catalogo.isEmpty) {
      return [
        for (final materia in _materiasBaseMapa)
          ItemMapaPrime(
            key: 'materia:${slugCatalogoPrime(materia.$1)}',
            label: materia.$1,
            sub: materia.$2,
            contexto:
                'Matéria jurídica brasileira: ${materia.$1}. Panorama geral dos institutos centrais da disciplina.',
            categoria: 'materias',
            area: areaCatalogoMapaPrime(materia.$1),
          ),
      ];
    }
    return [
      for (final area in _catalogo)
        ItemMapaPrime(
          key: 'materia:${slugCatalogoPrime(area.area)}',
          label: area.area,
          sub:
              '${formatarNumeroCatalogoPrime(area.total)} tópicos · ${area.temas.length} temas',
          contexto:
              'Matéria jurídica brasileira: ${area.area}. Panorama geral dos institutos centrais da disciplina.',
          categoria: 'materias',
          area: area.area,
        ),
    ];
  }

  List<ItemMapaPrime> get _sumulas => [
    for (final item in _sumulasMapa)
      ItemMapaPrime(
        key: 'juris:${item.$1}',
        label: item.$2,
        sub: item.$3,
        contexto:
            'Jurisprudência brasileira: ${item.$2}. ${item.$3}. Use apenas entendimentos efetivamente consolidados.',
        categoria: 'sumulas',
      ),
  ];

  List<ItemMapaPrime> _itensCategoria(String categoria) {
    if (categoria == 'materias') return _materias;
    if (categoria == 'sumulas') return _sumulas;
    return _leis.where((item) => item.categoria == categoria).toList();
  }

  List<ItemMapaPrime> get _todosItens => [..._materias, ..._leis, ..._sumulas];

  Future<void> _carregar() async {
    unawaited(_carregarPrefs());
    unawaited(_carregarPermissao());
    unawaited(_carregarIndiceProntos());
    try {
      final resultados = await Future.wait<Object?>([
        (widget.carregarCatalogo ?? carregarCatalogoResumosPrime)().catchError(
          (_) => const <AreaCatalogoPrime>[],
        ),
        (widget.carregarLeis ?? carregarLeisMapaPrime)().catchError(
          (_) => const <ItemMapaPrime>[],
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _catalogo = resultados[0] as List<AreaCatalogoPrime>;
        _leis = resultados[1] as List<ItemMapaPrime>;
        _carregando = false;
        _erroCatalogo = _catalogo.isEmpty && _leis.isEmpty
            ? 'Não foi possível carregar o catálogo de mapas agora.'
            : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erroCatalogo = 'Não foi possível carregar o catálogo de mapas agora.';
      });
    }
  }

  Future<void> _carregarIndiceProntos() async {
    try {
      final partes = await Future.wait<List<VisualMapaPrime>>([
        carregarProntosPilotoMapaPrime().catchError(
          (_) => const <VisualMapaPrime>[],
        ),
        (widget.carregarProntos ?? carregarProntosMapaPrime)().catchError(
          (_) => const <VisualMapaPrime>[],
        ),
      ]);
      if (!mounted) return;
      final todos = [...partes[0], ...partes[1]];
      final comConteudo = [
        for (final visual in todos)
          if (visual.conteudo.isNotEmpty) visual,
      ];
      final aprofundados = {
        for (final visual in aprofundarVisuaisMapaPrime(comConteudo))
          '${visual.itemKey}|${visual.tipo}': visual,
      };
      final prontos = [
        for (final visual in todos)
          aprofundados['${visual.itemKey}|${visual.tipo}'] ?? visual,
      ];
      setState(() {
        _prontos = {
          ..._prontos,
          for (final visual in prontos) visual.itemKey: visual,
          for (final visual in prontos)
            '${visual.itemKey}|${visual.tipo}': visual,
        };
        _totalMapasDisponiveis = contarMapasMentaisDisponiveisMapaPrime(
          prontos,
        );
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'mapas_mentais_prime');
    }
  }

  Future<void> _carregarPermissao() async {
    if (_podeGerar != null) return;
    try {
      final gateway = SupabaseContaGateway();
      final perfil = await gateway.perfil();
      final assinatura = await gateway.assinatura(perfil);
      if (mounted) setState(() => _podeGerar = assinatura.premium);
    } catch (_) {
      if (mounted) setState(() => _podeGerar = false);
    }
  }

  Future<List<String>> _lerChaves(String chave) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(chave);
      if (bruto == null || bruto.isEmpty) return const [];
      return (jsonDecode(bruto) as List)
          .map(_txt)
          .where((e) => e.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _carregarPrefs() async {
    final leituras = await Future.wait<Object?>([
      _lerChaves('vj:favoritos'),
      _lerChaves('vj:recentes'),
      lerFavoritosConta('mapas_mentais'),
      carregarFuncoesMapasPrime(),
      ServicoEstruturaProgressoEstudos.ler(funcaoEstruturaMapas),
    ]);
    final favoritos = leituras[0] as List<String>;
    final recentes = leituras[1] as List<String>;
    final favoritosConta = leituras[2] as Set<String>;
    var metadados = <String, Map<String, dynamic>>{};
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString('vj:metadados');
      if (bruto != null && bruto.isNotEmpty) {
        final dec = jsonDecode(bruto);
        if (dec is Map) {
          metadados = dec.map(
            (chave, valor) => MapEntry(
              chave.toString(),
              valor is Map
                  ? valor.cast<String, dynamic>()
                  : <String, dynamic>{},
            ),
          );
        }
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'mapas_mentais_prime');
    }
    final funcoes = leituras[3] as FuncoesMapasPrime;
    final progressoEstrutura =
        leituras[4] as Map<String, ProgressoEstruturaEstudos>;
    if (!mounted) return;
    setState(() {
      _progressoEstrutura = progressoEstrutura;
      _favoritos = {
        ...funcoes.favoritos,
        ...favoritosConta,
        ...favoritos,
        for (final entrada in progressoEstrutura.entries)
          if (entrada.value.favorito) entrada.key,
      }.toList();
      _recentes = {...funcoes.recentes, ...recentes}.take(60).toList();
      _metadados = {...funcoes.metadados, ...metadados};
      _sugeridosBanco = funcoes.sugeridos;
      _sobreBanco = funcoes.sobre;
    });
  }

  Future<void> _guardarPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('vj:favoritos', jsonEncode(_favoritos));
      await prefs.setString(
        'vj:recentes',
        jsonEncode(_recentes.take(60).toList()),
      );
      await prefs.setString('vj:metadados', jsonEncode(_metadados));
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'mapas_mentais_prime');
    }
  }

  void _registrarMetadado(
    String chave, {
    required ItemMapaPrime item,
    required String label,
    String tema = '',
    String subtema = '',
    String artigo = '',
  }) {
    _metadados = {
      ..._metadados,
      chave: {
        'label': label,
        'categoria': item.categoria,
        'item_key': item.key,
        'item_label': item.label,
        'area': item.area,
        'slug': item.slug,
        'lei_id': item.leiId,
        'tema': tema,
        'subtema': subtema,
        'artigo': artigo,
      },
    };
  }

  Future<void> _alternarFavorito(
    String chave, {
    required ItemMapaPrime item,
    required String label,
    String tema = '',
    String subtema = '',
    String artigo = '',
  }) async {
    final novo = !_favoritosSet.contains(chave);
    _registrarMetadado(
      chave,
      item: item,
      label: label,
      tema: tema,
      subtema: subtema,
      artigo: artigo,
    );
    setState(() {
      _favoritos = novo
          ? [chave, ..._favoritos.where((e) => e != chave)]
          : _favoritos.where((e) => e != chave).toList();
    });
    await _guardarPrefs();
    unawaited(ServicoEstruturaProgressoEstudos.registrar(
        funcaoEstruturaMapas, chave,
        favorito: novo));
    unawaited(gravarFavoritoConta('mapas_mentais', chave, novo));
    unawaited(
      gravarFavoritoMapaPrime(chave, _metadados[chave] ?? const {}, novo),
    );
  }

  Future<void> _marcarRecente(
    String chave, {
    required ItemMapaPrime item,
    required String label,
    String tema = '',
    String subtema = '',
    String artigo = '',
  }) async {
    _registrarMetadado(
      chave,
      item: item,
      label: label,
      tema: tema,
      subtema: subtema,
      artigo: artigo,
    );
    setState(() {
      _recentes = [
        chave,
        ..._recentes.where((e) => e != chave),
      ].take(60).toList();
    });
    await _guardarPrefs();
    unawaited(ServicoEstruturaProgressoEstudos.registrar(
        funcaoEstruturaMapas, chave,
        abertura: true));
    unawaited(registrarUsoFuncao('mapas_mentais', referencia: chave));
    unawaited(registrarRecenteMapaPrime(chave, _metadados[chave] ?? const {}));
    unawaited(
      registrarSessaoEstudo(
        mode: 'mapas_mentais',
        total: 1,
        correct: 1,
        tabelaNome: item.label,
        artigoNumero: artigo.isNotEmpty ? artigo : subtema,
      ),
    );
  }

  Future<void> _abrirItem(ItemMapaPrime item, {TemaCatalogoPrime? tema}) async {
    final geracao = ++_geracaoDetalhe;
    _buscaDetalheController.clear();
    setState(() {
      _categoria = item.categoria == 'previdenciario'
          ? 'leis_especiais'
          : item.categoria;
      _item = item;
      _tema = tema;
      _buscaDetalhe = '';
      _limiteArtigosMapa = 60;
      _abaArtigosLei = 'todos';
      _temas = const [];
      _subtemas = const [];
      _artigos = item.categoria == 'materias'
          ? const []
          : artigosMapaPrimeEmCache(item) ?? const [];
      _carregandoDetalhe = _artigos.isEmpty;
      _filtro = 'todos';
    });
    try {
      if (item.categoria == 'materias') {
        final nomeArea = areaCatalogoMapaPrime(
          item.area.isEmpty ? item.label : item.area,
        );
        var area = areaCatalogoPrime(_catalogo, nomeArea);
        if (area == null && _catalogo.isEmpty) {
          try {
            final catalogo =
                await (widget.carregarCatalogo ??
                        carregarCatalogoResumosPrime)()
                    .timeout(const Duration(seconds: 12));
            if (!mounted || geracao != _geracaoDetalhe) return;
            if (catalogo.isNotEmpty) {
              setState(() => _catalogo = catalogo);
              area = areaCatalogoPrime(_catalogo, nomeArea);
            }
          } catch (_) {
          }
        }
        var temas = area?.temas ?? const <TemaCatalogoPrime>[];
        if (temas.isEmpty && _dbMapas != null) {
          try {
            final banco = await carregarTemasResumos(
              nomeArea,
            ).timeout(const Duration(seconds: 12));
            temas = [
              for (final t in banco)
                TemaCatalogoPrime(
                  tema: t.tema,
                  total: t.total,
                  subtemas: const [],
                ),
            ];
          } catch (erro, stack) {
            registrarErroEstudos(erro, stack, 'mapas_mentais_prime');
          }
        }
        if (!mounted || geracao != _geracaoDetalhe || _item?.key != item.key) {
          return;
        }
        setState(() {
          _temas = temas;
          _carregandoDetalhe = false;
        });
        if (tema != null) await _abrirTema(tema);
      } else if (item.categoria == 'sumulas' ||
          item.categoria == 'jurisprudencia') {
        if (mounted) setState(() => _carregandoDetalhe = false);
      } else {
        final artigos =
            await (widget.carregarArtigos ?? carregarArtigosMapaPrime)(item)
                .catchError((_) => const <ArtigoMapaPrime>[]);
        if (!mounted || geracao != _geracaoDetalhe || _item?.key != item.key) {
          return;
        }
        setState(() {
          _artigos = artigos;
          _carregandoDetalhe = false;
        });
      }
    } catch (_) {
      if (mounted && geracao == _geracaoDetalhe) {
        setState(() => _carregandoDetalhe = false);
      }
    }
  }

  Future<void> _abrirTema(TemaCatalogoPrime tema) async {
    final item = _item;
    if (item == null) return;
    final geracao = ++_geracaoDetalhe;
    _buscaDetalheController.clear();
    setState(() {
      _tema = tema;
      _buscaDetalhe = '';
      _subtemas = tema.subtemas;
      _carregandoDetalhe = tema.subtemas.isEmpty;
    });
    if (tema.subtemas.isNotEmpty) return;
    try {
      final banco = await carregarSubtemasResumos(
        areaCatalogoMapaPrime(item.area.isEmpty ? item.label : item.area),
        tema.tema,
      ).timeout(const Duration(seconds: 12));
      if (!mounted || geracao != _geracaoDetalhe || _tema?.tema != tema.tema) {
        return;
      }
      setState(() {
        _subtemas = [
          for (final resumo in banco)
            SubtemaCatalogoPrime(
              id: resumo.id,
              subtema: resumo.titulo,
              ordem: '${resumo.ordemSubtema ?? ''}',
            ),
        ];
        _carregandoDetalhe = false;
      });
    } catch (_) {
      if (mounted && geracao == _geracaoDetalhe) {
        setState(() => _carregandoDetalhe = false);
      }
    }
  }

  void _voltar() {
    _geracaoDetalhe++;
    if (_tema != null) {
      setState(() {
        _tema = null;
        _subtemas = const [];
        _carregandoDetalhe = false;
        _buscaDetalhe = '';
      });
      _buscaDetalheController.clear();
      return;
    }
    if (_item != null) {
      setState(() {
        _item = null;
        _temas = const [];
        _subtemas = const [];
        _carregandoDetalhe = false;
        _buscaDetalhe = '';
      });
      _buscaDetalheController.clear();
      return;
    }
    if (_filtro != 'todos') {
      setState(() => _filtro = 'todos');
      return;
    }
    if (widget.onVoltar != null) {
      widget.onVoltar!();
    } else {
      Navigator.maybePop(context);
    }
  }

  Future<void> _solicitarGeracao({
    required ItemMapaPrime item,
    String sub = '',
    String kind = 'artigo',
    String temaPai = '',
    String contextoExtra = '',
  }) async {
    final chave = chaveMapaPrime(
      item,
      temaPai.isEmpty ? sub : '$temaPai $sub',
      kind,
    );
    final rotulo = sub.isEmpty
        ? item.label
        : kind == 'tema'
        ? '${item.label} · ${temaPai.isEmpty ? sub : '$temaPai · $sub'}'
        : '${item.label} · Art. ${sub.replaceFirst(RegExp(r'^art\.?\s*', caseSensitive: false), '')}';
    final prontosTipos = <String>{
      for (final formato in formatosMapaPrime.keys)
        if (_prontos.containsKey('$chave|$formato')) formato,
    };
    if (prontosTipos.isEmpty &&
        _podeGerar == false &&
        widget.gerarVisual == null) {
      await _mostrarPremium();
      return;
    }
    final tipo = await _escolherFormato(prontosTipos: prontosTipos);
    if (tipo == null || !mounted) return;
    final prontoTipo = _prontos['$chave|$tipo'];
    if (prontoTipo != null) {
      await _abrirVisual(
        prontoTipo,
        item: item,
        chave: chave,
        label: rotulo,
        tema: temaPai,
        subtema: sub,
      );
      return;
    }
    if (_podeGerar == false && widget.gerarVisual == null) {
      await _mostrarPremium();
      return;
    }
    setState(() => _gerando = true);
    try {
      final contexto = [
        item.contexto,
        if (sub.isNotEmpty && kind == 'tema')
          'Foque no subtópico "$sub"${temaPai.isEmpty ? '' : ', dentro de "$temaPai"'}.',
        if (sub.isNotEmpty && kind == 'artigo') 'Foque no artigo $sub.',
        if (contextoExtra.isNotEmpty) contextoExtra,
      ].join(' ');
      final visual = await (widget.gerarVisual ?? gerarVisualMapaPrime)(
        tipo: tipo,
        categoria: item.categoria,
        itemKey: chave,
        itemLabel: rotulo,
        contexto: contexto,
      );
      if (!mounted) return;
      final mapaNovoNaCapa =
          visual.tipo == 'mapa_mental' &&
          !_prontos.containsKey('${visual.itemKey}|mapa_mental');
      setState(() {
        _prontos = {
          ..._prontos,
          visual.itemKey: visual,
          '${visual.itemKey}|${visual.tipo}': visual,
        };
        if (mapaNovoNaCapa && _totalMapasDisponiveis != null) {
          _totalMapasDisponiveis = _totalMapasDisponiveis! + 1;
        }
      });
      await _abrirVisual(
        visual,
        item: item,
        chave: chave,
        label: rotulo,
        tema: temaPai,
        subtema: sub,
      );
    } catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            erro is GeracaoMapaPrimeException
                ? erro.mensagem
                : 'Não foi possível gerar no momento.',
          ),
          duration: const Duration(seconds: 6),
        ),
      );
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  Future<void> _abrirVisual(
    VisualMapaPrime visual, {
    required ItemMapaPrime item,
    required String chave,
    required String label,
    String tema = '',
    String subtema = '',
  }) async {
    if (visual.conteudo.isEmpty) {
      setState(() => _gerando = true);
      try {
        final doItem = await carregarConteudoVisualMapaPrime(visual);
        if (!mounted) return;
        if (doItem.isNotEmpty) {
          setState(() {
            _prontos = {
              ..._prontos,
              for (final v in doItem) v.itemKey: v,
              for (final v in doItem) '${v.itemKey}|${v.tipo}': v,
            };
          });
          visual = doItem.firstWhere(
            (v) => v.tipo == visual.tipo,
            orElse: () => doItem.first,
          );
        }
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'mapas_mentais_prime');
      } finally {
        if (mounted) setState(() => _gerando = false);
      }
      if (!mounted) return;
      if (visual.conteudo.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível abrir este mapa agora. Confira a conexão e tente de novo.',
            ),
            duration: Duration(seconds: 6),
          ),
        );
        return;
      }
    }
    await _marcarRecente(
      chave,
      item: item,
      label: label,
      tema: tema,
      subtema: subtema,
    );
    if (!mounted) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => VisualizadorMapaPrime(visual: visual)),
    );
    final progresso =
        await ServicoEstruturaProgressoEstudos.ler(funcaoEstruturaMapas);
    if (mounted) setState(() => _progressoEstrutura = progresso);
  }

  Future<String?> _escolherFormato({Set<String> prontosTipos = const {}}) {
    final principal = formatosMapaPrime.entries.firstWhere(
      (entrada) => entrada.key == 'mapa_mental',
    );
    final outros = formatosMapaPrime.entries
        .where((entrada) => entrada.key != 'mapa_mental')
        .toList();
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (contexto) => SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: const BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Escolha o Formato Visual',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.pop(contexto),
                      icon: const Icon(Icons.close, color: _muted),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _cardEscolhaFormato(
                  contexto,
                  principal,
                  principal: true,
                  pronto: prontosTipos.contains(principal.key),
                  ordem: 0,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Outros formatos',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 10),
                for (final (indice, entrada) in outros.indexed) ...[
                  _cardEscolhaFormato(
                    contexto,
                    entrada,
                    principal: false,
                    pronto: prontosTipos.contains(entrada.key),
                    ordem: indice + 1,
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cardEscolhaFormato(
    BuildContext contexto,
    MapEntry<String, (String, String, Color, IconData)> entrada, {
    required bool principal,
    // quebrar no hot reload quando a assinatura muda, regra 57.
    bool pronto = false,
    int ordem = 0,
  }) {
    final raio = BorderRadius.circular(principal ? 18 : 14);
    final icone = Container(
      width: principal ? 58 : 40,
      height: principal ? 58 : 40,
      decoration: BoxDecoration(
        color: _roxo.withValues(alpha: principal ? 0.30 : 0.14),
        shape: BoxShape.circle,
        border: principal
            ? Border.all(color: _roxoClaro.withValues(alpha: 0.7))
            : null,
      ),
      child: Icon(
        entrada.value.$4,
        color: entrada.value.$3,
        size: principal ? 32 : 23,
      ),
    );
    final textos = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            entrada.value.$1,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              color: Colors.white,
              fontSize: principal ? 19 : 14.5,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        SizedBox(height: principal ? 5 : 4),
        if (principal)
          Text(
            entrada.value.$2,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontSize: 13,
              height: 1.25,
            ),
          )
        else
          Text(
            entrada.value.$2,
            maxLines: 3,
            softWrap: true,
            overflow: TextOverflow.visible,
            style: const TextStyle(color: _muted, fontSize: 12.5, height: 1.3),
          ),
      ],
    );
    final botao = _BotaoAcessarFormato(
      key: Key('mapas-acessar-${entrada.key}'),
      principal: principal,
      pronto: pronto,
      ordem: ordem,
    );
    return Material(
      key: Key('mapas-formato-${entrada.key}'),
      color: Colors.transparent,
      borderRadius: raio,
      child: InkWell(
        borderRadius: raio,
        onTap: () => Navigator.pop(contexto, entrada.key),
        child: Container(
          constraints: BoxConstraints(minHeight: principal ? 148 : 96),
          padding: EdgeInsets.zero,
          decoration: BoxDecoration(
            borderRadius: raio,
            gradient: principal
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF3B1470), Color(0xFF1D1033)],
                  )
                : null,
            color: principal ? null : const Color(0xFF17171A),
            border: Border.all(
              color: principal ? _roxo : _borda,
              width: principal ? 1.6 : 1,
            ),
            boxShadow: principal
                ? [
                    BoxShadow(
                      color: _roxo.withValues(alpha: 0.28),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: principal
              ? ClipRRect(
                  borderRadius: raio,
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        key: Key('mapas-termos-juridicos-subindo'),
                        child: _TermosJuridicosSubindo(),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                icone,
                                const SizedBox(width: 16),
                                Expanded(child: textos),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: botao,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      icone,
                      const SizedBox(width: 13),
                      Expanded(child: textos),
                      const SizedBox(width: 10),
                      botao,
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _mostrarPremium() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (contexto) => SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
          decoration: const BoxDecoration(
            color: Color(0xFF2E3036),
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            border: Border(top: BorderSide(color: _borda)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: _roxo.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(color: _roxo.withValues(alpha: 0.4)),
                ),
                child: const Icon(
                  Icons.workspace_premium_outlined,
                  color: _roxoClaro,
                  size: 29,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Mapas Mentais Premium',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'A geração de um novo mapa é Premium. Mapas já prontos continuam abertos para leitura.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.pop(contexto),
                style: FilledButton.styleFrom(backgroundColor: _roxo),
                child: const Text('Entendi'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 2026-12-24: sem isso o voltar do Android fechava a rota
    // com carga de detalhe pendente e a tela parecia travada.
    return PopScope(
      canPop: _item == null && _tema == null && _filtro == 'todos',
      onPopInvokedWithResult: (fechou, _) {
        if (!fechou) _voltar();
      },
      child: Material(
        color: _fundo,
        child: Stack(
          children: [
            _item == null ? _telaCatalogo(context) : _telaDetalhe(context),
            if (_gerando) _overlayGerando(),
          ],
        ),
      ),
    );
  }

  Widget _overlayGerando() => Positioned.fill(
    child: ColoredBox(
      color: Colors.black.withValues(alpha: 0.86),
      child: Center(
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _borda),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 62,
                height: 62,
                child: CircularProgressIndicator(color: _roxo, strokeWidth: 3),
              ),
              SizedBox(height: 18),
              _LinhaGeracao('Analisando legislação e doutrina...'),
              _LinhaGeracao('Estruturando tópicos e conexões...'),
              _LinhaGeracao('Renderizando material visual...'),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _telaCatalogo(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 56.0 : 16.0;
    final buscaAtiva = _busca.trim().isNotEmpty;
    final itens = buscaAtiva
        ? _resultadosBuscaGlobal()
        : filtrarItensMapaPrime(_itensCategoria(_categoria), _busca);
    Widget conteudo(Widget filho) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1400),
        child: filho,
      ),
    );
    Widget gradeOuEstado() => _carregando
        ? const Padding(
            padding: EdgeInsets.symmetric(vertical: 70),
            child: Center(child: CircularProgressIndicator(color: _roxo)),
          )
        : _erroCatalogo != null && itens.isEmpty
        ? _estado(_erroCatalogo!, tentar: _carregar)
        : _gradeItens(itens);
    final alturaCapa = _alturaCapaMapas(context, desktop);
    return CustomScrollView(
      slivers: [
        // Busca encaixada atras da capa, igual ao Inicio: o bloco
        // grafite com brilho prata e elementos juridicos subindo
        // sobe 32 por tras dos cantos arredondados da capa e a
        // pilula branca fica por cima dele, nunca solta no preto.
        SliverToBoxAdapter(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  top: desktop ? alturaCapa : alturaCapa - 32,
                ),
                child: _buscaInicioMapas(desktop),
              ),
              _hero(context),
            ],
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(margem, 14, margem, 0),
          sliver: SliverToBoxAdapter(child: conteudo(_atalhosForaCapa())),
        ),
        if (buscaAtiva) ...[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, 16, margem, 12),
            sliver: SliverToBoxAdapter(
              child: conteudo(
                Text(
                  '${itens.length} resultado${itens.length == 1 ? '' : 's'} em matérias, temas, constituições, códigos, estatutos, leis e súmulas',
                  style: const TextStyle(color: _muted, fontSize: 12.5),
                ),
              ),
            ),
          ),
          if (_carregando || (_erroCatalogo != null && itens.isEmpty) || itens.isEmpty)
            SliverPadding(padding: EdgeInsets.fromLTRB(margem, 0, margem, 48), sliver: SliverToBoxAdapter(child: conteudo(gradeOuEstado())))
          else ...[
            // Grade preguicosa de verdade, regra 694: SliverGrid monta so o perto da tela.
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margem, 0, margem, 0),
              sliver: SliverGrid.builder(
                itemCount: itens.take(_limite).length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: (MediaQuery.sizeOf(context).width - margem * 2) >= 1200 ? 6 : (MediaQuery.sizeOf(context).width - margem * 2) >= 960 ? 5 : (MediaQuery.sizeOf(context).width - margem * 2) >= 720 ? 4 : (MediaQuery.sizeOf(context).width - margem * 2) >= 520 ? 3 : 2, crossAxisSpacing: 11, mainAxisSpacing: 11, mainAxisExtent: 132),
                itemBuilder: (_, i) => _cartaoPasta(itens[i], i),
              ),
            ),
            SliverPadding(padding: EdgeInsets.fromLTRB(margem, 16, margem, 48), sliver: SliverToBoxAdapter(child: itens.length > _limite ? OutlinedButton(onPressed: () => setState(() => _limite += 30), style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: _borda), padding: const EdgeInsets.symmetric(vertical: 14)), child: Text('Carregar mais itens (${itens.length - _limite} restantes)...')) : const SizedBox.shrink())),
          ],
        ]
        else ...[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, 20, desktop ? margem : 0, 0),
            sliver: SliverToBoxAdapter(child: conteudo(_secaoAreasCarrossel())),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, 24, margem, 0),
            sliver: SliverToBoxAdapter(
              child: conteudo(_explorarCatalogoMapa()),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margem, 24, margem, 48),
            sliver: SliverToBoxAdapter(child: conteudo(_secaoAreasLista())),
          ),
        ],
      ],
    );
  }

  /// Indice da busca global: texto normalizado, chave de
  /// deduplicacao, item resultado e marca de subtema, na
  /// mesma ordem da varredura antiga, pronto uma vez por
  /// identidade do catalogo e das leis.
  List<(String, String, ItemMapaPrime, bool)> get _indiceBuscaGlobal {
    if (identical(_catalogoIndiceCache, _catalogo) &&
        identical(_leisIndiceCache, _leis)) {
      return _indiceBuscaGlobalCache;
    }
    final materias = _materias;
    final indice = <(String, String, ItemMapaPrime, bool)>[
      for (final item in [...materias, ..._leis, ..._sumulas])
        (
          normalizarCatalogoPrime('${item.label} ${item.sub}'),
          item.key,
          item,
          false,
        ),
    ];
    final materiaPorArea = <String, ItemMapaPrime>{};
    for (final materia in materias) {
      materiaPorArea.putIfAbsent(
          normalizarCatalogoPrime(materia.area), () => materia);
    }
    for (final area in _catalogo) {
      final item = materiaPorArea[normalizarCatalogoPrime(area.area)] ??
          ItemMapaPrime(
            key: 'materia:${slugCatalogoPrime(area.area)}',
            label: area.area,
            sub: '',
            contexto: 'Matéria jurídica brasileira: ${area.area}.',
            categoria: 'materias',
            area: area.area,
          );
      for (final tema in area.temas) {
        indice.add((
          normalizarCatalogoPrime(tema.tema),
          '${item.key}|${tema.tema}',
          ItemMapaPrime(
            key: '${item.key}|${tema.tema}',
            label: tema.tema,
            sub: 'Tema · ${area.area} · ${tema.total} subtemas',
            contexto: item.contexto,
            categoria: 'materias',
            area: area.area,
          ),
          false,
        ));
        for (final subtema in tema.subtemas) {
          indice.add((
            normalizarCatalogoPrime(subtema.subtema),
            'subtema:${subtema.id}',
            ItemMapaPrime(
              key: 'subtema:${subtema.id}',
              label: subtema.subtema,
              sub: 'Tópico · ${area.area} · ${tema.tema}',
              contexto:
                  'Matéria jurídica brasileira: ${area.area}. Foque no subtópico "${subtema.subtema}", dentro de "${tema.tema}".',
              categoria: 'materias',
              area: area.area,
            ),
            true,
          ));
        }
      }
    }
    _catalogoIndiceCache = _catalogo;
    _leisIndiceCache = _leis;
    _indiceBuscaGlobalCache = indice;
    return indice;
  }

  List<ItemMapaPrime> _resultadosBuscaGlobal() {
    final alvo = normalizarCatalogoPrime(_busca);
    final resultados = <ItemMapaPrime>[];
    final vistos = <String>{};
    for (final (texto, chave, item, ehSubtema) in _indiceBuscaGlobal) {
      if (!texto.contains(alvo)) continue;
      if (vistos.add(chave)) resultados.add(item);
      // Mesmo corte de antes: subtema que casa fecha em 100.
      if (ehSubtema && resultados.length >= 100) return resultados;
    }
    return resultados.take(100).toList();
  }

  // Regra 705: busca global com espera de 300 ms, filtrar so
  // na pausa da digitacao. Limpar volta na hora.
  void _aoBuscarGlobal(String valor) {
    _timerBuscaGlobal?.cancel();
    if (valor.trim().isEmpty) {
      setState(() {
        _busca = valor;
        _limite = 30;
      });
      return;
    }
    _timerBuscaGlobal = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _busca = valor;
        _limite = 30;
      });
    });
  }

  Widget _hero(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final insetTopo = desktop ? 0.0 : MediaQuery.paddingOf(context).top;
    return Container(
      key: const ValueKey('mapas-capa'),
      // Mesmo tamanho da capa do Início: 250 mais área segura no
      // celular e 225 no desktop. Atalhos vivem fora da capa.
      // Fonte ampliada ganha altura extra para a quantidade nao
      // estourar a capa nem cobrir o subtitulo.
      height: _alturaCapaMapas(context, desktop),
      // Sem sombra embaixo da capa, correcao de Mason em
      // 2026-12-19: a sombra desenhava uma linha curva acima do
      // titulo da busca e, somada ao contorno do bloco, parecia
      // uma segunda barra de pesquisar.
      decoration: const BoxDecoration(
        color: Color(0xFF090214),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: ZoomEntradaCapa(
              alinhamento: const Alignment(0.5, 0),
              child: Image.asset(
                'assets/images/praticar/mapas-mentais-hero.webp',
                cacheWidth: 1080,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                alignment: const Alignment(0.5, 0),
                errorBuilder: (_, __, ___) =>
                    const ColoredBox(color: Color(0xFF1E0836)),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xE6000000),
                    Color(0x73000000),
                    Color(0x00000000),
                  ],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
          ),
          // Sem onda: brilho roxo surgindo de baixo para cima, com
          // horizonte, feixes, brasas e elementos jurídicos subindo,
          // igual ao brilho da capa do Início e do Vade Mecum.
          const Positioned.fill(
            child: RepaintBoundary(
                child: BrilhoAmbiente(
                    corDestaque: _roxo, protegerTituloEsquerda: true)),
          ),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                desktop ? 56 : 16,
                desktop ? 16 : 14 + insetTopo,
                desktop ? 56 : 16,
                desktop ? 14 : 18,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BotaoVoltarEstudos(onPressed: _voltar),
                  SizedBox(height: desktop ? 8 : 14),
                  Text(
                    'Mapas',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: desktop ? 25 : 28,
                      fontWeight: FontWeight.w400,
                      height: 1.02,
                      color: Colors.white,
                      shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                    ),
                  ),
                  Text(
                    'Mentais',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontStyle: FontStyle.italic,
                      fontSize: desktop ? 27 : 30,
                      fontWeight: FontWeight.w400,
                      height: 1.02,
                      color: Color(0xFFC084FC),
                      shadows: [
                        Shadow(color: Color(0xA6A855F7), blurRadius: 14),
                      ],
                    ),
                  ),
                  SizedBox(height: desktop ? 5 : 8),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 3,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFFC084FC),
                                Color(0xFFD946EF),
                                Color(0xFF581C87),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(width: 9),
                        const Expanded(
                          child: Text(
                            'Conexões neurais e esquematizadas.\nFixação visual acelerada.',
                            style: TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontStyle: FontStyle.italic,
                              fontSize: 12,
                              height: 1.25,
                              color: Color(0xE6FFFFFF),
                              shadows: [
                                Shadow(color: Colors.black, blurRadius: 6),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: desktop ? 8 : 9),
                  _quantidadeMapasCapa(),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _alturaCapaMapas(BuildContext context, bool desktop) {
    final insetTopo = desktop ? 0.0 : MediaQuery.paddingOf(context).top;
    final escalaFonte = MediaQuery.textScalerOf(context).scale(10) / 10;
    final extraFonte = escalaFonte > 1
        ? ((escalaFonte - 1) * 160).clamp(0.0, 110.0)
        : 0.0;
    return (desktop ? 225.0 : 250.0 + insetTopo) + extraFonte;
  }

  Widget _quantidadeMapasCapa() {
    final total = _totalMapasDisponiveis;
    final texto = total == null
        ? 'Contando mapas mentais...'
        : total == 1
        ? '1 mapa mental disponível'
        : '${formatarNumeroCatalogoPrime(total)} mapas mentais disponíveis';
    return Semantics(
      label: texto,
      child: ExcludeSemantics(
        child: Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Container(
                key: const ValueKey('mapas-capa-quantidade'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.48),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFFC084FC).withValues(alpha: 0.58),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x66000000),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.account_tree_outlined,
                      size: 18,
                      color: Color(0xFFD8B4FE),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      texto,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.1,
                        shadows: [Shadow(color: Colors.black, blurRadius: 6)],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _atalhosForaCapa() => Container(
    key: const ValueKey('mapas-atalhos-fora-capa'),
    padding: const EdgeInsets.all(7),
    decoration: BoxDecoration(
      color: _card,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: _borda),
    ),
    child: Row(
      children: [
        _atalhoHero(
          Icons.bookmark_border,
          'Favoritos',
          () => _abrirAtalhoMapa('favoritos'),
        ),
        _atalhoHero(
          Icons.history,
          'Recentes',
          () => _abrirAtalhoMapa('recentes'),
        ),
        _atalhoHero(
          Icons.auto_awesome_outlined,
          'Sugeridos',
          () => _abrirAtalhoMapa('sugeridos'),
        ),
        _atalhoHero(Icons.info_outline, 'Sobre', () => _abrirAtalhoMapa('sobre')),
      ],
    ),
  );

  Widget _atalhoHero(IconData icone, String rotulo, VoidCallback onTap) =>
      Expanded(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icone, size: 22, color: _roxoClaro),
                  const SizedBox(height: 5),
                  Text(
                    rotulo.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: Color(0xE6E9D5FF),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  /// Fundo da busca igual ao Inicio: bloco grafite com brilho
  /// prata, horizonte, brasas e elementos juridicos subindo
  /// atras da pilula preta arredondada nas pontas, correcao
  /// de Mason em 2026-12-19, fundo preto igual ao Inicio.
  /// Titulo leve centralizado no celular; no desktop, titulo a
  /// esquerda e busca a direita, como o BuscaVacatio do Inicio.
  Widget _buscaInicioMapas(bool desktop) {
    final campo = _campoBusca(
      controller: _buscaController,
      dica: 'Pesquisar matéria, código, tema de mapas mentais...',
      valor: _busca,
      onChanged: _aoBuscarGlobal,
    );
    return Container(
      key: const ValueKey('mapas-busca-fundo-brilho-inicio'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B1B1F), Color(0xFF242429)],
        ),
        // Raio inferior de 32 igual ao Inicio, ordem de Wesley
        // em 2026-12-23 padronizando todos os paineis com imagem.
        borderRadius: desktop
            ? BorderRadius.zero
            : const BorderRadius.vertical(
                bottom: Radius.circular(DesignVacatioTokens.raioPainel)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(
            child: RepaintBoundary(
              child: BrilhoAmbiente(prata: true, alturaMaximaIcones: 42),
            ),
          ),
          Padding(
            padding: desktop
                ? const EdgeInsets.fromLTRB(32, 20, 32, 20)
                : const EdgeInsets.fromLTRB(16, 48, 16, 20),
            child: desktop
                ? Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mapas, em segundos',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Busque por matéria, código, tema ou subtema',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.white54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      SizedBox(width: 520, child: campo),
                    ],
                  )
                : Column(
                    children: [
                      const Text(
                        'Mapas, em segundos',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 0.5,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      campo,
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _campoBusca({
    required TextEditingController controller,
    required String dica,
    required String valor,
    required ValueChanged<String> onChanged,
  }) => Container(
    // Pilula preta arredondada nas pontas igual a busca do
    // Inicio (BuscaVacatio), ordem de Mason em 2026-12-19:
    // fundo 0xFF09090B, raio 999 e borda branca suave.
    key: const ValueKey('mapas-busca-padrao-preta-inicio'),
    height: 60,
    decoration: BoxDecoration(
      color: const Color(0xFF09090B),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
    ),
    child: TextField(
      controller: controller,
      onChanged: onChanged,
      maxLength: 60,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        counterText: '',
        hintText: dica,
        hintStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.72),
          fontSize: 14,
        ),
        prefixIcon: Container(
          width: 40,
          height: 40,
          margin: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          decoration: const BoxDecoration(color: _roxo, shape: BoxShape.circle),
          child: const Icon(Icons.search, color: Colors.white, size: 20),
        ),
        suffixIcon: valor.isEmpty
            ? null
            : IconButton(
                tooltip: 'Limpar busca',
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
                icon: Icon(
                  Icons.close,
                  color: Colors.white.withValues(alpha: 0.72),
                  size: 18,
                ),
              ),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 17),
      ),
    ),
  );

  Widget _tituloSecaoMapa(String texto) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: _roxo,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'BebasNeue',
              fontSize: 22,
              letterSpacing: 1.65,
              height: 1,
              color: Color(0xFFFAFAFA),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _secaoAreasCarrossel() {
    final areas = _materias;
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _tituloSecaoMapa('Áreas do Direito'),
        const SizedBox(height: 12),
        SizedBox(
          height: 164,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: fisicaCarrosselEstudos,
            cacheExtent: 180,
            padding: EdgeInsets.only(right: desktop ? 0 : 16),
            itemCount: areas.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _capaAreaMapa(areas[i], i),
          ),
        ),
      ],
    );
  }

  Widget _capaAreaMapa(ItemMapaPrime item, int indice) {
    final cor = _corItem(item, indice);
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final favorito = _favoritosSet.contains(item.key);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('mapas-area-carrossel-${item.key}'),
        borderRadius: BorderRadius.circular(18),
        onTap: () => _tocarItemCatalogo(item),
        child: Container(
          width: desktop ? 176 : 148,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cor.withValues(alpha: 0.42)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                cor.withValues(alpha: 0.42),
                const Color(0xFF1B102E),
                const Color(0xFF100A1D),
              ],
              stops: const [0, 0.55, 1],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 16,
                offset: Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                right: -14,
                top: 8,
                child: Icon(
                  _iconeItem(item),
                  size: 86,
                  color: cor.withValues(alpha: 0.16),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: cor.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: cor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Icon(_iconeItem(item), color: cor, size: 21),
                        ),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: favorito
                              ? 'Remover dos favoritos'
                              : 'Favoritar área',
                          onPressed: () => _alternarFavorito(
                            item.key,
                            item: item,
                            label: item.label,
                          ),
                          icon: Icon(
                            favorito ? Icons.bookmark : Icons.bookmark_border,
                            color: favorito ? _roxoClaro : _muted,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    // Regra 701: nome da area em uma linha.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        limparNomeMapaPrime(item.label),
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          height: 1.12,
                          fontWeight: FontWeight.w400,
                          shadows: sombrasContornoTituloCardEstudos,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.sub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _explorarCatalogoMapa() {
    // Mesmas 11 categorias, icones e cores do Explorar Catalogo
    // do Vade Mecum, ordem de Mason em 2026-12-19.
    const categorias = <(String, IconData, Color)>[
      ('constituicoes', Icons.account_balance, Color(0xFF10B981)),
      ('codigos', Icons.menu_book, Color(0xFF3B82F6)),
      ('estatutos', Icons.description_outlined, Color(0xFFF59E0B)),
      ('leis_penais', Icons.gavel, Color(0xFFEF4444)),
      ('sumulas', Icons.balance, Color(0xFF8B5CF6)),
      ('oab', Icons.school_outlined, Color(0xFFEC4899)),
      ('ordinarias', Icons.article_outlined, Color(0xFF06B6D4)),
      ('complementares', Icons.bookmark_border, Color(0xFF6366F1)),
      ('decretos', Icons.approval_outlined, Color(0xFF14B8A6)),
      ('decretos_leis', Icons.fact_check_outlined, Color(0xFFF97316)),
      ('leis_especiais', Icons.auto_awesome_outlined, Color(0xFFE11D48)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _tituloSecaoMapa('Explorar Catálogo'),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (_, restricoes) {
            final colunas = restricoes.maxWidth >= 640 ? 3 : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categorias.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: colunas,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                mainAxisExtent: 68 * MediaQuery.textScalerOf(context).scale(10) / 10,
              ),
              itemBuilder: (_, i) {
                final categoria = categorias[i];
                // Nenhuma categoria nasce selecionada, correcao
                // de Mason em 2026-12-19: Constituicoes vinha
                // verde selecionada sem a pessoa tocar em nada.
                // Todos os cards neutros, toque so abre a folha.
                final quantidade = _itensCategoria(categoria.$1).length;
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: Key('mapas-explorar-${categoria.$1}'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _abrirCategoriaExplorar(categoria),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E3036),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(categoria.$2, color: categoria.$3, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Nome inteiro sem abreviar:
                                // Constituicoes cortava com
                                // reticencias no print.
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    categoriasMapaPrime[categoria.$1]!,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                                Text(
                                  categoria.$1 == 'sumulas'
                                      ? '$quantidade temas'
                                      : '$quantidade ${quantidade == 1 ? 'lei' : 'leis'}',
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            size: 15,
                            color: Colors.white.withValues(alpha: 0.42),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  /// Clicar numa categoria do Explorar Catalogo abre a lista
  /// dela subindo de baixo para cima, igual ao Vade Mecum,
  /// ordem de Mason em 2026-12-19. Antes o toque so trocava a
  /// grade embaixo na mesma tela e a pessoa nem via a lista
  /// sem rolar. A folha tem fechar, busca quando passa de 8,
  /// contagem real no cabecalho e toque na lei fecha a folha
  /// e abre o detalhe dela nos Mapas.
  Future<void> _abrirCategoriaExplorar(
    (String, IconData, Color) categoria,
  ) async {
    setState(() => _categoria = categoria.$1);
    final itens = _itensCategoria(categoria.$1);
    final titulo = categoriasMapaPrime[categoria.$1] ?? 'Catálogo';
    final unidade = categoria.$1 == 'sumulas'
        ? (itens.length == 1 ? 'tema' : 'temas')
        : (itens.length == 1 ? 'lei' : 'leis');
    var buscaFolha = '';
    final controladorFolha = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _fundo,
      constraints: const BoxConstraints(maxWidth: 760),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (contextoFolha) => StatefulBuilder(
        builder: (contextoFolha, atualizarFolha) {
          final visiveis = filtrarItensMapaPrime(itens, buscaFolha);
          return DraggableScrollableSheet(
            expand: false,
            // Folha do catalogo abre de baixo para cima ate 90
            // por cento da tela, ordem de Mason em 2026-12-19.
            initialChildSize: 0.90,
            minChildSize: 0.5,
            maxChildSize: 0.90,
            builder: (_, rolagem) => Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 10, 6),
                  child: Row(
                    children: [
                      // Icone colorido sem fundo de cor atras,
                      // ordem de Mason em 2026-12-19.
                      SizedBox(
                        width: 42,
                        height: 42,
                        child: Icon(
                          categoria.$2,
                          key: const Key('mapas-explorar-cabecalho-icone'),
                          color: categoria.$3,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              titulo,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${itens.length} $unidade no catálogo',
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const Key('mapas-explorar-fechar'),
                        tooltip: 'Fechar',
                        onPressed: () => Navigator.pop(contextoFolha),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                if (itens.length > 8)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
                    child: _campoBusca(
                      controller: controladorFolha,
                      dica: 'Pesquisar em $titulo...',
                      valor: buscaFolha,
                      onChanged: (valor) =>
                          atualizarFolha(() => buscaFolha = valor),
                    ),
                  ),
                Expanded(
                  child: visiveis.isEmpty
                      ? _estado('Nenhuma lei nesta categoria com esse termo.')
                      : ListView.separated(
                          controller: rolagem,
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
                          itemCount: visiveis.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 9),
                          itemBuilder: (_, i) =>
                              _linhaCategoriaExplorar(visiveis[i], i),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
    controladorFolha.dispose();
  }

  // O terceiro argumento opcional e ignorado de proposito: a folha ja
  // aberta no preview chamava com a categoria e a troca de assinatura
  // no hot reload gerou NoSuchMethodError em 2026-12-19. Aceitar os
  // dois jeitos, com 2 ou 3 argumentos, limpa o erro sem hot restart.
  Widget _linhaCategoriaExplorar(ItemMapaPrime item, int indice, [Object? _]) {
    // Cada lei com a sua cor na paleta, sem todas herdarem a
    // cor unica da categoria, ordem de Mason em 2026-12-19.
    final cor = _corItem(item, indice);
    final favorito = _favoritosSet.contains(item.key);
    final pronto = _prontos.containsKey(item.key);
    // Concluidos desta lei na estrutura, do mapa pronto por
    // identidade do progresso, sem varrer por card da folha.
    final concluidosItem = _concluidosPorItem[item.key] ?? 0;
    return Material(
      color: _card,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('mapas-explorar-item-${item.key}'),
        onTap: () {
          Navigator.pop(context);
          _tocarItemCatalogo(item);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borda),
          ),
          child: Row(
            children: [
              // Icone na cor da lei, sem fundo de cor atras.
              SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  _iconeItem(item),
                  key: Key('mapas-explorar-icone-${item.key}'),
                  color: cor,
                  size: 27,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        height: 1.2,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    if (item.sub.isNotEmpty)
                      Text(
                        concluidosItem == 0
                            ? item.sub
                            : '${item.sub} · $concluidosItem concluído${concluidosItem == 1 ? '' : 's'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _muted, fontSize: 11.5),
                      ),
                  ],
                ),
              ),
              if (pronto)
                const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Text(
                    'PRONTO',
                    style: TextStyle(
                      color: Color(0xFF34D399),
                      fontSize: 8.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: favorito ? 'Remover dos favoritos' : 'Favoritar',
                onPressed: () =>
                    _alternarFavorito(item.key, item: item, label: item.label),
                icon: Icon(
                  favorito ? Icons.bookmark : Icons.bookmark_border,
                  color: favorito ? _roxoClaro : _muted,
                  size: 18,
                ),
              ),
              const Icon(Icons.chevron_right, color: _muted, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linhaAreaMapa(ItemMapaPrime item, int indice) {
    final cor = _corItem(item, indice);
    return InkWell(
      key: Key('mapas-area-lista-${item.key}'),
      onTap: () => _tocarItemCatalogo(item),
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(_iconeItem(item), color: cor, size: 24),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    limparNomeMapaPrime(item.label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  Text(
                    item.sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              Icons.chevron_right,
              size: 16,
              color: Colors.white.withValues(alpha: 0.42),
            ),
          ],
        ),
      ),
    );
  }

  Widget _secaoAreasLista() {
    final areas = _materias;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _tituloSecaoMapa('Áreas do Direito'),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (_, restricoes) {
            if (restricoes.maxWidth >= 1024) {
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: areas.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: restricoes.maxWidth >= 1280 ? 3 : 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 70,
                ),
                itemBuilder: (_, i) => Material(
                  color: const Color(0xFF2E3036),
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: _linhaAreaMapa(areas[i], i),
                ),
              );
            }
            return Container(
              decoration: BoxDecoration(
                color: const Color(0xFF2E3036),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Material(
                color: const Color(0xFF2E3036),
                child: Column(
                  children: [
                    for (var i = 0; i < areas.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                      _linhaAreaMapa(areas[i], i),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _gradeItens(List<ItemMapaPrime> itens,
      {void Function(ItemMapaPrime)? aoTocarItem}) {
    if (itens.isEmpty) {
      return _estado(
        'Nenhum item encontrado. Tente alterar o termo de busca ou navegar por outras categorias.',
      );
    }
    final visiveis = itens.take(_limite).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (contexto, restricoes) {
            final colunas = restricoes.maxWidth >= 1200
                ? 6
                : restricoes.maxWidth >= 960
                ? 5
                : restricoes.maxWidth >= 720
                ? 4
                : restricoes.maxWidth >= 520
                ? 3
                : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visiveis.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: colunas,
                crossAxisSpacing: 11,
                mainAxisSpacing: 11,
                mainAxisExtent: 132,
              ),
              itemBuilder: (_, i) =>
                  _cartaoPasta(visiveis[i], i, aoTocarItem: aoTocarItem),
            );
          },
        ),
        if (itens.length > _limite) ...[
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => setState(() => _limite += 30),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: _borda),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(
              'Carregar mais itens (${itens.length - _limite} restantes)...',
            ),
          ),
        ],
      ],
    );
  }

  Color _corItem(ItemMapaPrime item, int indice) {
    const cores = [
      Color(0xFFA855F7),
      Color(0xFF38BDF8),
      Color(0xFFF59E0B),
      Color(0xFF22C55E),
      Color(0xFFEC4899),
      Color(0xFF14B8A6),
      Color(0xFFF97316),
      Color(0xFF8B5CF6),
    ];
    return cores[indice % cores.length];
  }

  IconData _iconeItem(ItemMapaPrime item) {
    final texto = normalizarCatalogoPrime('${item.label} ${item.sub}');
    if (texto.contains('penal')) return Icons.gavel_outlined;
    if (texto.contains('civil')) return Icons.people_outline;
    if (texto.contains('constitucional')) return Icons.balance_outlined;
    if (texto.contains('trabalho')) return Icons.work_outline;
    if (texto.contains('tribut')) return Icons.receipt_long_outlined;
    if (texto.contains('administr')) return Icons.account_balance_outlined;
    if (texto.contains('consumidor')) return Icons.shopping_bag_outlined;
    if (texto.contains('previd')) return Icons.shield_outlined;
    if (texto.contains('ambiental')) return Icons.eco_outlined;
    if (texto.contains('sumula') || texto.contains('jurisprud')) {
      return Icons.gavel_outlined;
    }
    if (item.categoria == 'materias') return Icons.menu_book_outlined;
    if (item.categoria == 'constituicoes') {
      return Icons.account_balance_outlined;
    }
    if (item.categoria == 'leis_penais') return Icons.gavel_outlined;
    if (item.categoria == 'estatutos') return Icons.workspace_premium_outlined;
    return Icons.description_outlined;
  }

  Widget _cartaoPasta(ItemMapaPrime item, int indice,
      {void Function(ItemMapaPrime)? aoTocarItem}) {
    final cor = _corItem(item, indice);
    final favorito = _favoritosSet.contains(item.key);
    final pronto = _prontos.containsKey(item.key);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('mapas-item-${item.key}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => (aoTocarItem ?? _tocarItemCatalogo)(item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 64,
              height: 14,
              margin: const EdgeInsets.only(left: 12),
              decoration: BoxDecoration(
                color: cor.withValues(alpha: 0.24),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                border: Border.all(color: _borda),
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFF2E3036),
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  border: Border.all(color: _borda),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(_iconeItem(item), color: cor, size: 27),
                        const Spacer(),
                        if (pronto)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x3310B981),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: const Color(0x6610B981),
                              ),
                            ),
                            child: const Text(
                              'PRONTO',
                              style: TextStyle(
                                color: Color(0xFF34D399),
                                fontSize: 9,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        IconButton(
                          tooltip: favorito
                              ? 'Remover dos favoritos'
                              : 'Salvar nos favoritos',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _alternarFavorito(
                            item.key,
                            item: item,
                            label: item.label,
                          ),
                          icon: Icon(
                            favorito ? Icons.bookmark : Icons.bookmark_border,
                            color: favorito ? _roxoClaro : _muted,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      limparNomeMapaPrime(item.label),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        height: 1.18,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    if (item.sub.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _muted, fontSize: 10.5),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tocarItemCatalogo(ItemMapaPrime item) async {
    if (item.key.contains('|')) {
      final partes = item.key.split('|');
      final materia = _materias.firstWhere(
        (m) => m.key == partes.first,
        orElse: () => item,
      );
      final area = areaCatalogoPrime(_catalogo, item.area);
      final tema = area?.temas.where((t) => t.tema == partes.last).firstOrNull;
      await _abrirItem(materia, tema: tema);
      return;
    }
    if (item.key.startsWith('subtema:')) {
      final materia = _materias.firstWhere(
        (m) =>
            normalizarCatalogoPrime(m.area) ==
            normalizarCatalogoPrime(item.area),
        orElse: () => item,
      );
      await _solicitarGeracao(
        item: materia,
        sub: item.label,
        kind: 'tema',
        temaPai: item.sub.split('·').last.trim(),
      );
      return;
    }
    await _abrirItem(item);
  }

  Widget _estado(String texto, {VoidCallback? tentar}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
    child: Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: const Color(0xFF2E3036),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borda),
          ),
          child: const Icon(Icons.folder_outlined, color: _muted, size: 26),
        ),
        const SizedBox(height: 14),
        Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 13.5, height: 1.45),
        ),
        if (tentar != null) ...[
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: tentar,
            child: const Text('Tentar de novo'),
          ),
        ],
      ],
    ),
  );

  /// Atalho abaixo da busca abre tela nova dedicada, ordem de
  /// Wesley em 2026-12-23. Nada de folha subindo nem de trocar
  /// o conteudo na mesma tela. Tocar num item fecha esta tela e
  /// abre o mapa no catalogo, voltar retorna ao catalogo.
  Future<void> _abrirAtalhoMapa(String filtro) async {
    setState(() => _filtro = filtro);
    final titulo = switch (filtro) {
      'favoritos' => 'Favoritos',
      'recentes' => 'Recentes',
      'sugeridos' => 'Sugeridos',
      _ => 'Sobre',
    };
    await Navigator.of(context).push(MaterialPageRoute(
      settings: RouteSettings(name: '/mapas-mentais/$filtro'),
      builder: (contextoTela) => Scaffold(
        key: Key('mapas-atalho-tela-$filtro'),
        backgroundColor: _fundo,
        body: SafeArea(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                decoration: const BoxDecoration(
                  color: Color(0xFF120524),
                  border: Border(bottom: BorderSide(color: _borda)),
                ),
                child: Row(
                  children: [
                    BotaoVoltarEstudos(
                        onPressed: () => Navigator.pop(contextoTela)),
                    const SizedBox(width: 14),
                    Text(
                      titulo.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtro == 'sobre'
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
                        child: _sobreMapas(),
                      )
                    : _listaFiltro(filtro, contextoTela),
              ),
            ],
          ),
        ),
      ),
    ));
    if (mounted) setState(() => _filtro = 'todos');
  }
  Widget _listaFiltro(String filtro, BuildContext contextoTela) {
    if (filtro == 'sugeridos') {
      if (_sugeridosBanco.isNotEmpty) {
        return ListView.builder(padding: const EdgeInsets.fromLTRB(16, 18, 16, 40), itemCount: _sugeridosBanco.length, itemBuilder: (_, i) => Padding(padding: const EdgeInsets.only(bottom: 9), child: _cartaoChave(_sugeridosBanco[i], contextoTela)));
      }
      final itens = sugeridosMapaPrime(
        _itensCategoria(_categoria),
        DateTime.now(),
      );
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
        child: _gradeItens(itens, aoTocarItem: (item) {
          Navigator.pop(contextoTela);
          _tocarItemCatalogo(item);
        }),
      );
    }
    final chaves = filtro == 'favoritos' ? _favoritos : _recentes;
    if (chaves.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
        child: _estado(
          filtro == 'favoritos'
              ? 'Nenhum mapa favoritado ainda.'
              : 'Nenhum mapa aberto ainda.',
        ),
      );
    }
    // Favoritos e recentes: lista preguicosa, regra 694.
    return ListView.builder(padding: const EdgeInsets.fromLTRB(16, 18, 16, 40), itemCount: chaves.length, itemBuilder: (_, i) => Padding(padding: const EdgeInsets.only(bottom: 9), child: _cartaoChave(chaves[i], contextoTela)));
  }

  Widget _cartaoChave(String chave, BuildContext contextoTela) {
    final meta = _metadados[chave] ?? const <String, dynamic>{};
    final label = _txt(meta['label']).isEmpty ? chave : _txt(meta['label']);
    final categoria = _txt(meta['categoria']);
    final pronto = _prontos[chave];
    return Material(
      color: _card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          Navigator.pop(contextoTela);
          await _abrirChave(chave);
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borda),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.psychology_outlined,
                color: _roxoClaro,
                size: 27,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${categoriasMapaPrime[categoria] ?? 'Mapa'}${pronto == null ? '' : ' · Pronto'}',
                      style: const TextStyle(color: _muted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: _muted),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _abrirChave(String chave) async {
    final meta = _metadados[chave] ?? const <String, dynamic>{};
    final itemKey = _txt(meta['item_key']).isEmpty
        ? chave.split('#').first
        : _txt(meta['item_key']);
    final item =
        _todosItens.where((i) => i.key == itemKey).firstOrNull ??
        ItemMapaPrime(
          key: itemKey,
          label: _txt(meta['item_label']).isEmpty
              ? _txt(meta['label'])
              : _txt(meta['item_label']),
          categoria: _txt(meta['categoria']).isEmpty
              ? 'materias'
              : _txt(meta['categoria']),
          area: _txt(meta['area']),
          slug: _txt(meta['slug']),
          leiId: _txt(meta['lei_id']),
          contexto: 'Tema jurídico brasileiro: ${_txt(meta['label'])}.',
        );
    final pronto = _prontos[chave];
    if (pronto != null) {
      await _abrirVisual(
        pronto,
        item: item,
        chave: chave,
        label: _txt(meta['label']),
        tema: _txt(meta['tema']),
        subtema: _txt(meta['subtema']),
      );
      return;
    }
    await _abrirItem(item);
  }

  Widget _sobreMapas() {
    Color corSobre(String nome) => switch (nome) {
      'ambar' => const Color(0xFFF59E0B),
      'verde' => const Color(0xFF22C55E),
      'violeta' => const Color(0xFF8B5CF6),
      _ => _roxo,
    };
    IconData iconeSobre(String nome) => switch (nome) {
      'infografico' => Icons.layers_outlined,
      'fluxograma' => Icons.account_tree_outlined,
      'diagrama' => Icons.hub_outlined,
      _ => Icons.psychology_outlined,
    };
    final itens = _sobreBanco.isNotEmpty
        ? <(String, String, String, Color, IconData)>[
            for (final item in _sobreBanco)
              (
                item.titulo,
                item.descricao,
                item.quandoUsar,
                corSobre(item.cor),
                iconeSobre(item.icone),
              ),
          ]
        : const <(String, String, String, Color, IconData)>[
            (
              'Mapas Mentais',
              'Apresenta as informações organizadas a partir de um núcleo central, irradiando tópicos secundários. Foca na hierarquia e conexão de conceitos-chave.',
              'Use para iniciar estudos de um tema amplo, ter uma visão panorâmica e fixar as ramificações de uma matéria.',
              Color(0xFFA855F7),
              Icons.psychology_outlined,
            ),
            (
              'Infográficos',
              'Combina textos curtos, dados e elementos visuais ricos para explicar conceitos, prazos ou estatísticas.',
              'Use para decorar prazos, listas, princípios e conceitos complexos através da memória fotográfica.',
              Color(0xFFF59E0B),
              Icons.layers_outlined,
            ),
            (
              'Fluxogramas',
              'Sequências de etapas lógicas demonstradas com setas e formas geométricas, revelando o fluxo de um processo passo a passo.',
              'Use essencialmente para entender processos judiciais, procedimentos administrativos e caminhos legais.',
              Color(0xFF22C55E),
              Icons.account_tree_outlined,
            ),
            (
              'Diagramas',
              'Estruturas gráficas para comparar, diferenciar ou classificar elementos e árvores de classificação.',
              'Use para não confundir institutos semelhantes, memorizar exceções e cruzar regras conflitantes.',
              Color(0xFF8B5CF6),
              Icons.hub_outlined,
            ),
          ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Guia de Esboços Visuais',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Nossa metodologia utiliza quatro tipos de esboços visuais distintos. Cada um tem um propósito específico para acelerar a fixação. Saiba quando usar cada um:',
              style: TextStyle(color: _muted, fontSize: 13.5, height: 1.5),
            ),
            const SizedBox(height: 20),
            for (final item in itens) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _borda),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: item.$4.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: item.$4.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Icon(item.$5, color: item.$4, size: 27),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.$1,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            item.$2,
                            style: const TextStyle(
                              color: Color(0xFFD4D4D8),
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 11),
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.32),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _borda),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'QUANDO USAR',
                                  style: TextStyle(
                                    color: _muted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.$3,
                                  style: const TextStyle(
                                    color: Color(0xFFE4E4E7),
                                    fontSize: 12.5,
                                    height: 1.4,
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
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }

  Widget _telaDetalhe(BuildContext context) {
    final item = _item!;
    final margem = MediaQuery.sizeOf(context).width >= 1024 ? 56.0 : 16.0;
    return Column(
      children: [
        Container(
          padding: EdgeInsets.fromLTRB(margem, 12, margem, 12),
          decoration: const BoxDecoration(
            color: Color(0xFF2E3036),
            border: Border(bottom: BorderSide(color: _borda)),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1400),
              child: Row(
                children: [
                  BotaoVoltarEstudos(onPressed: _voltar),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Início › ${categoriasMapaPrime[item.categoria] ?? 'Catálogo'}${_tema == null ? '' : ' › ${item.label}'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _muted, fontSize: 11.5),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _tema?.tema ?? item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (item.sub.contains('·'))
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _roxo.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: _roxo.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        item.sub.split('·').first.trim().toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFFD8B4FE),
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final larguraConteudo = (constraints.maxWidth - margem * 2)
                  .clamp(0.0, 1400.0)
                  .toDouble();
              final lateral = (constraints.maxWidth - larguraConteudo) / 2;
              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(lateral, 16, lateral, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _campoBusca(
                            controller: _buscaDetalheController,
                            dica: item.categoria == 'materias'
                                ? _tema == null
                                      ? 'Pesquisar tópico da matéria...'
                                      : 'Pesquisar subtema de ${_tema!.tema}...'
                                : 'Pesquisar artigo (ex: 121, homicídio...)',
                            valor: _buscaDetalhe,
                            onChanged: (valor) => setState(() {
                              _buscaDetalhe = valor;
                              _limiteArtigosMapa = 60;
                            }),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: lateral),
                    sliver: _carregandoDetalhe
                        ? const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 64),
                              child: Center(
                                child: CircularProgressIndicator(color: _roxo),
                              ),
                            ),
                          )
                        : item.categoria == 'materias' && _tema == null
                        ? SliverToBoxAdapter(child: _listaTemas(item))
                        : item.categoria == 'materias'
                        ? SliverToBoxAdapter(child: _listaSubtemas(item))
                        : item.categoria == 'sumulas' ||
                              item.categoria == 'jurisprudencia'
                        ? SliverToBoxAdapter(child: _detalheSumula(item))
                        : _sliverArtigos(item, larguraConteudo),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 48)),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Temas da area em lista simples, como era antes, correcao de
  /// Mason em 2026-12-19: a trilha ziguezague ficou estranha e
  /// saiu. Card de largura toda, icone roxo a esquerda, titulo,
  /// quantidade de subtemas, favorito e seta. Tocar abre a lista
  /// de subtemas entrando da direita para a esquerda. Vale para
  /// Direito Penal e qualquer area.
  Widget _listaTemas(ItemMapaPrime item) {
    final alvo = normalizarCatalogoPrime(_buscaDetalhe);
    final temas = <(int, TemaCatalogoPrime)>[
      for (var i = 0; i < _temas.length; i++)
        if (alvo.isEmpty ||
            normalizarCatalogoPrime(_temas[i].tema).contains(alvo))
          (i, _temas[i]),
    ]..sort((a, b) => a.$2.tema.compareTo(b.$2.tema));
    if (temas.isEmpty) {
      return _estado(
        _buscaDetalhe.trim().isEmpty
            ? 'Nenhum tópico de mapa mental em ${item.label} ainda. '
                  'Toque em tentar de novo ou volte para outra matéria.'
            : 'Nenhum tópico encontrado para esse termo.',
        tentar: _buscaDetalhe.trim().isEmpty ? () => _abrirItem(item) : null,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (indice, tema) in temas) ...[
          _linhaTema(item, tema, indice),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _linhaTema(
    ItemMapaPrime item,
    TemaCatalogoPrime tema,
    int indiceOriginal,
  ) {
    final chave = chaveMapaPrime(item, tema.tema, 'tema');
    final favorito = _favoritosSet.contains(chave);
    final pronto = _prontos.containsKey(chave);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('mapas-lista-tema-$indiceOriginal'),
        borderRadius: BorderRadius.circular(18),
        onTap: () => _abrirTema(tema),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 10, 16),
          decoration: BoxDecoration(
            color: const Color(0xFF17131F),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.account_tree_outlined,
                  color: _roxo,
                  size: 27,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nome inteiro, sem abreviar, ordem de Mason em
                    // 2026-12-19: quebra em duas linhas ou mais
                    // quando for grande e o card cresce na altura
                    // natural para caber tudo, sem reticencias e
                    // sem negrito no titulo.
                    Text(
                      tema.tema,
                      softWrap: true,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Text(
                          '${tema.total} ${tema.total == 1 ? 'subtema' : 'subtemas'}',
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                        if (pronto) ...[
                          const SizedBox(width: 8),
                          const Text(
                            'PRONTO',
                            style: TextStyle(
                              color: Color(0xFF34D399),
                              fontSize: 8.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: favorito ? 'Remover dos favoritos' : 'Favoritar tema',
                onPressed: () => _alternarFavorito(
                  chave,
                  item: item,
                  label: tema.tema,
                  tema: tema.tema,
                ),
                icon: Icon(
                  favorito ? Icons.bookmark : Icons.bookmark_border,
                  color: favorito ? _roxoClaro : _muted,
                  size: 19,
                ),
              ),
              const Icon(Icons.chevron_right, color: _muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _listaSubtemas(ItemMapaPrime item) {
    final tema = _tema!;
    final alvo = normalizarCatalogoPrime(_buscaDetalhe);
    // Guarda a posicao original para o circulo continuar com o
    // numero certo do subtema mesmo quando a busca filtra a lista.
    final subtemas = <(int, SubtemaCatalogoPrime)>[
      for (var i = 0; i < _subtemas.length; i++)
        if (alvo.isEmpty ||
            normalizarCatalogoPrime(_subtemas[i].subtema).contains(alvo))
          (i, _subtemas[i]),
    ];
    if (subtemas.isEmpty) {
      return _estado('Nenhum subtema encontrado para este tópico.');
    }
    // Lista de subtemas entra da direita para a esquerda ao
    // tocar no tema da lista, ordem de Mason em 2026-12-19.
    final semAnimacao = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: ValueKey('mapas-subtemas-${tema.tema}'),
      tween: Tween(begin: 0, end: 1),
      duration: semAnimacao ? Duration.zero : const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
      builder: (_, t, filho) =>
          Transform.translate(offset: Offset(72 * (1 - t), 0), child: filho),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Subtemas de ${tema.tema} (${subtemas.length})',
            style: const TextStyle(color: _muted, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          for (final (indice, subtema) in subtemas) ...[
            _linhaSubtema(item, tema, subtema, indice),
            const SizedBox(height: 9),
          ],
        ],
      ),
    );
  }

  Widget _linhaSubtema(
    ItemMapaPrime item,
    TemaCatalogoPrime tema,
    SubtemaCatalogoPrime subtema,
    int indice,
  ) {
    final chave = chaveMapaPrime(
      item,
      '${tema.tema} ${subtema.subtema}',
      'tema',
    );
    final favorito = _favoritosSet.contains(chave);
    final pronto = _prontos[chave];
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borda),
      ),
      child: Row(
        children: [
          Container(
            width: 29,
            height: 29,
            decoration: BoxDecoration(
              color: _roxo.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(color: _roxo.withValues(alpha: 0.3)),
            ),
            child: Center(
              child: Text(
                '${indice + 1}',
                style: const TextStyle(
                  color: _roxoClaro,
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tituloSubtemaMapaSemNumero(subtema.subtema),
              softWrap: true,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
                height: 1.3,
              ),
            ),
          ),
          IconButton(
            tooltip:
                favorito ? 'Remover dos favoritos' : 'Salvar nos favoritos',
            onPressed: () => _alternarFavorito(
              chave,
              item: item,
              label: subtema.subtema,
              tema: tema.tema,
              subtema: subtema.subtema,
            ),
            icon: Icon(
              favorito ? Icons.bookmark : Icons.bookmark_border,
              color: favorito ? _roxoClaro : _muted,
              size: 19,
            ),
          ),
          FilledButton(
            onPressed: () => _solicitarGeracao(
              item: item,
              sub: subtema.subtema,
              kind: 'tema',
              temaPai: tema.tema,
            ),
            // Ver com fundo roxo solido, ordem de Mason em
            // 2026-12-19: o verde saiu. Gerar fica roxo
            // translucido com borda, para o pronto se destacar
            // sem voltar cor de outra familia.
            style: FilledButton.styleFrom(
              backgroundColor: pronto == null
                  ? const Color(0xFF9333EA).withValues(alpha: 0.18)
                  : const Color(0xFF9333EA),
              foregroundColor: pronto == null ? _roxoClaro : Colors.white,
              side: pronto == null
                  ? const BorderSide(color: Color(0xFF9333EA))
                  : BorderSide.none,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            ),
            child: Text(pronto == null ? 'Gerar' : 'Ver'),
          ),
        ],
      ),
    );
  }

  Widget _detalheSumula(ItemMapaPrime item) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: _card,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _borda),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.gavel_outlined, color: _roxoClaro, size: 34),
        const SizedBox(height: 12),
        Text(
          item.label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          item.sub,
          style: const TextStyle(color: _muted, fontSize: 13.5, height: 1.45),
        ),
        const SizedBox(height: 12),
        const Text(
          'Toque em Gerar para criar mapa mental, infográfico, fluxograma ou diagrama deste entendimento consolidado.',
          style: TextStyle(
            color: Color(0xFFD4D4D8),
            fontSize: 13,
            height: 1.45,
          ),
        ),
      ],
    ),
  );

  /// Artigos da lei em sliver preguiçoso, igual ao limite do Vade
  /// Mecum e à regra de lista grande por builder: só os cards da
  /// tela nascem, os primeiros 60 liberados e depois de 100 em 100
  /// no Mostrar mais artigos. Todos com o mesmo tamanho de altura,
  /// ordem de Mason em 2026-12-19: a altura nasce do título mais
  /// alto do bloco visível, medido na largura real e com a fonte
  /// ampliada da pessoa, guardada em cache para a rolagem não
  /// remediar a cada quadro, e vale igual para todos os cards do
  /// bloco. Título inteiro sem corte e descrição em duas linhas
  /// reservadas para todos.
  /// Alternancia Todos, Capitulos e Favoritos logo depois da
  /// busca da lei, ordem de Mason em 2026-12-19 a partir do print
  /// do Estatuto da OAB: todos os artigos, artigos separados
  /// pelo capitulo da propria lei e favoritos da pessoa nesta
  /// lei, para achar facil o que ela favoritou. Contagem real em
  /// cada aba, busca valendo dentro da aba aberta.
  Widget _alternanciaArtigosLei({
    required int totalTodos,
    required int totalCapitulos,
    required int totalFavoritos,
    int totalConcluidos = 0,
  }) {
    Widget aba(String valor, IconData icone, String rotulo, int total) {
      final ativa = _abaArtigosLei == valor;
      return Expanded(
        child: Semantics(
          button: true,
          selected: ativa,
          label: '$rotulo, $total',
          child: Material(
            color: ativa ? _roxo : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              key: Key('mapas-aba-artigos-$valor'),
              borderRadius: BorderRadius.circular(999),
              onTap: () => setState(() {
                _abaArtigosLei = valor;
                _limiteArtigosMapa = 60;
              }),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icone,
                        size: 16,
                        color: ativa ? Colors.white : _muted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        rotulo,
                        maxLines: 1,
                        style: TextStyle(
                          color: ativa ? Colors.white : _muted,
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: ativa
                              ? Colors.white.withValues(alpha: 0.22)
                              : Colors.white.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          formatarNumeroCatalogoPrime(total),
                          style: TextStyle(
                            color: ativa ? Colors.white : _muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _borda),
      ),
      child: Row(
        children: [
          aba('todos', Icons.list_alt, 'Todos', totalTodos),
          aba(
            'capitulos',
            Icons.menu_book_outlined,
            'Capítulos',
            totalCapitulos,
          ),
          aba('favoritos', Icons.bookmark, 'Favoritos', totalFavoritos),
          aba(
            'concluidos',
            Icons.check_circle_outline,
            'Concluídos',
            totalConcluidos,
          ),
        ],
      ),
    );
  }

  /// Barra de progresso da lei na estrutura: artigos
  /// concluidos sobre o total real de artigos da lei.
  Widget _barraProgressoLeiMapa(int concluidos, int total) {
    final fracao = total == 0 ? 0.0 : (concluidos / total).clamp(0, 1).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          const Icon(Icons.check_circle_outline, color: _roxoClaro, size: 16),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              concluidos == 0
                  ? 'Nenhum mapa concluído nesta lei ainda'
                  : '$concluidos de $total mapas concluídos nesta lei',
              key: const Key('mapas-lei-progresso-rotulo'),
              style: const TextStyle(color: _muted, fontSize: 12.5),
            ),
          ),
          Text('${(fracao * 100).round()}%',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400)),
        ]),
        const SizedBox(height: 6),
        LinearProgressIndicator(
            key: const Key('mapas-lei-progresso-barra'),
            value: fracao,
            minHeight: 6,
            backgroundColor: Colors.white.withValues(alpha: 0.08),
            valueColor: const AlwaysStoppedAnimation(_roxo),
            borderRadius: BorderRadius.circular(999),
          ),
      ],
    );
  }

  /// Cabecalho do capitulo na aba Capitulos: caminho da lei em
  /// cima em cinza, capitulo em destaque e quantidade real de
  /// artigos dele na lista filtrada.
  Widget _cabecalhoCapituloArtigos(String capitulo, int total) {
    final partes = capitulo.split(' › ');
    final ultimo = partes.last;
    final caminho = partes.length > 1
        ? partes.sublist(0, partes.length - 1).join(' › ')
        : '';
    return Padding(
      key: ValueKey('mapas-capitulo-$capitulo'),
      padding: const EdgeInsets.fromLTRB(2, 14, 2, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _roxo.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _roxo.withValues(alpha: 0.35)),
            ),
            child: const Icon(
              Icons.menu_book_outlined,
              color: _roxoClaro,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (caminho.isNotEmpty)
                  Text(
                    caminho,
                    style: const TextStyle(color: _muted, fontSize: 11.5),
                  ),
                Text(
                  ultimo,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w400,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _borda),
            ),
            child: Text(
              total == 1 ? '1 artigo' : '$total artigos',
              style: const TextStyle(
                color: _muted,
                fontSize: 11,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sliverArtigos(ItemMapaPrime item, double larguraConteudo) {
    final alvo = normalizarCatalogoPrime(_buscaDetalhe);
    final daBusca = _artigos.where((artigo) {
      if (alvo.isEmpty) return true;
      final busca = artigo.busca.isNotEmpty
          ? artigo.busca
          : normalizarCatalogoPrime(
              'art ${artigo.numero} ${artigo.epigrafe} ${artigo.texto}',
            );
      return busca.contains(alvo);
    }).toList();
    // Favorito da lei usa a mesma chave do marcador do card e da
    // tabela mapas_favoritos da conta, com reserva local: o que a
    // pessoa favoritou aqui ou em outro aparelho aparece na aba.
    final favoritosLei = daBusca
        .where(
          (artigo) => _favoritosSet.contains(
            chaveMapaPrime(item, artigo.numero, 'artigo'),
          ),
        )
        .toList();
    final concluidosLei = daBusca
        .where(
          (artigo) =>
              _progressoEstrutura[chaveMapaPrime(
                      item, artigo.numero, 'artigo')]
                  ?.concluida ==
              true,
        )
        .toList();
    final totalConcluidosLei = _artigos
        .where(
          (artigo) =>
              _progressoEstrutura[chaveMapaPrime(
                      item, artigo.numero, 'artigo')]
                  ?.concluida ==
              true,
        )
        .length;
    final totalCapitulos = <String>{
      for (final artigo in daBusca)
        if (artigo.capitulo.isNotEmpty) artigo.capitulo,
    }.length;
    final artigos = switch (_abaArtigosLei) {
      'favoritos' => favoritosLei,
      'concluidos' => concluidosLei,
      _ => daBusca,
    };
    final alternancia = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _alternanciaArtigosLei(
          totalTodos: daBusca.length,
          totalCapitulos: totalCapitulos,
          totalFavoritos: favoritosLei.length,
          totalConcluidos: concluidosLei.length,
        ),
        const SizedBox(height: 12),
        _barraProgressoLeiMapa(totalConcluidosLei, _artigos.length),
      ],
    );
    if (artigos.isEmpty) {
      return SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            alternancia,
            _estado(
              _abaArtigosLei == 'favoritos'
                  ? 'Nenhum artigo favoritado nesta lei ainda. Toque '
                        'no marcador de um artigo para ele aparecer aqui.'
                  : _abaArtigosLei == 'concluidos'
                      ? 'Nenhum mapa concluído nesta lei ainda. Abra um '
                            'mapa e toque em Concluir para ele aparecer aqui.'
                      : 'Nenhum artigo encontrado nesta lei.',
              tentar:
                  _abaArtigosLei == 'todos' &&
                      _artigos.isEmpty &&
                      _buscaDetalhe.trim().isEmpty
                  ? () => _abrirItem(item)
                  : null,
            ),
          ],
        ),
      );
    }
    final visiveis = artigos.take(_limiteArtigosMapa).toList();
    final temTrecho = visiveis.any((artigo) => artigo.texto.trim().isNotEmpty);
    final escalaFonte = MediaQuery.textScalerOf(context);
    // Chave completa: sem o trecho e sem as pontas da lista, uma
    // lista nova do mesmo tamanho reaproveitava a altura velha.
    final chaveAltura =
        '${item.key}|$_abaArtigosLei|$_buscaDetalhe|${larguraConteudo.round()}|'
        '${escalaFonte.scale(10).toStringAsFixed(2)}|${visiveis.length}|'
        '$temTrecho|${visiveis.first.numero}|${visiveis.last.numero}';
    double alturaCard;
    if (_chaveAlturaArtigosMapa == chaveAltura) {
      alturaCard = _alturaCardArtigosMapa;
    } else {
      final larguraTexto = (larguraConteudo - 28 - 48 - 76).clamp(
        80.0,
        double.infinity,
      );
      var alturaTitulo = 0.0;
      for (final artigo in visiveis) {
        final numero = artigo.numero.replaceFirst(
          RegExp(r'^art\.?\s*', caseSensitive: false),
          '',
        );
        final pintor = TextPainter(
          text: TextSpan(
            // Mesmo estilo herdado da tela, fonte Barlow e altura
            // de linha do tema: medir sem ele reservava menos que
            // o titulo real e o art. 15, titulo em duas linhas com
            // descricao em duas, estourava 11 pixels embaixo,
            // erro de Mason em 2026-12-19. Altura de linha
            // explicita igual aqui e no card, nunca so num lado.
            style: DefaultTextStyle.of(context).style,
            children: [
              TextSpan(
                text: 'Art. $numero',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  height: 1.43,
                ),
              ),
              if (artigo.epigrafe.isNotEmpty)
                TextSpan(
                  text: ' · ${artigo.epigrafe}',
                  style: const TextStyle(fontSize: 12.5, height: 1.43),
                ),
            ],
          ),
          textDirection: Directionality.of(context),
          textScaler: escalaFonte,
        )..layout(maxWidth: larguraTexto);
        if (pintor.height > alturaTitulo) alturaTitulo = pintor.height;
        pintor.dispose();
      }
      final alturaTrecho = temTrecho
          ? 5 + escalaFonte.scale(12) * 1.4 * 2
          : 0.0;
      // Mais 2 de respiro da borda: medida exata sem folga
      // estoura por arredondamento de fonte.
      final soma = 28 + alturaTitulo + alturaTrecho + 2;
      alturaCard = soma < 76 ? 76.0 : soma;
      _chaveAlturaArtigosMapa = chaveAltura;
      _alturaCardArtigosMapa = alturaCard;
    }
    // Na aba Capitulos a lista ganha cabecalho de capitulo entre
    // os cards, na ordem da lei, sem quebrar a lista preguicosa
    // nem a altura uniforme dos cards.
    final entradas = <(String?, ArtigoMapaPrime?)>[];
    if (_abaArtigosLei == 'capitulos') {
      String? capituloAtual;
      for (final artigo in visiveis) {
        if (artigo.capitulo != capituloAtual) {
          capituloAtual = artigo.capitulo;
          entradas.add((capituloAtual, null));
        }
        entradas.add((null, artigo));
      }
    } else {
      entradas.addAll([for (final artigo in visiveis) (null, artigo)]);
    }
    final totalPorCapitulo = <String, int>{};
    for (final artigo in artigos) {
      totalPorCapitulo[artigo.capitulo] =
          (totalPorCapitulo[artigo.capitulo] ?? 0) + 1;
    }
    final rotuloContagem = switch (_abaArtigosLei) {
      'concluidos' =>
        artigos.length == 1
            ? '1 concluído nesta lei'
            : '${formatarNumeroCatalogoPrime(artigos.length)} concluídos nesta lei',
      'favoritos' =>
        artigos.length == 1
            ? '1 favorito nesta lei'
            : '${formatarNumeroCatalogoPrime(artigos.length)} favoritos nesta lei',
      'capitulos' =>
        '${formatarNumeroCatalogoPrime(artigos.length)} artigos em '
            '${formatarNumeroCatalogoPrime(totalCapitulos)} capítulos',
      _ => '${formatarNumeroCatalogoPrime(artigos.length)} artigos',
    };
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              alternancia,
              const SizedBox(height: 14),
              Text(
                rotuloContagem,
                style: const TextStyle(color: _muted, fontSize: 12.5),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
        SliverList.builder(
          itemCount: entradas.length,
          itemBuilder: (context, indice) {
            final (capitulo, artigo) = entradas[indice];
            if (artigo == null) {
              final nome = capitulo ?? '';
              return _cabecalhoCapituloArtigos(
                nome.isEmpty ? 'Artigos sem capítulo na base' : nome,
                totalPorCapitulo[nome] ?? 0,
              );
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _linhaArtigo(item, artigo, alturaCard, temTrecho),
            );
          },
        ),
        if (artigos.length > visiveis.length)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: OutlinedButton(
                key: const Key('mapas-artigos-mostrar-mais'),
                onPressed: () => setState(() => _limiteArtigosMapa += 100),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _roxoClaro,
                  side: const BorderSide(color: _borda),
                  minimumSize: const Size(0, 48),
                ),
                child: Text(
                  'Mostrar mais artigos (${artigos.length - visiveis.length} restantes)',
                ),
              ),
            ),
          ),
      ],
    );
  }

  // Altura e trecho opcionais: folha ou rota ja aberta no
  // preview chamando do jeito antigo nao quebra no hot reload,
  // regra 57.
  Widget _linhaArtigo(
    ItemMapaPrime item,
    ArtigoMapaPrime artigo, [
    double? alturaCard,
    bool? temTrechoLista,
  ]) {
    final numero = artigo.numero.replaceFirst(
      RegExp(r'^art\.?\s*', caseSensitive: false),
      '',
    );
    final chave = chaveMapaPrime(item, numero, 'artigo');
    final favorito = _favoritosSet.contains(chave);
    final pronto = _prontos[chave];
    final trecho = trechoArtigoMapaPrime(artigo.texto);
    final temTrecho = temTrechoLista ?? trecho.isNotEmpty;
    return Container(
      key: ValueKey('mapas-artigo-card-$numero'),
      height: alturaCard,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borda),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Titulo inteiro sem corte: numero e epigrafe no
                // mesmo texto quebrando naturalmente, a altura
                // uniforme ja reservou a maior quebra da lista.
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Art. $numero',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          // Igual ao TextPainter da altura
                          // uniforme: sem o 1,43 dos dois lados o
                          // art. 15 estourava 11 pixels.
                          height: 1.43,
                        ),
                      ),
                      if (artigo.epigrafe.isNotEmpty)
                        TextSpan(
                          text: ' · ${artigo.epigrafe}',
                          style: const TextStyle(
                            color: Color(0xFFD8B4FE),
                            fontSize: 12.5,
                            height: 1.43,
                          ),
                        ),
                    ],
                  ),
                ),
                if (temTrecho) ...[
                  const SizedBox(height: 5),
                  // Trecho reservado em duas linhas para todos:
                  // quem nao tem trecho guarda o mesmo espaco e
                  // o card nao encolhe.
                  SizedBox(
                    height:
                        MediaQuery.textScalerOf(context).scale(12) * 1.4 * 2,
                    child: trecho.isEmpty
                        ? null
                        : Align(
                            alignment: Alignment.topLeft,
                            child: Text(
                              trecho,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ),
                  ),
                ],
              ],
            ),
          ),
          if (_progressoEstrutura[chave]?.concluida == true)
            const Padding(
              padding: EdgeInsets.only(right: 2),
              child: Icon(Icons.check_circle, color: _roxoClaro, size: 20),
            ),
          IconButton(
            tooltip:
                favorito ? 'Remover dos favoritos' : 'Salvar nos favoritos',
            onPressed: () => _alternarFavorito(
              chave,
              item: item,
              label: '${item.label} · Art. $numero',
              // Capitulo vai nos metadados do favorito da conta,
              // para o cartao abrir com contexto em outro aparelho.
              subtema: artigo.capitulo,
              artigo: numero,
            ),
            icon: Icon(
              favorito ? Icons.bookmark : Icons.bookmark_border,
              color: favorito ? _roxoClaro : _muted,
              size: 19,
            ),
          ),
          // Largura fixa do botao: a medida do titulo usa a
          // mesma largura de texto em todos os cards, Gerar e
          // Ver nao mudam a quebra do titulo. Botao so Ver,
          // ordem de Mason em 2026-12-19, sem o rotulo antigo.
          SizedBox(
            width: 76,
            child: FilledButton(
              onPressed: () async {
                // Artigo embutido ja traz o texto e a descricao.
                // So a reserva do banco sem texto busca um artigo
                // ao gerar, correcao de Mason em 2026-12-19.
                var textoArtigo = trecho;
                if (textoArtigo.isEmpty && pronto == null) {
                  textoArtigo = (await carregarTextoArtigoMapaPrime(artigo.id))
                      .replaceAll(RegExp(r'\s+'), ' ')
                      .trim();
                }
                if (!mounted) return;
                await _solicitarGeracao(
                  item: item,
                  sub: numero,
                  kind: 'artigo',
                  contextoExtra: textoArtigo.isEmpty
                      ? ''
                      : 'Texto do artigo: ${textoArtigo.substring(0, textoArtigo.length.clamp(0, 1800))}',
                );
              },
              // Ver com fundo roxo solido, ordem de Mason em
              // 2026-12-19: o verde saiu. Gerar fica roxo
              // translucido com borda, para o pronto se destacar
              // sem voltar cor de outra familia.
              style: FilledButton.styleFrom(
                backgroundColor: pronto == null
                    ? const Color(0xFF9333EA).withValues(alpha: 0.18)
                    : const Color(0xFF9333EA),
                foregroundColor: pronto == null ? _roxoClaro : Colors.white,
                side: pronto == null
                    ? const BorderSide(color: Color(0xFF9333EA))
                    : BorderSide.none,
                minimumSize: const Size(76, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
              ),
              child: Text(pronto == null ? 'Gerar' : 'Ver'),
            ),
          ),
        ],
      ),
    );
  }
}

