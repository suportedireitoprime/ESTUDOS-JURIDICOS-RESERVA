// Parte de questoes_flashcards_prime.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar questoes_flashcards_prime.dart.

part of 'questoes_flashcards_prime.dart';

class TelaQuestoesPrime extends StatefulWidget {
  const TelaQuestoesPrime({
    super.key,
    this.praticar = false,
    this.gateway,
    this.iniciais,
    this.carregarIniciais,
    this.favoritasIniciais,
    this.filtroInicial,
    this.respostasIniciais = const {},
    this.indiceInicial = 0,
    this.aoAtualizarSessao,
    this.modoSimulado = false,
    this.modoArtigo = false,
    this.tituloSessao,
  });
  final bool praticar;
  final QuestoesFlashcardsGateway? gateway;
  final List<QuestaoPrime>? iniciais;

  /// Busca ja disparada por quem abriu a sessao, rodando em
  /// paralelo com a contagem 3, 2, 1. A sessao so espera o que
  /// faltar dela, nunca a busca inteira depois do Ja.
  final Future<List<QuestaoPrime>> Function()? carregarIniciais;

  /// Favoritas ja lidas por quem abriu: sem isto a sessao
  /// paginava os favoritos da conta de novo e redesenhava a
  /// questao aberta quando a resposta voltava.
  final Set<String>? favoritasIniciais;
  final FiltroQuestoesPrime? filtroInicial;
  final Map<String, String> respostasIniciais;
  final int indiceInicial;
  final void Function(
    Map<String, String> respostas,
    int indice,
    bool concluida,
  )?
  aoAtualizarSessao;

  /// Simulado do APP.PRIME, ordem de Mason em 2026-12-19: sem painel
  /// vermelho de inicio, cabecalho da disciplina, alternativas com
  /// circulo de letra, responder surge no rodape com a selecao e o
  /// comentario surge no feedback ao responder, igual ao ResolverPadrao.
  final bool modoSimulado;

  /// Praticar dentro do artigo, correcao de Mason em 2026-12-20:
  /// a pessoa ja esta no artigo, entao a sessao mostra direto o
  /// enunciado, sem alternancia Texto e Questao, sem rodape pedindo
  /// para escolher alternativa e com o cartao de resposta flutuante.
  final bool modoArtigo;
  final String? tituloSessao;
  @override
  State<TelaQuestoesPrime> createState() => _QuestoesPrimeState();
}

class _QuestoesPrimeState extends State<TelaQuestoesPrime> {
  QuestoesFlashcardsGateway get _gateway =>
      widget.gateway ?? SupabaseQuestoesFlashcardsGateway();
  FiltroQuestoesPrime _filtro = const FiltroQuestoesPrime();
  List<String> _areas = const [];
  List<QuestaoPrime> _questoes = const [];
  final Map<String, String> _respostas = {};
  final Map<String, String> _selecoesPendentes = {};
  final Map<String, bool> _favoritasAlteradasNaCarga = {};
  final Map<String, Set<String>> _eliminadas = {};
  Set<String> _favoritas = {};
  int _idx = 0;
  String? _selecao;
  bool _carregando = false;
  bool _iniciou = false;
  bool _terminou = false;
  bool _feedbackOculto = false;
  bool _abaTexto = false;
  String? _erro;
  DateTime _inicioQuestao = DateTime.now();
  // Relogio isolado: o tick de 1 segundo redesenha so o texto
  // do tempo, nunca a sessao inteira com enunciado e feedback.
  final _segundos = ValueNotifier<int>(0);
  Timer? _timer;

