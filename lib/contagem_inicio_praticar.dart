// Contagem 3, 2, 1, Ja ao iniciar Questoes, Flashcards e Simulado,
// ordem de Mason em 2026-12-19: ao iniciar, a animacao roda primeiro
// e so depois a sessao aparece. A sessao nem nasce durante a
// contagem, entao o cronometro da questao e a carga dos cards nao
// comecam antes da pessoa ver a primeira questao ou o primeiro card.
// Componente unico para os tres inicios, na cor de cada funcao.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import 'tema_estudos.dart';

class ContagemInicioPraticar extends StatefulWidget {
  const ContagemInicioPraticar({
    super.key,
    required this.titulo,
    required this.cor,
    required this.filho,
    this.duracaoPasso = const Duration(milliseconds: 620),
    this.duracaoJa = const Duration(milliseconds: 520),
    this.capaVermelhaRapida = false,
  });

  /// Nome da funcao que vai comecar: Questoes, Flashcards ou Simulado.
  final String titulo;

  /// Cor da funcao: vermelho das Questoes, azul dos Flashcards e
  /// roxo do Simulado.
  final Color cor;

  /// Sessao que aparece depois do Ja.
  final Widget filho;

  final Duration duracaoPasso;
  final Duration duracaoJa;

  /// Flashcards: o Ja vira capa vermelha rapida antes dos cards.
  final bool capaVermelhaRapida;

  @override
  State<ContagemInicioPraticar> createState() =>
      _ContagemInicioPraticarState();
}

class _ContagemInicioPraticarState extends State<ContagemInicioPraticar> {
  // 0 = 3, 1 = 2, 2 = 1, 3 = Ja, 4 = sessao liberada.
  int _passo = 0;
  bool _reduzirMovimento = false;
  Timer? _timer;
  Animation<double>? _animacaoRota;
  AudioPlayer? _playerContagem;
  AudioPlayer? _playerJa;

  static const _rotulos = ['3', '2', '1', 'Já!'];

