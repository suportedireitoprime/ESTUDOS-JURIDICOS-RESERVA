import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'inicializacao.dart';

/// Splash de entrada do Estudos Jurídicos.
///
/// Refatorada para arquivo próprio em 2026-12-19, a pedido de Mason:
/// fundo cinematográfico assentando, partículas douradas subindo, logo
/// Themis nascendo com leve giro, anel dourado varrendo ao redor, brilho
/// atravessando a logo, título, fio, citação e barra em sequência. A tela
/// de baixo monta logo depois do primeiro quadro, ainda coberta pela
/// splash, e é revelada sem remontar. Com redução de movimento, tudo
/// nasce parado no tamanho correto e sai rápido.
// Tempo total aprovado por Mason em 2026-12-23: cerca de 3 s
// do primeiro quadro pintado ate revelar a tela de baixo, ele
// achou 1,8 s rapido demais e seco, sem dar para ver a
// animacao. Entrada completa de 1.400 ms com a logo redonda
// assentando, respiro com a forma correta ate 2.400 ms e
// saida suave de 600 ms. A tela de baixo monta e a
// inicializacao corre atras da splash, sem travar nela. Se a
// inicializacao demorar mais, a splash segura sem revelar
// vazio, porque forma correta tambem exige tela pronta atras.
class SplashVacatio extends StatefulWidget {
  const SplashVacatio({super.key, required this.child});

  final Widget child;

  @override
  State<SplashVacatio> createState() => _SplashVacatioState();
}

