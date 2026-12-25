// Parte de resumos.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar resumos.dart.

part of 'resumos.dart';

/// Leitor do resumo: folha cheia no celular e coluna de 800px no
/// desktop, igual ao ResumoJuridicoReaderSheet do real. Abas
/// Resumo, Exemplos e Termos so quando o campo existe, metodos
/// Conceitos, Cornell e Feynman vindos de resumo_metodologias,
/// favorito local na mesma chave do real (resumos:favoritos) e
/// recente em resumos:recentes.
class LeitorResumoJuridico extends StatefulWidget {
  const LeitorResumoJuridico({
    super.key,
    required this.resumo,
    this.carregarMetodologias,
    this.onFechar,
    this.metodoInicial,
    this.gerarMetodologia,
    this.pregerarMetodos = false,
    this.registrarAberturaEstrutura = true,
  });
  final ResumoJuridico resumo;
  final CarregadorMetodologiasResumo? carregarMetodologias;

  /// Injetavel para teste. Sem ele, OmniRoute principal.
  final GeradorMetodologiaResumo? gerarMetodologia;

  /// Gera Cornell e Feynman em segundo plano, igual ao real.
  final bool pregerarMetodos;
  final VoidCallback? onFechar;

  /// 'conceitos', 'cornell' ou 'feynman', como o initialMetodo real.
  final String? metodoInicial;

  /// Falso quando a folha generica de subtemas ja registrou a
  /// abertura deste metodo, para nao contar duas vezes.
  final bool registrarAberturaEstrutura;

  @override
  State<LeitorResumoJuridico> createState() => _LeitorResumoJuridicoState();
}

class _LeitorResumoJuridicoState extends State<LeitorResumoJuridico> {
  static const _kFavoritos = 'resumos:favoritos';
  static const _kRecentes = 'resumos:recentes';
  static String _kCacheMetodologias(String id) => 'metodologias_$id';

  _MetodoResumo _metodo = _MetodoResumo.conceitos;
  String _aba = 'resumo';
  double _escalaFonte = 1.05;
  bool _favorito = false;
  bool _copiado = false;
  bool _carregandoMetodos = true;
  bool _erroMetodos = false;
  _MetodoResumo? _gerando;
  String? _erroGerar;
  MetodologiasResumo _metodologias = const MetodologiasResumo();

  // Concluido so do metodo aberto, campo preguicoso para tela
  // ja aberta no preview nao quebrar no hot reload.
  bool? _concluidoCache;
  bool get _concluido => _concluidoCache ??= false;
  set _concluido(bool valor) => _concluidoCache = valor;

  String get _funcaoAtual => funcaoEstruturaResumo(_metodo.name);
  String get _chaveAtual => chaveEstruturaResumo(widget.resumo);
  bool get _ehConceituaisAtual => _metodo == _MetodoResumo.conceitos;

  @override
  void initState() {
    super.initState();
    _metodo = switch (widget.metodoInicial) {
      'cornell' => _MetodoResumo.cornell,
      'feynman' => _MetodoResumo.feynman,
      'sq3r' => _MetodoResumo.sq3r,
      'comparativas' => _MetodoResumo.comparativas,
      'fluxograma' => _MetodoResumo.fluxograma,
      _ => _MetodoResumo.conceitos,
    };
    _carregarLocal();
    _carregarMetodologias();
  }

  Future<List<Map<String, dynamic>>> _lerListaLocal(String chave) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(chave);
      if (bruto == null || bruto.isEmpty) return [];
      return (jsonDecode(bruto) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> _carregarLocal() async {
    final favoritos = await _lerListaLocal(_kFavoritos);
    final favoritosConta = await lerFavoritosConta('resumos');
    final progresso =
        await ServicoEstruturaProgressoEstudos.ler(_funcaoAtual);
    final doMetodo = progresso[_chaveAtual];
    if (!mounted) return;
    setState(() {
      // Favorito e concluido sao do metodo aberto. O favorito
      // antigo sem metodo so vale nos Conceituais.
      _favorito = doMetodo?.favorito == true ||
          (_ehConceituaisAtual &&
              (favoritos.any((f) => _txt(f['id']) == widget.resumo.id) ||
                  favoritosConta.contains(widget.resumo.id)));
      _concluido = doMetodo?.concluida == true;
    });
    if (widget.registrarAberturaEstrutura) {
      unawaited(ServicoEstruturaProgressoEstudos.registrar(
          _funcaoAtual, _chaveAtual,
          abertura: true));
    }
    // Recente igual ao resumosLocal do real, teto de 60.
    final recentes = (await _lerListaLocal(_kRecentes))
      ..removeWhere((r) =>
          _txt(r['id']) == widget.resumo.id &&
          metodoCanonicoResumo(_txt(r['metodo'])) ==
              metodoCanonicoResumo(_metodo.name));
    recentes.insert(0, {
      'id': widget.resumo.id,
      'area': widget.resumo.area,
      'tema': widget.resumo.tema,
      'subtema': widget.resumo.subtema,
      'metodo': metodoCanonicoResumo(_metodo.name),
      'ts': DateTime.now().millisecondsSinceEpoch,
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _kRecentes, jsonEncode(recentes.take(500).toList()));
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'resumos'); }
    unawaited(registrarUsoFuncao('resumos', referencia: widget.resumo.id));
    unawaited(registrarSessaoEstudo(
      mode: 'resumos',
      total: 1,
      correct: 1,
      tabelaNome: widget.resumo.area,
      artigoNumero: widget.resumo.titulo,
    ));
  }