  bool _mostrarTextoAssociado(QuestaoPrime q) =>
      !widget.modoArtigo && _s(q.textoAssociado).isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (widget.filtroInicial != null) _filtro = widget.filtroInicial!;
    if (widget.favoritasIniciais != null) {
      _favoritas = {...widget.favoritasIniciais!};
    } else {
      _carregarFavoritos();
    }
    // Areas so servem ao filtro inicial: sessao que ja nasceu
    // com questoes nao baixa a lista de areas na abertura.
    if (widget.iniciais == null &&
        widget.carregarIniciais == null &&
        widget.filtroInicial?.artigoExato != true) {
      _carregarAreas();
    }
    if (widget.iniciais != null) {
      final vistos = <String>{};
      _questoes = widget.iniciais!
          .where((q) => q.valida && vistos.add(q.id))
          .toList();
      _respostas.addAll({
        for (final e in widget.respostasIniciais.entries)
          if (_questoes.any((q) => q.id == e.key)) e.key: e.value,
      });
      _idx = _questoes.isEmpty
          ? 0
          : widget.indiceInicial.clamp(0, _questoes.length - 1);
      _selecao = _questoes.isEmpty ? null : _respostas[_questoes[_idx].id];
      _abaTexto =
          _questoes.isNotEmpty && _mostrarTextoAssociado(_questoes[_idx]);
      _iniciou = true;
      _iniciarTimer();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _aquecerImagemProxima();
      });
    } else if (widget.carregarIniciais != null) {
      // Esqueleto imediato: a busca ja roda desde o toque, em
      // paralelo com a contagem, e aqui so entra o que faltar.
      _carregando = true;
      _iniciou = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _comecar(widget.filtroInicial);
      });
    } else if (widget.filtroInicial?.artigoExato == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _comecar(widget.filtroInicial);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _segundos.dispose();
    super.dispose();
  }

  Future<void> _carregarFavoritos() async {
    final favoritas = mesclarFavoritos(
      daConta: await lerFavoritosConta('questao'),
      doAparelho:
          (await lerListaComDono('questoes_favoritas_v1')).toSet(),
      excluidos: (await lerListaComDono('questoes_favoritas_excluidas_v1'))
          .toSet(),
    );
    if (mounted) {
      setState(() {
        _favoritas = favoritas;
        // Toque feito enquanto a carga inicial ainda voltava nao pode
        // ser desfeito pela resposta antiga.
        _favoritasAlteradasNaCarga.forEach((id, ativa) {
          if (ativa) {
            _favoritas.add(id);
          } else {
            _favoritas.remove(id);
          }
        });
      });
    }
  }

  bool _areasPedidas = false;

  /// Areas do filtro sob demanda, uma vez so: abrir o filtro
  /// avancado ou voltar aos filtros e o provavel uso.
  Future<void> _carregarAreas() async {
    if (_areasPedidas) return;
    _areasPedidas = true;
    try {
      final areas = await _gateway.areasQuestoes();
      if (mounted && areas.isNotEmpty) setState(() => _areas = areas);
    } catch (erro, stack) {
      _areasPedidas = false;
      registrarErroEstudos(erro, stack, 'questoes_flashcards_prime');
    }
  }

  void _iniciarTimer() {
    _timer?.cancel();
    _segundos.value = 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _iniciou && !_terminou) _segundos.value++;
    });
  }

  bool _iniciaisCarregadas = false;

  /// So a imagem da proxima questao aquece, nunca a sessao
  /// inteira: avancar nao pode cair no indicador da imagem.
  void _aquecerImagemProxima() {
    final proxima = _idx + 1;
    if (proxima >= _questoes.length) return;
    final url = _s(_questoes[proxima].imagemUrl);
    if (!url.startsWith('http')) return;
    unawaited(
      precacheImage(
        // Mesmo ResizeImage de 1080 da exibicao, regra 705: a
        // pre-carga aquece o cache que a tela usa, sem baixar
        // nem decodificar a imagem no tamanho original.
        ResizeImage(NetworkImage(url), width: 1080),
        context,
      ).then((_) {}, onError: (_) {}),
    );
  }

  Future<void> _comecar([FiltroQuestoesPrime? filtro]) async {
    final f = filtro ?? _filtro;
    setState(() {
      _filtro = f;
      _carregando = true;
      _erro = null;
      _terminou = false;
    });
    try {
      // Primeira carga aproveita a busca disparada no toque.
      // Novo bloco e tentar de novo buscam de verdade.
      final lista = !_iniciaisCarregadas && widget.carregarIniciais != null
          ? await widget.carregarIniciais!()
          : await _gateway.questoes(f);
      if (!mounted) return;
      final primeira = !_iniciaisCarregadas;
      _iniciaisCarregadas = true;
      setState(() {
        final vistos = <String>{};
        _questoes = lista.where((q) => q.valida && vistos.add(q.id)).toList();
        _respostas.clear();
        _selecoesPendentes.clear();
        _eliminadas.clear();
        if (primeira) {
          _respostas.addAll({
            for (final e in widget.respostasIniciais.entries)
              if (_questoes.any((q) => q.id == e.key)) e.key: e.value,
          });
        }
        _idx = _questoes.isEmpty
            ? 0
            : (primeira ? widget.indiceInicial : 0).clamp(
                0,
                _questoes.length - 1,
              );
        _selecao = _questoes.isEmpty ? null : _respostas[_questoes[_idx].id];
        _abaTexto =
            _questoes.isNotEmpty && _mostrarTextoAssociado(_questoes[_idx]);
        _iniciou = true;
        _carregando = false;
        _inicioQuestao = DateTime.now();
      });
      _iniciarTimer();
      _aquecerImagemProxima();
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro = 'Não consegui carregar as questões agora. '
              'Pode ser a conexão, toque em tentar de novo.';
          _carregando = false;
          _iniciou = true;
        });
      }
    }
  }

  int get _acertos =>
      _questoes.where((q) => _respostas[q.id] == q.gabarito).length;
  QuestaoPrime? get _atual =>
      _questoes.isEmpty ? null : _questoes[_idx.clamp(0, _questoes.length - 1)];

  Future<void> _alternarFavorita(QuestaoPrime q) async {
    setState(() {
      _favoritas = {..._favoritas};
      if (!_favoritas.remove(q.id)) _favoritas.add(q.id);
      _favoritasAlteradasNaCarga[q.id] = _favoritas.contains(q.id);
    });
    await gravarListaComDono('questoes_favoritas_v1', _favoritas.toList());
    await registrarExclusaoFavorito(
        'questoes_favoritas_excluidas_v1', q.id,
        excluido: !_favoritas.contains(q.id));
    await gravarFavoritoConta('questao', q.id, _favoritas.contains(q.id));
  }

  Future<void> _responder() async {
    final q = _atual;
    final escolha = _selecao;
    if (q == null || escolha == null || _respostas.containsKey(q.id)) return;
    final acertou = escolha == q.gabarito;
    setState(() {
      _respostas[q.id] = escolha;
      _selecoesPendentes.remove(q.id);
      _feedbackOculto = false;
    });
    widget.aoAtualizarSessao?.call(
      Map<String, String>.from(_respostas),
      _idx,
      false,
    );
    await _gateway.registrarQuestao(
      q,
      escolha,
      acertou,
      DateTime.now().difference(_inicioQuestao).inMilliseconds,
    );
  }

  void _ir(int indice) {
    if (_questoes.isEmpty) return;
    final atual = _atual;
    if (atual != null &&
        _selecao != null &&
        !_respostas.containsKey(atual.id)) {
      _selecoesPendentes[atual.id] = _selecao!;
    }
    final novo = indice.clamp(0, _questoes.length - 1);
    setState(() {
      _idx = novo;
      _selecao =
          _respostas[_questoes[novo].id] ??
          _selecoesPendentes[_questoes[novo].id];
      _feedbackOculto = false;
      _abaTexto = _mostrarTextoAssociado(_questoes[novo]);
      _inicioQuestao = DateTime.now();
    });
    _aquecerImagemProxima();
    widget.aoAtualizarSessao?.call(
      Map<String, String>.from(_respostas),
      _idx,
      false,
    );
  }

  void _verResultado() {
    final pendente = _questoes.indexWhere((q) => !_respostas.containsKey(q.id));
    if (pendente >= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Faltam ${_questoes.length - _respostas.length} questões. Voltei para a primeira pendente.',
          ),
        ),
      );
      _ir(pendente);
      return;
    }
    setState(() => _terminou = true);
    widget.aoAtualizarSessao?.call(
      Map<String, String>.from(_respostas),
      _idx,
      true,
    );
  }

  Future<void> _filtros() async {
    unawaited(_carregarAreas());
    var modo = _filtro.modo;
    var area = _filtro.area;
    var quantidade = _filtro.quantidade;
    var embaralhado = _filtro.embaralhado;
    final disciplina = TextEditingController(
      text: _filtro.disciplinas.join(', '),
    );
    final assunto = TextEditingController(text: _filtro.assuntos.join(', '));
    final banca = TextEditingController(text: _filtro.bancas.join(', '));
    final ano = TextEditingController(text: _filtro.anos.join(', '));
    final segmento = TextEditingController(text: _filtro.segmentos.join(', '));
    final aplicar = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setLocal) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              20 + MediaQuery.viewInsetsOf(c).bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Filtrar questões',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip(
                        'Sortear',
                        modo == 'sortear',
                        () => setLocal(() => modo = 'sortear'),
                      ),
                      _chip(
                        'Novas',
                        modo == 'novas',
                        () => setLocal(() => modo = 'novas'),
                      ),
                      _chip(
                        'Revisar erros',
                        modo == 'revisar',
                        () => setLocal(() => modo = 'revisar'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String?>(
                    initialValue: area,
                    decoration: const InputDecoration(
                      labelText: 'Área ou disciplina',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Todas'),
                      ),
                      for (final a in _areas)
                        DropdownMenuItem<String?>(value: a, child: Text(a)),
                    ],
                    onChanged: (v) => setLocal(() => area = v),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: disciplina,
                    decoration: const InputDecoration(
                      labelText: 'Disciplinas, separadas por vírgula',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: assunto,
                    decoration: const InputDecoration(labelText: 'Assuntos'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: banca,
                          decoration: const InputDecoration(
                            labelText: 'Bancas',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: ano,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Anos'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: segmento,
                    decoration: const InputDecoration(
                      labelText: 'Segmentos: oab, concursos, conceituais',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final n in const [10, 20, 50])
                        _chip(
                          '$n questões',
                          quantidade == n,
                          () => setLocal(() => quantidade = n),
                        ),
                      _chip(
                        'Embaralhado',
                        embaralhado,
                        () => setLocal(() => embaralhado = true),
                      ),
                      _chip(
                        'Original',
                        !embaralhado,
                        () => setLocal(() => embaralhado = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Aplicar e começar'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final filtro = aplicar == true
        ? FiltroQuestoesPrime(
            modo: modo,
            area: area,
            disciplinas: _lista(disciplina.text),
            assuntos: _lista(assunto.text),
            bancas: _lista(banca.text),
            anos: _lista(ano.text).map(int.tryParse).whereType<int>().toList(),
            segmentos: _lista(segmento.text),
            quantidade: quantidade,
            embaralhado: embaralhado,
            novas: modo == 'novas',
          )
        : null;
    disciplina.dispose();
    assunto.dispose();
    banca.dispose();
    ano.dispose();
    segmento.dispose();
    if (filtro != null) await _comecar(filtro);
  }

  Future<void> _salvarCaderno() async {
    final ctrl = TextEditingController();
    final nome = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Salvar caderno'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Nome do caderno'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, ctrl.text.trim()),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (nome == null || nome.isEmpty) return;
    await _gateway.salvarCaderno(nome, _filtro);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Caderno salvo')));
    }
  }

  Widget _inicio() => ListView(
    children: [
      const Text(
        'Questões do APP.PRIME',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      const Text(
        'Filtre por área, disciplina, assunto, banca, ano e segmento. Responda, veja a correção e a explicação, favorite, salve caderno e revise os erros.',
        style: TextStyle(color: corMutedTexto, height: 1.45),
      ),
      const SizedBox(height: 20),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _chip(
            'Sortear',
            _filtro.modo == 'sortear',
            () => setState(
              () => _filtro = const FiltroQuestoesPrime(modo: 'sortear'),
            ),
          ),
          _chip(
            'Novas',
            _filtro.modo == 'novas',
            () => setState(
              () => _filtro = const FiltroQuestoesPrime(
                modo: 'novas',
                novas: true,
              ),
            ),
          ),
          _chip(
            'Revisar erros',
            _filtro.modo == 'revisar',
            () => setState(
              () => _filtro = const FiltroQuestoesPrime(modo: 'revisar'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      if (_areas.isNotEmpty) ...[
        const Text(
          'Áreas',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final area in _areas.take(18))
              _chip(area, _filtro.area == area, () {
                setState(
                  () => _filtro = FiltroQuestoesPrime(
                    modo: _filtro.modo,
                    area: _filtro.area == area ? null : area,
                    quantidade: _filtro.quantidade,
                  ),
                );
              }),
          ],
        ),
        const SizedBox(height: 20),
      ],
      SizedBox(
        height: 52,
        child: FilledButton.icon(
          key: const Key('questoes-comecar'),
          onPressed: _carregando ? null : () => _comecar(),
          icon: const Icon(Icons.play_arrow),
          label: Text(_carregando ? 'Carregando' : 'Começar questões'),
        ),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _filtros,
        icon: const Icon(Icons.tune),
        label: const Text('Filtro avançado'),
      ),
    ],
  );

  Widget _resultado() {
    final total = _questoes.length;
    final pct = total == 0 ? 0 : (_acertos / total * 100).round();
    final erros = _questoes
        .where(
          (q) => _respostas.containsKey(q.id) && _respostas[q.id] != q.gabarito,
        )
        .toList();
    return ListView(
      children: [
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF43F5E), Color(0xFFB91C1C)],
              ),
            ),
            child: const Icon(
              Icons.emoji_events_outlined,
              size: 40,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Sessão concluída',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          '$_acertos de $total acertos, $pct%, em ${_segundos.value ~/ 60}min ${_segundos.value % 60}s',
          textAlign: TextAlign.center,
          style: const TextStyle(color: corMutedTexto),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: widget.modoSimulado ? _reiniciarSimulado : () => _comecar(),
          child: Text(widget.modoSimulado ? 'Refazer simulado' : 'Novo bloco'),
        ),
        const SizedBox(height: 12),
        if (erros.isNotEmpty)
          OutlinedButton(
            onPressed: () => setState(() {
              _questoes = erros;
              _respostas.clear();
              _selecoesPendentes.clear();
              _eliminadas.clear();
              _idx = 0;
              _selecao = null;
              _terminou = false;
              _segundos.value = 0;
              _inicioQuestao = DateTime.now();
              _iniciarTimer();
            }),
            child: Text('Revisar ${erros.length} erros'),
          ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () {
            unawaited(_carregarAreas());
            setState(() {
              _iniciou = false;
              _terminou = false;
            });
          },
          child: const Text('Voltar aos filtros'),
        ),
      ],
    );
  }

  Color get _corTema =>
      widget.modoSimulado ? const Color(0xFF7C3AED) : corPrincipal;

  /// Cor da disciplina igual ao getDisciplinaColors do APP.PRIME:
  /// cabecalho, alternativa escolhida, Responder e questao atual
  /// da grade vestem a cor da materia, nao um vermelho fixo.
  /// Simulado mantem o roxo ja ordenado para ele.
  Color _corTemaQuestao(QuestaoPrime q) {
    if (widget.modoSimulado) return _corTema;
    final d = _s(q.disciplina).toLowerCase();
    final processo = d.contains('processo') || d.contains('processual');
    if (d.contains('penal')) {
      return processo ? const Color(0xFFEF4444) : const Color(0xFFDC2626);
    }
    if (d.contains('civil')) {
      return processo ? const Color(0xFF3B82F6) : const Color(0xFF2563EB);
    }
    if (d.contains('constitucional') || d.contains('constituição')) {
      return const Color(0xFF10B981);
    }
    if (d.contains('administrativo')) return const Color(0xFFF59E0B);
    if (d.contains('tributário') || d.contains('tributario')) {
      return const Color(0xFF8B5CF6);
    }
    if (d.contains('empresarial')) return const Color(0xFFEC4899);
    if (d.contains('trabalho') || d.contains('trabalhista')) {
      return const Color(0xFFF97316);
    }
    if (d.contains('eleitoral')) return const Color(0xFF14B8A6);
    if (d.contains('internacional')) return const Color(0xFF0EA5E9);
    if (d.contains('ambiental')) return const Color(0xFF84CC16);
    if (d.contains('consumidor')) return const Color(0xFFF43F5E);
    if (d.contains('humanos')) return const Color(0xFFA855F7);
    if (d.contains('criança') || d.contains('eca')) {
      return const Color(0xFFD946EF);
    }
    return const Color(0xFFE11D48);
  }

  double _arrastoHorizontal = 0;

  /// Teclado igual ao ResolverPadrao do APP.PRIME: A a E e 1 a 5
  /// escolhem, Enter responde ou avanca, setas trocam de questao.
  KeyEventResult _teclaSessao(FocusNode node, KeyEvent evento) {
    if (evento is! KeyDownEvent) return KeyEventResult.ignored;
    final q = _atual;
    if (q == null || _terminou || !_iniciou || _carregando) {
      return KeyEventResult.ignored;
    }
    final respondida = _respostas.containsKey(q.id);
    final letras = {
      LogicalKeyboardKey.keyA: 'a',
      LogicalKeyboardKey.digit1: 'a',
      LogicalKeyboardKey.keyB: 'b',
      LogicalKeyboardKey.digit2: 'b',
      LogicalKeyboardKey.keyC: 'c',
      LogicalKeyboardKey.digit3: 'c',
      LogicalKeyboardKey.keyD: 'd',
      LogicalKeyboardKey.digit4: 'd',
      LogicalKeyboardKey.keyE: 'e',
      LogicalKeyboardKey.digit5: 'e',
    };
    final letra = letras[evento.logicalKey];
    if (letra != null) {
      final eliminadas = _eliminadas[q.id] ?? const <String>{};
      if (respondida ||
          eliminadas.contains(letra) ||
          !q.alternativas.containsKey(letra)) {
        return KeyEventResult.ignored;
      }
      HapticFeedback.selectionClick();
      setState(() {
        _selecao = letra;
        _abaTexto = false;
      });
      return KeyEventResult.handled;
    }
    if (evento.logicalKey == LogicalKeyboardKey.enter ||
        evento.logicalKey == LogicalKeyboardKey.numpadEnter) {
      if (!respondida && _selecao != null) {
        _responder();
        return KeyEventResult.handled;
      }
      if (respondida && _idx < _questoes.length - 1) {
        _ir(_idx + 1);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (evento.logicalKey == LogicalKeyboardKey.arrowRight &&
        _idx < _questoes.length - 1) {
      _ir(_idx + 1);
      return KeyEventResult.handled;
    }
    if (evento.logicalKey == LogicalKeyboardKey.arrowLeft && _idx > 0) {
      _ir(_idx - 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _reiniciarSimulado() {
    setState(() {
      _respostas.clear();
      _selecoesPendentes.clear();
      _eliminadas.clear();
      _idx = 0;
      _selecao = null;
      _terminou = false;
      _feedbackOculto = false;
      _abaTexto =
          _questoes.isNotEmpty && _mostrarTextoAssociado(_questoes.first);
      _inicioQuestao = DateTime.now();
    });
    _iniciarTimer();
  }

  Future<void> _voltarSessao() async {
    if (!widget.modoSimulado || _terminou || _respostas.isEmpty) {
      Navigator.of(context).maybePop();
      return;
    }
    final sair = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Deseja pausar o simulado?'),
        content: const Text(
          'Seu progresso e respostas marcadas até aqui foram salvos. '
          'Você pode retomar a qualquer momento.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Continuar Fazendo'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Sair do Simulado'),
          ),
        ],
      ),
    );
    if (sair == true && mounted) Navigator.of(context).maybePop();
  }

  ({
    String correta,
    List<({String letra, String titulo, String texto})> incorretas,
    String regra,
  })
  _organizarComentario(QuestaoPrime q) {
    String limpar(String texto) =>
        formatarListaNumeradaEstudos(limparMarkdown(texto))
        .replaceAll(RegExp(r'[✅✔️❌✖️]'), '')
        .replaceAll(RegExp(r'[ \t]+\n'), '\n')
        .trim();

    var bruto = limpar(q.explicacao ?? '');
    var incorretasBruto = limpar(q.comentarioIncorretas ?? '');

    var regra = '';
    final regraMatch = RegExp(
      r'A regra em 1 frase:\s*(.+)$',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(bruto);
    if (regraMatch != null) {
      regra = regraMatch.group(1)!.trim();
      bruto = bruto.substring(0, regraMatch.start).trim();
    }

    final marcador = RegExp(
      r'Alternativas incorretas:\s*',
      caseSensitive: false,
    ).firstMatch(bruto);
    var correta = bruto;
    if (marcador != null) {
      correta = bruto.substring(0, marcador.start).trim();
      final depois = bruto.substring(marcador.end).trim();
      if (depois.isNotEmpty) {
        incorretasBruto = incorretasBruto.isEmpty ||
                depois.contains(incorretasBruto)
            ? depois
            : '$depois\n\n$incorretasBruto';
      }
    }

    correta = correta
        .replaceFirst(
          RegExp(
            r'^\s*(Gabarito\s+(Oficial\s+)?Comentado|Coment[áa]rio(\s+do\s+Gabarito)?)\s*[:\-]*\s*',
            caseSensitive: false,
          ),
          '',
        )
        .replaceFirst(
          RegExp(
            r'^\s*Gabarito:\s*[A-E]\s*,\s*correta\.?\s*',
            caseSensitive: false,
          ),
          '',
        )
        .replaceFirst(
          RegExp(r'^\s*[A-E]\s*,\s*correta\.?\s*', caseSensitive: false),
          '',
        )
        // Regra 562: o banco conceitual abre com a frase generica
        // "A alternativa B esta correta." Ela nao e fundamento, o
        // fundamento e a frase seguinte, com a base legal.
        .replaceFirst(
          RegExp(
            r'^\s*A alternativa [A-E] est[áa] (correta|certa)\.?\s*',
            caseSensitive: false,
          ),
          '',
        )
        .trim();

    // Correcao de Mason em 2026-12-20: o comentario do artigo vem
    // como "B) texto", "C) texto" e "D) texto", sem a palavra
    // Incorreta depois da letra. O separador antigo so reconhecia a
    // proxima letra com Incorreta, entao B engolia C e D no mesmo
    // cartao. Agora cada letra separa, em linha propria ou na mesma
    // linha depois de ponto, e cada alternativa ganha o seu cartao.
    // Regra 562: no banco conceitual as incorretas vem em prosa,
    // "A letra a troca...", "Alternativa a incorreta, pois..." e
    // "A alternativa a esta incorreta, pois...". Sem normalizar,
    // tudo caia num bloco so sem letra. Cada marcador vira "A) ".
    incorretasBruto = incorretasBruto.replaceAllMapped(
      RegExp(
        r'(?:^|(?<=[.!?;])\s+)(?:A\s+)?(?:letra|alternativa)\s+([A-Ea-e])\b\s*(?:est[áa]\s+)?(?:incorreta|errada)?\s*(?:,?\s*(?:pois|porque)\s+|[:.,;\-]\s*)?',
        caseSensitive: false,
      ),
      (m) => '\n${m.group(1)!.toUpperCase()}) ',
    );
    incorretasBruto = incorretasBruto.replaceAllMapped(
      RegExp(r'([.!?;])\s+([A-E])\)\s+'),
      (m) => '${m.group(1)}\n${m.group(2)}) ',
    );
    final incorretas = <({String letra, String titulo, String texto})>[];
    final padrao = RegExp(
      r'(?:^|\n)\s*\(?([A-E])\)\s*(?:Incorreta\.?\s*)?(.+?)(?=(?:\n\s*\(?[A-E]\)\s*(?:Incorreta\.?\s*)?)|$)',
      caseSensitive: false,
      dotAll: true,
    );
    for (final m in padrao.allMatches(incorretasBruto)) {
      var corpo = m.group(2)!.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (corpo.isNotEmpty) {
        corpo = corpo[0].toUpperCase() + corpo.substring(1);
      }
      if (corpo.isEmpty) continue;
      var titulo = '';
      final doisPontos = corpo.indexOf(':');
      if (doisPontos > 0 && doisPontos <= 42) {
        final candidato = corpo.substring(0, doisPontos).trim();
        if (candidato == candidato.toUpperCase()) {
          titulo =
              '${candidato[0].toUpperCase()}${candidato.substring(1).toLowerCase()}';
          corpo = corpo.substring(doisPontos + 1).trim();
        }
      }
      incorretas.add((
        letra: m.group(1)!.toUpperCase(),
        titulo: titulo,
        texto: corpo,
      ));
    }
    if (incorretas.isNotEmpty) {
      // Uma letra, um cartao: duplicidade entre explicacao e campo
      // proprio nao repete, o gabarito nao entra nas outras e a
      // ordem segue as alternativas da questao.
      final porLetra = <String, ({String letra, String titulo, String texto})>{};
      for (final item in incorretas) {
        if (item.letra == q.gabarito.toUpperCase()) continue;
        final atual = porLetra[item.letra];
        if (atual == null || item.texto.length > atual.texto.length) {
          porLetra[item.letra] = item;
        }
      }
      final ordem = q.alternativas.keys.map((l) => l.toUpperCase()).toList()
        ..sort();
      incorretas
        ..clear()
        ..addAll([
          for (final letra in ordem)
            if (porLetra.containsKey(letra)) porLetra[letra]!,
          for (final item in porLetra.values)
            if (!ordem.contains(item.letra)) item,
        ]);
    }
    if (incorretas.isEmpty && incorretasBruto.isNotEmpty) {
      incorretas.add((letra: '', titulo: '', texto: incorretasBruto));
    }
    return (correta: correta, incorretas: incorretas, regra: regra);
  }

  // Fundamento pronto por questao: organizar o comentario roda
  // dezenas de regex sobre o texto inteiro e o rodape redesenha
  // a cada toque, entao so a primeira vez paga esse custo.
  final _fundamentoCache = <String, String?>{};

  String? _fundamentoRapido(QuestaoPrime q) {
    if (_fundamentoCache.containsKey(q.id)) return _fundamentoCache[q.id];
    final valor = _calcularFundamentoRapido(q);
    _fundamentoCache[q.id] = valor;
    return valor;
  }

  String? _calcularFundamentoRapido(QuestaoPrime q) {
    final organizado = _organizarComentario(q);
    final correta = organizado.correta.isNotEmpty
        ? organizado.correta
        : organizado.regra;
    final base = _s(q.baseLegal);
    if (correta.isEmpty) {
      return base.isEmpty ? null : 'Base legal: $base';
    }
    final primeiroBloco = correta.split(RegExp(r'\n\s*\n')).first.trim();
    final frase =
        RegExp(r'^([^\n.!?]+[.!?])').firstMatch(primeiroBloco)?.group(1) ??
            primeiroBloco;
    final limpa = frase.replaceAll(RegExp(r'[*#_`]'), '').trim();
    if (limpa.length <= 15) {
      return base.isEmpty ? null : 'Base legal: $base';
    }
    final curta =
        limpa.length > 180 ? '${limpa.substring(0, 177)}...' : limpa;
    if (base.isEmpty || curta.toLowerCase().contains(base.toLowerCase())) {
      return curta;
    }
    return '$curta\nBase legal: $base';
  }

  void _abrirComentario(QuestaoPrime q) {
    final organizado = _organizarComentario(q);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141416),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (c) => PesoNormalSemNegritoForcadoEstudos(
        child: SafeArea(
          child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(c).height * .88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .22),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Comentário completo',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22C55E).withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: const Color(
                              0xFF22C55E,
                            ).withValues(alpha: .45),
                          ),
                        ),
                        child: Text(
                          'Gabarito: alternativa ${q.gabarito.toUpperCase()}',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF4ADE80),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.pop(c),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                  children: [
                    Container(
                      key: const Key('comentario-correta'),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E).withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFF22C55E).withValues(alpha: .32),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF22C55E),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  q.gabarito.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Por que a ${q.gabarito.toUpperCase()} está correta',
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            organizado.correta.isEmpty
                                ? 'Esta questão ainda não tem comentário gravado.'
                                : organizado.correta,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.65,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_s(q.baseLegal).isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        key: const Key('comentario-base-legal'),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .04),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: corBorda),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.balance,
                              size: 19,
                              color: Color(0xFF9DB8E8),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'BASE LEGAL',
                                    style: TextStyle(
                                      color: Color(0xFF9DB8E8),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w400,
                                      letterSpacing: .8,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _s(q.baseLegal),
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      height: 1.55,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (organizado.incorretas.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      const Text(
                        'Por que as outras não servem',
                        key: Key('comentario-incorretas'),
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final item in organizado.incorretas)
                        Container(
                          key: Key(
                            item.letra.isEmpty
                                ? 'comentario-incorreta-sem-letra'
                                : 'comentario-incorreta-${item.letra.toLowerCase()}',
                          ),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .04),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: corBorda),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFFFF3B30,
                                  ).withValues(alpha: .14),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(
                                      0xFFFF3B30,
                                    ).withValues(alpha: .45),
                                  ),
                                ),
                                child: item.letra.isEmpty
                                    ? const Icon(
                                        Icons.close,
                                        size: 17,
                                        color: Color(0xFFE8A0A0),
                                      )
                                    : Text(
                                        item.letra,
                                        style: const TextStyle(
                                          color: Color(0xFFE8A0A0),
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (item.titulo.isNotEmpty) ...[
                                      Text(
                                        item.titulo,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w400,
                                          color: Color(0xFFE8A0A0),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                    ],
                                    Text(
                                      item.texto,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        height: 1.6,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    if (organizado.regra.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        key: const Key('comentario-regra'),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFACC15).withValues(alpha: .09),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFFFACC15).withValues(alpha: .38),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.lightbulb_outline,
                              color: Color(0xFFFACC15),
                              size: 21,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Regra para lembrar',
                                    style: TextStyle(
                                      color: Color(0xFFFACC15),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                      letterSpacing: .7,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    organizado.regra,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      height: 1.6,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Regra 562: proxima questao fixa embaixo do
              // comentario, card largura toda, sem precisar fechar
              // a folha para avancar.
              Container(
                key: const Key('comentario-rodape-proxima'),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                decoration: const BoxDecoration(
                  color: Color(0xFF181819),
                  border: Border(top: BorderSide(color: corBorda)),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    key: const Key('comentario-proxima'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFB23A48),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(c);
                      if (_idx >= _questoes.length - 1) {
                        _verResultado();
                      } else {
                        _ir(_idx + 1);
                      }
                    },
                    icon: Icon(
                      _idx >= _questoes.length - 1
                          ? Icons.emoji_events_outlined
                          : Icons.chevron_right,
                    ),
                    label: Text(
                      _idx >= _questoes.length - 1
                          ? 'Ver resultado'
                          : 'Próxima questão',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }

  void _abrirGrade() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141416),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cartao Resposta igual ao CartaoRespostaSheet do
              // APP.PRIME: puxador, titulo grande, fechar no canto,
              // grade de 5 por linha, certo e errado com icone e
              // questao atual na tinta da disciplina.
              Center(
                child: Container(
                  width: 48,
                  height: 6,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Cartão Resposta',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(c),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Text(
                '${_respostas.length} de ${_questoes.length} respondidas, '
                '$_acertos acertos',
                style: const TextStyle(color: corMutedTexto, fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: LayoutBuilder(
                    builder: (context, caixa) {
                      final celula = ((caixa.maxWidth - 4 * 12) / 5).clamp(
                        42.0,
                        64.0,
                      );
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (var i = 0; i < _questoes.length; i++)
                            InkWell(
                              key: Key('simulado-grade-${i + 1}'),
                              borderRadius: BorderRadius.circular(99),
                              onTap: () {
                                Navigator.pop(c);
                                _ir(i);
                              },
                              child: Container(
                                width: celula,
                                height: celula,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      !_respostas.containsKey(_questoes[i].id)
                                      ? (i == _idx
                                            ? _corTemaQuestao(_questoes[i])
                                                  .withValues(alpha: .2)
                                            : corCard)
                                      : _respostas[_questoes[i].id] ==
                                            _questoes[i].gabarito
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFFEF4444),
                                  border: Border.all(
                                    color: i == _idx
                                        ? _corTemaQuestao(_questoes[i])
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: !_respostas.containsKey(_questoes[i].id)
                                    ? Text(
                                        '${i + 1}',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w400,
                                          color: i == _idx
                                              ? _corTemaQuestao(_questoes[i])
                                              : corMutedTexto,
                                        ),
                                      )
                                    : Icon(
                                        _respostas[_questoes[i].id] ==
                                                _questoes[i].gabarito
                                            ? Icons.check
                                            : Icons.close,
                                        size: 20,
                                        color: Colors.white,
                                      ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cabecalhoSessao(QuestaoPrime q) {
    final disciplina = _s(q.disciplina).isNotEmpty
        ? q.disciplina!
        : (widget.tituloSessao ?? 'Questão');
    final progresso =
        _questoes.isEmpty ? 0.0 : _respostas.length / _questoes.length;
    return Column(
      children: [
        Container(
          color: _corTemaQuestao(q),
          padding: EdgeInsets.fromLTRB(
            12,
            MediaQuery.paddingOf(context).top + 8,
            12,
            12,
          ),
          child: Row(
            children: [
              BotaoVoltarEstudos(key: const Key('sessao-voltar'), onPressed: _voltarSessao),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      disciplina,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    ValueListenableBuilder<int>(
                      valueListenable: _segundos,
                      builder: (context, segundos, _) => Text(
                        '${segundos ~/ 60}:${(segundos % 60).toString().padLeft(2, '0')}'
                        '${widget.tituloSessao == null ? '' : ' · ${widget.tituloSessao}'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Favoritar questão',
                onPressed: () => _alternarFavorita(q),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: .18),
                  foregroundColor: Colors.white,
                ),
                icon: Icon(
                  _favoritas.contains(q.id) ? Icons.star : Icons.star_border,
                  color: const Color(0xFFFACC15),
                ),
              ),
            ],
          ),
        ),
        LinearProgressIndicator(
          value: progresso,
          minHeight: 3,
          color: const Color(0xFF22C55E),
          backgroundColor: Colors.black.withValues(alpha: .35),
        ),
      ],
    );
  }

  /// Cartao de resposta flutuante do Praticar do artigo: circulo com
  /// sombra sobre a tela, fora do rodape, com selo de respondidas.
  Widget _botaoGradeFlutuante() {
    return Semantics(
      button: true,
      label: 'Ver cartão de resposta, ${_respostas.length} de '
          '${_questoes.length} respondidas',
      child: Tooltip(
        message: 'Ver cartão de resposta',
        child: Material(
          color: const Color(0xFF2E3036),
          elevation: 10,
          shadowColor: Colors.black.withValues(alpha: .55),
          shape: CircleBorder(
            side: BorderSide(color: Colors.white.withValues(alpha: .18)),
          ),
          child: InkWell(
            key: const Key('sessao-grade-flutuante'),
            customBorder: const CircleBorder(),
            onTap: _abrirGrade,
            child: SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Center(
                    child: Icon(Icons.grid_view_rounded, size: 24),
                  ),
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _corTemaQuestao(_atual!),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: const Color(0xFF181819),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        '${_respostas.length}/${_questoes.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          height: 1,
                        ),
                      ),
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

  Widget _rodapeSessao(QuestaoPrime q) {
    final resposta = _respostas[q.id];
    final ultima = _idx >= _questoes.length - 1;
    Widget grade() => SizedBox(
          height: 48,
          width: 56,
          child: FilledButton(
            key: const Key('sessao-grade'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: .08),
              foregroundColor: corTexto,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _abrirGrade,
            child: const Icon(Icons.grid_view_rounded, size: 21),
          ),
        );
    Widget proxima({required bool acertou}) => SizedBox(
          height: 48,
          child: FilledButton.icon(
            key: const Key('sessao-proxima'),
            style: FilledButton.styleFrom(
              backgroundColor:
                  acertou ? const Color(0xFF2E7D52) : const Color(0xFFB23A48),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => ultima ? _verResultado() : _ir(_idx + 1),
            icon: Icon(ultima ? Icons.emoji_events_outlined : Icons.chevron_right),
            label: Text(
              ultima ? 'Ver resultado' : 'Próxima questão',
              style: const TextStyle(fontWeight: FontWeight.w400),
            ),
          ),
        );

    if (resposta == null) {
      if (_selecao == null) {
        // No artigo nao ha rodape pedindo para escolher: a pessoa ja
        // sabe, e o cartao de resposta fica flutuante sobre a tela.
        if (widget.modoArtigo) return const SizedBox.shrink();
        return Container(
          key: const Key('sessao-escolha-alternativa'),
          decoration: BoxDecoration(
            color: const Color(0xFF181819).withValues(alpha: .96),
            border: const Border(top: BorderSide(color: corBorda)),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            16,
            14,
            16,
            14 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .06),
                  shape: BoxShape.circle,
                  border: Border.all(color: corBorda),
                ),
                child: const Icon(
                  Icons.touch_app_outlined,
                  color: corMutedTexto,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Escolha uma alternativa',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Text(
                      'O botão Responder aparece aqui embaixo.',
                      style: TextStyle(color: corMutedTexto, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              grade(),
            ],
          ),
        );
      }
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFF181819).withValues(alpha: .94),
          border: const Border(top: BorderSide(color: corBorda)),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: FilledButton.icon(
                  key: const Key('questao-responder'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _corTemaQuestao(q),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _responder,
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(
                    'Responder alternativa ${_selecao!.toUpperCase()}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // No artigo o botao da grade flutua sobre a tela; aqui
            // fica so o respiro para ele nao cobrir o Responder.
            if (widget.modoArtigo)
              const SizedBox(width: 56)
            else
              grade(),
          ],
        ),
      );
    }

    final acertou = resposta == q.gabarito;
    if (_feedbackOculto) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFF181819).withValues(alpha: .94),
          border: const Border(top: BorderSide(color: corBorda)),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Row(
          children: [
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _feedbackOculto = false),
                icon: const Icon(Icons.keyboard_arrow_up),
                label: const Text('Feedback'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: proxima(acertou: acertou)),
            if (widget.modoArtigo) ...[
              const SizedBox(width: 8),
              const SizedBox(width: 56),
            ],
          ],
        ),
      );
    }

    final fundamento = _fundamentoRapido(q);
    // Regra 562: vermelho suave e elegante, sem saturar.
    final cor = acertou ? const Color(0xFF4CAF7D) : const Color(0xFFD98A8A);
    return Container(
      key: const Key('sessao-feedback'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: acertou
              ? const [Color(0xFF16281E), Color(0xFF101A14)]
              : const [Color(0xFF2B1A1E), Color(0xFF1D1418)],
        ),
        border: Border(
          top: BorderSide(color: cor.withValues(alpha: .65), width: 1.4),
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        18 + MediaQuery.paddingOf(context).bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .52,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: acertou
                          ? const Color(0xFF2E7D52)
                          : const Color(0xFF8E3B46),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      acertou ? Icons.check : Icons.close,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          acertou ? 'Resposta correta!' : 'Resposta incorreta',
                          style: TextStyle(
                            color: acertou
                                ? const Color(0xFF8FD6AC)
                                : const Color(0xFFF0A3A3),
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          acertou
                              ? 'Você mandou bem.'
                              : 'O gabarito é a alternativa '
                                  '${q.gabarito.toUpperCase()}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ocultar feedback',
                    onPressed: () => setState(() => _feedbackOculto = true),
                    icon: const Icon(Icons.close),
                    color: cor,
                  ),
                ],
              ),
              if (fundamento != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .22),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cor.withValues(alpha: .45)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.balance, color: cor, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'FUNDAMENTO RÁPIDO',
                              style: TextStyle(
                                color: cor,
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                letterSpacing: .8,
                              ),
                            ),
                            const SizedBox(height: 4),
                            PesoNormalSemNegritoForcadoEstudos(
                              child: Text(
                                fundamento,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  fontWeight: FontWeight.w400,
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
              const SizedBox(height: 14),
              _BotaoVerComentarioCompleto(
                acertou: acertou,
                onPressed: () => _abrirComentario(q),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: proxima(acertou: acertou)),
                  const SizedBox(width: 8),
                  if (widget.modoArtigo)
                    const SizedBox(width: 56)
                  else
                    grade(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sessao() {
    final q = _atual!;
    final resposta = _respostas[q.id];
    final eliminadas = _eliminadas[q.id] ?? const <String>{};
    final temaQuestao = _s(q.tema).isNotEmpty ? q.tema : q.disciplina;
    final topicoQuestao = _s(q.assunto).isNotEmpty ? q.assunto : q.tema;
    final temTexto = _mostrarTextoAssociado(q);
    return GestureDetector(
      // Arrastar igual ao ResolverPadrao do APP.PRIME: so antes de
      // responder, limiar de 60 de distancia ou 300 de velocidade.
      onHorizontalDragStart: (_) => _arrastoHorizontal = 0,
      onHorizontalDragUpdate: (detalhes) =>
          _arrastoHorizontal += detalhes.delta.dx,
      onHorizontalDragEnd: (detalhes) {
        if (resposta != null) return;
        final v = detalhes.primaryVelocity ?? 0;
        if (_arrastoHorizontal.abs() <= 60 && v.abs() <= 300) return;
        if ((_arrastoHorizontal < 0 || v < 0) &&
            _idx < _questoes.length - 1) {
          _ir(_idx + 1);
        } else if ((_arrastoHorizontal > 0 || v > 0) && _idx > 0) {
          _ir(_idx - 1);
        }
      },
      child: ListView(
        key: ValueKey('sessao-questao-${q.id}'),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 112),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                (_idx + 1).toString().padLeft(2, '0'),
                style: const TextStyle(
                  fontSize: 36,
                  height: 1,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'de ${_questoes.length}',
                  style: const TextStyle(
                    color: corMutedTexto,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Salvar filtro em caderno',
                onPressed: _salvarCaderno,
                icon: const Icon(Icons.bookmark_add_outlined),
              ),
              IconButton(
                tooltip: 'Filtrar',
                onPressed: _filtros,
                icon: const Icon(Icons.tune),
              ),
            ],
          ),
          const Divider(height: 28, color: corBorda),
          Builder(
            builder: (_) {
              final conceitual = segmentoQuestaoPrimeCombina(
                [q.segmento, q.banca, q.cargo, q.nivel, q.orgao, q.prova]
                    .map(_s)
                    .join(' '),
                'conceituais',
              );
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (conceitual)
                    _chipMeta('Questão conceitual')
                  else ...[
                    if (q.ano != null) _chipMeta('Ano: ${q.ano}'),
                    if (_s(q.banca).isNotEmpty)
                      _chipMeta('Banca: ${q.banca}'),
                    if (_s(q.orgao).isNotEmpty &&
                        _s(q.orgao).toLowerCase() !=
                            _s(q.banca).toLowerCase())
                      _chipMeta(q.orgao!),
                  ],
                ],
              );
            },
          ),
          if (_s(q.assunto).isNotEmpty &&
              _s(q.assunto) != _s(topicoQuestao) &&
              _s(q.assunto) != _s(temaQuestao)) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: corBorda),
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'Assunto: ',
                      style: TextStyle(
                        color: corMutedTexto,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    TextSpan(text: principalTemaTopicoPrime(q.assunto)),
                  ],
                ),
                style: const TextStyle(fontSize: 13, height: 1.45),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _CabecalhoTemaTopico(
            tema: temaQuestao,
            topico: topicoQuestao,
            chave: 'questao-tema-topico',
          ),
          if (temTexto) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .06),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  for (final aba in const [(true, 'Texto'), (false, 'Questão')])
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(11),
                        onTap: () => setState(() => _abaTexto = aba.$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _abaTexto == aba.$1
                                ? const Color(0xFF181819)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Text(
                            aba.$2,
                            style: TextStyle(
                              fontWeight: FontWeight.w400,
                              color: _abaTexto == aba.$1
                                  ? corTexto
                                  : corMutedTexto,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (temTexto && _abaTexto) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .04),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: corBorda),
              ),
              child: PesoNormalSemNegritoForcadoEstudos(
                child: Text(
                  limparMarkdown(q.textoAssociado!),
                  style: const TextStyle(
                    fontFamily: 'Barlow',
                    color: corMutedTexto,
                    fontSize: 15,
                    height: 1.6,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                      backgroundColor: _corTemaQuestao(q)),
                onPressed: () => setState(() => _abaTexto = false),
                icon: const Icon(Icons.chevron_right),
                label: const Text('Ir para Questão'),
              ),
            ),
          ] else ...[
            if (_s(q.imagemUrl).startsWith('http')) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  q.imagemUrl!,
                  cacheWidth: 1080,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, progresso) => progresso == null
                      ? child
                      : const SizedBox(
                          height: 180,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                  errorBuilder: (_, __, ___) => const SizedBox(
                    height: 100,
                    child: Center(
                      child: Text(
                        'Imagem da questão não carregou agora.',
                        style: TextStyle(color: corMutedTexto),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            PesoNormalSemNegritoForcadoEstudos(
              child: Text(
                limparMarkdown(q.enunciado),
                key: const Key('questao-cartao-enunciado'),
                // Sem negrito, igual ao valor do Topico do cabecalho:
                // peso normal e tamanho 15, ordem de Wesley em
                // 2026-12-23 pelo print do Galaxy. O componente
                // impede a acessibilidade de texto em negrito de
                // trocar o w400 por bold na hora de desenhar.
                style: const TextStyle(
                  fontFamily: 'Barlow',
                  fontSize: 15,
                  height: 1.55,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(height: 20),
            for (final letra in q.alternativas.keys.toList()..sort())
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _alternativa(q, letra, resposta, eliminadas),
              ),
            if (resposta == null)
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Text(
                  'Segure para eliminar uma alternativa',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: corMutedTexto, fontSize: 13),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _chipMeta(String texto) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: corBorda),
        ),
        child: Text(
          texto,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400),
        ),
      );

  Widget _alternativa(
    QuestaoPrime q,
    String letra,
    String? resposta,
    Set<String> eliminadas,
  ) {
    final escolhida = _selecao == letra;
    final revela = resposta != null && letra == q.gabarito;
    final errou = resposta != null && letra == resposta && !revela;
    final riscada = eliminadas.contains(letra);
    final corBordaAlt = revela
        ? const Color(0xFF22C55E).withValues(alpha: .55)
        : errou
            ? const Color(0xFFFF3B30).withValues(alpha: .75)
            : escolhida
                ? _corTemaQuestao(q)
                : corBorda;
    final corFundo = revela
        ? const Color(0xFF22C55E).withValues(alpha: .10)
        : errou
            ? const Color(0xFFFF3B30).withValues(alpha: .14)
            : riscada
                ? Colors.white.withValues(alpha: .03)
                : escolhida
                    ? _corTemaQuestao(q).withValues(alpha: .13)
                    : const Color(0xFF1B1B1D);
    final corCirculo = revela
        ? const Color(0xFF22C55E)
        : errou
            ? const Color(0xFFFF3B30)
            : escolhida
                ? _corTemaQuestao(q)
                : Colors.white.withValues(alpha: .10);
    return Opacity(
      opacity: riscada && resposta == null ? .45 : 1,
      child: InkWell(
        key: Key('questao-alt-$letra'),
        borderRadius: BorderRadius.circular(16),
        onTap: resposta != null || riscada
            ? null
            : () {
                HapticFeedback.selectionClick();
                setState(() => _selecao = letra);
              },
        onLongPress: resposta != null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                setState(() {
                  final atual = {...eliminadas};
                  if (!atual.remove(letra)) atual.add(letra);
                  _eliminadas[q.id] = atual;
                  if (_selecao == letra) _selecao = null;
                });
              },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: corFundo,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: corBordaAlt,
              width: escolhida || revela || errou ? 1.5 : 1,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: corCirculo,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  letra.toUpperCase(),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: escolhida || revela || errou
                        ? Colors.white
                        : corMutedTexto,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: PesoNormalSemNegritoForcadoEstudos(
                  child: Text(
                    limparMarkdown(q.alternativas[letra]!),
                    style: TextStyle(
                      fontFamily: 'Barlow',
                      fontSize: 15,
                      height: 1.55,
                      fontWeight: FontWeight.w400,
                      color: riscada ? corMutedTexto : corTexto,
                      decoration:
                          riscada ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ),
                  ],
                ),
              // Linha de eliminacao atravessando o cartao, igual
              // ao QuestaoEnunciadoCard do APP.PRIME. Segurar de
              // novo desfaz, o APP.PRIME trava o desfazer porque
              // desabilita o botao riscado.
              if (riscada && resposta == null)
                Positioned(
                  left: 0,
                  right: 0,
                  child: Container(
                    key: Key('questao-alt-riscada-$letra'),
                    height: 2,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF43F5E).withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final emSessao = !_carregando &&
        _erro == null &&
        _iniciou &&
        _questoes.isNotEmpty &&
        !_terminou;
    return Scaffold(
      backgroundColor: corFundoPraticarCinza,
      body: Focus(
        autofocus: true,
        onKeyEvent: _teclaSessao,
        child: emSessao
          ? Stack(
              children: [
                Column(
                  children: [
                    _cabecalhoSessao(_atual!),
                Expanded(
                  child: Stack(
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 820),
                          child: _sessao(),
                        ),
                      ),
                      if (_respostas.containsKey(_atual!.id) &&
                          !_feedbackOculto)
                        Positioned.fill(
                          child: GestureDetector(
                            key: const Key('sessao-feedback-veu'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () =>
                                setState(() => _feedbackOculto = true),
                            child: Container(
                              color: Colors.black.withValues(alpha: .55),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : TransicaoConteudoResponsivaEstudos.duracao,
                  switchInCurve:
                      TransicaoConteudoResponsivaEstudos.curvaEntrada,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animacao) => SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, .22),
                      end: Offset.zero,
                    ).animate(animacao),
                    child: FadeTransition(opacity: animacao, child: child),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(
                      'rodape-${_atual!.id}-${_respostas.containsKey(_atual!.id)}'
                      '-$_selecao-$_feedbackOculto',
                    ),
                    child: _rodapeSessao(_atual!),
                  ),
                ),
                  ],
                ),
                if (widget.modoArtigo)
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    right: 16,
                    bottom: MediaQuery.paddingOf(context).bottom +
                        (!_respostas.containsKey(_atual!.id) &&
                                _selecao == null
                            ? 18
                            : 12),
                    child: _botaoGradeFlutuante(),
                  ),
              ],
            )
          : SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            BotaoVoltarEstudos(onPressed: () =>
                                  Navigator.of(context).maybePop()),
                            Text(
                              widget.tituloSessao ??
                                  (widget.modoSimulado
                                      ? 'Simulado'
                                      : widget.praticar
                                          ? 'Praticar'
                                          : 'Questões'),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: _carregando
                              ? const Padding(
                                  padding: EdgeInsets.only(top: 8),
                                  child: EsqueletoListaEstudos(linhas: 5),
                                )
                              : _erro != null
                                  ? _estado(
                                      _erro!,
                                      tentar: () => _comecar(),
                                    )
                                  : !_iniciou
                                      ? _inicio()
                                      : _questoes.isEmpty
                                          ? _estado(
                                              _filtro.artigoExato
                                                  ? '0 questões encontradas para o artigo ${_filtro.artigoNumero} de ${_filtro.leiNome ?? _filtro.leiSlug}. Nada de outro artigo entrou nesta sessão.'
                                                  : 'Nenhuma questão encontrada com esse filtro no banco novo.',
                                              tentar: widget.carregarIniciais !=
                                                      null
                                                  ? () => _comecar()
                                                  : () => setState(
                                                      () => _iniciou = false,
                                                    ),
                                            )
                                          : _resultado(),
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
}

