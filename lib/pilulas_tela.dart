// Parte de pilulas.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar pilulas.dart.

part of 'pilulas.dart';

/// Tela Pílulas nova, rota /pilulas do Vacatio real.
///
/// Sem [leiInicialId] abre na lista de leis. Tocar uma pílula pronta
/// toca a fila da lei no player global e abre a folha completa com a
/// tabela Cornell. Fechar a folha mantém o áudio no miniplayer cápsula
/// no rodapé desta tela.
class TelaPilulasVacatio extends StatefulWidget {
  const TelaPilulasVacatio({
    super.key,
    this.player,
    this.pessoais,
    this.leiInicialId,
  });

  final PlayerGlobalVacatio? player;
  final PilulasPessoaisVacatio? pessoais;
  final String? leiInicialId;

  @override
  State<TelaPilulasVacatio> createState() => _TelaPilulasVacatioState();
}

class _TelaPilulasVacatioState extends State<TelaPilulasVacatio> {
  // Cache de memoria dos artigos por lei, regra 642: reabrir
  // a lei na mesma sessao lista na hora, sem esperar rede nem
  // disco. Preenchido na abertura, na previa das pilulas
  // prontas e no pre-carregamento em segundo plano.
  static final _cacheArtigosLei = <String, List<ArtigoPilulas>>{};
  static final _cacheArtigosLeiEm = <String, DateTime>{};

  final _rolagem = ScrollController();
  final _buscaCtrl = TextEditingController();
  final _buscaFoco = FocusNode();
  // Regra 643: busca da Constituicao sem painel com foco
  // proprio. Reusar o mesmo FocusNode em dois layouts
  // diferentes ao trocar de lei fazia o campo focado mudar
  // de lugar na arvore e estourava a assercao de ancestor
  // do framework no preview.
  final _buscaFocoSemPainel = FocusNode();
  late final PilulasPessoaisVacatio _pessoais =
      widget.pessoais ?? PilulasPessoaisVacatio();

  String _busca = '';
  LeiPilulas? _lei;
  String _tituloId = '';
  int _limite = 60;
  List<ArtigoPilulas> _artigos = const [];
  bool _carregandoArtigos = false;
  List<PilulaSnapshotVacatio> _favoritos = const [];
  List<PilulaSnapshotVacatio> _recentes = const [];
  // Progresso da estrutura na conta, funcao pilulas, chave
  // leiId:numero, a mesma do favorito e da faixa do player.
  // Campos novos preguiçosos, regra 432.
  Map<String, ProgressoEstruturaEstudos>? _progressoEstruturaCache;
  Map<String, ProgressoEstruturaEstudos> get _progressoEstrutura =>
      _progressoEstruturaCache ??= {};
  set _progressoEstrutura(Map<String, ProgressoEstruturaEstudos> v) =>
      _progressoEstruturaCache = v;
  String? _ultimaChavePosicaoCache;
  int? _ultimoPercentualSalvoCache;
  bool? _ouvindoPlayerCache;

  PlayerGlobalVacatio get _player =>
      widget.player ?? PlayerGlobalVacatio.instancia;
  AreaPilulas? get _area => _lei == null ? null : areaDaLeiPilulas(_lei!.id);
  TituloPilulas? get _tituloAtual {
    final area = _area;
    if (area == null || area.titulos.isEmpty) return null;
    for (final titulo in area.titulos) {
      if (titulo.id == _tituloId) return titulo;
    }
    return area.titulos.first;
  }