  Animation<double>? _animacaoRotaInicial;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _preparar());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Leitura herdada so aqui, nunca no pos-quadro: registrar
    // dependencia fora de fase deixava dependente orfao e
    // disparava '_dependents.isEmpty' ao desativar a subarvore.
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    _animacaoRotaInicial = ModalRoute.of(context)?.animation;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animacaoRota?.removeStatusListener(_aoAssentarRota);
    unawaited(_playerContagem?.dispose() ?? Future<void>.value());
    unawaited(_playerJa?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  /// A contagem so comeca depois que a pagina assenta, para nao
  /// disputar quadro com o deslize de entrada da rota (regra 194).
  void _preparar() {
    if (!mounted || _passo > 0) return;
    final animacao = _animacaoRotaInicial;
    if (animacao != null &&
        animacao.status != AnimationStatus.completed &&
        animacao.status != AnimationStatus.dismissed) {
      _animacaoRota = animacao;
      animacao.addStatusListener(_aoAssentarRota);
      return;
    }
    _iniciar();
  }

  void _aoAssentarRota(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _animacaoRota?.removeStatusListener(_aoAssentarRota);
    _animacaoRota = null;
    if (mounted) _iniciar();
  }

  Duration get _duracaoAtual {
    final base = _passo >= 3 ? widget.duracaoJa : widget.duracaoPasso;
    // Reducao de movimento: numero parado, sem escala, e mais rapido,
    // sem prender a pessoa numa animacao que ela pediu para nao ver.
    return _reduzirMovimento
        ? Duration(milliseconds: (base.inMilliseconds * 0.55).round())
        : base;
  }

  void _vibrar() {
    final futuro = _passo >= 3
        ? HapticFeedback.mediumImpact()
        : HapticFeedback.lightImpact();
    unawaited(futuro.then((_) {}, onError: (_) {}));
  }

  /// Som proprio em cada numero e tom mais alto no Ja. SystemSound
  /// nao toca na web e varia por aparelho, por isso os tons curtos
  /// ficam embutidos e tocam igual no Android, iOS e web.
  void _tocarSom() {
    unawaited(() async {
      try {
        if (_passo >= 3) {
          final player = _playerJa ??= AudioPlayer();
          if (player.audioSource == null) {
            await player.setAsset('assets/audio/contagem-ja.wav');
          }
          await player.seek(Duration.zero);
          await player.play();
        } else {
          final player = _playerContagem ??= AudioPlayer();
          if (player.audioSource == null) {
            await player.setAsset('assets/audio/contagem-beep.wav');
          }
          await player.seek(Duration.zero);
          await player.play();
        }
      } catch (_) {
        // Som nunca trava a contagem.
      }
    }());
  }

  void _iniciar() {
    _vibrar();
    _tocarSom();
    _timer?.cancel();
    _timer = Timer(_duracaoAtual, _avancar);
  }

  void _avancar() {
    if (!mounted) return;
    if (_passo >= 3) {
      setState(() => _passo = 4);
      return;
    }
    setState(() => _passo++);
    _vibrar();
    _tocarSom();
    _timer = Timer(_duracaoAtual, _avancar);
  }

  /// Sugestao aplicada: toque na tela pula a contagem, para quem ja
  /// conhece o ritmo nao esperar de novo a cada sessao.
  void _pular() {
    _timer?.cancel();
    if (mounted && _passo < 4) setState(() => _passo = 4);
  }

  @override
  Widget build(BuildContext context) {
    if (_passo >= 4) return widget.filho;
    final ja = _passo >= 3;
    final capaVermelha = ja && widget.capaVermelhaRapida;
    final corNumero = capaVermelha
        ? Colors.white
        : (ja ? corVerdeVivo : Colors.white);
    return Scaffold(
      key: const Key('contagem-inicio-praticar'),
      backgroundColor: capaVermelha ? const Color(0xFFB91C1C) : corFundo,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _pular,
        child: Semantics(
          liveRegion: true,
          label: ja
              ? 'Já, ${widget.titulo} começando'
              : 'Contagem para começar ${widget.titulo}: ${_rotulos[_passo]}',
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 0.95,
                      colors: capaVermelha
                          ? const [Color(0xFFE11D2E), Color(0xFF7F1D1D)]
                          : [
                              widget.cor.withValues(alpha: ja ? 0.30 : 0.20),
                              corFundo,
                            ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.titulo.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: capaVermelha ? Colors.white : widget.cor,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 2.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          capaVermelha ? 'Valendo!' : 'Prepare-se',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: capaVermelha
                                ? Colors.white70
                                : corMutedTexto,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 34),
                        SizedBox(
                          width: 248,
                          height: 248,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _AnelContagemPainter(
                                    progresso: (_passo + 1) / 4,
                                    cor: capaVermelha
                                        ? Colors.white
                                        : (ja ? corVerdeVivo : widget.cor),
                                  ),
                                ),
                              ),
                              AnimatedSwitcher(
                                duration: _reduzirMovimento
                                    ? Duration.zero
                                    : const Duration(milliseconds: 300),
                                switchInCurve: Curves.easeOutBack,
                                switchOutCurve: Curves.easeIn,
                                transitionBuilder: (filho, animacao) {
                                  if (_reduzirMovimento) return filho;
                                  return FadeTransition(
                                    opacity: animacao,
                                    child: ScaleTransition(
                                      scale: Tween<double>(
                                        begin: 0.55,
                                        end: 1,
                                      ).animate(animacao),
                                      child: filho,
                                    ),
                                  );
                                },
                                child: Text(
                                  _rotulos[_passo],
                                  key: ValueKey<int>(_passo),
                                  style: TextStyle(
                                    color: corNumero,
                                    fontSize: ja ? 82 : 136,
                                    height: 1,
                                    fontWeight: FontWeight.w400,
                                    shadows: [
                                      Shadow(
                                        color: (ja
                                                ? corVerdeVivo
                                                : widget.cor)
                                            .withValues(alpha: 0.55),
                                        blurRadius: 34,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 34),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < 4; i++) ...[
                              if (i > 0) const SizedBox(width: 10),
                              AnimatedContainer(
                                duration: _reduzirMovimento
                                    ? Duration.zero
                                    : const Duration(milliseconds: 260),
                                width: i == _passo ? 26 : 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: capaVermelha
                                      ? Colors.white
                                      : (i <= _passo
                                            ? (i == 3
                                                  ? corVerdeVivo
                                                  : widget.cor)
                                            : corMuted),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 26),
                        Text(
                          'Toque para pular',
                          style: TextStyle(
                            color: capaVermelha
                                ? Colors.white70
                                : corMutedTexto,
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnelContagemPainter extends CustomPainter {
  const _AnelContagemPainter({required this.progresso, required this.cor});

  final double progresso;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    final raio = math.min(size.width, size.height) / 2 - 6;
    final retangulo = Rect.fromCircle(center: centro, radius: raio);
    final fundo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = corMuted;
    canvas.drawCircle(centro, raio, fundo);
    final frente = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = cor;
    canvas.drawArc(
      retangulo,
      -math.pi / 2,
      math.pi * 2 * progresso.clamp(0.0, 1.0),
      false,
      frente,
    );
  }

  @override
  bool shouldRepaint(_AnelContagemPainter antigo) =>
      antigo.progresso != progresso || antigo.cor != cor;
}