class _SplashVacatioState extends State<SplashVacatio>
    with TickerProviderStateMixin {
  static const _fundoAsset = 'assets/images/splash-estudos-juridicos.webp';
  static const _logoAsset = 'assets/images/logo-estudos-juridicos.webp';
  static const _dourado = Color(0xFFFBBF24);
  static const _ambar = Color(0xFFF59E0B);

  bool _mostrando = true;
  bool _saindo = false;
  bool _configurado = false;
  bool _reduzirMovimento = false;
  // A tela de baixo nao entra no primeiro quadro: montar Inicio,
  // carrosseis e login junto com a splash segurava a pintura dela
  // no Galaxy. Ela monta no quadro seguinte, ainda coberta, e so
  // depois da inicializacao de Supabase e Firebase, porque o
  // portao de autenticacao le Supabase.instance no initState e
  // antes disso o acesso quebra. A splash pinta na hora e a
  // inicializacao corre atras dela, sem segurar o primeiro quadro.
  bool _filhoMontado = false;
  bool _primeiroQuadro = false;
  bool _saidaPendente = false;
  Timer? _timerSaida;
  Timer? _timerFim;

  late final AnimationController _entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final AnimationController _ambiente = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  );
  late final AnimationController _saida = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  Animation<double> _trecho(
    double inicio,
    double fim, [
    Curve curva = Curves.easeOutCubic,
  ]) {
    return CurvedAnimation(
      parent: _entrada,
      curve: Interval(inicio, fim, curve: curva),
    );
  }

  late final Animation<double> _fundo = _trecho(0, .72);
  late final Animation<double> _logo = _trecho(
    .04,
    .46,
    const Cubic(.16, 1, .3, 1),
  );
  late final Animation<double> _anel = _trecho(.12, .62);
  late final Animation<double> _brilho = _trecho(
    .34,
    .72,
    Curves.easeInOutCubic,
  );
  late final Animation<double> _titulo = _trecho(.34, .66);
  late final Animation<double> _subtitulo = _trecho(.52, .78);
  late final Animation<double> _citacao = _trecho(.64, .92);
  late final Animation<double> _progresso = _trecho(
    .18,
    .96,
    Curves.easeInOutCubic,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_configurado) return;
    _configurado = true;
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    // Splash restaurada em toda largura, ordem de Mason em
    // 2026-12-21 depois do preview cinza: desktop, celular web,
    // Android e iOS veem a mesma splash aprovada, sem pulo por
    // breakpoint. Isto substitui a fase 3 que escondia a splash
    // no desktop e encurtava a do celular web.

    // Sem precacheImage aqui: ele decodificava fundo e logo no
    // tamanho cheio, alem da decodificacao reduzida do Image.asset
    // da propria splash. Duas decodificacoes disputavam o primeiro
    // quadro. O Image.asset ja carrega com cacheWidth e reserva.

    // Animacao e timer so comecam depois do primeiro quadro
    // pintado. Antes comecavam aqui, antes da pintura: no debug
    // o primeiro quadro demora segundos montando a tela de baixo
    // e, quando a splash finalmente pintava, o tempo ja tinha
    // vencido e ela saia sem ninguem ver, erro visto por Mason
    // no Galaxy em 2026-12-23. Splash visivel por inteiro a
    // partir do primeiro quadro, em qualquer velocidade.
    if (!InicializacaoEstudos.concluida) {
      unawaited(InicializacaoEstudos.pronta.then((_) => _talvezMontarFilho()));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _saindo) return;
      // Splash ja pintou: agora a tela de baixo pode montar atras
      // dela, sem segurar o primeiro quadro nem a logo redonda,
      // assim que a inicializacao concluir.
      _primeiroQuadro = true;
      _talvezMontarFilho();
      if (_reduzirMovimento) {
        _entrada.value = 1;
        _ambiente.value = .5;
        _saida.duration = const Duration(milliseconds: 300);
        _timerSaida = Timer(const Duration(milliseconds: 2700), _pedirSaida);
        return;
      }
      _entrada.forward();
      _ambiente.repeat();
      _timerSaida = Timer(const Duration(milliseconds: 2400), _pedirSaida);
    });
  }

  /// Monta a tela de baixo quando o primeiro quadro ja pintou e a
  /// inicializacao concluiu. Se o tempo da splash ja venceu, a
  /// saida comeca no quadro seguinte a montagem, para a revelacao
  /// nunca mostrar o vazio atras da splash.
  void _talvezMontarFilho() {
    if (!mounted ||
        _filhoMontado ||
        !_primeiroQuadro ||
        !InicializacaoEstudos.concluida) {
      return;
    }
    setState(() => _filhoMontado = true);
    if (_saidaPendente) {
      _saidaPendente = false;
      // O tempo da splash ja venceu esperando a inicializacao:
      // a saida encurta para nao somar 600 ms cheios alem do
      // atraso. No caminho normal a saida segue os 600 ms.
      _saida.duration = const Duration(milliseconds: 350);
      WidgetsBinding.instance.addPostFrameCallback((_) => _comecarSaida());
    }
  }

  /// Tempo da splash vencido: sai na hora se a tela de baixo ja
  /// montou, senao espera a inicializacao sem revelar vazio.
  void _pedirSaida() {
    if (!mounted || _saindo) return;
    if (_filhoMontado) {
      _comecarSaida();
    } else {
      _saidaPendente = true;
    }
  }

  void _comecarSaida() {
    if (!mounted || _saindo) return;
    setState(() => _saindo = true);
    _saida.forward();
    _timerFim = Timer(_saida.duration!, () {
      if (!mounted) return;
      // Janela oculta ou ticker pausado: o timer vence antes
      // da animacao de saida e a tela de baixo nao pode ficar
      // presa em opacidade parcial ou zero.
      _saida.value = 1;
      setState(() => _mostrando = false);
      _ambiente.stop();
    });
  }

  @override
  void dispose() {
    _timerSaida?.cancel();
    _timerFim?.cancel();
    _entrada.dispose();
    _ambiente.dispose();
    _saida.dispose();
    super.dispose();
  }

  Widget _sobe(Animation<double> animacao, double dy, Widget child) {
    return AnimatedBuilder(
      animation: animacao,
      child: child,
      builder: (context, child) => Opacity(
        opacity: animacao.value.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, dy * (1 - animacao.value)),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tamanho = MediaQuery.sizeOf(context);
    final grande = tamanho.width >= 640;
    final compacto = tamanho.height < 560 || tamanho.width < 360;
    final logoLado = grande ? 176.0 : (compacto ? 118.0 : 148.0);
    final larguraConteudo = math.min(
      540.0,
      math.max(260.0, tamanho.width - 40),
    );
    final cacheFundo = (tamanho.width * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(480, 1600);
    final cacheLogo = (logoLado * MediaQuery.devicePixelRatioOf(context) * 2)
        .round()
        .clamp(240, 720);

    return Stack(
      children: [
        // Login ou Início monta depois do primeiro quadro, embaixo da
        // splash, sem toque nem semântica enquanto ela cobre. Na
        // saída, volta a receber.
        ExcludeSemantics(
          excluding: _mostrando && !_saindo,
          child: IgnorePointer(
            ignoring: _mostrando && !_saindo,
            // Atras da splash, zero animacao e zero autoavanco,
            // igual atras de folha, regra 421: carrossel, brilho
            // e cena do Inicio so comecam quando a saida revela
            // a tela, sem gastar quadro escondido por 3 segundos
            // nem chegar no meio da etapa do maestro.
            child: TickerMode(
              enabled: !_mostrando || _saindo,
              child: AnimatedBuilder(
              animation: _saida,
              child: _filhoMontado
                  ? widget.child
                  : const SizedBox.expand(key: Key('splash-aguardando-filho')),
              builder: (context, child) {
                final t = _reduzirMovimento
                    ? (_saindo ? 1.0 : 0.0)
                    : Curves.easeOutCubic.transform(_saida.value);
                return Opacity(
                  key: const Key('splash-transicao-entrada'),
                  opacity: (!_mostrando || _reduzirMovimento) ? 1 : t,
                  child: Transform.translate(
                    offset: Offset(0, 14 * (1 - t)),
                    child: Transform.scale(
                      scale: .985 + .015 * t,
                      child: child,
                    ),
                  ),
                );
              },
              ),
            ),
          ),
        ),
        if (_mostrando)
          IgnorePointer(
            ignoring: _saindo,
            child: AnimatedBuilder(
              animation: _saida,
              builder: (context, child) {
                final t = Curves.easeInOutCubic.transform(_saida.value);
                return Opacity(
                  opacity: 1 - t,
                  child: Transform.translate(
                    offset: Offset(0, -12 * t),
                    child: Transform.scale(scale: 1 + .035 * t, child: child),
                  ),
                );
              },
              child: Material(
                type: MaterialType.transparency,
                child: Semantics(
                  label: 'Estudos Jurídicos, uso profissional',
                  child: Container(
                    color: const Color(0xFF07090D),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: AnimatedBuilder(
                            animation: _fundo,
                            builder: (context, child) {
                              final t = _fundo.value;
                              return Opacity(
                                opacity: .58 + .22 * t,
                                child: Transform.translate(
                                  offset: Offset(0, 18 * (1 - t)),
                                  child: Transform.scale(
                                    scale: 1.14 - .11 * t,
                                    child: child,
                                  ),
                                ),
                              );
                            },
                            child: Image.asset(
                              _fundoAsset,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              cacheWidth: cacheFundo,
                              errorBuilder: (context, error, stack) =>
                                  const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0xFF12312B),
                                          Color(0xFF101827),
                                          Color(0xFF07090D),
                                        ],
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                        ),
                        const Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x26000000),
                                  Color(0x59000000),
                                  Color(0xF207090D),
                                ],
                                stops: [0, .48, 1],
                              ),
                            ),
                          ),
                        ),
                        const Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: Alignment(0, -.18),
                                radius: 1.15,
                                colors: [Colors.transparent, Color(0xCC000000)],
                                stops: [.28, .92],
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          // Particulas isoladas: repintar a grade e
                          // as brasas nao repinta fundo, logo e
                          // titulo junto a cada quadro.
                          child: RepaintBoundary(
                            child: AnimatedBuilder(
                            animation: Listenable.merge([_entrada, _ambiente]),
                            builder: (context, child) => CustomPaint(
                              key: const Key('splash-particulas-douradas'),
                              painter: _ParticulasSplash(
                                entrada: _entrada.value,
                                ambiente: _reduzirMovimento
                                    ? .5
                                    : _ambiente.value,
                                parado: _reduzirMovimento,
                              ),
                            ),
                            ),
                          ),
                        ),
                        SafeArea(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 16,
                              ),
                              // A coluna inteira encolhe só para caber:
                              // tela baixa, paisagem e fonte ampliada
                              // nunca estouram a splash.
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: SizedBox(
                                  width: larguraConteudo,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _logoImpactante(logoLado, cacheLogo),
                                      SizedBox(height: compacto ? 14 : 22),
                                      _sobe(
                                        _titulo,
                                        14,
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            'Estudos Jurídicos',
                                            key: const Key('splash-nome'),
                                            maxLines: 1,
                                            style: TextStyle(
                                              fontFamily: 'PlayfairDisplay',
                                              fontStyle: FontStyle.italic,
                                              fontSize: grande ? 38 : 31,
                                              height: 1.08,
                                              fontWeight: FontWeight.w400,
                                              color: Colors.white,
                                              shadows: const [
                                                Shadow(
                                                  color: Color(0xF2000000),
                                                  blurRadius: 10,
                                                  offset: Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 7),
                                      _sobe(
                                        _subtitulo,
                                        9,
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            'USO PROFISSIONAL',
                                            key: const Key(
                                              'splash-uso-profissional',
                                            ),
                                            maxLines: 1,
                                            style: TextStyle(
                                              fontSize: grande ? 12 : 11,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: grande ? 3.5 : 3.1,
                                              color: Colors.white.withValues(
                                                alpha: .96,
                                              ),
                                              shadows: const [
                                                Shadow(
                                                  color: Color(0xF2000000),
                                                  blurRadius: 6,
                                                  offset: Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 13),
                                      AnimatedBuilder(
                                        animation: _subtitulo,
                                        builder: (context, child) => Container(
                                          key: const Key('splash-fio-dourado'),
                                          width:
                                              (grande ? 104 : 84) *
                                              _subtitulo.value,
                                          height: 1.4,
                                          decoration: const BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Colors.transparent,
                                                _dourado,
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: compacto ? 12 : 17),
                                      _sobe(
                                        _citacao,
                                        10,
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 2,
                                              height: 32,
                                              decoration: BoxDecoration(
                                                color: _dourado.withValues(
                                                  alpha: .75,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Flexible(
                                              child: Text(
                                                'Domine as leis,\nimponha respeito.',
                                                style: TextStyle(
                                                  fontFamily: 'PlayfairDisplay',
                                                  fontStyle: FontStyle.italic,
                                                  fontSize: grande ? 14 : 13,
                                                  height: 1.25,
                                                  color: Colors.white
                                                      .withValues(alpha: .92),
                                                  shadows: const [
                                                    Shadow(
                                                      color: Color(0xF2000000),
                                                      blurRadius: 5,
                                                      offset: Offset(0, 2),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(height: compacto ? 20 : 30),
                                      _barraProgresso(grande),
                                    ],
                                  ),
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
            ),
          ),
      ],
    );
  }

  Widget _logoImpactante(double lado, int cacheLogo) {
    return AnimatedBuilder(
      animation: Listenable.merge([_logo, _anel, _brilho, _ambiente]),
      builder: (context, child) {
        final t = _logo.value;
        // Nasce menor, passa um pouco do tamanho e assenta em 1.
        final escala = t < .78
            ? .68 + .38 * Curves.easeOutCubic.transform(t / .78)
            : 1.06 - .06 * Curves.easeOutCubic.transform((t - .78) / .22);
        final giro = _reduzirMovimento ? 0.0 : -.035 * (1 - t);
        return Opacity(
          opacity: t.clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, 22 * (1 - t)),
            child: Transform.rotate(
              angle: giro,
              child: Transform.scale(scale: escala, child: child),
            ),
          ),
        );
      },
      child: SizedBox(
        width: lado * 1.34,
        height: lado * 1.34,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: Listenable.merge([_anel, _ambiente]),
              builder: (context, child) {
                final pulso = _reduzirMovimento
                    ? .5
                    : .5 + .5 * math.sin(_ambiente.value * math.pi * 2);
                return Transform.scale(
                  scale: .92 + .12 * _anel.value + .025 * pulso,
                  child: Opacity(
                    opacity: (.16 + .2 * pulso) * _anel.value,
                    child: Container(
                      width: lado * 1.18,
                      height: lado * 1.18,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [Color(0x59F59E0B), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: Listenable.merge([_anel, _ambiente]),
                builder: (context, child) => CustomPaint(
                  key: const Key('splash-anel-dourado'),
                  size: Size.square(lado * 1.28),
                  painter: _AnelSplash(
                    progresso: _anel.value,
                    giro: _reduzirMovimento ? 0 : _ambiente.value,
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _brilho,
              builder: (context, child) {
                if (_reduzirMovimento) return child!;
                final x = -1.4 + 2.8 * _brilho.value;
                return ShaderMask(
                  blendMode: BlendMode.srcATop,
                  shaderCallback: (rect) => LinearGradient(
                    begin: Alignment(x - .45, -1),
                    end: Alignment(x + .45, 1),
                    colors: const [
                      Colors.transparent,
                      Color(0x00FFFFFF),
                      // Brilho leve so sobre a logo, sem clarear
                      // o quadrado da imagem nem lavar o desenho.
                      Color(0x47FFF3C4),
                      Color(0x00FFFFFF),
                      Colors.transparent,
                    ],
                    stops: const [0, .38, .5, .62, 1],
                  ).createShader(rect),
                  child: child,
                );
              },
              child: Image.asset(
                _logoAsset,
                key: const Key('splash-logo-themis'),
                width: lado,
                height: lado,
                fit: BoxFit.contain,
                cacheWidth: cacheLogo,
                errorBuilder: (context, error, stack) => Container(
                  width: lado,
                  height: lado,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF14231F),
                    border: Border.all(color: _dourado, width: 1.4),
                  ),
                  child: Icon(Icons.balance, size: lado * .52, color: _dourado),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barraProgresso(bool grande) {
    return AnimatedBuilder(
      animation: _progresso,
      builder: (context, child) {
        final t = _progresso.value.clamp(0, 1).toDouble();
        return Opacity(
          opacity: _titulo.value.clamp(0, 1),
          child: SizedBox(
            width: grande ? 188 : 152,
            height: 12,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 2.4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: t,
                  child: Container(
                    height: 2.4,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFD97706),
                          _dourado,
                          Color(0xFFFDE68A),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: const [
                        BoxShadow(color: Color(0x66F59E0B), blurRadius: 8),
                      ],
                    ),
                  ),
                ),
                if (t > .02 && t < .995)
                  Align(
                    alignment: Alignment(-1 + 2 * t, 0),
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFFFF3C4),
                        boxShadow: [
                          BoxShadow(
                            color: _ambar,
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AnelSplash extends CustomPainter {
  const _AnelSplash({required this.progresso, required this.giro});

  final double progresso;
  final double giro;

  @override
  void paint(Canvas canvas, Size size) {
    if (progresso <= 0) return;
    final centro = size.center(Offset.zero);
    final raio = size.shortestSide / 2 - 3;
    final retangulo = Rect.fromCircle(center: centro, radius: raio);

    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFFBBF24).withValues(alpha: .14 * progresso);
    canvas.drawCircle(centro, raio, base);

    final arco = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        colors: [
          Colors.transparent,
          Color(0xFFF59E0B),
          Color(0xFFFFF3C4),
          Colors.transparent,
        ],
        stops: [0, .42, .72, 1],
      ).createShader(retangulo);
    canvas.save();
    canvas.translate(centro.dx, centro.dy);
    canvas.rotate(-math.pi / 2 + giro * math.pi * 2);
    canvas.translate(-centro.dx, -centro.dy);
    canvas.drawArc(retangulo, 0, math.pi * 2 * progresso, false, arco);
    canvas.restore();

    // Ponto luminoso na ponta do arco.
    final angulo = -math.pi / 2 + giro * math.pi * 2 + math.pi * 2 * progresso;
    final ponta = Offset(
      centro.dx + math.cos(angulo) * raio,
      centro.dy + math.sin(angulo) * raio,
    );
    canvas.drawCircle(
      ponta,
      3.2,
      Paint()..color = const Color(0xFFFFF3C4).withValues(alpha: progresso),
    );
    canvas.drawCircle(
      ponta,
      8,
      Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: .22 * progresso),
    );
  }

  @override
  bool shouldRepaint(covariant _AnelSplash oldDelegate) =>
      oldDelegate.progresso != progresso || oldDelegate.giro != giro;
}

class _ParticulasSplash extends CustomPainter {
  const _ParticulasSplash({
    required this.entrada,
    required this.ambiente,
    required this.parado,
  });

  final double entrada;
  final double ambiente;
  final bool parado;

  @override
  void paint(Canvas canvas, Size size) {
    // Grade de pontos discreta do desenho original.
    final ponto = Paint()..color = Colors.white.withValues(alpha: .045);
    for (double x = 0; x < size.width; x += 24) {
      for (double y = 0; y < size.height; y += 24) {
        canvas.drawCircle(Offset(x, y), 1, ponto);
      }
    }

    // Partículas douradas determinísticas: sobem e cintilam sem sorteio
    // a cada quadro, então a animação é estável e barata.
    const total = 42;
    for (var i = 0; i < total; i++) {
      final semente = (i * 37 % 101) / 101;
      final sementeY = (i * 53 % 103) / 103;
      final velocidade = .35 + (i % 7) * .09;
      final subida = parado ? 0.0 : (ambiente * velocidade + sementeY) % 1;
      final x =
          size.width * (.06 + .88 * semente) +
          math.sin((ambiente * 2 + semente * 6) * math.pi) * 7;
      final y = size.height * (1.04 - 1.12 * subida);
      final cintila = parado
          ? .45
          : .35 +
                .65 *
                    (.5 +
                        .5 *
                            math.sin(
                              (ambiente * 3 + semente * 8) * math.pi * 2,
                            ));
      final alpha = (.08 + .5 * cintila) * entrada.clamp(0, 1);
      final raio = .8 + (i % 4) * .55;
      canvas.drawCircle(
        Offset(x, y),
        raio,
        Paint()..color = const Color(0xFFFBBF24).withValues(alpha: alpha),
      );
      if (i % 9 == 0) {
        canvas.drawCircle(
          Offset(x, y),
          raio * 3.4,
          Paint()
            ..color = const Color(0xFFF59E0B).withValues(alpha: alpha * .16),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ParticulasSplash oldDelegate) =>
      oldDelegate.entrada != entrada ||
      oldDelegate.ambiente != ambiente ||
      oldDelegate.parado != parado;
}