  @override
  void initState() {
    super.initState();
    // Regra 607: a capsula propria do rodape esconde a global
    // so enquanto Pilulas e a rota atual descoberta, pelo
    // OcultarMiniplayerEnquantoRotaAtualEstudos no build.
    _player.addListener(_aoMudarPlayerPilulas);
    _ouvindoPlayerCache = true;
    _carregarPessoais();
    unawaited(_carregarProgressoEstrutura());
    // Regra 673: sem pre-carregar artigos de todas as leis.
    // Baixar texto integral de 168 leis em segundo plano
    // saturava rede e processador e travava o toque de
    // abrir a lei. So a lei aberta carrega, e leve.
    // Regra 663: catalogo completo das pilulas contadas no banco,
    // leis, texto na tabela pilulas_catalogo e audio no R2,
    // aquecido em segundo plano. A previa local dos artigos
    // 1 a 10 abre na hora e a lista completa troca quando o
    // catalogo chega, sem spinner.
    unawaited(
      carregarCatalogoPilulasTodas().then((_) {
        if (mounted) setState(() {});
      }),
    );
    final inicial = widget.leiInicialId;
    if (inicial != null) {
      final lei = _leiPorId(inicial);
      if (lei != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _abrirLei(lei));
      }
    }
  }

  @override
  void dispose() {
    _salvarPosicaoPilula(forcado: true);
    if (_ouvindoPlayerCache ?? false) {
      _player.removeListener(_aoMudarPlayerPilulas);
    }
    _rolagem.dispose();
    _buscaCtrl.dispose();
    _buscaFoco.dispose();
    _buscaFocoSemPainel.dispose();
    super.dispose();
  }

  LeiPilulas? _leiPorId(String id) {
    if (ehConstituicaoAntiga(id: id)) return null;
    for (final lei in catalogoLeisPilulas) {
      if (lei.id == id) return lei;
    }
    return null;
  }

  Future<void> _carregarPessoais() async {
    final resultado = await _pessoais.carregar();
    if (!mounted) return;
    setState(() {
      _favoritos = resultado.favoritos;
      _recentes = resultado.recentes;
    });
  }

  /// Progresso da conta, funcao pilulas. Favorito que so
  /// existia no aparelho sobe para a estrutura e favorito da
  /// conta volta para a lista pessoal, sem apagar nenhum lado.
  Future<void> _carregarProgressoEstrutura() async {
    final progresso = await ServicoEstruturaProgressoEstudos.ler('pilulas');
    if (!mounted) return;
    setState(() => _progressoEstrutura = progresso);
    for (final favorito in _favoritos) {
      if (progresso[favorito.pilulaId]?.favorito != true) {
        unawaited(
          ServicoEstruturaProgressoEstudos.registrar(
            'pilulas',
            favorito.pilulaId,
            favorito: true,
          ),
        );
      }
    }
  }

  /// Posicao real do player global vira percentual na conta,
  /// concluida aos 95 por cento, sem apagar conclusao anterior
  /// quando a pessoa ouve de novo do inicio.
  void _aoMudarPlayerPilulas() {
    final faixa = _player.faixaAtual;
    if (faixa == null) return;
    final partes = faixa.id.split(':');
    if (partes.length != 2) return;
    final lei = _leiPorId(partes[0]);
    final area = lei == null ? null : areaDaLeiPilulas(lei.id);
    if (lei == null || area == null) return;
    if (pilulaDisponivelArtigoDaLei(lei.id, partes[1]) == null) return;
    _aquecerDetalhePilulaAtual();
    final duracao = _player.duracao?.inMilliseconds ?? 0;
    if (duracao <= 0) return;
    final percentual = ((_player.posicao.inMilliseconds / duracao) * 100)
        .round()
        .clamp(0, 100);
    final anterior = _progressoEstrutura[faixa.id];
    final concluida = (anterior?.concluida ?? false) || percentual >= 95;
    // Regra 673: player avisa muitas vezes por segundo e
    // cada aviso reconstruia metas, titulos e 60 linhas.
    // Tela redesenha a cada 5 por cento ou na conclusao,
    // miniplayer segue suave por conta propria.
    final mudouNaTela =
        anterior == null ||
        (percentual - anterior.percentual).abs() >= 5 ||
        anterior.concluida != concluida;
    if (mudouNaTela) {
      if (mounted) {
        setState(
          () => _progressoEstrutura = {
            ..._progressoEstrutura,
            faixa.id: ProgressoEstruturaEstudos(
              percentual: percentual,
              concluida: concluida,
              favorito: anterior?.favorito ?? _ehFavorita(faixa.id),
              aberturas: anterior?.aberturas ?? 0,
            ),
          },
        );
      }
    }
    _salvarPosicaoPilula();
  }

  /// Catalogo leve nao traz resumo nem Cornell: o detalhe do
  /// artigo que esta tocando desce sozinho e entra na folha
  /// aberta, e o proximo da fila aquece junto, so o provavel.
  final _detalhePilulaPedido = <String>{};

  void _aquecerDetalhePilulaAtual() {
    final faixa = _player.faixaAtual;
    if (faixa == null || faixa.cornell.isNotEmpty) return;
    final partes = faixa.id.split(':');
    if (partes.length != 2) return;
    final lei = _leiPorId(partes[0]);
    final area = lei == null ? null : areaDaLeiPilulas(lei.id);
    if (lei == null || area == null) return;
    final fila = pilulasDaLei(lei.id);
    final indice = fila.indexWhere((p) => p.idArtigo == partes[1]);
    if (indice < 0) return;
    for (final pilula in [
      fila[indice],
      if (indice + 1 < fila.length) fila[indice + 1],
    ]) {
      if (pilula.cornell.isNotEmpty || pilula.resumo.isNotEmpty) continue;
      final chave = '${lei.id}:${pilula.idArtigo}';
      if (!_detalhePilulaPedido.add(chave)) continue;
      unawaited(
        buscarDetalhePilula(
          areaId: area.id,
          leiId: lei.id,
          artigoId: pilula.idArtigo,
          numero: pilula.numero,
        ).then((detalhe) {
          _detalhePilulaPedido.remove(chave);
          if (detalhe == null) return;
          final atual = _player.fila
              .where((f) => f.id == chave)
              .firstOrNull;
          if (atual == null || atual.cornell.isNotEmpty) return;
          _player.atualizarFaixa(
            FaixaPlayerGlobal(
              id: atual.id,
              titulo: atual.titulo,
              subtitulo: atual.subtitulo,
              url: atual.url,
              cor: atual.cor,
              icone: atual.icone,
              rotuloArtigo: atual.rotuloArtigo,
              mostrarFila: atual.mostrarFila,
              minimalista: atual.minimalista,
              cornell: detalhe.cornell,
              resumo: detalhe.resumo,
            ),
          );
        }),
      );
    }
  }

  void _salvarPosicaoPilula({bool forcado = false}) {
    final faixa = _player.faixaAtual;
    if (faixa == null) return;
    final progresso = _progressoEstrutura[faixa.id];
    if (progresso == null) return;
    final ultimo = _ultimoPercentualSalvoCache;
    final mesmaFaixa = _ultimaChavePosicaoCache == faixa.id;
    if (!forcado &&
        mesmaFaixa &&
        ultimo != null &&
        _player.tocando &&
        (progresso.percentual - ultimo).abs() < 5 &&
        !(progresso.concluida && ultimo < 95)) {
      return;
    }
    _ultimaChavePosicaoCache = faixa.id;
    _ultimoPercentualSalvoCache = progresso.percentual;
    unawaited(
      ServicoEstruturaProgressoEstudos.registrar(
        'pilulas',
        faixa.id,
        percentual: progresso.percentual,
        concluida: progresso.concluida,
      ),
    );
  }

  bool _ehFavorita(String pilulaId) =>
      _favoritos.any((f) => f.pilulaId == pilulaId);

  Future<void> _alternarFavorita(PilulaSnapshotVacatio snapshot) async {
    await _pessoais.alternarFavorita(snapshot);
    final favoritos = await _pessoais.lerFavoritosLocais();
    final favorita = favoritos.any((f) => f.pilulaId == snapshot.pilulaId);
    final anterior = _progressoEstrutura[snapshot.pilulaId];
    if (mounted) {
      setState(() {
        _favoritos = favoritos;
        _progressoEstrutura = {
          ..._progressoEstrutura,
          snapshot.pilulaId: ProgressoEstruturaEstudos(
            percentual: anterior?.percentual ?? 0,
            concluida: anterior?.concluida ?? false,
            favorito: favorita,
            aberturas: anterior?.aberturas ?? 0,
          ),
        };
      });
    }
    unawaited(
      ServicoEstruturaProgressoEstudos.registrar(
        'pilulas',
        snapshot.pilulaId,
        favorito: favorita,
      ),
    );
  }

  PilulaSnapshotVacatio _snapshotDe(
    LeiPilulas lei,
    PilulaDisponivel pilula,
    Color cor,
  ) {
    return PilulaSnapshotVacatio(
      pilulaId: '${lei.id}:${pilula.idArtigo}',
      leiId: lei.id,
      leiNome: lei.nome,
      artigoNumero: pilula.idArtigo,
      artigoRotulo: pilula.artigo,
      titulo: pilula.titulo,
      cor: cor,
      duracao: pilula.duracao,
      audioUrl: pilula.audioUrl,
    );
  }

  FaixaPlayerGlobal _faixaDe(
    LeiPilulas lei,
    AreaPilulas area,
    PilulaDisponivel pilula,
  ) {
    return FaixaPlayerGlobal(
      id: '${lei.id}:${pilula.idArtigo}',
      titulo: '${pilula.artigo} · ${pilula.titulo}',
      subtitulo: '${lei.nome} · Pílulas',
      url: pilula.audioUrl,
      cor: lei.cor,
      icone: iconesLeiPilulas[lei.id] ?? Icons.headphones,
      rotuloArtigo: pilula.artigo,
      // Regra 632: folha da pilula mostra so aquele artigo e
      // a tabela Cornell dele, sem listar os outros artigos.
      // A fila continua tocando em proxima e anterior.
      mostrarFila: false,
      minimalista: true,
      cornell: pilula.cornell,
      resumo: pilula.resumo,
    );
  }

  bool _ehFavoritaFaixa(FaixaPlayerGlobal faixa) => _ehFavorita(faixa.id);

  Future<void> _alternarFavoritoFaixa(FaixaPlayerGlobal faixa) async {
    final partes = faixa.id.split(':');
    if (partes.length != 2) return;
    final lei = _leiPorId(partes[0]);
    final area = lei == null ? null : areaDaLeiPilulas(lei.id);
    if (lei == null || area == null) return;
    final pilula = pilulaDisponivelArtigoDaLei(lei.id, partes[1]);
    if (pilula == null) return;
    await _alternarFavorita(_snapshotDe(lei, pilula, lei.cor));
  }

  /// Toca a pílula com a fila inteira da lei e abre a folha completa.
  Future<void> _tocarPilula(
    LeiPilulas lei,
    AreaPilulas area,
    PilulaDisponivel pilula, {
    bool registrarAbertura = true,
  }) async {
    if (registrarAbertura) {
      unawaited(
        ServicoEstruturaProgressoEstudos.registrar(
          'pilulas',
          '${lei.id}:${pilula.idArtigo}',
          abertura: true,
        ),
      );
    }
    final fila = pilulasDaLei(lei.id);
    final indice = fila.indexWhere((p) => p.idArtigo == pilula.idArtigo);
    // Recente e carga do audio em paralelo com a subida da
    // folha, regra 484: esperar os dois antes de abrir era a
    // engasgada do toque.
    unawaited(
      _pessoais.registrarRecente(_snapshotDe(lei, pilula, lei.cor)).then((
        recentes,
      ) {
        if (mounted) setState(() => _recentes = recentes);
      }),
    );
    unawaited(
      _player.tocarFila([
        for (final p in fila) _faixaDe(lei, area, p),
      ], indice: indice < 0 ? 0 : indice),
    );
    _aquecerDetalhePilulaAtual();
    if (!mounted) return;
    await abrirFolhaPlayerGlobal(
      context,
      player: _player,
      ehFavorita: _ehFavoritaFaixa,
      aoAlternarFavorito: _alternarFavoritoFaixa,
    );
  }

  Future<void> _ouvirArtigo5Penal() async {
    final lei = _leiPorId('cp');
    final area = areaDaLeiPilulas('cp');
    final pilula = pilulaDisponivelDe('penal', 5);
    if (lei == null || area == null || pilula == null) return;
    await _tocarPilula(lei, area, pilula);
  }

  Future<void> _abrirPessoal(PilulaSnapshotVacatio item) async {
    final lei = _leiPorId(item.leiId);
    if (lei == null) return;
    final area = areaDaLeiPilulas(lei.id);
    final pilula = area != null
        ? pilulaDisponivelArtigoDaLei(lei.id, item.artigoNumero)
        : null;
    if (area != null && pilula != null) {
      await _abrirLei(lei);
      if (mounted) await _tocarPilula(lei, area, pilula);
      return;
    }
    if (item.audioUrl != null && item.audioUrl!.isNotEmpty) {
      unawaited(
        ServicoEstruturaProgressoEstudos.registrar(
          'pilulas',
          item.pilulaId,
          abertura: true,
        ),
      );
      unawaited(
        _pessoais.registrarRecente(item).then((recentes) {
          if (mounted) setState(() => _recentes = recentes);
        }),
      );
      unawaited(
        _player.tocarFaixa(
          FaixaPlayerGlobal(
            id: item.pilulaId,
            titulo: '${item.artigoRotulo} · ${item.titulo}',
            subtitulo: '${item.leiNome} · Pílulas',
            url: item.audioUrl!,
            cor: item.cor,
            icone: iconesLeiPilulas[lei.id] ?? Icons.headphones,
            rotuloArtigo: item.artigoRotulo,
          ),
        ),
      );
      if (!mounted) return;
      await abrirFolhaPlayerGlobal(
        context,
        player: _player,
        ehFavorita: _ehFavoritaFaixa,
        aoAlternarFavorito: _alternarFavoritoFaixa,
      );
      return;
    }
    // Sem áudio confirmado não se inventa URL: abre a lei da pílula.
    await _abrirLei(lei);
  }

  /// Previa instantanea da lei, regra 642: as pilulas prontas
  /// ja estao no catalogo local, entao a lista aparece no
  /// primeiro quadro sem spinner. A lista completa de
  /// artigos troca a previa quando chega do cache ou da rede,
  /// sem apagar o que a pessoa ja esta vendo.
  List<ArtigoPilulas> _previaArtigosLei(LeiPilulas lei) {
    final area = areaDaLeiPilulas(lei.id);
    if (area == null) return const [];
    return [
      for (final pilula in pilulasDaLei(lei.id))
        ArtigoPilulas(
          numeroBruto: pilula.idArtigo,
          numero: pilula.numero,
          sufixo: pilula.idArtigo.contains('-')
              ? '-${pilula.idArtigo.split('-').last}'
              : '',
          texto: '',
          capitulo: '',
        ),
    ];
  }

  Future<void> _abrirLei(LeiPilulas lei) async {
    _buscaFoco.unfocus();
    _buscaFocoSemPainel.unfocus();
    // Lei fora do mapa reserva: a tela abre no toque com a
    // previa e a ligacao confere em segundo plano, sem segurar
    // a abertura na rede. Chegou a area, a lista troca sozinha.
    if (areaDaLeiPilulas(lei.id) == null) {
      unawaited(
        atualizarLigacaoLeiAreaPilulas().then((_) {
          if (!mounted || _lei?.id != lei.id) return;
          final areaNova = areaDaLeiPilulas(lei.id);
          if (areaNova == null) return;
          setState(() {
            _tituloId = areaNova.titulos.firstOrNull?.id ?? '';
            if (_artigos.isEmpty) _artigos = _previaArtigosLei(lei);
            _carregandoArtigos = _artigos.isEmpty;
          });
          unawaited(_carregarArtigosLeiAberta(lei, areaNova));
        }),
      );
    }
    final area = areaDaLeiPilulas(lei.id);
    // Regra 654: garante o catalogo completo desta lei, sem
    // segurar a abertura. Chegou, a tela redesenha com todas
    // as pilulas ligadas ao audio do R2.
    if (area != null && !catalogoPilulasCarregado(area.id)) {
      unawaited(
        carregarCatalogoPilulasArea(area.id).then((_) {
          if (!mounted || _lei?.id != lei.id) return;
          setState(() {
            if (_artigos.every((a) => a.texto.isEmpty)) {
              _artigos = _previaArtigosLei(lei);
            }
          });
        }),
      );
    }
    final emMemoria = _cacheArtigosLei[lei.id];
    final previa = emMemoria ?? _previaArtigosLei(lei);
    setState(() {
      _lei = lei;
      _tituloId = area?.titulos.firstOrNull?.id ?? '';
      _limite = 60;
      _busca = '';
      _buscaCtrl.clear();
      _artigos = previa;
      _carregandoArtigos = area != null && previa.isEmpty;
    });
    if (area == null) return;
    if (emMemoria != null) {
      // Reabertura instantanea da memoria, revalidando em
      // segundo plano depois do prazo, sem apagar a lista.
      final em = _cacheArtigosLeiEm[lei.id];
      if (em == null ||
          DateTime.now().difference(em) >= validadeCatalogoPilulasArea) {
        unawaited(_carregarArtigosLeiAberta(lei, area, silencioso: true));
      }
      return;
    }
    await _carregarArtigosLeiAberta(lei, area);
  }

  Future<void> _carregarArtigosLeiAberta(
    LeiPilulas lei,
    AreaPilulas area, {
    bool silencioso = false,
  }) async {
    if (!catalogoPilulasCarregado(area.id)) {
      unawaited(carregarCatalogoPilulasArea(area.id));
    }
    final artigos = await _carregarArtigos(lei.id);
    if (artigos.isNotEmpty) {
      _cacheArtigosLei.remove(lei.id);
      _cacheArtigosLei[lei.id] = artigos;
      _cacheArtigosLeiEm[lei.id] = DateTime.now();
      while (_cacheArtigosLei.length > 3) {
        final antiga = _cacheArtigosLei.keys.first;
        _cacheArtigosLei.remove(antiga);
        _cacheArtigosLeiEm.remove(antiga);
      }
    }
    if (!mounted || _lei?.id != lei.id) return;
    setState(() {
      if (artigos.isNotEmpty) _artigos = artigos;
      if (!silencioso) _carregandoArtigos = false;
    });
  }

  /// Artigos da lei no Supabase, em ordem, sem repetir
  /// número. Na CLT o decreto de aprovação repete os artigos
  /// 1 e 2 antes do Título I, vale a ocorrência já dentro de
  /// um título. Nos demais casos de número repetido, como o
  /// 8-A do ECA gravado como 8, vale a primeira ocorrência,
  /// que é o artigo do número. Sem rede e sem cache a lista
  /// volta vazia e a tela mostra o estado de carregamento
  /// encerrado sem artigo inventado.
  Future<List<ArtigoPilulas>> _carregarArtigos(String leiId) async {
    try {
      final linhas = await buscarNumerosArtigosLeiRemota(slug: leiId);
      final porNumero = <String, ArtigoPilulas>{};
      var capitulo = '';
      for (final linha in linhas) {
        final numeroBruto = '${linha['numero'] ?? ''}'.trim();
        final texto = '${linha['epigrafe'] ?? linha['texto'] ?? ''}'.trim();
        if (numeroBruto.isEmpty) continue;
        final capituloLinha = '${linha['capitulo'] ?? ''}'.trim();
        if (capituloLinha.isNotEmpty) capitulo = capituloLinha;
        final casamento = RegExp(r'^(\d+)(.*)$').firstMatch(numeroBruto);
        if (casamento == null) {
          capitulo = texto.split('\n').join(' · ');
          continue;
        }
        final artigo = ArtigoPilulas(
          numeroBruto: numeroBruto,
          numero: int.parse(casamento.group(1)!),
          sufixo: casamento.group(2)!.trim(),
          texto: '',
          capitulo: capitulo,
        );
        final existente = porNumero[numeroBruto];
        if (existente == null ||
            (existente.capitulo.isEmpty && capitulo.isNotEmpty)) {
          porNumero[numeroBruto] = artigo;
        }
      }
      return porNumero.values.toList()..sort((a, b) {
        final porNumeroArtigo = a.numero.compareTo(b.numero);
        return porNumeroArtigo != 0
            ? porNumeroArtigo
            : a.sufixo.compareTo(b.sufixo);
      });
    } catch (_) {
      return const [];
    }
  }

  void _voltar() {
    _buscaFoco.unfocus();
    _buscaFocoSemPainel.unfocus();
    if (_lei != null) {
      setState(() {
        _lei = null;
        _busca = '';
        _buscaCtrl.clear();
      });
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _aoBuscar(String valor) {
    setState(() {
      _busca = valor;
      _limite = 60;
      // Na área em breve não há artigo para filtrar: a busca volta para
      // a lista de leis já filtrada, igual ao real.
      if (_lei != null && _area == null && valor.trim().isNotEmpty) {
        _lei = null;
      }
    });
  }

  List<ArtigoPilulas> get _artigosVisiveisFonte {
    final area = _area;
    final titulo = _tituloAtual;
    if (area == null || titulo == null) return const [];
    final termo = normalizarBuscaPilulas(_busca);
    if (termo.isNotEmpty) {
      return _artigos.where((artigo) {
        final pilula = _lei == null
            ? pilulaDisponivelArtigoDe(area.id, artigo.numeroBruto)
            : pilulaDisponivelArtigoDaLei(_lei!.id, artigo.numeroBruto);
        return normalizarBuscaPilulas(
          '${artigo.rotulo} ${pilula?.titulo ?? ''}',
        ).contains(termo);
      }).toList();
    }
    return _artigos
        .where((a) => a.numero >= titulo.inicio && a.numero <= titulo.fim)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final margem = largura >= 1024 ? 56.0 : (largura >= 640 ? 32.0 : 24.0);
    return OcultarMiniplayerEnquantoRotaAtualEstudos(
      player: _player,
      child: Scaffold(
        backgroundColor: _fundo,
        body: Stack(
          children: [
            CustomScrollView(
              controller: _rolagem,
              slivers: [
                SliverToBoxAdapter(child: _painelEBusca(context, margem)),
                SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1360),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(margem, 0, margem, 0),
                        child: _lei == null
                            ? _conteudoLeis(context, margem)
                            : _conteudoLei(context, margem),
                      ),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
            AcoesFlutuantesVoltarPesquisarEstudos(
              rolagem: _rolagem,
              cor: const Color(0xFF5B3DF0),
              placeholder: 'Digite lei, sigla, artigo ou tema…',
              chavePrefixo: 'pilulas',
              onVoltar: _voltar,
              onPesquisar: () => subirEFocarBuscaEstudos(_rolagem, _buscaFoco),
            ),
            BotaoVoltarTopoEstudos(
              rolagem: _rolagem,
              cor: const Color(0xFF5B3DF0),
              chaveBotao: const Key('voltar-topo-pilulas'),
              inferior: 96,
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 10,
              child: SafeArea(
                top: false,
                child: MiniplayerGlobalVacatio(
                  player: _player,
                  // Capsula propria de Pilulas: ignora a ocultacao que
                  // esconde a global duplicada do overlay.
                  ignorarOcultacaoGlobal: true,
                  ehFavorita: _ehFavoritaFaixa,
                  aoAlternarFavorito: _alternarFavoritoFaixa,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Painel padrao do Aprenda em audio, igual Aulas Interativas,
  /// Lei Seca e Sumulas: capa roxa com bordas arredondadas, busca
  /// encaixada atras do painel e atalhos so icone e texto. Na lei
  /// aberta o mesmo painel muda titulo, cor e busca para os
  /// artigos dela, e o voltar retorna para a lista de leis.
  Widget _painelEBusca(BuildContext context, double margem) {
    final lei = _lei;
    final area = _area;
    final cor = lei?.cor ?? const Color(0xFF8A2BE2);
    // Regra 636, correcao de Wesley: Constituicao piloto SEM
    // painel. Nada de painel verde no topo, a tela comeca ja
    // no progresso de metas e nos titulos, com a animacao
    // verde subindo dentro do card do titulo selecionado.
    // Aqui so voltar, nome da lei e busca encaixada no layout.
    if (lei != null && lei.id == 'cf88' && area != null) {
      final topo = MediaQuery.paddingOf(context).top;
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Padding(
            padding: EdgeInsets.fromLTRB(margem, topo + 12, margem, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    BotaoVoltarEstudos(onPressed: _voltar),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lei.nome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          Text(
                            'Pílulas em áudio · um artigo por vez',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .6),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                BuscaListaAudioEstudos(
                  controller: _buscaCtrl,
                  focusNode: _buscaFocoSemPainel,
                  dica: 'Digite o número do artigo…',
                  cor: cor,
                  onChanged: _aoBuscar,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return PainelAprendaAudioEstudos(
      chave: 'pilulas',
      tituloPrimeiraLinha: lei?.nome ?? 'Pílulas',
      tituloSegundaLinha: 'em áudio',
      descricao: lei != null
          ? '${lei.descricao} · Pílulas em áudio, um artigo por vez'
          : 'Um artigo por vez, em áudio curto, para entender hoje e lembrar amanhã.',
      // Regra 635: Constituicao piloto sem capa, painel limpo
      // verde sem imagem. Outras leis seguem com a capa do Vade
      // ate Wesley aprovar o piloto.
      semCapa: false,
      imagem: lei == null
          ? 'assets/images/pilulas-painel.webp'
          : assetCapaLeiMini(lei.id),
      cor: cor,
      corClara: lei == null ? const Color(0xFFC4B5FD) : cor,
      buscaPlaceholder: lei != null && area != null
          ? 'Digite o número do artigo…'
          : 'Digite lei, sigla, artigo ou tema…',
      buscaSubtitulo: lei != null && area != null
          ? 'Artigos de ${lei.nome} · busque pelo número ou escolha um título'
          : 'Busca só das Pílulas, pílula pronta toca play direto',
      buscaController: _buscaCtrl,
      buscaFocusNode: _buscaFoco,
      onBuscaChanged: _aoBuscar,
      onVoltar: _voltar,
      // Padrao unico de audio, regra nova de 2026-12-24 a
      // partir das proprias Pilulas: Em Alta, Favoritos,
      // Recentes e Desempenho nesta ordem, so na home.
      acoes: lei != null
          ? const []
          : acoesPadraoAudioEstudos(
              onEmAlta: () => _abrirAtalho('alta'),
              onFavoritos: () => _abrirAtalho('favoritos'),
              onRecentes: () => _abrirAtalho('recentes'),
              onDesempenho: () => _abrirAtalho('desempenho'),
            ),
    );
  }

  /// Resolve a chave leiId:numero do Em Alta e do progresso
  /// para a pilula pronta conhecida. Chave desconhecida volta
  /// nula e nao vira item inventado.
  (LeiPilulas, AreaPilulas, PilulaDisponivel)? _pilulaPorChave(String chave) {
    final partes = chave.split(':');
    if (partes.length != 2) return null;
    final lei = _leiPorId(partes[0]);
    final area = lei == null ? null : areaDaLeiPilulas(lei.id);
    if (lei == null || area == null) return null;
    final pilula = pilulaDisponivelArtigoDaLei(lei.id, partes[1]);
    if (pilula == null) return null;
    return (lei, area, pilula);
  }

  /// Atalhos do painel abrindo tela nova dedicada, igual
  /// Lei Seca: Em Alta com as pilulas mais ouvidas tocaveis,
  /// Favoritos e Recentes reais do aparelho e Desempenho com a
  /// contagem real do catalogo e das pilulas prontas.
  Future<void> _abrirAtalho(String chave) async {
    const cor = Color(0xFF8A2BE2);
    switch (chave) {
      case 'alta':
        // Em Alta real da conta de todos os alunos, agregado
        // por chave. Sem abertura registrada, estado honesto,
        // nunca lista fixa fingindo ranking.
        final alta = await ServicoEstruturaProgressoEstudos.emAlta('pilulas');
        if (!mounted) return;
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'pilulas-em-alta',
          titulo: 'Em Alta',
          descricao: 'As pílulas mais ouvidas por todos os alunos.',
          icone: Icons.local_fire_department_outlined,
          cor: cor,
          textoVazio: 'Ainda sem pílulas ouvidas registradas. O ranking nasce das ouvidas de verdade.',
          itens: [
            for (final linha in alta)
              if (_pilulaPorChave('${linha['chave']}') case final resolvida?)
                ItemFolhaAtalhoAprendaAudio(
                  titulo: '${resolvida.$3.artigo} · ${resolvida.$3.titulo}',
                  subtitulo:
                      '${resolvida.$1.nome} · ${linha['aberturas']} aberturas · ${linha['pessoas']} alunos',
                  icone: Icons.local_fire_department_outlined,
                  cor: resolvida.$2.cor,
                  onTap: () =>
                      _tocarPilula(resolvida.$1, resolvida.$2, resolvida.$3),
                ),
          ],
        );
      case 'favoritos':
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'pilulas-favoritos',
          titulo: 'Favoritos',
          descricao: 'Pílulas que você guardou com o coração.',
          icone: Icons.favorite_border,
          cor: cor,
          textoVazio: 'Nenhum favorito ainda. Toque no coração de uma pílula para guardar aqui.',
          itens: [
            for (final item in _favoritos)
              ItemFolhaAtalhoAprendaAudio(
                titulo: '${item.artigoRotulo} · ${item.titulo}',
                subtitulo: item.duracao == null
                    ? item.leiNome
                    : '${item.leiNome} · ${item.duracao}',
                icone: Icons.favorite,
                cor: item.cor,
                onTap: () => _abrirPessoal(item),
              ),
          ],
        );
      case 'recentes':
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'pilulas-recentes',
          titulo: 'Recentes',
          descricao: 'O que você ouviu por último nas Pílulas.',
          icone: Icons.history,
          cor: cor,
          textoVazio: 'Nada ouvido ainda. Comece pelos códigos principais ou pelo Em Alta.',
          itens: [
            for (final item in _recentes)
              ItemFolhaAtalhoAprendaAudio(
                titulo: '${item.artigoRotulo} · ${item.titulo}',
                subtitulo: item.duracao == null
                    ? item.leiNome
                    : '${item.leiNome} · ${item.duracao}',
                icone: Icons.headphones,
                cor: item.cor,
                onTap: () => _abrirPessoal(item),
              ),
          ],
        );
      case 'desempenho':
        final totalLeis = categoriasPilulas.fold<int>(
          0,
          (soma, c) => soma + leisDaCategoriaPilulas(c.id).length,
        );
        final concluidas = _progressoEstrutura.values
            .where((p) => p.concluida)
            .length;
        final emAndamento = _progressoEstrutura.values
            .where((p) => !p.concluida && p.percentual > 0)
            .length;
        final aberturas = _progressoEstrutura.values.fold<int>(
          0,
          (soma, p) => soma + p.aberturas,
        );
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'pilulas-desempenho',
          titulo: 'Desempenho',
          descricao: 'Seu avanço nas Pílulas, salvo na sua conta.',
          icone: Icons.bar_chart_outlined,
          cor: cor,
          itens: [
            ItemFolhaAtalhoAprendaAudio(
              titulo:
                  '$concluidas de $totalPilulasProntasCatalogo pílulas concluídas',
              subtitulo: concluidas == 0
                  ? 'Ouça uma pílula até 95% para concluir a primeira.'
                  : 'Concluída é pílula ouvida até 95% ou mais.',
              icone: Icons.emoji_events_outlined,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '$emAndamento em andamento',
              subtitulo: emAndamento == 0
                  ? 'Pílula começada e não concluída aparece aqui.'
                  : 'Continue de onde parou pelos Recentes.',
              icone: Icons.headphones,
              onTap: () => _abrirAtalho('recentes'),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '$aberturas aberturas registradas',
              subtitulo: 'Plays das pílulas salvos na sua conta.',
              icone: Icons.play_circle_outline,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '$totalPilulasProntasCatalogo pílulas prontas',
              subtitulo:
                  'Áudio curto de um artigo por vez, nas leis com área pronta.',
              icone: Icons.headphones,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '$totalLeis leis no catálogo',
              subtitulo:
                  'Códigos principais primeiro, depois o Explorar Catálogo.',
              icone: Icons.menu_book_outlined,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '${_favoritos.length} favoritos',
              subtitulo: _favoritos.isEmpty
                  ? 'Toque no coração de uma pílula para guardar.'
                  : 'Pílulas guardadas para ouvir de novo.',
              icone: Icons.favorite_border,
              onTap: () => _abrirAtalho('favoritos'),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '${_recentes.length} recentes',
              subtitulo: _recentes.isEmpty
                  ? 'O que você ouvir aparece aqui.'
                  : 'Últimas pílulas ouvidas.',
              icone: Icons.history,
              onTap: () => _abrirAtalho('recentes'),
            ),
          ],
        );
    }
  }

  /// Lista de leis de uma categoria do Explorar Catalogo, ou de
  /// todas no Ver todos. Tocar na lei volta e abre os artigos
  /// dela, com audio real onde a pilula ja existe.
  void _abrirListaLeis(String titulo, List<LeiPilulas> leis) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (contextoPagina) {
          final topo = MediaQuery.paddingOf(contextoPagina).top;
          return Scaffold(
            backgroundColor: _fundo,
            body: ListView(
              padding: EdgeInsets.fromLTRB(16, topo + 8, 16, 28),
              children: [
                Row(
                  children: [
                    BotaoVoltarEstudos(
                      onPressed: () => Navigator.of(contextoPagina).maybePop(),
                    ),
                    Expanded(
                      child: Text(
                        titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${leis.length} ${leis.length == 1 ? 'lei' : 'leis'}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .55),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (leis.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      'Nenhuma lei nesta categoria no catálogo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .55),
                      ),
                    ),
                  )
                else
                  _gradeLista(
                    contextoPagina,
                    leis,
                    onLei: (lei) {
                      Navigator.of(contextoPagina).pop();
                      _abrirLei(lei);
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _tituloSecao(String texto, {IconData? icone, Color? corBarra}) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: corBarra ?? _vermelho,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            texto.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: .4,
              height: 1.1,
            ),
          ),
        ),
        if (icone != null) ...[
          const SizedBox(width: 8),
          Icon(icone, size: 16, color: const Color(0xFFFBBF24)),
        ],
      ],
    );
  }

  /// Home das Pilulas, ordem de Wesley em 2026-12-23: sem
  /// carrossel Em Alta, codigos principais primeiro e Explorar
  /// Catalogo embaixo igual Vade Mecum e Lei Seca, contagem real
  /// por categoria. Sem Mais no catalogo e sem Outros codigos,
  /// porque essas leis ja estao dentro do catalogo. Buscando,
  /// lista so as leis que casam, em todas as categorias.
  Widget _conteudoLeis(BuildContext context, double margem) {
    final buscando = _busca.trim().isNotEmpty;
    if (buscando) {
      final resultados = [
        for (final categoria in categoriasPilulas)
          ...leisDaCategoriaPilulas(categoria.id)
              .where((lei) => leiCasaBuscaPilulas(lei, _busca)),
      ];
      // Busca nas areas de titulos proprios e nas areas ja
      // carregadas do banco, lei dona pela linha do catalogo
      // ou pela ligacao lei e area, sem firstWhere que quebrava
      // em area sem lei no mapa reserva, como empresarial.
      final areasBusca = <String, AreaPilulas>{
        for (final area in areasPilulas) area.id: area,
        for (final leiId in leiAreaPilulas.keys)
          if (areaDaLeiPilulas(leiId) case final area?) area.id: area,
      };
      final pilulasEncontradas = <(LeiPilulas, AreaPilulas, PilulaDisponivel)>[
        for (final area in areasBusca.values)
          for (final pilula in pilulasDaArea(area.id))
            if (normalizarBuscaPilulas(
              '${pilula.artigo} ${pilula.idArtigo} ${pilula.titulo} '
              '${area.lei} ${area.nome}',
            ).contains(normalizarBuscaPilulas(_busca)))
              if (_leiPorId(
                    pilula.leiId.isNotEmpty
                        ? pilula.leiId
                        : leiAreaPilulas.entries
                                  .where((e) => e.value == area.id)
                                  .firstOrNull
                                  ?.key ??
                              '',
                  ) !=
                  null)
                (
                  _leiPorId(
                    pilula.leiId.isNotEmpty
                        ? pilula.leiId
                        : leiAreaPilulas.entries
                                  .where((e) => e.value == area.id)
                                  .firstOrNull
                                  ?.key ??
                              '',
                  )!,
                  area,
                  pilula,
                ),
      ];
      if (resultados.isEmpty && pilulasEncontradas.isEmpty) {
        return Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: const Color(0xFF2E3036),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Icon(
                Icons.search,
                size: 36,
                color: Colors.white.withValues(alpha: .4),
              ),
              const SizedBox(height: 12),
              const Text(
                'Nenhuma lei encontrada',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tente a sigla, o número da lei ou outro tema.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .55),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () {
                  _buscaCtrl.clear();
                  _aoBuscar('');
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  minimumSize: const Size(0, 44),
                ),
                child: const Text('Limpar busca'),
              ),
            ],
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pilulasEncontradas.isNotEmpty) ...[
            _tituloSecao('Pílulas prontas, toque para ouvir'),
            const SizedBox(height: 12),
            for (final (lei, area, pilula) in pilulasEncontradas) ...[
              ItemListaAudioEstudos(
                alturaMinima: 64,
                chaveItem: Key('pilulas-busca-${lei.id}-${pilula.idArtigo}'),
                titulo: '${pilula.artigo} · ${pilula.titulo}',
                subtitulo: '${lei.nome} · ${pilula.duracao}',
                cor: lei.cor,
                onTap: () => _tocarPilula(lei, area, pilula),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 14),
          ],
          if (resultados.isNotEmpty) ...[
            _tituloSecao('Leis'),
            const SizedBox(height: 12),
            _gradeLista(context, resultados),
          ],
        ],
      );
    }
    final principais = [
      for (final id in codigosPrincipaisPilulas)
        ...leisDaCategoriaPilulas('codigos').where((lei) => lei.id == id),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tituloSecao('Códigos principais'),
        const SizedBox(height: 16),
        // Mesma grade de bloco de sigla, agora o componente
        // padrao extraido daqui. Play de destaque so no CP,
        // rotulo curto e destino iguais aos de antes.
        GradeCodigosAudioEstudos(
          itens: [
            for (final lei in principais)
              ItemCodigoAudioEstudos(
                sigla: lei.sigla,
                rotulo: rotuloCodigoPilulas[lei.id] ?? lei.nome,
                cor: lei.cor,
                destaquePlay: lei.id == 'cp',
                onTap: () => _abrirLei(lei),
              ),
          ],
        ),
        const SizedBox(height: 32),
        ExplorarCatalogoVacatio(
          itens: [
            for (final item in itensCatalogoPilulas)
              if (leisDaCategoriaPilulas(categoriaPilulasPorRotulo[item.nome]!)
                  .isNotEmpty)
                item,
          ],
          contagens: {
            for (final item in itensCatalogoPilulas)
              item.nome: leisDaCategoriaPilulas(
                categoriaPilulasPorRotulo[item.nome]!,
              ).length,
          },
          corDestaque: const Color(0xFF8A2BE2),
          onVerTodos: () {
            final todas = [
              for (final categoria in categoriasPilulas)
                ...leisDaCategoriaPilulas(categoria.id),
            ]..sort((a, b) => a.nome.compareTo(b.nome));
            _abrirListaLeis('Todas as leis', todas);
          },
          onItem: (item) {
            final categoria = categoriasPilulas.firstWhere(
              (c) => c.id == categoriaPilulasPorRotulo[item.nome],
            );
            _abrirListaLeis(
              categoria.rotulo,
              leisDaCategoriaPilulas(categoria.id),
            );
          },
        ),
      ],
    );
  }

  int _colunas(BuildContext context, int base, int medio, int grande) {
    final largura = MediaQuery.sizeOf(context).width;
    if (largura >= 1280) return grande;
    if (largura >= 768) return medio;
    return base;
  }

  BoxDecoration _decoracaoCinza({double raio = 16}) => BoxDecoration(
    color: const Color(0xFF2E3036),
    borderRadius: BorderRadius.circular(raio),
  );

  Widget _gradeLista(
    BuildContext context,
    List<LeiPilulas> leis, {
    void Function(LeiPilulas)? onLei,
  }) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: leis.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _colunas(context, 1, 2, 2),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 78,
      ),
      itemBuilder: (context, i) {
        final lei = leis[i];
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => (onLei ?? _abrirLei)(lei),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: _decoracaoCinza(),
              child: Row(
                children: [
                  Icon(
                    iconesLeiPilulas[lei.id] ?? Icons.menu_book,
                    size: 24,
                    color: const Color(0xFFE4E4E7),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lei.nome,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            height: 1.25,
                          ),
                        ),
                        Text(
                          lei.descricao,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .55),
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: Colors.white.withValues(alpha: .35),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _conteudoLei(BuildContext context, double margem) {
    final lei = _lei!;
    final area = _area;
    final titulo = _tituloAtual;
    if (area == null || titulo == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        decoration: BoxDecoration(
          color: _faixa,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          children: [
            const Icon(Icons.headphones, size: 44, color: _ambar),
            const SizedBox(height: 16),
            const Text(
              'Pílulas em breve',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: Text(
                'Ainda não há pílula pronta de ${lei.nome} '
                '(${lei.descricao}) no catálogo. Enquanto isso, ouça o '
                'artigo 5º do Código Penal.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .6),
                  fontSize: 14,
                  height: 1.55,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: _ouvirArtigo5Penal,
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: const Text('Ouvir o art. 5º do Código Penal'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF2E55),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                OutlinedButton(
                  onPressed: _voltar,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  child: const Text('Todas as leis'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final fonte = _artigosVisiveisFonte;
    final visiveis = fonte.take(_limite).toList();
    final buscando = _busca.trim().isNotEmpty;
    final prontasLei = pilulasDaLei(lei.id);
    final concluidasLei = prontasLei
        .where(
          (p) =>
              _progressoEstrutura['${lei.id}:${p.idArtigo}']?.concluida ??
              false,
        )
        .length;
    // Grafico real da pessoa na lei, regra 632: tempo ouvido
    // sai do percentual gravado de cada pilula vezes a
    // duracao dela, sem numero inventado.
    var segundosTotal = 0;
    var segundosOuvidos = 0.0;
    for (final pilula in prontasLei) {
      final duracao = _segundosDuracaoPilulas(pilula.duracao);
      final percentual =
          (_progressoEstrutura['${lei.id}:${pilula.idArtigo}']?.percentual ?? 0)
              .clamp(0, 100);
      segundosTotal += duracao;
      segundosOuvidos += duracao * percentual / 100;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Respiro do painel de cima, regra 634. Na
        // Constituicao sem painel, regra 636, o progresso de
        // metas e o primeiro bloco logo depois da busca.
        SizedBox(height: lei.id == 'cf88' ? 16 : 20),
        // Progresso, titulos e lista no padrao unico de
        // audio extraido daqui, contagens e chaves iguais.
        _CardMetasEtapasPilulas(
          key: Key('pilulas-progresso-lei-${lei.id}'),
          lei: lei,
          metas: _metasLei(
            lei,
            area,
            prontasLei,
            concluidasLei,
            segundosOuvidos.round(),
            segundosTotal,
          ),
          percentual: segundosTotal == 0
              ? 0
              : (segundosOuvidos / segundosTotal * 100).round(),
          chaveBotao: Key('pilulas-metas-lei-${lei.id}'),
          onVerTodas: () => _abrirMetasLei(
            lei,
            area,
            prontasLei,
            concluidasLei,
            segundosOuvidos.round(),
            segundosTotal,
          ),
        ),
        const SizedBox(height: 20),
        TituloSecaoAudioEstudos(titulo: 'Títulos', cor: lei.cor),
        const SizedBox(height: 12),
        TitulosCapitulosAudioEstudos(
          cor: lei.cor,
          brilhoAtivo: lei.id == 'cf88',
          margemEsquerda: margem,
          margemDireita: margem,
          itens: [
            for (final item in area.titulos)
              ItemTituloAudioEstudos(
                nome: item.rotulo,
                faixa: item.faixa,
                ativo: item.id == titulo.id && !buscando,
                onTap: () => setState(() {
                  _tituloId = item.id;
                  _busca = '';
                  _buscaCtrl.clear();
                  _limite = 60;
                }),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          buscando
              ? 'Artigos encontrados'
              : '${titulo.rotulo} · ${titulo.nome}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 12),
        if (_carregandoArtigos)
          // Esqueleto de lista imediato, ordem de Wesley em
          // 2026-12-24: clicar ja lista carregando, estrutura
          // leve na tela e conteudo vindo do banco, sem spinner
          // sozinho no vazio.
          const EsqueletoListaAudioEstudos(
            key: Key('pilulas-esqueleto-artigos'),
          )
        else if (visiveis.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF2E3036),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Nenhum artigo com esse número em ${lei.nome}. Confira o '
              'número e tente de novo.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: .6),
                fontSize: 14,
              ),
            ),
          )
        else
          for (var i = 0; i < visiveis.length; i++) ...[
            _linhaArtigo(lei, area, visiveis[i]),
            const SizedBox(height: 8),
          ],
        if (_limite < fonte.length)
          OutlinedButton(
            onPressed: () => setState(() => _limite += 60),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: Colors.white.withValues(alpha: .05),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
            ),
            child: const Text('Mostrar mais artigos'),
          ),
      ],
    );
  }

  /// Tela toda de metas da pessoa na lei, regra 633: varias
  /// metas para concluir com o progresso real gravado,
  /// concluidas, tempo ouvido e titulos fechados, sem numero
  /// inventado. A meta da semana e plano derivado do que
  /// falta, ritmo por dia calculado, sem fingir data gravada.
  List<(String, String, String, int, int)> _metasLei(
    LeiPilulas lei,
    AreaPilulas area,
    List<PilulaDisponivel> prontas,
    int concluidas,
    int segundosOuvidos,
    int segundosTotal,
  ) {
    final total = prontas.length;
    final faltam = total - concluidas;
    var melhorTitulo = 0;
    var totalMelhorTitulo = 0;
    var titulosFechados = 0;
    for (final titulo in area.titulos) {
      final doTitulo = prontas
          .where((p) => p.numero >= titulo.inicio && p.numero <= titulo.fim)
          .toList();
      if (doTitulo.isEmpty) continue;
      final feitas = doTitulo
          .where(
            (p) =>
                _progressoEstrutura['${lei.id}:${p.idArtigo}']?.concluida ??
                false,
          )
          .length;
      if (feitas == doTitulo.length) titulosFechados++;
      if (totalMelhorTitulo == 0 ||
          feitas / doTitulo.length > melhorTitulo / totalMelhorTitulo) {
        melhorTitulo = feitas;
        totalMelhorTitulo = doTitulo.length;
      }
    }
    // Escada de metas agrupadas, regra 634, ordem de Wesley
    // em 2026-12-25 as 17:51: muito mais metas, minutos
    // escutados subindo, quantidade de pilulas subindo,
    // titulos, ritmo por dia e zerar, tudo do progresso
    // real gravado, sem numero inventado. Grupo, titulo,
    // descricao, atual e meta.
    final metas = <(String, String, String, int, int)>[];
    final degrausPilulas = <int>{
      for (final d in [1, 3, 5, 10, 15, 25, 50, 75, 100])
        if (d < total) d,
      if (total > 0) total,
    }.toList()..sort();
    for (final d in degrausPilulas) {
      metas.add((
        'Pílulas escutadas',
        d == total
            ? 'Escutar todas as $total pílulas'
            : 'Escutar $d ${d == 1 ? 'pílula' : 'pílulas'}',
        'Você concluiu $concluidas de $total pílulas desta lei.',
        concluidas.clamp(0, d),
        d,
      ));
    }
    final minutosTotal = (segundosTotal / 60).ceil();
    final degrausMinutos = <int>{
      for (final d in [5, 10, 15, 20, 30, 45, 60, 90, 120, 180, 240, 360])
        if (d < minutosTotal) d,
      if (minutosTotal > 0) minutosTotal,
    }.toList()..sort();
    for (final d in degrausMinutos) {
      final metaSegundos = d == minutosTotal ? segundosTotal : d * 60;
      metas.add((
        'Minutos escutados',
        d == minutosTotal
            ? 'Escutar o tempo todo da lei, ${_tempoPilulas(segundosTotal)}'
            : 'Escutar $d minutos',
        '${_tempoPilulas(segundosOuvidos)} de '
            '${_tempoPilulas(segundosTotal)} já escutados.',
        segundosOuvidos.clamp(0, metaSegundos),
        metaSegundos,
      ));
    }
    final totalTitulos = area.titulos.length;
    final degrausTitulos = <int>{
      if (totalTitulos > 0) 1,
      if (totalTitulos > 2) (totalTitulos / 2).ceil(),
      if (totalTitulos > 1) totalTitulos,
    }.toList()..sort();
    for (final d in degrausTitulos) {
      metas.add((
        'Títulos fechados',
        d == totalTitulos && d > 1
            ? 'Fechar todos os $totalTitulos títulos'
            : 'Fechar $d ${d == 1 ? 'título' : 'títulos'}',
        titulosFechados > 0
            ? 'Você já fechou $titulosFechados de $totalTitulos títulos.'
            : 'Termine todas as pílulas de um mesmo título. '
                  'No título mais perto você fez $melhorTitulo de '
                  '$totalMelhorTitulo.',
        titulosFechados.clamp(0, d),
        d,
      ));
    }
    for (final dias in [30, 14, 7, 3]) {
      final porDia = faltam == 0 ? 0 : (faltam / dias).ceil();
      metas.add((
        'Ritmo para zerar',
        'Zerar em $dias dias',
        faltam == 0
            ? 'Lei zerada, nada faltando.'
            : 'Faltam $faltam pílulas. Ouvindo $porDia por dia, '
                  'você zera em até $dias dias.',
        concluidas,
        total,
      ));
    }
    metas.add((
      'Ritmo para zerar',
      'Zerar a lei',
      'Concluir todas as $total pílulas de ${lei.nome}.',
      concluidas,
      total,
    ));
    return metas;
  }

  void _abrirMetasLei(
    LeiPilulas lei,
    AreaPilulas area,
    List<PilulaDisponivel> prontas,
    int concluidas,
    int segundosOuvidos,
    int segundosTotal,
  ) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: 'pilulas-metas-${lei.id}'),
        builder: (_) => _TelaMetasPilulas(
          lei: lei,
          concluidas: concluidas,
          total: prontas.length,
          segundosOuvidos: segundosOuvidos,
          segundosTotal: segundosTotal,
          metas: _metasLei(
            lei,
            area,
            prontas,
            concluidas,
            segundosOuvidos,
            segundosTotal,
          ),
        ),
      ),
    );
  }

  /// Linha do artigo no item padrao de audio: play e Ouvir
  /// com pilula pronta, relogio e EM BREVE sem toque onde
  /// ainda nao ha audio, favorito so onde ha pilula. O
  /// concluido continua no subtitulo e o circulo segue play
  /// na cor da area, como era antes do componente.
  Widget _linhaArtigo(LeiPilulas lei, AreaPilulas area, ArtigoPilulas artigo) {
    final pilula = _lei == null
            ? pilulaDisponivelArtigoDe(area.id, artigo.numeroBruto)
            : pilulaDisponivelArtigoDaLei(_lei!.id, artigo.numeroBruto);
    final disponivel = pilula != null;
    final snapshot = disponivel ? _snapshotDe(lei, pilula, lei.cor) : null;
    final progresso = snapshot == null
        ? null
        : _progressoEstrutura[snapshot.pilulaId];
    return ItemListaAudioEstudos(
      alturaMinima: 64,
      titulo: disponivel
          ? '${artigo.rotulo} · ${pilula.titulo}'
          : artigo.rotulo,
      subtitulo: disponivel
          ? '${pilula.duracao} · Só escutar'
                '${progresso?.concluida == true
                    ? ' · Concluída'
                    : (progresso?.percentual ?? 0) > 0
                    ? ' · ${progresso!.percentual}% ouvido'
                    : ''}'
          : '',
      cor: lei.cor,
      disponivel: disponivel,
      progresso: (progresso?.percentual ?? 0) > 0
          ? progresso!.percentual / 100
          : null,
      onTap: disponivel ? () => _tocarPilula(lei, area, pilula) : null,
      favorito: snapshot == null ? null : _ehFavorita(snapshot.pilulaId),
      onFavorito: snapshot == null ? null : () => _alternarFavorita(snapshot),
    );
  }
}

/// Tela nova dedicada de atalho do Aprenda em audio, ordem de
/// Wesley em 2026-12-23: atalho abaixo da busca abre tela nova
/// com titulo, voltar e busca propria, nunca a mesma tela nem
/// folha. Conteudo e estado vazio honesto vem de quem chama,
/// com os mesmos dados reais de conta, progresso e player.
/// Tocar num item volta para a tela de origem e so entao roda
/// a acao, igual ao comportamento anterior, para o player e a
/// navegacao de destino nascerem da origem.
Future<void> _abrirTelaAtalhoAprendaAudio(
  BuildContext context, {
  required String chave,
  required String titulo,
  required String descricao,
  required IconData icone,
  required Color cor,
  List<ItemFolhaAtalhoAprendaAudio> itens = const [],
  String textoVazio = '',
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      settings: RouteSettings(name: 'atalho-$chave'),
      builder: (_) => _TelaAtalhoAprendaAudio(
        chave: chave,
        titulo: titulo,
        descricao: descricao,
        icone: icone,
        cor: cor,
        itens: itens,
        textoVazio: textoVazio,
      ),
    ),
  );
}

/// Duracao da pilula em segundos, do texto real gravado,
/// como 2 min 29 s.
int _segundosDuracaoPilulas(String duracao) {
  final numeros = RegExp(r'\d+')
      .allMatches(duracao)
      .map((m) => int.parse(m.group(0)!))
      .toList();
  if (numeros.isEmpty) return 0;
  if (duracao.contains('h')) {
    return numeros.first * 3600 + (numeros.length > 1 ? numeros[1] * 60 : 0);
  }
  if (numeros.length == 1) return numeros.first;
  return numeros.first * 60 + numeros[1];
}

String _tempoPilulas(int segundos) {
  if (segundos < 60) return '$segundos s';
  final minutos = (segundos / 60).round();
  if (minutos < 60) return '$minutos min';
  final horas = minutos ~/ 60;
  final resto = minutos % 60;
  return resto == 0
      ? '$horas h'
      : '$horas h ${resto.toString().padLeft(2, '0')} min';
}

String _normalizarBuscaTelaAtalho(String texto) {
  const trocas = {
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
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };
  final limpo = StringBuffer();
  for (final letra in texto.toLowerCase().split('')) {
    limpo.write(trocas[letra] ?? letra);
  }
  return limpo.toString();
}

/// Tela toda de metas das Pilulas da lei, regra 633.

/// Card de metas por etapas, regra 642, ordem de Wesley em
/// 2026-12-25 as 21:54: bloquinhos circulares das metas,
/// feitas cheias na cor da lei, atual destacada, descricao
/// curta da proxima meta, Meta X de Y e botao Ver todas
/// abrindo a tela toda de metas. Sem a descricao longa.
class _CardMetasEtapasPilulas extends StatelessWidget {
  const _CardMetasEtapasPilulas({
    super.key,
    required this.lei,
    required this.metas,
    required this.percentual,
    required this.chaveBotao,
    required this.onVerTodas,
  });
  final LeiPilulas lei;
  final List<(String, String, String, int, int)> metas;
  final int percentual;
  final Key chaveBotao;
  final VoidCallback onVerTodas;

  @override
  Widget build(BuildContext context) {
    final feitas = metas.where((m) => m.$5 > 0 && m.$4 >= m.$5).length;
    final atual = feitas >= metas.length ? metas.length : feitas + 1;
    final proxima = feitas < metas.length ? metas[feitas].$2 : 'Lei zerada';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Suas metas',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              Text(
                '$percentual%',
                style: const TextStyle(color: Colors.white, fontSize: 13.5),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            proxima,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .65),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < metas.length; i++)
                Container(
                  key: Key('pilulas-etapa-meta-$i'),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < feitas
                        ? corFundoBrancoEstudos(lei.cor)
                        : Colors.white.withValues(alpha: .08),
                    border: Border.all(
                      color: i == feitas
                          ? lei.cor
                          : Colors.white.withValues(alpha: .18),
                      width: i == feitas ? 2 : 1,
                    ),
                  ),
                  child: i < feitas
                      ? const Icon(Icons.check, size: 13, color: Colors.white)
                      : null,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Meta $atual de ${metas.length} · $feitas feitas',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .75),
                    fontSize: 13,
                  ),
                ),
              ),
              FilledButton(
                key: chaveBotao,
                onPressed: onVerTodas,
                style: FilledButton.styleFrom(
                  backgroundColor: corFundoBrancoEstudos(lei.cor),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Ver todas'),
                    SizedBox(width: 4),
                    Icon(Icons.chevron_right, size: 18),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TelaMetasPilulas extends StatelessWidget {
  const _TelaMetasPilulas({
    required this.lei,
    required this.concluidas,
    required this.total,
    required this.segundosOuvidos,
    required this.segundosTotal,
    required this.metas,
  });
  final LeiPilulas lei;
  final int concluidas;
  final int total;
  final int segundosOuvidos;
  final int segundosTotal;
  final List<(String, String, String, int, int)> metas;

  @override
  Widget build(BuildContext context) {
    final feitas = metas.where((m) => m.$5 > 0 && m.$4 >= m.$5).length;
    return Scaffold(
      backgroundColor: const Color(0xFF181819),
      appBar: AppBar(
        backgroundColor: const Color(0xFF181819),
        foregroundColor: Colors.white,
        title: const Text('Metas'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            lei.nome,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Você ouviu $concluidas de $total pílulas · '
            '${_tempoPilulas(segundosOuvidos)} escutados de '
            '${_tempoPilulas(segundosTotal)} · $feitas de '
            '${metas.length} metas concluídas',
            style: TextStyle(
              color: Colors.white.withValues(alpha: .65),
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < metas.length; i++) ...[
            if (i == 0 || metas[i].$1 != metas[i - 1].$1) ...[
              if (i > 0) const SizedBox(height: 8),
              Text(
                metas[i].$1,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF2E3036),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        metas[i].$5 > 0 && metas[i].$4 >= metas[i].$5
                            ? Icons.check_circle
                            : Icons.flag_outlined,
                        color: lei.cor,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          metas[i].$2,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      if (metas[i].$5 > 0 && metas[i].$4 >= metas[i].$5)
                        Text(
                          'Concluída',
                          style: TextStyle(color: lei.cor, fontSize: 13),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    metas[i].$3,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .65),
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: metas[i].$5 == 0
                        ? 0
                        : (metas[i].$4 / metas[i].$5).clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: .12),
                    valueColor: AlwaysStoppedAnimation(lei.cor),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
