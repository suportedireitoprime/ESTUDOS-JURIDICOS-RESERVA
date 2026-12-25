// Parte de mapas_mentais_prime.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar mapas_mentais_prime.dart.

part of 'mapas_mentais_prime.dart';

/// Espinha vertical pontilhada azul-marinho da folha versao 2.
class _EspinhaPontilhadaMapaV2 extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()
      ..color = const Color(0xFF062A5E)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    var y = 0.0;
    while (y < size.height) {
      canvas.drawLine(Offset(1, y), Offset(1, y + 3), pincel);
      y += 8;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Seta pontilhada curta do no amarelo ate a pilula do ramo.
class _SetaPontilhadaMapaV2 extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()
      ..color = const Color(0xFF062A5E)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    var x = 0.0;
    while (x < size.width - 5) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(x + 3, size.height / 2),
        pincel,
      );
      x += 7;
    }
    final ponta = Path()
      ..moveTo(size.width - 6, 1)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width - 6, size.height - 1);
    canvas.drawPath(ponta, pincel);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DiagramaArvoreMapa extends StatelessWidget {
  const _DiagramaArvoreMapa({
    required this.raiz,
    required this.totalGrupos,
    required this.cor,
    required this.grade,
    required this.construirGrupo,
  });

  final String raiz;
  final int totalGrupos;
  final Color cor;
  final Widget Function({
    required int colunas,
    required int total,
    required Widget Function(BuildContext contexto, int indice) construir,
  })
  grade;
  final Widget Function(BuildContext contexto, int indice) construirGrupo;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (contexto, restricoes) {
        final colunas = restricoes.maxWidth >= 760 ? 2 : 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 340),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF005BFF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  raiz,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    height: 1.25,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 46,
              child: CustomPaint(
                painter: _TroncoDiagramaMapa(cor: cor, colunas: colunas),
              ),
            ),
            grade(
              colunas: colunas,
              total: totalGrupos,
              construir: construirGrupo,
            ),
          ],
        );
      },
    );
  }
}

class _TroncoDiagramaMapa extends CustomPainter {
  const _TroncoDiagramaMapa({required this.cor, required this.colunas});

