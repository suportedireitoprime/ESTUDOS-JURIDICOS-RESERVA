// Ferramenta propria de gravacao de tela dos tutoriais,
// ordem de Mason em 2026-12-19: nada de simular gravacao
// movendo foto cortada. A ferramenta grava os quadros reais
// de qualquer tela do aplicativo com RepaintBoundary, em
// tamanho proporcional ao palco, sem zoom por padrao,
// sem distorcer, sem cortar e sem reconstruir a pagina
// inteira a cada quadro.
import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

/// Maior tamanho que cabe em [maximo] mantendo a [proporcao]
/// largura dividida pela altura. E a regra do palco
/// proporcional: a tela nunca estica nem encolhe de um lado
/// so, em celular, desktop ou fonte ampliada.
Size tamanhoProporcional(Size maximo, double proporcao) {
  final larguraMax = max(0.0, maximo.width);
  final alturaMax = max(0.0, maximo.height);
  if (larguraMax == 0 || alturaMax == 0 || proporcao <= 0) {
    return Size.zero;
  }
  final larguraPelaAltura = alturaMax * proporcao;
  if (larguraPelaAltura <= larguraMax) {
    return Size(larguraPelaAltura, alturaMax);
  }
  return Size(larguraMax, larguraMax / proporcao);
}

double _suave(double t) {
  final x = t.clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// Zoom fluido em tres tempos: aproxima devagar, segura no
/// foco enquanto a narracao explica e afasta no fim. Sem
/// vai e volta, sem pulo e sem escala pulsando.
double escalaZoomSuave(double t, {double zoomMaximo = 1.22}) {
  final x = t.clamp(0.0, 1.0);
  final aproximacao = _suave((x - 0.12) / 0.34);
  final afastamento = _suave((x - 0.82) / 0.18);
  final intensidade = aproximacao * (1 - afastamento);
  return 1 + (zoomMaximo - 1) * intensidade;
}

/// Deslocamento que leva o [foco], em fracao do palco, para
/// perto do centro durante o zoom, preso ao limite que nao
/// mostra borda vazia. Foco no canto nunca joga a tela para
/// fora do palco.
Offset deslocamentoZoomFocal({
  required Size palco,
  required Offset foco,
  required double escala,
}) {
  if (escala <= 1 || palco.isEmpty) return Offset.zero;
  final excessoX = palco.width * (escala - 1) / 2;
  final excessoY = palco.height * (escala - 1) / 2;
  final desejadoX = -(foco.dx - 0.5) * palco.width * (escala - 1) * 0.85;
  final desejadoY = -(foco.dy - 0.5) * palco.height * (escala - 1) * 0.85;
  return Offset(
    desejadoX.clamp(-excessoX, excessoX),
    desejadoY.clamp(-excessoY, excessoY),
  );
}

class QuadroGravacaoTutorial {
  const QuadroGravacaoTutorial(this.imagem, this.instante);
  final ui.Image imagem;
  final Duration instante;
  double get proporcao => imagem.height == 0
      ? 1
      : imagem.width / imagem.height;
}

/// Gravador de tela proprio. Envolva a tela com
/// [PalcoGravacaoTutorial], chame [iniciar] e os quadros
/// reais sao capturados em segundo plano. Captura que nao
/// terminou nunca enfileira outra: quadro atrasado e
/// pulado, que e o que mantem a tela fluida gravando.
class GravadorTelaTutorial {
  final GlobalKey chavePalco = GlobalKey();
  final List<QuadroGravacaoTutorial> quadros = [];
  Timer? _relogio;
  Stopwatch? _cronometro;
  bool _capturando = false;
  int _larguraAlvo = 540;
  int _maxQuadros = 900;

  bool get gravando => _relogio != null;

  void iniciar({
    int quadrosPorSegundo = 15,
    int larguraAlvo = 540,
    int maxQuadros = 900,
  }) {
    if (gravando) return;
    _larguraAlvo = larguraAlvo;
    _maxQuadros = maxQuadros;
    _cronometro = Stopwatch()..start();
    final intervalo =
        Duration(milliseconds: (1000 / quadrosPorSegundo).round());
    _relogio = Timer.periodic(intervalo, (_) => unawaited(capturarQuadro()));
    unawaited(capturarQuadro());
  }

  void parar() {
    _relogio?.cancel();
    _relogio = null;
    _cronometro?.stop();
  }

  Future<void> capturarQuadro() async {
    if (_capturando) return;
    final contexto = chavePalco.currentContext;
    if (contexto == null) return;
    final objeto = contexto.findRenderObject();
    if (objeto is! RenderRepaintBoundary || !objeto.hasSize) return;
    if (objeto.debugNeedsPaint) return;
    _capturando = true;
    try {
      // Tamanho proporcional: a largura gravada e a alvo e a
      // altura nasce da proporcao real do palco, nunca de
      // um numero fixo que corta a tela.
      final pixelRatio =
          (_larguraAlvo / objeto.size.width).clamp(0.4, 2.0).toDouble();
      final imagem = await objeto.toImage(pixelRatio: pixelRatio);
      quadros.add(QuadroGravacaoTutorial(
          imagem, _cronometro?.elapsed ?? Duration.zero));
      while (quadros.length > _maxQuadros) {
        quadros.removeAt(0).imagem.dispose();
      }
    } catch (_) {
      // Quadro que falhou e pulado. Gravar tutorial nunca
      // pode derrubar a tela que a pessoa esta usando.
    } finally {
      _capturando = false;
    }
  }

  void limpar() {
    parar();
    for (final quadro in quadros) {
      quadro.imagem.dispose();
    }
    quadros.clear();
  }
}

/// Palco que a ferramenta grava. Parado, custa so o
/// RepaintBoundary, que ainda ajuda a isolar a pintura.
class PalcoGravacaoTutorial extends StatelessWidget {
  const PalcoGravacaoTutorial({
    super.key,
    required this.gravador,
    required this.child,
  });
  final GravadorTelaTutorial gravador;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: gravador.chavePalco,
      child: child,
    );
  }
}