  Future<void> _alternarFavorito() async {
    final novo = !_favorito;
    if (mounted) setState(() => _favorito = novo);
    await ServicoEstruturaProgressoEstudos.registrar(
        _funcaoAtual, _chaveAtual,
        favorito: novo);
    // Espelho antigo sem metodo so nos Conceituais, para o
    // favorito de outro metodo nao aparecer la.
    if (!_ehConceituaisAtual) return;
    final favoritos = (await _lerListaLocal(_kFavoritos))
      ..removeWhere((f) => _txt(f['id']) == widget.resumo.id);
    if (novo) {
      favoritos.insert(0, {
        'id': widget.resumo.id,
        'area': widget.resumo.area,
        'tema': widget.resumo.tema,
        'subtema': widget.resumo.subtema,
        'ts': DateTime.now().millisecondsSinceEpoch,
      });
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kFavoritos, jsonEncode(favoritos));
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'resumos'); }
    unawaited(gravarFavoritoConta('resumos', widget.resumo.id, novo));
  }

  Future<void> _alternarConcluido() async {
    final novo = !_concluido;
    if (mounted) setState(() => _concluido = novo);
    await ServicoEstruturaProgressoEstudos.registrar(
        _funcaoAtual, _chaveAtual,
        concluida: novo, percentual: novo ? 100 : 0);
  }

  /// Trocar de metodo dentro do leitor troca tambem favorito,
  /// concluido e abertura: cada metodo tem o seu progresso.
  Future<void> _trocarMetodo(_MetodoResumo metodo) async {
    if (metodo == _metodo) return;
    setState(() => _metodo = metodo);
    final progresso =
        await ServicoEstruturaProgressoEstudos.ler(_funcaoAtual);
    final doMetodo = progresso[_chaveAtual];
    unawaited(ServicoEstruturaProgressoEstudos.registrar(
        _funcaoAtual, _chaveAtual,
        abertura: true));
    if (!mounted || _metodo != metodo) return;
    setState(() {
      _favorito = doMetodo?.favorito == true;
      _concluido = doMetodo?.concluida == true;
    });
  }

  Future<void> _carregarMetodologias() async {
    // Cache local primeiro, mesma chave metodologias_<id> do real.
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(_kCacheMetodologias(widget.resumo.id));
      if (bruto != null && bruto.isNotEmpty) {
        final linhas =
            (jsonDecode(bruto) as List).cast<Map<String, dynamic>>();
        final cache = MetodologiasResumo.deLinhas(linhas);
        if (mounted &&
            (cache.cornell != null || cache.feynman != null)) {
          setState(() {
            _metodologias = cache;
            _carregandoMetodos = false;
          });
        }
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'resumos'); }
    try {
      final metodos = await (widget.carregarMetodologias ??
          carregarMetodologiasResumo)(widget.resumo.id);
      if (!mounted) return;
      setState(() {
        _metodologias = metodos;
        _carregandoMetodos = false;
        _erroMetodos = false;
      });
      // Guarda as linhas no formato real para reabrir sem rede.
      final linhas = <Map<String, dynamic>>[
        if (metodos.cornell != null)
          {'metodo': 'cornell', 'conteudo': _cornellParaMapa(metodos.cornell!)},
        if (metodos.feynman != null)
          {'metodo': 'feynman', 'conteudo': _feynmanParaMapa(metodos.feynman!)},
      ];
      if (linhas.isNotEmpty) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
              _kCacheMetodologias(widget.resumo.id), jsonEncode(linhas));
        } catch (erro, stack) { registrarErroEstudos(erro, stack, 'resumos'); }
      }
      // Metodo inicial escolhido que ainda nao existe gera na hora,
      // igual ao real. Pregerar gera os dois em segundo plano.
      final inicial = widget.metodoInicial;
      if ((inicial == 'cornell' && metodos.cornell == null) ||
          (inicial == 'feynman' && metodos.feynman == null)) {
        await _gerarMetodologia(inicial == 'cornell'
            ? _MetodoResumo.cornell
            : _MetodoResumo.feynman);
      }
      if (widget.pregerarMetodos) {
        if (_metodologias.cornell == null && inicial != 'cornell') {
          unawaited(_gerarMetodologia(_MetodoResumo.cornell));
        }
        if (_metodologias.feynman == null && inicial != 'feynman') {
          unawaited(_gerarMetodologia(_MetodoResumo.feynman));
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregandoMetodos = false;
        _erroMetodos =
            _metodologias.cornell == null && _metodologias.feynman == null;
      });
    }
  }

  Future<void> _gerarMetodologia(_MetodoResumo alvo) async {
    if ((alvo != _MetodoResumo.cornell &&
            alvo != _MetodoResumo.feynman) ||
        _gerando != null) {
      return;
    }
    final nome = alvo == _MetodoResumo.cornell ? 'cornell' : 'feynman';
    setState(() {
      _gerando = alvo;
      _erroGerar = null;
    });
    try {
      final conteudo = await (widget.gerarMetodologia ??
          gerarMetodologiaResumoSupabase)(widget.resumo, nome);
      if (!mounted) return;
      setState(() {
        _metodologias = MetodologiasResumo(
          cornell: alvo == _MetodoResumo.cornell
              ? CornellResumo.deMapa(conteudo)
              : _metodologias.cornell,
          feynman: alvo == _MetodoResumo.feynman
              ? FeynmanResumo.deMapa(conteudo)
              : _metodologias.feynman,
        );
        _erroMetodos = false;
      });
      // Cache local com o metodo novo, mesma chave do real.
      try {
        final prefs = await SharedPreferences.getInstance();
        final linhas = <Map<String, dynamic>>[
          if (_metodologias.cornell != null)
            {
              'metodo': 'cornell',
              'conteudo': _cornellParaMapa(_metodologias.cornell!)
            },
          if (_metodologias.feynman != null)
            {
              'metodo': 'feynman',
              'conteudo': _feynmanParaMapa(_metodologias.feynman!)
            },
        ];
        await prefs.setString(
            _kCacheMetodologias(widget.resumo.id), jsonEncode(linhas));
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'resumos'); }
    } catch (e) {
      if (!mounted) return;
      setState(() => _erroGerar = e is GeracaoMetodoResumoException
          ? e.mensagem
          : 'Não foi possível gerar agora. Tente novamente.');
    } finally {
      if (mounted) setState(() => _gerando = null);
    }
  }

  Map<String, dynamic> _cornellParaMapa(CornellResumo c) => {
        'palavras_chave': c.palavrasChave,
        'perguntas': [
          for (final p in c.perguntas)
            {'pergunta': p.pergunta, 'resposta': p.resposta}
        ],
        'anotacoes': [
          for (final a in c.anotacoes)
            {'topico': a.topico, 'conteudo': a.conteudo}
        ],
        'resumo_geral': c.resumoGeral,
      };

  Map<String, dynamic> _feynmanParaMapa(FeynmanResumo f) => {
        'conceito': f.conceito,
        'explicacao_simples': f.explicacaoSimples,
        'lacunas': [
          for (final l in f.lacunas)
            {'ponto': l.titulo, 'explicacao': l.texto}
        ],
        'analogias': [
          for (final a in f.analogias)
            {'analogia': a.titulo, 'relacao': a.texto}
        ],
        'revisao_final': f.revisaoFinal,
      };

  String _textoAtivo() {
    final r = widget.resumo;
    final cabecalho = '${r.area} · ${r.tema}\n${r.titulo}\n\n';
    if (_metodo == _MetodoResumo.cornell && _metodologias.cornell != null) {
      final c = _metodologias.cornell!;
      final linhas = <String>['Palavras-chave', ...c.palavrasChave, ''];
      linhas.add('Perguntas de revisão');
      for (final p in c.perguntas) {
        linhas.add(p.pergunta);
        if (p.resposta.isNotEmpty) linhas.add(p.resposta);
      }
      linhas.addAll(['', 'Anotações']);
      for (final a in c.anotacoes) {
        linhas.addAll([a.topico, a.conteudo, '']);
      }
      if (c.resumoGeral != null) {
        linhas.addAll(['Resumo-síntese', c.resumoGeral!]);
      }
      return cabecalho + linhas.join('\n');
    }
    if (_metodo == _MetodoResumo.feynman && _metodologias.feynman != null) {
      final f = _metodologias.feynman!;
      final linhas = <String>[
        '1. Conceito',
        f.conceito,
        '',
        '2. Explicação simples',
        f.explicacaoSimples,
        '',
        '3. Lacunas',
        for (final l in f.lacunas) '${l.titulo}: ${l.texto}',
        '',
        '4. Analogias',
        for (final a in f.analogias) '${a.titulo}: ${a.texto}',
        if (f.revisaoFinal != null) ...['', 'Revisão final', f.revisaoFinal!],
      ];
      return cabecalho + linhas.join('\n');
    }
    final corpo = [r.markdown, r.exemplos, r.termos]
        .whereType<String>()
        .join('\n\n')
        .replaceAll(RegExp(r'<!--[\s\S]*?-->'), '')
        .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '')
        .replaceAll(RegExp(r'>\s*\[!(WARNING|NOTE|TIP|IMPORTANT)\]',
            caseSensitive: false), '')
        .replaceAll(RegExp(r'[#*`>]'), ''); 
    return cabecalho + corpo;
  }

  Future<void> _copiar() async {
    await Clipboard.setData(ClipboardData(text: _textoAtivo()));
    if (!mounted) return;
    setState(() => _copiado = true);
    Future<void>.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _copiado = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tamanho = MediaQuery.sizeOf(context);
    final desktop = tamanho.width >= 1024;
    final r = widget.resumo;
    return Material(
      color: _card,
      child: Container(
        width: tamanho.width >= 840 ? 800 : tamanho.width,
        height: desktop ? tamanho.height : tamanho.height * 0.96,
        decoration: BoxDecoration(
          color: _card,
          border: desktop
              ? const Border(
                  left: BorderSide(color: _borda),
                  right: BorderSide(color: _borda))
              : null,
          borderRadius: desktop
              ? null
              : const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          _cabecalho(r),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                tamanho.width < 380 ? 16 : 20,
                20,
                tamanho.width < 380 ? 16 : 20,
                96,
              ),
              children: [
                Text(r.area.toUpperCase(),
                    style: const TextStyle(
                        fontSize: 10, letterSpacing: 0.6, color: _muted)),
                const SizedBox(height: 4),
                Text(r.titulo,
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: Colors.white)),
                const SizedBox(height: 16),
                const Divider(height: 1, color: _borda),
                const SizedBox(height: 16),
                _seletorMetodo(),
                if (r.audioUrl != null && r.audioUrl!.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _botaoOuvirResumo(r),
                ],
                const SizedBox(height: 16),
                _corpo(r), 
              ],
            ),
          ),
          _barraAcoes(),
        ]),
      ),
    );
  }

  Widget _cabecalho(ResumoJuridico r) => Container(
        decoration: const BoxDecoration(
          color: _card,
          border: Border(bottom: BorderSide(color: _borda)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(children: [
          Material(
            color: const Color(0xFF2E3036),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.onFechar ?? () => Navigator.maybePop(context),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.keyboard_arrow_down,
                    size: 22, color: Colors.white),
              ),
            ),
          ),
          Expanded(
            child: Column(children: [
              Text(r.tema,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: Colors.white)),
              const SizedBox(height: 2),
              Text(r.area,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: _muted)),
            ]),
          ),
          Material(
            color: const Color(0xFF2E3036),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _alternarFavorito,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                    _favorito ? Icons.favorite : Icons.favorite_border,
                    size: 22,
                    color: _favorito ? _vermelho : Colors.white),
              ),
            ),
          ),
        ]),
      );

  Widget _botaoOuvirResumo(ResumoJuridico r) {
    final player = PlayerGlobalVacatio.instancia;
    final idFaixa = 'resumo:${r.id}';
    return AnimatedBuilder(
      animation: player,
      builder: (contexto, _) {
        final atual = player.faixaAtual?.id == idFaixa;
        final tocando = atual && player.tocando;
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('resumos-ouvir'),
            style: FilledButton.styleFrom(
              backgroundColor: corPainelResumos,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () async {
              if (atual) {
                await player.alternarPlayPause();
                return;
              }
              await player.tocarFaixa(FaixaPlayerGlobal(
                id: idFaixa,
                titulo: r.titulo,
                subtitulo: '${r.area} · ${r.tema}',
                url: normalizarUrlR2Compartilhado(r.audioUrl),
                cor: corPainelResumos,
                icone: Icons.headphones,
              ));
            },
            icon: Icon(tocando ? Icons.pause : Icons.play_arrow),
            label: Text(tocando ? 'Pausar áudio' : 'Ouvir resumo'),
          ),
        );
      },
    );
  }

  Widget _seletorMetodo() {
    final opcoes = <(_MetodoResumo, String)>[
      // Mesma ordem da vitrine, regra 525, sem Mapas
      // Mentais que e funcao separada e com SQ3R por
      // ultimo, fora da vitrine e preservado.
      (_MetodoResumo.conceitos, 'Conceitual'),
      (_MetodoResumo.cornell, 'Cornell'),
      (_MetodoResumo.feynman, 'Feynman'),
      (_MetodoResumo.comparativas, 'Comparativas'),
      (_MetodoResumo.fluxograma, 'Fluxograma'),
      (_MetodoResumo.sq3r, 'SQ3R'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFF2E3036),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _borda),
        ),
        child: Row(children: [
          for (final (metodo, rotulo) in opcoes)
            Material(
              color:
                  _metodo == metodo ? corPainelResumos : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                key: Key('resumo-metodo-${metodo.name}'),
                borderRadius: BorderRadius.circular(999),
                onTap: () => _trocarMetodo(metodo),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Text(rotulo,
                      maxLines: 1,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color:
                              _metodo == metodo ? Colors.white : _muted)),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _corpo(ResumoJuridico r) {
    switch (_metodo) {
      case _MetodoResumo.cornell:
        if (_carregandoMetodos && _metodologias.cornell == null) {
          return _carregandoMetodo('Cornell');
        }
        final cornell = _metodologias.cornell;
        if (cornell == null) return _metodoAusente('Cornell');
        return _vistaCornell(cornell);
      case _MetodoResumo.feynman:
        if (_carregandoMetodos && _metodologias.feynman == null) {
          return _carregandoMetodo('Feynman');
        }
        final feynman = _metodologias.feynman;
        if (feynman == null) return _metodoAusente('Feynman');
        return _vistaFeynman(feynman);
      case _MetodoResumo.conceitos:
        return _vistaConceitos(r);
      case _MetodoResumo.sq3r:
        return _vistaSq3r(r);
      case _MetodoResumo.comparativas:
        return _vistaComparativas(r);
      case _MetodoResumo.fluxograma:
        return _vistaFluxograma(r);
    }
  }

  Widget _carregandoMetodo(String nome) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(children: [
          const CircularProgressIndicator(color: corPainelResumos),
          const SizedBox(height: 14),
          Text('Carregando o método $nome...',
              style: const TextStyle(color: _muted, fontSize: 13)),
        ]),
      );

  Widget _metodoAusente(String nome) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x2E7A1220)),
        ),
        child: Column(children: [
          Text(
            nome == 'Cornell'
                ? 'O Método Cornell organiza o conteúdo em palavras-chave, perguntas de revisão e anotações.'
                : 'O Método Feynman explica o conteúdo em 4 passos, com linguagem simples e analogias.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 12),
          if (_erroGerar != null) ...[
            const SizedBox(height: 4),
            Text(_erroGerar!,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: Color(0xFFFCA5A5), fontSize: 13)),
          ] else if (_erroMetodos)
            Text(
              'Não foi possível consultar o método $nome agora. Confira a conexão e tente de novo.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 13),
            ),
          const SizedBox(height: 14),
          FilledButton.icon(
            key: Key('resumo-gerar-${nome.toLowerCase()}'),
            onPressed: _gerando != null
                ? null
                : () => _gerarMetodologia(nome == 'Cornell'
                    ? _MetodoResumo.cornell
                    : _MetodoResumo.feynman),
            style: FilledButton.styleFrom(
              backgroundColor: _vermelho,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            icon: _gerando != null
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.auto_awesome, size: 16),
            label: Text(_gerando != null ? 'Gerando…' : 'Gerar com IA',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w400)),
          ),
          if (_erroMetodos) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () {
                setState(() {
                  _carregandoMetodos = true;
                  _erroMetodos = false;
                });
                _carregarMetodologias();
              },
              child: const Text('Tentar de novo'),
            ),
          ],
        ]),
      );

  Widget _vistaConceitos(ResumoJuridico r) {
    final abas = <(String, String, String?)>[
      ('resumo', 'Resumo', r.markdown),
      ('exemplos', 'Exemplos', r.exemplos),
      ('termos', 'Termos', r.termos),
    ].where((a) => a.$3 != null && a.$3!.isNotEmpty).toList();
    if (abas.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Text('Sem conteúdo neste tópico.',
            style: TextStyle(color: _muted, fontSize: 14)),
      );
    }
    final ativa = abas.any((a) => a.$1 == _aba) ? _aba : abas.first.$1;
    final conteudo = abas.firstWhere((a) => a.$1 == ativa).$3!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (r.exemplos != null || r.termos != null) ...[
        Row(children: [
          for (final (id, rotulo, _) in abas)
            InkWell(
              onTap: () => setState(() => _aba = id),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: ativa == id
                          ? corPainelResumos
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(rotulo,
                    style: TextStyle(
                        fontSize: 14,
                        color: ativa == id ? Colors.white : _muted)),
              ),
            ),
        ]),
        const Divider(height: 1, color: _borda),
        const SizedBox(height: 16),
      ],
      TextoMarkdownVacatio(texto: conteudo, escala: _escalaFonte),
    ]);
  }

  Widget _tituloSecaoMetodo(String texto) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(texto.toUpperCase(),
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: Color(0xFFA5B4FC))),
      );

  /// CornellView do real: coluna de palavras-chave e perguntas com
  /// 36% no desktop, anotacoes com 64%, sintese embaixo.
  Widget _vistaCornell(CornellResumo c) {
    final desktop = MediaQuery.sizeOf(context).width >= 768;
    final esquerda = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tituloSecaoMetodo('Palavras-chave'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final palavra in c.palavrasChave)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: corPainelResumos.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(palavra,
                    style: TextStyle(
                        fontSize: 13 * _escalaFonte,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFFA5B4FC))),
              ),
          ]),
          const SizedBox(height: 24),
          _tituloSecaoMetodo('Perguntas de revisão'),
          for (final pergunta in c.perguntas) ...[
            _PerguntaCornell(pergunta: pergunta, escala: _escalaFonte),
            const SizedBox(height: 8),
          ],
        ]);
    final direita = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tituloSecaoMetodo('Anotações'),
          for (final anotacao in c.anotacoes) ...[
            Text(anotacao.topico,
                style: TextStyle(
                    fontSize: 14 * _escalaFonte,
                    fontWeight: FontWeight.w400,
                    color: Colors.white)),
            const SizedBox(height: 4),
            Text(anotacao.conteudo,
                style: TextStyle(
                    fontSize: 14 * _escalaFonte,
                    height: 1.6,
                    color: const Color(0xD9FFFFFF))),
            const SizedBox(height: 16),
          ],
        ]);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borda),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        if (desktop)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                  flex: 36,
                  child: Padding(
                      padding: const EdgeInsets.all(16), child: esquerda)),
              const VerticalDivider(width: 1, color: _borda),
              Expanded(
                  flex: 64,
                  child: Padding(
                      padding: const EdgeInsets.all(16), child: direita)),
            ]),
          )
        else ...[
          Padding(padding: const EdgeInsets.all(16), child: esquerda),
          const Divider(height: 1, color: _borda),
          Padding(padding: const EdgeInsets.all(16), child: direita),
        ],
        if (c.resumoGeral != null) ...[
          const Divider(height: 1, color: _borda),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _tituloSecaoMetodo('Resumo-síntese'),
                  Text(c.resumoGeral!,
                      style: TextStyle(
                          fontSize: 14 * _escalaFonte,
                          height: 1.6,
                          color: const Color(0xE6FFFFFF))),
                ]),
          ),
        ],
      ]),
    );
  }

  /// FeynmanView do real: 4 passos numerados e revisao final.
  Widget _vistaFeynman(FeynmanResumo f) {
    Widget passo(int numero, String titulo, Widget filho) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borda),
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: corPainelResumos),
                    ),
                    child: Center(
                      child: Text('$numero',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFFA5B4FC))),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(titulo,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFFA5B4FC))),
                ]),
                const SizedBox(height: 12),
                filho,
              ]),
        );

    Widget texto(String valor) => Text(valor,
        style: TextStyle(
            fontSize: 14 * _escalaFonte,
            height: 1.6,
            color: const Color(0xE6FFFFFF)));

    Widget pontos(List<PontoFeynman> lista) => Column(children: [
          for (final ponto in lista) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _borda),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ponto.titulo,
                        style: TextStyle(
                            fontSize: 14 * _escalaFonte,
                            fontWeight: FontWeight.w400,
                            color: const Color(0xFFA5B4FC))),
                    const SizedBox(height: 4),
                    Text(ponto.texto,
                        style: TextStyle(
                            fontSize: 14 * _escalaFonte,
                            height: 1.6,
                            color: _muted)),
                  ]),
            ),
            const SizedBox(height: 12),
          ],
        ]);

    return Column(children: [
      passo(1, 'Conceito', texto(f.conceito)),
      passo(2, 'Explicação simples', texto(f.explicacaoSimples)),
      passo(3, 'Lacunas', pontos(f.lacunas)),
      passo(4, 'Analogias', pontos(f.analogias)),
      if (f.revisaoFinal != null)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borda),
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _tituloSecaoMetodo('Revisão final'),
                texto(f.revisaoFinal!),
              ]),
        ),
    ]);
  }


  /// Blocos reais do resumo para os metodos novos, ordem de Mason
  /// em 2026-12-23: titulo e texto saem do markdown, exemplos e
  /// termos do proprio resumo, sem gerar texto novo nem gastar
  /// cota de IA. Titulo de secao vira bloco, paragrafo e item de
  /// lista entram no bloco atual.
  List<(String, String)> _blocosResumo(ResumoJuridico r) {
    String limpar(String linha) => linha
        .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '')
        .replaceAll(RegExp(r'\[([^\]]+)\]\([^)]*\)'), r'$1')
        .replaceAll(RegExp(r'[*_`>]'), '')
        .trim();
    final blocos = <(String, StringBuffer)>[];
    void novoBloco(String titulo) =>
        blocos.add((titulo.trim(), StringBuffer()));
    final fontes = [r.markdown, r.exemplos, r.termos]
        .whereType<String>()
        .join('\n\n')
        .replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
    for (final bruta in fontes.split('\n')) {
      final linha = bruta.trim();
      if (linha.isEmpty || linha.startsWith('|')) continue;
      final titulo = RegExp(r'^#{1,6}\s+(.*)$').firstMatch(linha);
      if (titulo != null) {
        novoBloco(limpar(titulo.group(1)!));
        continue;
      }
      final item = RegExp(r'^([-*+]|\d+[.)])\s+(.*)$').firstMatch(linha);
      final texto = limpar(item?.group(2) ?? linha);
      if (texto.isEmpty) continue;
      if (blocos.isEmpty) novoBloco(r.titulo);
      final buffer = blocos.last.$2;
      if (buffer.isNotEmpty) buffer.write(item != null ? '\n• ' : ' ');
      if (item != null && buffer.isEmpty) buffer.write('• ');
      buffer.write(texto);
    }
    final prontos = [
      for (final (titulo, buffer) in blocos)
        if (buffer.toString().trim().isNotEmpty)
          (titulo.isEmpty ? r.titulo : titulo, buffer.toString().trim()),
    ];
    if (prontos.isNotEmpty) return prontos.take(14).toList();
    return [(r.titulo, 'Sem conteúdo neste tópico.')];
  }

  Widget _cartaoMetodo(String titulo, Widget filho, {Color? cor}) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF2E3036),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _borda),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo,
              style: TextStyle(
                  fontSize: 15 * _escalaFonte,
                  fontWeight: FontWeight.w400,
                  color: cor ?? const Color(0xFF86EFAC))),
          const SizedBox(height: 8),
          filho,
        ]),
      );

  Widget _textoMetodo(String texto) => Text(texto,
      style: TextStyle(
          fontSize: 14 * _escalaFonte,
          height: 1.6,
          color: const Color(0xE6FFFFFF)));

  /// SQ3R: explorar os titulos, transformar em pergunta, ler,
  /// recitar sem olhar e revisar, sobre os blocos reais.
  Widget _vistaSq3r(ResumoJuridico r) {
    final blocos = _blocosResumo(r);
    return Column(children: [
      _cartaoMetodo(
          '1 · Explore',
          _textoMetodo(
              'Passe os olhos pelos pontos do tema: ${blocos.map((b) => b.$1).join(' · ')}.')),
      _cartaoMetodo(
          '2 · Pergunte',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final bloco in blocos)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _textoMetodo('• O que é ${bloco.$1} e quando se aplica?'),
              ),
          ])),
      _cartaoMetodo(
          '3 · Leia',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final bloco in blocos) ...[
              Text(bloco.$1,
                  style: TextStyle(
                      fontSize: 14 * _escalaFonte,
                      fontWeight: FontWeight.w400,
                      color: Colors.white)),
              const SizedBox(height: 4),
              _textoMetodo(bloco.$2),
              const SizedBox(height: 14),
            ],
          ])),
      _cartaoMetodo(
          '4 · Recite',
          _textoMetodo(
              'Feche o texto e explique ${r.titulo} em voz alta, com as suas palavras, sem olhar. Travou num ponto? É esse ponto que volta para a leitura.')),
      _cartaoMetodo(
          '5 · Revise',
          _textoMetodo(
              'Volte às perguntas do passo 2 e responda cada uma de cabeça. O que sair fácil está fixado, o que travar entra na próxima revisão.')),
    ]);
  }

  /// Tabelas Comparativas: cada bloco real vira linha, conceito de
  /// um lado e o essencial do outro, para comparar sem confundir.
  Widget _vistaComparativas(ResumoJuridico r) {
    final blocos = _blocosResumo(r);
    Widget celula(String texto, {bool cabecalho = false}) => Padding(
          padding: const EdgeInsets.all(12),
          child: Text(texto,
              style: TextStyle(
                  fontSize: (cabecalho ? 12 : 13.5) * _escalaFonte,
                  fontWeight: cabecalho ? FontWeight.w400 : FontWeight.w400,
                  height: 1.45,
                  color: cabecalho
                      ? const Color(0xFF86EFAC)
                      : const Color(0xE6FFFFFF))),
        );
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borda),
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: const {0: FlexColumnWidth(1), 1: FlexColumnWidth(2)},
        border: const TableBorder(
          horizontalInside: BorderSide(color: _borda),
          verticalInside: BorderSide(color: _borda),
        ),
        children: [
          TableRow(children: [
            celula('CONCEITO', cabecalho: true),
            celula('O ESSENCIAL', cabecalho: true),
          ]),
          for (final bloco in blocos)
            TableRow(children: [celula(bloco.$1), celula(bloco.$2)]),
        ],
      ),
    );
  }

  /// Fluxograma: caixa, seta, caixa, na ordem de decisão do tema.
  Widget _vistaFluxograma(ResumoJuridico r) {
    final blocos = _blocosResumo(r);
    return Column(children: [
      for (var i = 0; i < blocos.length; i++) ...[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF2E3036),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: corPainelResumos, width: 1.4),
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(blocos[i].$1,
                    style: TextStyle(
                        fontSize: 15 * _escalaFonte,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF86EFAC))),
                const SizedBox(height: 8),
                _textoMetodo(blocos[i].$2),
              ]),
        ),
        if (i < blocos.length - 1)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Icon(Icons.arrow_downward,
                color: corPainelResumos, size: 26),
          ),
      ],
    ]);
  }


  Widget _barraAcoes() {
    // O botao Concluir da estrutura (regra 474) entrou numa
    // barra ja cheia: em 412 estourava 13 e em 360 estourava
    // 65. No celular a barra compacta fonte, percentual e
    // icones para 40 e o grupo da direita encolhe com
    // FittedBox se a fonte do sistema crescer, sem cortar
    // nenhuma acao. Largura maior mantem o desenho original.
    final compacto = MediaQuery.sizeOf(context).width < 430;
    final lado = compacto ? 40.0 : 48.0;
    return Container(
      decoration: const BoxDecoration(
        color: _card,
        border: Border(top: BorderSide(color: _borda)),
      ),
      padding:
          EdgeInsets.fromLTRB(compacto ? 12 : 16, 10, compacto ? 12 : 16, 14),
      child: Row(children: [
        _botaoFonte('A', 13, () {
          setState(() =>
              _escalaFonte = (_escalaFonte - 0.1).clamp(0.9, 1.6));
        }, largura: lado),
        SizedBox(
          width: compacto ? 40 : 52,
          child: Text('${(_escalaFonte * 100).round()}%',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: Colors.white)),
        ),
        _botaoFonte('A', 18, () {
          setState(() =>
              _escalaFonte = (_escalaFonte + 0.1).clamp(0.9, 1.6));
        }, largura: lado),
        const SizedBox(width: 8),
        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                FilledButton.icon(
                  key: const Key('resumo-concluir'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _concluido
                        ? corPainelResumos
                        : const Color(0xFF2E3036),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 44),
                    padding: EdgeInsets.symmetric(
                        horizontal: compacto ? 10 : 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999)),
                    textStyle: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w400),
                  ),
                  onPressed: _alternarConcluido,
                  icon: Icon(
                      _concluido
                          ? Icons.check_circle
                          : Icons.check_circle_outline,
                      size: 17),
                  label: Text(_concluido ? 'Concluído' : 'Concluir'),
                ),
                IconButton(
                  tooltip: 'Copiar',
                  onPressed: _copiar,
                  padding: EdgeInsets.zero,
                  constraints:
                      BoxConstraints.tightFor(width: lado, height: lado),
                  icon: Icon(
                      _copiado ? Icons.check : Icons.content_copy_outlined,
                      size: 20,
                      color:
                          _copiado ? const Color(0xFF4ADE80) : Colors.white),
                ),
                IconButton(
                  tooltip: 'Enviar',
                  onPressed: () => SharePlus.instance.share(ShareParams(
                      text: _textoAtivo(), subject: widget.resumo.titulo)),
                  padding: EdgeInsets.zero,
                  constraints:
                      BoxConstraints.tightFor(width: lado, height: lado),
                  icon: const Icon(Icons.ios_share_outlined,
                      size: 20, color: Colors.white),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _botaoFonte(String rotulo, double tamanho, VoidCallback onTap,
          {double largura = 48}) =>
      Material(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: SizedBox(
            width: largura,
            height: 40,
            child: Center(
              child: Text(rotulo,
                  style: TextStyle(
                      fontSize: tamanho,
                      fontWeight: FontWeight.w400,
                      color: Colors.white)),
            ),
          ),
        ),
      );
}

class _PerguntaCornell extends StatefulWidget {
  const _PerguntaCornell({required this.pergunta, required this.escala});
  final PerguntaCornell pergunta;
  final double escala;
  @override
  State<_PerguntaCornell> createState() => _PerguntaCornellState();
}

class _PerguntaCornellState extends State<_PerguntaCornell> {
  bool _aberta = false;

  @override
  Widget build(BuildContext context) {
    final q = widget.pergunta;
    return Container(
      decoration: BoxDecoration(
        color: _card.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borda),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _aberta = !_aberta),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(q.pergunta,
                        style: TextStyle(
                            fontSize: 14 * widget.escala,
                            fontWeight: FontWeight.w400,
                            height: 1.4,
                            color: Colors.white)),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                      _aberta
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 16,
                      color: _muted),
                ]),
          ),
        ),
        if (_aberta && q.resposta.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(q.resposta,
                  style: TextStyle(
                      fontSize: 14 * widget.escala,
                      height: 1.6,
                      color: _muted)),
            ),
          ),
      ]),
      ),
    );
  }
}