  final Color cor;
  final int colunas;

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()
      ..color = const Color(0xFF062A5E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    void linha(Offset inicio, Offset fim) {
      // Tronco pontilhado igual aos conectores da folha v2.
      final distancia = (fim - inicio).distance;
      if (distancia == 0) return;
      final direcao = (fim - inicio) / distancia;
      var andado = 0.0;
      while (andado < distancia) {
        final fimTrecho = andado + 4 > distancia ? distancia : andado + 4;
        canvas.drawLine(
          inicio + direcao * andado,
          inicio + direcao * fimTrecho,
          tinta,
        );
        andado += 9;
      }
    }

    final meio = size.width / 2;
    linha(Offset(meio, 0), Offset(meio, size.height * 0.52));
    final centros = colunas == 1
        ? [meio]
        : [size.width * 0.25, size.width * 0.75];
    if (centros.length > 1) {
      linha(
        Offset(centros.first, size.height * 0.52),
        Offset(centros.last, size.height * 0.52),
      );
    }
    for (final x in centros) {
      linha(Offset(x, size.height * 0.52), Offset(x, size.height));
      canvas.drawCircle(
        Offset(x, size.height - 4),
        6,
        Paint()..color = const Color(0xFFFFD400),
      );
      canvas.drawCircle(
        Offset(x, size.height - 4),
        6,
        Paint()
          ..color = const Color(0xFF062A5E)
          ..strokeWidth = 1.4
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TroncoDiagramaMapa oldDelegate) =>
      oldDelegate.cor != cor || oldDelegate.colunas != colunas;
}

/// Fluxograma interativo: a pessoa responde Sim ou Nao em cada
/// decisao, ve a consequencia do caminho escolhido e chega ao
/// resultado, podendo recomecar. Sem resposta, nada avanca sozinho.
class _FluxoInterativoMapa extends StatefulWidget {
  const _FluxoInterativoMapa({
    required this.entrada,
    required this.decisoes,
    required this.resultado,
    required this.cor,
  });

  final String entrada;
  final List<Map<String, dynamic>> decisoes;
  final String resultado;
  final Color cor;

  @override
  State<_FluxoInterativoMapa> createState() => _FluxoInterativoMapaState();
}

class _FluxoInterativoMapaState extends State<_FluxoInterativoMapa> {
  final List<bool> _respostas = [];

  /// Chave do passo atual, decisao, resultado ou entrada ao
  /// recomecar. Ao escolher Sim ou Nao a tela desce sozinha
  /// ate a decisao atual, ordem de Mason em 2026-12-19, sem a
  /// pessoa ficar rolando para baixo a cada resposta.
  final GlobalKey _chaveAtual = GlobalKey();

  void _acompanharAtual() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final contexto = _chaveAtual.currentContext;
      if (!mounted || contexto == null) return;
      Scrollable.ensureVisible(
        contexto,
        alignment: 0.06,
        duration: (context.getInheritedWidgetOfExactType<MediaQuery>()?.data.disableAnimations ?? false)
            ? Duration.zero
            : const Duration(milliseconds: 520),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _responder(bool resposta) {
    setState(() => _respostas.add(resposta));
    _acompanharAtual();
  }

  void _voltarDecisao() {
    setState(() => _respostas.removeLast());
    _acompanharAtual();
  }

  void _recomecar() {
    setState(_respostas.clear);
    _acompanharAtual();
  }

  Widget _no(String rotulo, String texto, Color cor) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF005BFF), width: 1.2),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo.toUpperCase(),
          style: const TextStyle(
            color: Color(0xFF005BFF),
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          texto,
          style: const TextStyle(
            color: Color(0xFF2E3036),
            fontSize: 14,
            height: 1.45,
          ),
        ),
      ],
    ),
  );

  Widget _seta() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 7),
    child: Icon(Icons.arrow_downward, color: Color(0xFF062A5E), size: 24),
  );

  @override
  Widget build(BuildContext context) {
    final total = widget.decisoes.length;
    final passo = _respostas.length;
    final terminou = passo >= total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Entrada nunca leva _chaveAtual, erro vermelho de Mason
        // em 2026-12-19, Duplicate keys found: no passo zero a
        // Entrada e a Decisao 1 dividiam a mesma GlobalKey como
        // filhos diretos da mesma Column. A chave e so do passo
        // atual, decisao ou resultado, um por vez.
        _no('Entrada', widget.entrada, widget.cor),
        for (var i = 0; i < passo && i < total; i++) ...[
          _seta(),
          _no(
            'Decisão ${i + 1} - ${_respostas[i] ? 'Sim' : 'Não'}',
            '${_txt(widget.decisoes[i]['pergunta'])}\n'
                '${_respostas[i] ? _txt(widget.decisoes[i]['seSim']) : _txt(widget.decisoes[i]['seNao'])}'
                '${_txt(widget.decisoes[i]['base']).isEmpty ? '' : '\nBase: ${_txt(widget.decisoes[i]['base'])}'}',
            widget.cor,
          ),
        ],
        if (!terminou) ...[
          _seta(),
          KeyedSubtree(
            key: _chaveAtual,
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (filho, animacao) => FadeTransition(
                opacity: animacao,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.04),
                    end: Offset.zero,
                  ).animate(animacao),
                  child: filho,
                ),
              ),
              child: Container(
                key: ValueKey<int>(passo),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF062A5E),
                    width: 1.6,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'DECISÃO ${passo + 1} DE $total',
                      style: const TextStyle(
                        color: Color(0xFF005BFF),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                        value: total == 0 ? 0 : passo / total,
                        minHeight: 7,
                        backgroundColor: const Color(0xFFDCE9FF),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFFFFD400),
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    const SizedBox(height: 14),
                    Text(
                      _txt(widget.decisoes[passo]['pergunta']),
                      style: const TextStyle(
                        color: Color(0xFF062A5E),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _responder(true),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF005BFF),
                              minimumSize: const Size(0, 52),
                            ),
                            icon: const Icon(Icons.check),
                            label: const Text(
                              'Sim',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _responder(false),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF062A5E),
                              side: const BorderSide(
                                color: Color(0xFF062A5E),
                                width: 1.4,
                              ),
                              minimumSize: const Size(0, 52),
                            ),
                            icon: const Icon(Icons.close),
                            label: const Text(
                              'Não',
                              style: TextStyle(fontWeight: FontWeight.w400),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ] else ...[
          _seta(),
          KeyedSubtree(
            key: _chaveAtual,
            child: _no('Resultado', widget.resultado, const Color(0xFF005BFF)),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _recomecar,
            icon: const Icon(Icons.replay_outlined),
            label: const Text('Recomeçar o fluxograma'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF005BFF),
              side: const BorderSide(color: Color(0xFF005BFF), width: 1.4),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
        if (passo > 0 && !terminou) ...[
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: _voltarDecisao,
            icon: const Icon(Icons.undo_outlined, size: 18),
            label: const Text('Voltar uma decisão'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF005BFF),
            ),
          ),
        ],
      ],
    );
  }
}
