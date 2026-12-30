// Parte de questoes_flashcards_prime.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar questoes_flashcards_prime.dart.

part of 'questoes_flashcards_prime.dart';

class TelaFlashcardsPrime extends StatefulWidget {
  const TelaFlashcardsPrime({
    super.key,
    this.gateway,
    this.iniciais,
    this.filtroInicial,
    this.onSomFlip,
    this.aoAtualizarSessao,
  });
  final QuestoesFlashcardsGateway? gateway;
  final List<FlashcardPrime>? iniciais;
  final FiltroFlashcardsPrime? filtroInicial;

  /// Histórico da sessão direta, por exemplo a do artigo. Sem este
  /// retorno, a sessão terminava e a página que abriu não sabia
  /// quantos cards foram revisados, compreendidos ou marcados para
  /// revisar, então a nota nunca aparecia no histórico.
  final void Function(
    int revisados,
    int compreendidos,
    int revisar,
    bool concluida,
  )?
  aoAtualizarSessao;

  /// Som do flip injetavel para teste e para quem ja tem um motor de
  /// audio proprio. Sem callback, a sessao usa o swoosh local do app.
  final VoidCallback? onSomFlip;
  @override
  State<TelaFlashcardsPrime> createState() => _FlashcardsPrimeState();
}