/// Reproduz os quadros gravados no tamanho proporcional do
/// palco, sem zoom por padrao, igual ao tutorial Como
/// buscar uma lei. Zoom focal so entra se [zoomMaximo] for
/// maior que 1. So este palco reconstrói a cada quadro.
class ReprodutorGravacaoTutorial extends StatefulWidget {
  const ReprodutorGravacaoTutorial({
    super.key,
    required this.quadros,
    this.foco = const Offset(0.5, 0.5),
    this.zoomMaximo = 1.0,
    this.repetir = false,
  });
  final List<QuadroGravacaoTutorial> quadros;
  final Offset foco;
  final double zoomMaximo;
  final bool repetir;

  @override
  State<ReprodutorGravacaoTutorial> createState() =>
      _ReprodutorGravacaoTutorialState();
}

class _ReprodutorGravacaoTutorialState
    extends State<ReprodutorGravacaoTutorial>
    with SingleTickerProviderStateMixin {
  late final AnimationController _relogio;

  Duration get _duracao => widget.quadros.isEmpty
      ? const Duration(seconds: 1)
      : widget.quadros.last.instante + const Duration(milliseconds: 120);

  @override
  void initState() {
    super.initState();
    _relogio = AnimationController(vsync: this, duration: _duracao);
    if (widget.repetir) {
      _relogio.repeat();
    } else {
      _relogio.forward();
    }
  }

  @override
  void dispose() {
    _relogio.dispose();
    super.dispose();
  }

  QuadroGravacaoTutorial _quadroEm(double t) {
    final instante = _duracao * t;
    var escolhido = widget.quadros.first;
    for (final quadro in widget.quadros) {
      if (quadro.instante > instante) break;
      escolhido = quadro;
    }
    return escolhido;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.quadros.isEmpty) return const SizedBox.shrink();
    final proporcao = widget.quadros.first.proporcao;
    return LayoutBuilder(builder: (context, caixa) {
      final palco = tamanhoProporcional(
          Size(caixa.maxWidth, caixa.maxHeight), proporcao);
      return Center(
        child: SizedBox(
          key: const Key('reprodutor-gravacao-palco-proporcional'),
          width: palco.width,
          height: palco.height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: AnimatedBuilder(
              animation: _relogio,
              builder: (context, _) {
                final t = MediaQuery.disableAnimationsOf(context)
                    ? 0.6
                    : _relogio.value;
                final escala =
                    escalaZoomSuave(t, zoomMaximo: widget.zoomMaximo);
                final deslocamento = deslocamentoZoomFocal(
                    palco: palco, foco: widget.foco, escala: escala);
                return Transform.translate(
                  offset: deslocamento,
                  child: Transform.scale(
                    scale: escala,
                    child: RawImage(
                      image: _quadroEm(t).imagem,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
    });
  }
}
