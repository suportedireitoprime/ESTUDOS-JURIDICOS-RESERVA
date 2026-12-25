// Parte de mapas_mentais_prime.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar mapas_mentais_prime.dart.

part of 'mapas_mentais_prime.dart';

class _LinhaGeracao extends StatelessWidget {
  const _LinhaGeracao(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(color: _roxo, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(color: Color(0xFFD4D4D8), fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

class VisualizadorMapaPrime extends StatefulWidget {
  const VisualizadorMapaPrime({
    super.key,
    required this.visual,
    this.narradorMapa,
  });

  final VisualMapaPrime visual;

  /// Voz injetavel para teste provar descida, zoom e troca de
  /// bloco sem depender do TTS do aparelho.
  final NarradorMapa? narradorMapa;

  @override
  State<VisualizadorMapaPrime> createState() => _VisualizadorMapaPrimeState();
}

class _VisualizadorMapaPrimeState extends State<VisualizadorMapaPrime> {
  final _rolagemMapa = ScrollController();
  late NarradorMapa _narrador =
      widget.narradorMapa ?? NarradorMapaAudioGerado();
  List<GlobalKey> _chavesRamosNarracao = <GlobalKey>[];
  int _blocoNarracaoAtual = -2;
  bool _narrandoMapa = false;
  bool _narracaoPausada = false;
  bool _narracaoTerminada = false;
  int _geracaoNarracao = 0;

  // Concluido deste mapa na estrutura, campo preguicoso.
  bool? _concluidoEstruturaCache;
  bool get _concluidoEstrutura => _concluidoEstruturaCache ??= false;
  set _concluidoEstrutura(bool valor) => _concluidoEstruturaCache = valor;

  @override
  void initState() {
    super.initState();
    _carregarConcluidoEstrutura();
  }

  Future<void> _carregarConcluidoEstrutura() async {
    final progresso =
        await ServicoEstruturaProgressoEstudos.ler(funcaoEstruturaMapas);
    if (!mounted) return;
    setState(() => _concluidoEstrutura =
        progresso[widget.visual.itemKey]?.concluida == true);
  }

  Future<void> _alternarConcluidoEstrutura() async {
    final novo = !_concluidoEstrutura;
    setState(() => _concluidoEstrutura = novo);
    await ServicoEstruturaProgressoEstudos.registrar(
        funcaoEstruturaMapas, widget.visual.itemKey,
        concluida: novo, percentual: novo ? 100 : 0);
  }

  late VisualMapaPrime _visualAprofundado = aprofundarVisuaisMapaPrime([
    widget.visual,
  ]).first;

  VisualMapaPrime get visual => _visualAprofundado;

  String get _centralMapa => _txt(visual.conteudo['central']).isNotEmpty
      ? _txt(visual.conteudo['central'])
      : _txt(visual.conteudo['raiz']).isNotEmpty
      ? _txt(visual.conteudo['raiz'])
      : visual.titulo;

  /// Piloto pedido por Mason em 2026-12-19: player narrado com
  /// zoom por bloco primeiro no Concurso de Crimes e no teste
  /// do Infanticidio, em Crimes Contra a Vida. So mapa mental
  /// pronto com ramos entra, sem fingir narracao em formato
  /// que ainda nao tem bloco visual correspondente.
  bool get _pilotoNarracaoMapa =>
      visual.tipo == 'mapa_mental' &&
      _lista('ramos').isNotEmpty &&
      (visual.itemKey.contains('tema-concurso-de-crimes-') ||
          visual.itemKey.contains('tema-crimes-contra-a-vida-'));

  List<BlocoNarracaoMapa> get _blocosNarracao => montarBlocosNarracaoMapa(
    titulo: visual.titulo.isEmpty ? visual.label : visual.titulo,
    central: _centralMapa,
    ramos: _lista('ramos'),
    itemKey: visual.itemKey,
  );

  bool get _narracaoAtiva => _blocoNarracaoAtual != -2;

  BlocoNarracaoMapa? get _blocoNarracao {
    if (!_narracaoAtiva) return null;
    for (final bloco in _blocosNarracao) {
      if (bloco.indiceVisual == _blocoNarracaoAtual) return bloco;
    }
    return null;
  }

  void _garantirChavesRamos() {
    final total = _lista('ramos').length;
    if (_chavesRamosNarracao.length != total) {
      _chavesRamosNarracao = List.generate(total, (_) => GlobalKey());
    }
  }

  @override
  void didUpdateWidget(covariant VisualizadorMapaPrime oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visual.id != widget.visual.id ||
        oldWidget.visual.itemKey != widget.visual.itemKey ||
        oldWidget.visual.tipo != widget.visual.tipo ||
        !identical(oldWidget.visual.conteudo, widget.visual.conteudo)) {
      _visualAprofundado = aprofundarVisuaisMapaPrime([widget.visual]).first;
      _geracaoNarracao++;
      unawaited(_narrador.parar());
      _blocoNarracaoAtual = -2;
      _narrandoMapa = false;
      _narracaoPausada = false;
      _narracaoTerminada = false;
      _chavesRamosNarracao = <GlobalKey>[];
    }
    if (oldWidget.narradorMapa != widget.narradorMapa) {
      _narrador = widget.narradorMapa ?? NarradorMapaAudioGerado();
    }
  }

  @override
  void dispose() {
    _geracaoNarracao++;
    unawaited(_narrador.fechar());
    _rolagemMapa.dispose();
    super.dispose();
  }

  Future<void> _descerParaBlocoNarracao(int indiceVisual) async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final reduzir = MediaQuery.disableAnimationsOf(context);
    if (indiceVisual < 0 || indiceVisual >= _lista('ramos').length) {
      if (_rolagemMapa.hasClients) {
        await _rolagemMapa.animateTo(
          0,
          duration: reduzir ? Duration.zero : const Duration(milliseconds: 620),
          curve: Curves.easeInOutCubic,
        );
      }
      return;
    }
    _garantirChavesRamos();
    final contextoBloco = _chavesRamosNarracao[indiceVisual].currentContext;
    if (contextoBloco == null) return;
    await Scrollable.ensureVisible(
      contextoBloco,
      alignment: 0.14,
      duration: reduzir ? Duration.zero : const Duration(milliseconds: 680),
      curve: Curves.easeInOutCubic,
    );
  }

  int get _posicaoNarracaoAtual {
    final indice = _blocosNarracao.indexWhere(
      (bloco) => bloco.indiceVisual == _blocoNarracaoAtual,
    );
    return indice < 0 ? 0 : indice;
  }

  Future<void> _tocarNarracaoAPartir(int indiceVisual) async {
    final geracao = ++_geracaoNarracao;
    final blocos = _blocosNarracao;
    var posicao = blocos.indexWhere(
      (bloco) => bloco.indiceVisual == indiceVisual,
    );
    if (posicao < 0) posicao = 0;
    while (mounted && geracao == _geracaoNarracao && posicao < blocos.length) {
      final bloco = blocos[posicao];
      final atual = bloco.indiceVisual;
      setState(() {
        _blocoNarracaoAtual = atual;
        _narrandoMapa = true;
        _narracaoPausada = false;
        _narracaoTerminada = false;
      });
      await _descerParaBlocoNarracao(atual);
      if (!mounted || geracao != _geracaoNarracao) return;
      try {
        await _narrador.falarBloco(bloco);
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'mapas_narracao_player');
        if (mounted && geracao == _geracaoNarracao) {
          setState(() {
            _narrandoMapa = false;
            _narracaoPausada = true;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Não foi possível narrar o mapa agora.'),
            ),
          );
        }
        return;
      }
      if (!mounted || geracao != _geracaoNarracao) return;
      posicao++;
      if (posicao < blocos.length) {
        await Future<void>.delayed(const Duration(milliseconds: 220));
      }
    }
    if (!mounted || geracao != _geracaoNarracao) return;
    setState(() {
      _blocoNarracaoAtual = -2;
      _narrandoMapa = false;
      _narracaoPausada = false;
      _narracaoTerminada = true;
    });
    await _descerParaBlocoNarracao(-1);
  }

  Future<void> _alternarNarracaoMapa() async {
    if (_narrandoMapa) {
      _geracaoNarracao++;
      await _narrador.parar();
      if (!mounted) return;
      setState(() {
        _narrandoMapa = false;
        _narracaoPausada = true;
      });
      return;
    }
    final inicio = _narracaoPausada && _narracaoAtiva
        ? _blocoNarracaoAtual
        : -1;
    await _tocarNarracaoAPartir(inicio);
  }

  Future<void> _irParaBlocoNarracao(int posicao) async {
    final blocos = _blocosNarracao;
    if (blocos.isEmpty) return;
    final destino = blocos[posicao.clamp(0, blocos.length - 1)].indiceVisual;
    if (_narrandoMapa) {
      await _narrador.parar();
      await _tocarNarracaoAPartir(destino);
      return;
    }
    _geracaoNarracao++;
    await _narrador.parar();
    if (!mounted) return;
    setState(() {
      _blocoNarracaoAtual = destino;
      _narracaoPausada = true;
      _narracaoTerminada = false;
    });
    await _descerParaBlocoNarracao(destino);
  }

  Future<void> _pararNarracaoMapa() async {
    _geracaoNarracao++;
    await _narrador.parar();
    if (!mounted) return;
    setState(() {
      _blocoNarracaoAtual = -2;
      _narrandoMapa = false;
      _narracaoPausada = false;
      _narracaoTerminada = false;
    });
    await _descerParaBlocoNarracao(-1);
  }

  List<Map<String, dynamic>> _lista(String chave) {
    final bruto = visual.conteudo[chave];
    if (bruto is! List) return const [];
    return bruto
        .whereType<Map>()
        .map((item) => item.cast<String, dynamic>())
        .toList();
  }

  List<String> _textos(Object? bruto) {
    if (bruto is! List) return const [];
    return bruto.map(_txt).where((e) => e.isNotEmpty).toList();
  }

  String _textoCompleto() {
    // Copiar e compartilhar levam o caminho com setinha no
    // topo, para saber qual mapa e fora do aplicativo.
    final linhas = <String>[caminhoMapaPrime(visual), visual.titulo, ''];
    void adicionar(Object? valor) {
      if (valor is Map) {
        for (final entrada in valor.entries) {
          if (entrada.key == 'aprofundamento' ||
              entrada.key == 'aprofundado' ||
              entrada.key == 'narrar' ||
              entrada.key == 'palavra_chave' ||
              entrada.key == 'resumo' ||
              entrada.key == 'curado') {
            continue;
          }
          if (entrada.value is String && _txt(entrada.value).isNotEmpty) {
            linhas.add('${entrada.key}: ${_txt(entrada.value)}');
          } else {
            adicionar(entrada.value);
          }
        }
      } else if (valor is List) {
        for (final item in valor) {
          adicionar(item);
        }
      }
    }

    adicionar(visual.conteudo);
    if (visual.fonte.isNotEmpty) linhas.add('Fonte: ${visual.fonte}');
    return linhas.join('\n');
  }

  Future<void> _exportarPdf(BuildContext context, String formato) async {
    try {
      final caminho = caminhoMapaPrime(visual);
      // Cena do personagem no R2 com cache local. Sem rede e
      // sem cache o PDF sai sem a foto, nunca com imagem de
      // outro mapa.
      final urlPersonagem = _txt(visual.conteudo['imagem_url']).isNotEmpty
          ? urlR2Conteudo(_txt(visual.conteudo['imagem_url']))
          : urlImagemPersonagemMapa(_txt(visual.conteudo['personagem']));
      final imagemPersonagem = urlPersonagem == null
          ? null
          : await CacheConteudoRemoto.baixarBytes(urlPersonagem);
      final bytes = gerarPdfMapa(
        titulo: visual.titulo.isEmpty ? visual.label : visual.titulo,
        formato: formato,
        rotulo: caminho,
        conteudo: visual.conteudo,
        fonte: visual.fonte,
        imagemPersonagemJpeg: imagemPersonagem,
      );
      final nome = nomeArquivoPdfMapaPrime(visual, formato);
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(bytes, name: nome, mimeType: 'application/pdf'),
          ],
          // Documentacao oficial do share_plus: em XFile.fromData
          // o parametro name e ignorado na maioria das plataformas
          // e o arquivo sai com UUID aleatorio, o nome estranho
          // que Mason viu. fileNameOverrides e quem nomeia de
          // verdade o PDF gerado em memoria.
          fileNameOverrides: [nome],
          subject: nome.substring(0, nome.length - 4),
          text: nome.substring(0, nome.length - 4),
        ),
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'mapas_mentais_prime_pdf');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível exportar o PDF agora.'),
          ),
        );
      }
    }
  }

  Future<void> _copiarMapa(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: _textoCompleto()));
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Mapa copiado.')));
    }
  }

  Widget _playerRodapeMapa() => BarraPlayerNarracaoMapa(
    ativo: _narracaoAtiva,
    narrando: _narrandoMapa,
    pausado: _narracaoPausada,
    terminado: _narracaoTerminada,
    blocoAtual: _narracaoAtiva ? _posicaoNarracaoAtual + 1 : 0,
    totalBlocos: _blocosNarracao.length,
    aoAlternar: () => unawaited(_alternarNarracaoMapa()),
    aoAnterior: _narracaoAtiva && _blocoNarracaoAtual > -1
        ? () => unawaited(_irParaBlocoNarracao(_posicaoNarracaoAtual - 1))
        : null,
    aoProximo: _narracaoAtiva && _blocoNarracaoAtual < _lista('ramos').length
        ? () => unawaited(_irParaBlocoNarracao(_posicaoNarracaoAtual + 1))
        : null,
    aoParar: _narracaoAtiva ? () => unawaited(_pararNarracaoMapa()) : null,
  );

  /// Botao do rodape do visualizador: os tres com a mesma
  /// altura, o mesmo raio e largura expansiva igual. Copiar e
  /// Compartilhar em cinza claro, em tonalidades proximas, e
  /// Exportar PDF em vermelho, ordem de Mason em 2026-12-19.
  Widget _botaoRodapeMapa({
    required IconData icone,
    required String rotulo,
    required VoidCallback aoTocar,
    required Color corFundo,
    required Color corTexto,
    required Color corBorda,
  }) {
    return FilledButton.icon(
      onPressed: aoTocar,
      style: FilledButton.styleFrom(
        backgroundColor: corFundo,
        foregroundColor: corTexto,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(color: corBorda),
        ),
      ),
      icon: Icon(icone, size: 18),
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          rotulo,
          maxLines: 1,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formato =
        formatosMapaPrime[visual.tipo] ?? formatosMapaPrime['mapa_mental']!;
    final margem = MediaQuery.sizeOf(context).width >= 1024 ? 56.0 : 16.0;
    // Folha versao 2 em largura toda nos quatro formatos, ordem
    // de Mason em 2026-12-19: sem margem lateral externa, o
    // papel branco encosta nas bordas e o respiro fica so dentro.
    final folhaLarguraToda = true;
    return Scaffold(
      backgroundColor: _fundo,
      // Menu flutuante de rodape com tres lugares do mesmo
      // tamanho e expansivos, ordem de Mason em 2026-12-19:
      // Copiar, Compartilhar e Exportar PDF numa pilula escura
      // destacada das bordas, com respiro em volta, borda suave
      // e sombra, em vez da barra fixa colada de ponta a ponta.
      // No mapa narrado o player ocupa o lugar do Copiar,
      // centralizado e sem legenda, o Copiar sobe para o
      // cabecalho e Compartilhar e Exportar PDF ficam. Sem
      // narracao, Copiar volta ao menu. O menu continua no
      // bottomNavigationBar com espaco reservado, entao flutua
      // no visual sem cobrir o ultimo ramo nem esconder conteudo
      // atras dos botoes. Nunca Center sem heightFactor aqui:
      // no bottomNavigationBar ele expande para a altura toda da
      // tela, espreme o corpo a zero e sobra tela preta so com o
      // botao no meio, print de Mason em 2026-12-19. Align com
      // heightFactor 1 mantem o menu na altura dos botoes.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          child: Align(
            alignment: Alignment.center,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Container(
                key: const Key('menu-flutuante-mapa'),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF2E3036),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _pilotoNarracaoMapa
                          ? _playerRodapeMapa()
                          : _botaoRodapeMapa(
                              icone: Icons.copy_outlined,
                              rotulo: 'Copiar',
                              corFundo: const Color(0xFFECEEF2),
                              corTexto: const Color(0xFF23262D),
                              corBorda: const Color(0xFFC9CED8),
                              aoTocar: () => unawaited(_copiarMapa(context)),
                            ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _botaoRodapeMapa(
                        icone: Icons.share_outlined,
                        rotulo: 'Compartilhar',
                        corFundo: const Color(0xFFDDE2EA),
                        corTexto: const Color(0xFF23262D),
                        corBorda: const Color(0xFFB9C1CF),
                        aoTocar: () => SharePlus.instance.share(
                          ShareParams(
                            text: _textoCompleto(),
                            subject: caminhoMapaPrime(visual),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _botaoRodapeMapa(
                        icone: Icons.picture_as_pdf_outlined,
                        rotulo: 'Exportar PDF',
                        corFundo: const Color(0xFFD7193F),
                        corTexto: Colors.white,
                        corBorda: const Color(0xFFA80F30),
                        aoTocar: () => _exportarPdf(context, formato.$1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(margem, 12, margem, 12),
              decoration: const BoxDecoration(
                color: Color(0xFF2E3036),
                border: Border(bottom: BorderSide(color: _borda)),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Row(
                    children: [
                      BotaoVoltarEstudos(onPressed: () => Navigator.pop(context)),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              formato.$1.toUpperCase(),
                              style: TextStyle(
                                color: formato.$3,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1,
                              ),
                            ),
                            Text(
                              visual.titulo.isEmpty
                                  ? visual.label
                                  : visual.titulo,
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
                      const SizedBox(width: 8),
                      IconButton(
                        key: const Key('mapas-concluir'),
                        tooltip: _concluidoEstrutura
                            ? 'Mapa concluído, tocar para desmarcar'
                            : 'Concluir mapa',
                        onPressed: _alternarConcluidoEstrutura,
                        color: _concluidoEstrutura
                            ? const Color(0xFF34D399)
                            : Colors.white,
                        style: IconButton.styleFrom(
                          backgroundColor:
                              Colors.white.withValues(alpha: 0.08),
                        ),
                        icon: Icon(_concluidoEstrutura
                            ? Icons.check_circle
                            : Icons.check_circle_outline),
                      ),
                      if (_pilotoNarracaoMapa) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          key: const Key('copiar-mapa-topo'),
                          tooltip: 'Copiar',
                          onPressed: () => unawaited(_copiarMapa(context)),
                          color: Colors.white,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.08,
                            ),
                          ),
                          icon: const Icon(Icons.copy_outlined),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                controller: _rolagemMapa,
                padding: EdgeInsets.zero,
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: folhaLarguraToda ? double.infinity : 1100,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [_conteudo(context, formato.$3)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Grade com altura natural do conteudo, correcao de 2026-12-19:
  /// mainAxisExtent fixo (178 no infografico, 216 no diagrama)
  /// cortava texto e forcava rolagem dentro do cartao. Cada linha
  /// cresce ate o cartao mais alto dela, sem altura inventada.
  Widget _gradeAlturaNatural({
    required int colunas,
    required int total,
    required Widget Function(BuildContext contexto, int indice) construir,
  }) {
    if (total == 0) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (contexto, restricoes) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var inicio = 0; inicio < total; inicio += colunas) ...[
            if (inicio > 0) const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < colunas; c++) ...[
                    if (c > 0) const SizedBox(width: 12),
                    Expanded(
                      child: inicio + c < total
                          ? construir(contexto, inicio + c)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _conteudo(BuildContext context, Color cor) {
    final central = _centralMapa;
    _garantirChavesRamos();
    Widget folha(Widget corpo) => _MapaMentalPdfV2Folha(
      titulo: visual.titulo,
      caminho: caminhoMapaPrime(visual),
      central: central,
      ramos: _lista('ramos'),
      personagem: _txt(visual.conteudo['personagem']),
      selo: _txt(visual.conteudo['selo']),
      blocoNarradoAtual: _pilotoNarracaoMapa && _narracaoAtiva
          ? _blocoNarracaoAtual
          : null,
      chavesRamosNarracao: _chavesRamosNarracao,
      rotuloFormato: switch (visual.tipo) {
        'infografico' => 'INFOGRAFICO',
        'fluxograma' => 'FLUXOGRAMA',
        'diagrama' => 'DIAGRAMA',
        _ => 'MAPA MENTAL',
      },
      corpo: corpo,
      aoTocarRamo: (contexto, ramo) => _detalheCartao(
        contexto,
        _txt(ramo['titulo']),
        _textos(ramo['itens']),
        _txt(ramo['nota']),
        const Color(0xFF005BFF),
        palavraChave: palavraChaveRamoMapaPrime(ramo),
        resumo: resumoRamoMapaPrime(ramo),
      ),
    );
    switch (visual.tipo) {
      case 'infografico':
        // Mecanica propria: cartoes de destaque numerados, grade
        // de altura natural, toque amplia no detalhe. Cartao de
        // contagem zero sai antes de numerar, para nao sobrar
        // zero gigante nem buraco na numeracao.
        final cards = _lista('cards')
            .where((c) => !cartaoInfograficoZeroMapaPrime(c))
            .toList();
        return folha(
          LayoutBuilder(
            builder: (contexto, restricoes) {
              final colunas = restricoes.maxWidth >= 900
                  ? 3
                  : restricoes.maxWidth >= 560
                  ? 2
                  : 1;
              return _gradeAlturaNatural(
                colunas: colunas,
                total: cards.length,
                construir: (contexto, i) => _cartaoNumerado(
                  contexto,
                  i + 1,
                  _txt(cards[i]['titulo']),
                  _txt(cards[i]['texto']),
                  cor,
                  destaque: _txt(cards[i]['destaque']),
                ),
              );
            },
          ),
        );
      case 'fluxograma':
        // Mecanica propria: decidir Sim ou Nao, passo a passo.
        return folha(
          _FluxoInterativoMapa(
            entrada: _txt(visual.conteudo['entrada']),
            decisoes: _lista('decisoes'),
            resultado: _txt(visual.conteudo['resultado']),
            cor: cor,
          ),
        );
      case 'diagrama':
        // Mecanica propria: arvore da raiz aos grupos.
        final grupos = _lista('grupos');
        return folha(
          _DiagramaArvoreMapa(
            raiz: _txt(visual.conteudo['raiz']),
            totalGrupos: grupos.length,
            cor: cor,
            grade: _gradeAlturaNatural,
            construirGrupo: (contexto, i) => _ramo(
              contexto,
              i + 1,
              _txt(grupos[i]['titulo']),
              _textos(grupos[i]['itens']),
              _txt(grupos[i]['nota']),
              cor,
            ),
          ),
        );
      default:
        // Mapa mental: ramos na espinha pontilhada da folha v2,
        // selo amarelo numerado e Atencao, sem corpo separado.
        return folha(const SizedBox.shrink());
    }
  }

  /// Entrada elegante e dinamica dos cartoes v2: sobe e aparece
  /// em cascata curta, respeitando reducao de movimento.
  Widget _entradaV2(BuildContext context, int indice, Widget filho) {
    if (MediaQuery.disableAnimationsOf(context)) return filho;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + (indice % 6) * 70),
      curve: Curves.easeOutCubic,
      builder: (contexto, valor, crianca) => Opacity(
        opacity: valor,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - valor)),
          child: crianca,
        ),
      ),
      child: filho,
    );
  }

  Widget _ramo(
    BuildContext context,
    int numero,
    String titulo,
    List<String> itens,
    String nota,
    Color cor,
  ) => _entradaV2(
    context,
    numero - 1,
    Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _detalheCartao(
          context,
          titulo,
          itens,
          nota,
          cor,
          palavraChave: palavraChaveRamoMapaPrime({
            'titulo': titulo,
            'itens': itens,
          }),
          resumo: resumoRamoMapaPrime({'titulo': titulo, 'itens': itens}),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF005BFF), width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFD400),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$numero',
                      style: const TextStyle(
                        color: Color(0xFF062A5E),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF062A5E),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        titulo,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w400,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (palavraChaveRamoMapaPrime({'titulo': titulo, 'itens': itens})
                  .isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  palavraChaveRamoMapaPrime({'titulo': titulo, 'itens': itens}),
                  style: const TextStyle(
                    color: Color(0xFF005BFF),
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    height: 1.12,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                resumoRamoMapaPrime({'titulo': titulo, 'itens': itens}),
                style: const TextStyle(
                  color: Color(0xFF2E3036),
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  ToqueDetalheAnimadoMapaPrime(ordem: numero - 1),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Toque para o detalhe · ${itens.length} '
                      '${itens.length == 1 ? 'item' : 'itens'}',
                      style: const TextStyle(
                        color: Color(0xFF062A5E),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: Color(0xFF005BFF),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );

  void _detalheCartao(
    BuildContext context,
    String titulo,
    List<String> itens,
    String nota,
    Color cor, {
    String palavraChave = '',
    String resumo = '',
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (contexto) => SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 26),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: Color(0xFF005BFF), width: 2)),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(contexto).height * 0.88,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Cabecalho fixo da folha de detalhe, ordem de
                // Mason em 2026-12-19: botao fechar visivel no
                // topo, sem depender de arrastar a folha nem de
                // rolar o texto de volta. Alvo de 48, tooltip
                // Fechar para acessibilidade, e o cabecalho fica
                // fora da rolagem para continuar visivel em
                // detalhe longo.
                Row(
                  children: [
                    const SizedBox(width: 48),
                    Expanded(
                      child: Center(
                        child: Container(
                          width: 48,
                          height: 6,
                          decoration: BoxDecoration(
                            color: const Color(0xFF062A5E)
                                .withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                    IconButton.filled(
                      key: const Key('fechar-detalhe-ramo'),
                      tooltip: 'Fechar',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFF062A5E),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.of(contexto).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (palavraChave.isNotEmpty) ...[
                          Text(
                            palavraChave,
                            style: const TextStyle(
                              color: Color(0xFF005BFF),
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              height: 1.12,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Text(
                          titulo,
                          style: const TextStyle(
                            color: Color(0xFF062A5E),
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        if (resumo.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            resumo,
                            style: const TextStyle(
                              color: Color(0xFF2E3036),
                              fontSize: 14.5,
                              height: 1.45,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        for (final item in itens) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF005BFF),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Text(
                                  item,
                                  style: const TextStyle(
                                    color: Color(0xFF2E3036),
                                    fontSize: 15,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (nota.isNotEmpty) ...[
                          const Divider(color: Color(0xFFD7E4FF)),
                          const SizedBox(height: 6),
                          Text(
                            nota,
                            style: const TextStyle(
                              color: Color(0xFF062A5E),
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ],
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

  Widget _cartaoNumerado(
    BuildContext context,
    int numero,
    String titulo,
    String texto,
    Color cor, {
    String destaque = '',
  }) => _entradaV2(
    context,
    numero - 1,
    Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _detalheCartao(context, titulo, [texto], '', cor),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF005BFF), width: 1.2),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 6, color: const Color(0xFF005BFF)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFD400),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$numero',
                            style: const TextStyle(
                              color: Color(0xFF062A5E),
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              height: 1,
                            ),
                          ),
                        ),
                        if (destaque.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              destaque,
                              style: const TextStyle(
                                color: Color(0xFF005BFF),
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                height: 1.05,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF062A5E),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        titulo,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      texto,
                      style: const TextStyle(
                        color: Color(0xFF2E3036),
                        fontSize: 12.5,
                        height: 1.45,
                      ),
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