class _FlashcardsPrimeState extends State<TelaFlashcardsPrime>
    with TickerProviderStateMixin {
  QuestoesFlashcardsGateway get _gateway =>
      widget.gateway ?? SupabaseQuestoesFlashcardsGateway();
  FiltroFlashcardsPrime _filtro = const FiltroFlashcardsPrime();
  List<FlashcardPrime> _cards = const [];
  Set<String> _favoritos = {};
  int _idx = 0;
  int _compreendidos = 0;
  int _revisar = 0;
  bool _verso = false;
  bool _carregando = false;
  bool _iniciou = false;
  bool _terminou = false;
  bool _trocandoCartao = false;
  bool _confirmandoSaida = false;
  int _totalInicialSessao = 0;
  String? _erro;
  // Registro da resposta em fila no fundo, um de cada vez para a
  // agenda de revisao espacada nao correr consigo mesma. A tela
  // nunca espera a rede para mostrar o card seguinte.
  Future<void> _filaRegistro = Future<void>.value();
  AudioPlayer? _playerFlip;
  Future<void>? _preparandoSomFlip;
  bool _somFlipPreparado = false;

  // Regra 550: virada fluida com controle proprio. O Tween com
  // elasticOut de 700 ms parecia seco e depois balancava, e o
  // arrasto so ouvia a velocidade no fim, sem acompanhar o dedo.
  static const duracaoViradaFlashcard = Duration(milliseconds: 500);
  static const duracaoSaidaFlashcard = Duration(milliseconds: 260);
  static const duracaoEntradaFlashcard = Duration(milliseconds: 420);
  late final AnimationController _controleVirada = AnimationController(
    vsync: this,
    duration: duracaoViradaFlashcard,
  );
  late final AnimationController _controleSaida = AnimationController(
    vsync: this,
    duration: duracaoSaidaFlashcard,
  );
  late final AnimationController _controleEntrada = AnimationController(
    vsync: this,
    duration: duracaoEntradaFlashcard,
    value: 1,
  );
  // Arrasto isolado no AnimatedBuilder do cartao: mover o
  // dedo nao redesenha a sessao inteira a cada evento.
  final _arrastoX = ValueNotifier<double>(0);
  double _direcaoSaida = -1;
  bool _arrastandoVerso = false;

  bool get _semAnimacao => mounted && MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _carregarFavoritos();
    if (widget.filtroInicial != null) _filtro = widget.filtroInicial!;
    if (widget.iniciais != null) {
      _cards = widget.iniciais!;
      _totalInicialSessao = _cards.length;
      _iniciou = true;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _comecar());
    }
    if (widget.onSomFlip == null &&
        (widget.iniciais != null || widget.filtroInicial != null)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_prepararSomFlip());
      });
    }
    if (widget.iniciais != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _iniciarEntrada();
      });
    }
  }

  @override
  void dispose() {
    _arrastoX.dispose();
    _controleVirada.dispose();
    _controleSaida.dispose();
    _controleEntrada.dispose();
    unawaited(_playerFlip?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  Future<void> _prepararSomFlip() {
    if (widget.onSomFlip != null || _somFlipPreparado) {
      return Future<void>.value();
    }
    return _preparandoSomFlip ??= () async {
      try {
        final player = _playerFlip ??= AudioPlayer();
        await player.setVolume(.55);
        await player.setAsset('assets/audio/swoosh.mp3');
        _somFlipPreparado = true;
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'flashcards_som_flip');
      } finally {
        _preparandoSomFlip = null;
      }
    }();
  }

  Future<void> _tocarSomFlip() async {
    final callback = widget.onSomFlip;
    if (callback != null) {
      callback();
      return;
    }
    try {
      await _prepararSomFlip();
      final player = _playerFlip;
      if (!_somFlipPreparado || player == null) return;
      await player.seek(Duration.zero);
      unawaited(player.play());
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'flashcards_som_flip');
    }
  }

  void _virarCartao() {
    if (_trocandoCartao) return;
    HapticFeedback.selectionClick();
    unawaited(_tocarSomFlip());
    final destino = _verso ? 0.0 : 1.0;
    setState(() => _verso = !_verso);
    if (_semAnimacao) {
      _controleVirada.value = destino;
    } else {
      unawaited(
        _controleVirada.animateTo(
          destino,
          duration: duracaoViradaFlashcard,
          curve: Curves.easeInOutCubic,
        ),
      );
    }
  }

  // Regra 610: card entra flutuando do lado contrario da saida,
  // subindo em arco curto ate assentar no centro.
  void _iniciarEntrada() {
    if (_semAnimacao) {
      _controleEntrada.value = 1;
    } else {
      unawaited(_controleEntrada.forward(from: 0));
    }
  }

  // Arrasto na frente gira o cartao junto com o dedo. No verso o
  // arrasto puxa o cartao para o lado da resposta, esquerda
  // Compreendi e direita Revisar, e soltar longe ou rapido confirma.
  void _arrastoAtualiza(DragUpdateDetails d, double largura) {
    if (_trocandoCartao || largura <= 0) return;
    if (_verso) {
      _arrastandoVerso = true;
      _arrastoX.value += d.delta.dx;
    } else {
      _controleVirada.stop();
      _controleVirada.value =
          (_controleVirada.value + d.delta.dx.abs() / largura)
              .clamp(0.0, 1.0)
              .toDouble();
    }
  }

  void _arrastoTermina(DragEndDetails d, double largura) {
    if (_trocandoCartao) return;
    final velocidade = d.primaryVelocity ?? 0;
    if (_arrastandoVerso) {
      _arrastandoVerso = false;
      final longe = _arrastoX.value.abs() > largura * .28;
      final rapido = velocidade.abs() > 650;
      if (longe || rapido) {
        final paraEsquerda = longe ? _arrastoX.value < 0 : velocidade < 0;
        unawaited(_responder(paraEsquerda ? 'compreendido' : 'revisar'));
      } else {
        _arrastoX.value = 0;
      }
      return;
    }
    final completar = _controleVirada.value > .42 || velocidade.abs() > 650;
    if (completar && !_verso) {
      HapticFeedback.selectionClick();
      unawaited(_tocarSomFlip());
      setState(() => _verso = true);
    }
    final destino = completar ? 1.0 : 0.0;
    if (_semAnimacao) {
      _controleVirada.value = destino;
    } else {
      unawaited(
        _controleVirada.animateTo(
          destino,
          duration: duracaoViradaFlashcard,
          curve: Curves.easeInOutCubic,
        ),
      );
    }
  }

  Future<void> _carregarFavoritos() async {
    final favoritos = mesclarFavoritos(
      daConta: await lerFavoritosConta('flashcard'),
      doAparelho: (await lerListaComDono('flashcards_favoritos_v1')).toSet(),
      excluidos: (await lerListaComDono('flashcards_favoritos_excluidos_v1'))
          .toSet(),
    );
    if (mounted) setState(() => _favoritos = favoritos);
  }

  Future<void> _comecar() async {
    // Sessão direta do artigo refaz os mesmos cards. Antes, Nova
    // sessão chamava o gateway com o filtro geral e podia trocar o
    // artigo por flashcards de qualquer tema.
    if (widget.iniciais != null) {
      setState(() {
        _cards = widget.iniciais!;
        _totalInicialSessao = _cards.length;
        _idx = 0;
        _verso = false;
        _compreendidos = 0;
        _revisar = 0;
        _iniciou = true;
        _terminou = false;
        _carregando = false;
        _erro = null;
      });
      widget.aoAtualizarSessao?.call(0, 0, 0, false);
      _iniciarEntrada();
      return;
    }
    setState(() {
      _carregando = true;
      _erro = null;
      _terminou = false;
    });
    try {
      final lista = await _gateway.flashcards(_filtro);
      final prefs = await SharedPreferences.getInstance();
      final chave =
          'flashcards_pos_${_filtro.area ?? 'geral'}_${_filtro.temasEfetivos.join('|')}';
      final salvo = prefs.getInt(chave) ?? 0;
      if (!mounted) return;
      setState(() {
        _cards = lista;
        _totalInicialSessao = lista.length;
        _idx = salvo > 0 && salvo < lista.length ? salvo : 0;
        _verso = false;
        _compreendidos = 0;
        _revisar = 0;
        _iniciou = true;
        _carregando = false;
      });
      _iniciarEntrada();
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro =
              'Não consegui carregar os flashcards agora. '
              'Pode ser a conexão, toque em tentar de novo.';
          _carregando = false;
          _iniciou = true;
        });
      }
    }
  }

  FlashcardPrime? get _atual =>
      _cards.isEmpty || _idx >= _cards.length ? null : _cards[_idx];

  Future<void> _favoritar(FlashcardPrime c) async {
    setState(() {
      _favoritos = {..._favoritos};
      if (!_favoritos.remove(c.id)) _favoritos.add(c.id);
    });
    await gravarListaComDono('flashcards_favoritos_v1', _favoritos.toList());
    await registrarExclusaoFavorito(
      'flashcards_favoritos_excluidos_v1',
      c.id,
      excluido: !_favoritos.contains(c.id),
    );
    await gravarFavoritoConta('flashcard', c.id, _favoritos.contains(c.id));
  }

  Future<void> _responder(String status) async {
    final c = _atual;
    if (c == null || _trocandoCartao) return;
    HapticFeedback.selectionClick();
    // Revisar sai para a direita e Compreendi para a esquerda,
    // mesmo lado dos botoes. Registro e saida andam juntos para a
    // rede nao segurar a animacao.
    _direcaoSaida = status == 'compreendido' ? -1 : 1;
    setState(() => _trocandoCartao = true);
    // Antes a troca esperava o registro inteiro, drenar fila,
    // upsert e duas metricas em fila na rede, com o card ja fora
    // da tela e os botoes travados. Agora o registro anda em
    // segundo plano, serializado, e a saida de 260 ms e o unico
    // tempo entre responder e ver o card seguinte. Falha de rede
    // cai na fila offline dentro do gateway, sem perder status.
    final anterior = _filaRegistro;
    _filaRegistro = () async {
      try {
        await anterior;
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'flashcards_registro');
      }
      try {
        await _gateway.registrarFlashcard(c, status);
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'flashcards_registro');
      }
    }();
    unawaited(_filaRegistro);
    try {
      if (_semAnimacao) {
        _controleSaida.value = 1;
      } else {
        await _controleSaida.forward(from: 0);
      }
      if (!mounted) return;
      // Progresso e card novo so depois da saida, sem piscar.
      setState(() {
        if (status == 'compreendido') {
          _compreendidos++;
        } else {
          _revisar++;
          _cards = [..._cards, c];
        }
        _idx++;
        _verso = false;
        _arrastoX.value = 0;
        _terminou = _idx >= _cards.length;
      });
      _controleVirada.value = 0;
      _controleSaida.value = 0;
      widget.aoAtualizarSessao?.call(
        _compreendidos + _revisar,
        _compreendidos,
        _revisar,
        _terminou,
      );
      // Posicao salva no fundo: gravar preferencia nao segura a
      // entrada do card seguinte nem a liberacao dos botoes.
      final chave =
          'flashcards_pos_${_filtro.area ?? 'geral'}_${_filtro.temasEfetivos.join('|')}';
      final posicao = _terminou ? 0 : _idx;
      unawaited(
        SharedPreferences.getInstance().then(
          (prefs) => prefs.setInt(chave, posicao),
        ),
      );
      if (!_terminou && mounted) _iniciarEntrada();
    } finally {
      if (mounted) setState(() => _trocandoCartao = false);
    }
  }

  Future<void> _pedirSaidaSessao() async {
    if (_confirmandoSaida || !mounted) return;
    _confirmandoSaida = true;
    try {
      final sair = await showDialog<bool>(
        context: context,
        builder: (contextoDialogo) => AlertDialog(
          key: const Key('flashcards-confirmar-saida'),
          title: const Text('Quer sair da sessão?'),
          content: const Text(
            'Os cards já respondidos ficam salvos na sua conta. '
            'Você pode continuar de onde parou.',
          ),
          actions: [
            TextButton(
              key: const Key('flashcards-sair-sessao'),
              onPressed: () => Navigator.of(contextoDialogo).pop(true),
              child: const Text('Sair'),
            ),
            FilledButton(
              key: const Key('flashcards-continuar-sessao'),
              onPressed: () => Navigator.of(contextoDialogo).pop(false),
              child: const Text('Continuar'),
            ),
          ],
        ),
      );
      if (sair == true && mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      _confirmandoSaida = false;
    }
  }

  Widget _resultado() => ListView(
    children: [
      const Icon(
        Icons.emoji_events_outlined,
        size: 64,
        color: Color(0xFFC7B3FF),
      ),
      const SizedBox(height: 16),
      const Text(
        'Sessão concluída',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      Text(
        '$_compreendidos compreendidos e $_revisar para revisar',
        textAlign: TextAlign.center,
        style: const TextStyle(color: corMutedTexto),
      ),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: _comecar,
        child: Text(
          widget.iniciais == null ? 'Nova sessão' : 'Refazer flashcards',
        ),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: () => Navigator.of(context).maybePop(),
        child: const Text('Voltar'),
      ),
    ],
  );

  /// Face elegante e responsiva do cartao. O texto principal fica
  /// centralizado, o toque para voltar mora fixo na parte de baixo e
  /// o BrilhoAmbiente faz os elementos juridicos subirem flutuando
  /// atras do conteudo, sem capturar toque nem cobrir a leitura.
  Widget _faceFlashcard(FlashcardPrime c, bool verso, List<String> extras) {
    final corArea = corAreaFlashcard(c.area);
    final cor = corArea;
    final texto = formatarListaNumeradaEstudos(
      limparMarkdown(verso ? c.resposta : c.pergunta),
    );
    return LayoutBuilder(
      builder: (context, limites) {
        final largura = limites.maxWidth.isFinite ? limites.maxWidth : 360.0;
        final altura = limites.maxHeight.isFinite ? limites.maxHeight : 420.0;
        final estreito = largura < 380;
        final largo = largura >= 720;
        final respiro = estreito ? 18.0 : (largo ? 34.0 : 26.0);
        // Regra 610: pergunta maior, e pouca coisa na frente.
        var fonte = verso
            ? (estreito ? 18.0 : (largo ? 23.0 : 20.0))
            : (estreito ? 22.0 : (largo ? 27.0 : 24.0));
        if (texto.length > 180) fonte -= 2;
        if (texto.length > 340) fonte -= 2;
        final fonteMinima = verso ? 16.0 : 18.0;
        if (fonte < fonteMinima) fonte = fonteMinima;
        return Container(
          key: ValueKey('${c.id}-${verso ? 'verso' : 'frente'}'),
          width: double.infinity,
          height: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              // Frente na cor da area, verso cinza, ordem de Mason.
              colors: verso
                  ? [
                      Color.lerp(corArea, const Color(0xFF444852), .72)!,
                      Color.lerp(corArea, const Color(0xFF2E3036), .82)!,
                      Color.lerp(corArea, const Color(0xFF232529), .88)!,
                    ]
                  : [
                      Color.lerp(corArea, Colors.black, .38)!,
                      Color.lerp(corArea, Colors.black, .62)!,
                      Color.lerp(corArea, Colors.black, .80)!,
                    ],
            ),
            borderRadius: BorderRadius.circular(estreito ? 24 : 30),
            border: Border.all(
              color: Colors.white.withValues(alpha: .16),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: cor.withValues(alpha: .30),
                blurRadius: 30,
                offset: const Offset(0, 16),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: .42),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: BrilhoAmbiente(
                    corDestaque: cor,
                    alturaMaximaIcones: altura < 430 ? 66 : 96,
                  ),
                ),
              ),
              Positioned(
                left: respiro,
                right: respiro,
                top: 0,
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        cor.withValues(alpha: .85),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  respiro,
                  respiro,
                  respiro,
                  estreito ? 14 : 18,
                ),
                child: Column(
                  children: [
                    if (!verso) ...[
                      _CabecalhoTemaTopico(
                        rotuloTema: rotulosFlashcardPrime(c).$1,
                        tema: rotulosFlashcardPrime(c).$2,
                        rotuloTopico: rotulosFlashcardPrime(c).$3,
                        topico: rotulosFlashcardPrime(c).$4,
                        linhaExtra: rotulosFlashcardPrime(c).$5,
                        chave: 'flashcard-tema-topico-frente',
                        corDestaque: corArea,
                      ),
                      const SizedBox(height: 18),
                    ],
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, viewport) => SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: viewport.maxHeight,
                              minWidth: viewport.maxWidth,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Regra 610: resposta em fundo cinza
                                // clarinho de destaque, alinhada a
                                // esquerda. Pergunta centrada e maior.
                                if (verso)
                                  Container(
                                    key: const Key(
                                      'flashcard-resposta-fundo-cinza',
                                    ),
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Color.lerp(
                                        corArea,
                                        const Color(0xFF55585F),
                                        .85,
                                      ),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: .18,
                                        ),
                                      ),
                                    ),
                                    child: PesoNormalSemNegritoForcadoEstudos(
                                      child: Text(
                                        texto,
                                        key: const Key(
                                          'flashcard-resposta-peso-normal',
                                        ),
                                        textAlign: TextAlign.left,
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: .97,
                                          ),
                                          fontSize: fonte,
                                          height: 1.45,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  PesoNormalSemNegritoForcadoEstudos(
                                    child: Text(
                                      texto,
                                      key: const Key(
                                        'flashcard-pergunta-peso-normal',
                                      ),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: .96,
                                        ),
                                        fontSize: fonte,
                                        height: 1.45,
                                        // Pergunta e resposta sem negrito,
                                        // nem pelo empurrao da
                                        // acessibilidade, regra 416.
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                if (verso && extras.isNotEmpty) ...[
                                  const SizedBox(height: 14),
                                  for (var i = 0; i < extras.length; i++)
                                    _extraFlashcard(extras[i], i, corArea),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Regra 610: exemplo, base legal e dica no mesmo fundo cinza
  // escuro do bloco de tema da frente, sempre alinhados a esquerda,
  // rotulo na cor da area e corpo em branco legivel.
  Widget _extraFlashcard(String extra, int indice, Color corArea) {
    final textoExtra = formatarListaNumeradaEstudos(limparMarkdown(extra));
    final corte = textoExtra.indexOf(':');
    final temRotulo = corte > 0 && corte <= 14;
    return Container(
      key: Key('flashcard-extra-fundo-cinza-$indice'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Color.lerp(corArea, Colors.black, .82),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: corArea.withValues(alpha: .55)),
      ),
      child: PesoNormalSemNegritoForcadoEstudos(
        child: RichText(
          textAlign: TextAlign.left,
          text: TextSpan(
            style: TextStyle(
              color: Colors.white.withValues(alpha: .92),
              height: 1.45,
              fontWeight: FontWeight.w400,
            ),
            children: [
              if (temRotulo)
                TextSpan(
                  text: textoExtra.substring(0, corte + 1),
                  style: TextStyle(color: corArea, fontWeight: FontWeight.w400),
                ),
              TextSpan(
                text: temRotulo ? textoExtra.substring(corte + 1) : textoExtra,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sessao() {
    final c = _atual!;
    final extras = extrasFlashcardPrime(c);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_idx + 1} de ${_cards.length} · $_compreendidos compreendidos · $_revisar revisar',
                style: const TextStyle(color: corMutedTexto),
              ),
            ),
            IconButton(
              tooltip: 'Favoritar cartão',
              onPressed: () => _favoritar(c),
              icon: Icon(
                _favoritos.contains(c.id) ? Icons.star : Icons.star_border,
                color: corAreaFlashcard(c.area),
              ),
            ),
          ],
        ),
        LinearProgressIndicator(
          key: const Key('flashcards-barra-progresso-sessao'),
          value: _totalInicialSessao <= 0
              ? 0
              : ((_compreendidos + _revisar) / _totalInicialSessao)
                    .clamp(0.0, 1.0)
                    .toDouble(),
          color: corAreaFlashcard(c.area),
          backgroundColor: corBorda,
          minHeight: 6,
          borderRadius: BorderRadius.circular(99),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: LayoutBuilder(
            builder: (context, limites) {
              final largura = limites.maxWidth;
              // Faces montadas uma vez por cartao, fora do
              // AnimatedBuilder: a animacao so transforma, nao
              // remonta texto e brilho a cada quadro.
              final faceFrente = _faceFlashcard(c, false, extras);
              final faceVerso = _faceFlashcard(c, true, extras);
              return AnimatedBuilder(
                key: const Key('flashcard-troca-animada'),
                animation: Listenable.merge([
                  _controleVirada,
                  _controleSaida,
                  _controleEntrada,
                  _arrastoX,
                ]),
                builder: (context, _) {
                  final angulo = _controleVirada.value * pi;
                  final versoVisivel = angulo > pi / 2;
                  final entradaBruta = _controleEntrada.value
                      .clamp(0.0, 1.0)
                      .toDouble();
                  final entrada = Curves.easeOutBack.transform(entradaBruta);
                  final saida = Curves.easeInCubic.transform(
                    _controleSaida.value,
                  );
                  // Regra 610: entra flutuando do lado contrario da
                  // saida, em arco, e assenta no centro.
                  final deslocamento =
                      _arrastoX.value +
                      _direcaoSaida * largura * 1.08 * saida +
                      -_direcaoSaida * 96 * (1 - entrada);
                  final flutuacao =
                      16 * (1 - entrada) - 8 * sin(pi * entradaBruta);
                  final escala =
                      (.96 + .04 * entrada) * (1 - .035 * sin(angulo).abs());
                  return Opacity(
                    opacity: (1 - saida).clamp(0.0, 1.0).toDouble(),
                    child: Transform.translate(
                      offset: Offset(deslocamento, flutuacao),
                      child: Transform.rotate(
                        angle:
                            deslocamento / largura * .05 -
                            _direcaoSaida * .02 * (1 - entrada),
                        child: Transform.scale(
                          scale: escala,
                          child: GestureDetector(
                            key: const Key('flashcard-cartao'),
                            onTap: _virarCartao,
                            onHorizontalDragUpdate: (d) =>
                                _arrastoAtualiza(d, largura),
                            onHorizontalDragEnd: (d) =>
                                _arrastoTermina(d, largura),
                            onHorizontalDragCancel: () {
                              _arrastandoVerso = false;
                              _arrastoX.value = 0;
                              if (!_verso && !_semAnimacao) {
                                unawaited(
                                  _controleVirada.animateTo(
                                    0,
                                    duration: duracaoViradaFlashcard,
                                    curve: Curves.easeInOutCubic,
                                  ),
                                );
                              }
                            },
                            child: Transform(
                              key: ValueKey('flip-${c.id}-$_idx'),
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.0012)
                                ..rotateY(angulo),
                              child: versoVisivel
                                  ? Transform(
                                      alignment: Alignment.center,
                                      transform: Matrix4.identity()
                                        ..rotateY(pi),
                                      child: faceVerso,
                                    )
                                  : faceFrente,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        // Regra 610: Revisar e Compreendi so aparecem com o card
        // virado no verso. Desvirar some com os dois. O espaco fica
        // reservado para o card nao pular de tamanho.
        AnimatedBuilder(
          animation: _controleVirada,
          builder: (context, _) {
            final mostrarBotoes = _verso && _controleVirada.value > .55;
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (filho, animacao) => FadeTransition(
                opacity: animacao,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, .35),
                    end: Offset.zero,
                  ).animate(animacao),
                  child: filho,
                ),
              ),
              child: mostrarBotoes
                  ? KeyedSubtree(
                      key: const Key('flashcard-botoes-verso'),
                      child: Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              key: const Key('flashcard-revisar'),
                              onPressed: _verso && !_trocandoCartao
                                  ? () => _responder('revisar')
                                  : null,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(54),
                                backgroundColor: const Color(0xFF3A2027),
                                disabledBackgroundColor: const Color(
                                  0xFF2A1D21,
                                ),
                                foregroundColor: const Color(0xFFFB7185),
                                side: BorderSide(
                                  color: const Color(0xFFFB7185)
                                      .withValues(alpha: .55),
                                ),
                                disabledForegroundColor: Colors.white70,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: const Icon(Icons.refresh),
                              label: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Revisar'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              key: const Key('flashcard-compreendido'),
                              onPressed: _verso && !_trocandoCartao
                                  ? () => _responder('compreendido')
                                  : null,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(54),
                                backgroundColor: const Color(0xFF16A34A),
                                disabledBackgroundColor: const Color(
                                  0xFF14532D,
                                ),
                                foregroundColor: Colors.white,
                                disabledForegroundColor: Colors.white70,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: const Icon(Icons.check),
                              label: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Compreendi'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox(
                      key: Key('flashcard-botoes-ocultos'),
                      height: 54,
                    ),
            );
          },
        ),
      ],
    );
  }

  Widget _cabecalhoSessao({bool confirmarSaida = true}) => Row(
    children: [
      BotaoVoltarEstudos(
        key: const Key('flashcards-fechar-voltar'),
        onPressed: confirmarSaida
            ? _pedirSaidaSessao
            : () => Navigator.of(context).maybePop(),
        tooltip: 'Fechar e voltar',
      ),
      const SizedBox(width: 12),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Flashcards',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            Text(
              'Sessão de revisão',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: corMutedTexto, fontSize: 12.5),
            ),
          ],
        ),
      ),
      Icon(Icons.layers_outlined, color: corAreaFlashcard(_atual?.area)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final sessaoAtiva =
        !_carregando &&
        _erro == null &&
        _iniciou &&
        _cards.isNotEmpty &&
        !_terminou &&
        _atual != null;
    final resultado =
        _iniciou && (_terminou || _atual == null) && _cards.isNotEmpty;
    // Regra 600: sessao de Flashcards nunca monta o painel grande da
    // capa, nem carregando, nem no primeiro quadro, nem no resultado.
    // Antes os estados fora da sessao ativa caiam em TelaConteudo, que
    // desenha PainelArea, e o painel vermelho aparecia rapido ao
    // iniciar e ficava atras de Sessao concluida. Agora a moldura e
    // sempre limpa, igual Questoes. Resultado fica so com trofeu,
    // Sessao concluida, contagem, Nova sessao e Voltar.
    return PopScope(
      canPop: !sessaoAtiva,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && sessaoAtiva) _pedirSaidaSessao();
      },
      child: Scaffold(
        key: const Key('flashcards-sessao-sem-painel'),
        backgroundColor: corFundoPraticarCinza,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: LayoutBuilder(
                builder: (context, limites) {
                  final estreito = limites.maxWidth < 380;
                  return Padding(
                    padding: EdgeInsets.fromLTRB(
                      estreito ? 14 : margemSeguranca,
                      resultado ? 48 : 8,
                      estreito ? 14 : margemSeguranca,
                      16,
                    ),
                    child: Column(
                      children: [
                        if (!resultado) ...[
                          _cabecalhoSessao(confirmarSaida: sessaoAtiva),
                          const SizedBox(height: 12),
                        ],
                        Expanded(
                          child: sessaoAtiva
                              ? _sessao()
                              : _carregando || !_iniciou
                              ? const Center(child: CircularProgressIndicator())
                              : _erro != null
                              ? _estado(_erro!, tentar: _comecar)
                              : _cards.isEmpty
                              ? _estado(
                                  _filtro.artigoExato
                                      ? '0 flashcards encontrados para o artigo ${_filtro.artigoNumero} de ${_filtro.leiNome ?? _filtro.leiSlug}. Nada de outro artigo entrou nesta sessão.'
                                      : 'Nenhum flashcard encontrado.',
                                  tentar: _comecar,
                                )
                              : _resultado(),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
