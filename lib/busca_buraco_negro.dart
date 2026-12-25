import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'design_vacatio.dart' show SomenteVisivelEstudos;
import 'rolagem_fluida.dart' show MarcaBarraFlutuanteEstudos;

/// Buraco negro da busca convertido do SearchBlackHoleVortex real:
/// disco de acrecao inclinado estilo Interestelar girando em 11s, halo
/// de lente gravitacional em 22s no sentido contrario, anel de pulso
/// em 3,6s, 20 particulas e 8 icones juridicos sugados em espiral,
/// 18 estrelas piscando e visor central com cursor.
class BuracoNegroBuscaVacatio extends StatefulWidget {
  const BuracoNegroBuscaVacatio({
    super.key,
    this.valor = '',
    this.mostrarVisor = false,
    this.compacto = false,
  });

  final String valor;
  final bool mostrarVisor;
  final bool compacto;

  @override
  State<BuracoNegroBuscaVacatio> createState() =>
      _BuracoNegroBuscaVacatioState();
}

class _BuracoNegroBuscaVacatioState extends State<BuracoNegroBuscaVacatio>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 22),
  );
  // Nasce parado: so liga com o aviso do SomenteVisivel,
  // nunca repetindo abaixo da dobra antes da conferencia.
  bool _naTela = false;
  bool _tickerAtivo = true;
  bool _reduzirMovimento = false;

  void _sincronizar([bool? visivel]) {
    if (visivel != null) _naTela = visivel;
    if (!_naTela ||
        _reduzirMovimento || !_tickerAtivo) {
      _c.stop();
      if (_c.value == 0) _c.value = .08;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerAtivo = TickerMode.valuesOf(context).enabled;
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    _sincronizar();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final horizonte = widget.compacto ? 104.0 : 138.0;
    final valor = widget.valor.trim();
    return SomenteVisivelEstudos(
      aoMudar: _sincronizar,
      child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Stack(
        fit: StackFit.expand,
        children: [
          // Tem o que pesquisar: libera a barra flutuante de
          // voltar e pesquisar ao rolar, regra de Mason.
          const MarcaBarraFlutuanteEstudos.buscaOuPainelImagem(),
          RepaintBoundary(
            child: CustomPaint(
              painter: _PintorVortice(_c.value * 22, widget.compacto),
            ),
          ),
          if (widget.mostrarVisor)
            Center(
              child: SizedBox(
                width: horizonte,
                height: horizonte,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      valor.isEmpty ? 'ART.' : 'ARTIGO',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2.4,
                        color: Colors.white.withValues(alpha: .45),
                      ),
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      height: 40,
                      // Fonte ampliada da pessoa nao pode estourar
                      // o horizonte fixo: 121 a 38 com escala 1,3
                      // passa de 104 por 0,28 px (build 165).
                      // Encolher so o visor, nunca cortar digito.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (valor.isNotEmpty)
                            Text(
                              valor,
                              style: TextStyle(
                                fontSize: valor.length >= 5
                                    ? 24
                                    : valor.length >= 4
                                        ? 30
                                        : 38,
                                fontWeight: FontWeight.w400,
                                height: 1,
                                color: Colors.white,
                              ),
                            ),
                          const SizedBox(width: 2),
                          _CursorPiscando(segundos: _c.value * 22),
                        ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

class _CursorPiscando extends StatelessWidget {
  const _CursorPiscando({required this.segundos});
  final double segundos;

  @override
  Widget build(BuildContext context) {
    final visivel = (segundos % 1) < .5;
    return Visibility(
      visible: visivel,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: Container(
        width: 3,
        height: 32,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1D0),
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(color: Color(0xE6FF9E44), blurRadius: 12),
          ],
        ),
      ),
    );
  }
}

class _PintorVortice extends CustomPainter {
  _PintorVortice(this.segundos, this.compacto);

  final double segundos;
  final bool compacto;

  static const _base = Color(0xFFE61942);
  static const _quente = Color(0xFFFF9E44);
  static const _brilho = Color(0xFFFFF1D0);
  static const _icones = [
    Icons.balance,
    Icons.gavel,
    Icons.description_outlined,
    Icons.account_balance,
  ];

  double _fracao(double duracao, double atraso) =>
      ((segundos + atraso) % duracao) / duracao;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFF050507));
    final centro = Offset(size.width / 2, size.height / 2);

    for (var i = 0; i < 18; i++) {
      final esquerda = ((i * 59 + 7) % 94) + 3;
      final topo = ((i * 37 + 11) % 88) + 6;
      final tamanho = 1.2 + (i % 3) * .5;
      final duracao = 2.8 + (i % 4) * .8;
      final f = _fracao(duracao, (i % 6) * .45);
      final opacidade = .2 + .65 * (0.5 - 0.5 * math.cos(f * 2 * math.pi));
      canvas.drawCircle(
        Offset(size.width * esquerda / 100, size.height * topo / 100),
        tamanho / 2,
        Paint()..color = Colors.white.withValues(alpha: opacidade),
      );
    }

    final ambiente = Rect.fromCenter(
      center: centro,
      width: size.width * 1.15,
      height: size.height * .95,
    );
    canvas.drawOval(
      ambiente,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _quente.withValues(alpha: compacto ? .18 : .32),
            _base.withValues(alpha: compacto ? .15 : .28),
            const Color(0xFF570A18).withValues(alpha: .16),
            Colors.transparent,
          ],
          stops: const [0, .34, .58, .78],
        ).createShader(ambiente),
    );

    final disco = compacto ? 260.0 : 340.0;
    final escala = compacto ? .86 : 1.0;
    final raioDisco = disco / 2 * escala;
    final horizonte = (compacto ? 104.0 : 138.0) * escala;
    final halo = (compacto ? 156.0 : 204.0) * escala;

    for (var i = 0; i < 20; i++) {
      final angulo = (i * 18 + (i % 3) * 7) * math.pi / 180;
      final raio = 148 + (i % 4) * 28;
      final sx = math.cos(angulo) * raio * escala;
      final sy = math.sin(angulo) * raio * .82 * escala;
      final duracao = 2.8 + (i % 5) * .55;
      final f = _fracao(duracao, (i * .27) % 3.2);
      final queda = Curves.easeIn.transform(f);
      final posicao = centro + Offset(sx, sy) * (1 - queda);
      final opacidade = f < .18
          ? f / .18 * .95
          : f > .82
              ? (1 - f) / .18 * .85
              : .9;
      final tamanho = (2.5 + (i % 3) * 1.4) * (1.1 - .98 * queda);
      canvas.drawCircle(
        posicao,
        math.max(tamanho / 2, .4),
        Paint()
          ..color = (i % 3 == 0 ? _brilho : _quente)
              .withValues(alpha: opacidade.clamp(0, 1)),
      );
    }

    if (!compacto) {
      for (var i = 0; i < 8; i++) {
        final angulo = (i * 45 + 22) * math.pi / 180;
        final raio = 162 + (i % 2) * 26;
        final sx = math.cos(angulo) * raio;
        final sy = math.sin(angulo) * raio * .78;
        final duracao = 4.4 + (i % 3) * .85;
        final f = _fracao(duracao, i * .55);
        final queda = Curves.easeIn.transform(f);
        final posicao = centro + Offset(sx, sy) * (1 - queda);
        final opacidade = f < .18
            ? f / .18 * .95
            : f > .82
                ? (1 - f) / .18 * .85
                : .9;
        final tamanho = (14 + (i % 2) * 3) * (1.1 - .98 * queda);
        if (tamanho < 2) continue;
        final icone = _icones[i % _icones.length];
        final texto = TextPainter(
          text: TextSpan(
            text: String.fromCharCode(icone.codePoint),
            style: TextStyle(
              fontSize: tamanho,
              fontFamily: icone.fontFamily,
              package: icone.fontPackage,
              color: (i % 2 == 0 ? _brilho : _quente)
                  .withValues(alpha: opacidade.clamp(0, 1)),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        canvas.save();
        canvas.translate(posicao.dx, posicao.dy);
        canvas.rotate((i % 2 == 0 ? 120 : -120) * queda * math.pi / 180);
        texto.paint(canvas, Offset(-texto.width / 2, -texto.height / 2));
        canvas.restore();
      }
    }

    _disco(canvas, centro, raioDisco, traseiro: true);

    final giroHalo = -segundos / 22 * 2 * math.pi;
    final retHalo = Rect.fromCircle(center: centro, radius: halo / 2);
    canvas.drawCircle(
      centro,
      halo / 2 * .685,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = halo * .09
        ..shader = SweepGradient(
          colors: [
            _brilho.withValues(alpha: .85),
            _base.withValues(alpha: .5),
            _quente.withValues(alpha: .85),
            _base.withValues(alpha: .45),
            _brilho.withValues(alpha: .85),
          ],
          transform: GradientRotation(giroHalo + math.pi / 2),
        ).createShader(retHalo),
    );

    final pulso = _fracao(3.6, 0);
    final escalaPulso = .97 + .07 * (0.5 - 0.5 * math.cos(pulso * 2 * math.pi));
    final opPulso = .72 + .28 * (0.5 - 0.5 * math.cos(pulso * 2 * math.pi));
    canvas.drawCircle(
      centro,
      (horizonte + 24 * escala) / 2 * .68 * escalaPulso,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14 * escala
        ..color = _quente.withValues(alpha: .30 * opPulso),
    );

    canvas.drawCircle(
      centro,
      horizonte / 2 + 8,
      Paint()
        ..color = _base.withValues(alpha: .42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 32),
    );
    canvas.drawCircle(
      centro,
      horizonte / 2 + 3,
      Paint()
        ..color = _quente.withValues(alpha: .65)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawCircle(centro, horizonte / 2, Paint()..color = Colors.black);
    canvas.drawCircle(
      centro,
      horizonte / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _brilho.withValues(alpha: .92),
    );

    _disco(canvas, centro, raioDisco, traseiro: false);
  }

  void _disco(Canvas canvas, Offset centro, double raio,
      {required bool traseiro}) {
    canvas.save();
    final corte = traseiro
        ? Rect.fromLTRB(centro.dx - raio - 20, centro.dy - raio - 20,
            centro.dx + raio + 20, centro.dy + raio * .04)
        : Rect.fromLTRB(centro.dx - raio - 20, centro.dy,
            centro.dx + raio + 20, centro.dy + raio + 20);
    canvas.clipRect(corte);
    canvas.translate(centro.dx, centro.dy);
    canvas.rotate(-6 * math.pi / 180);
    canvas.scale(1, math.cos(75 * math.pi / 180));
    final ret = Rect.fromCircle(center: Offset.zero, radius: raio);
    final giro = segundos / 11 * 2 * math.pi;
    canvas.drawCircle(
      Offset.zero,
      raio * .495,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = raio * .31
        ..shader = SweepGradient(
          colors: [
            _brilho.withValues(alpha: .96),
            _quente.withValues(alpha: .92),
            _base.withValues(alpha: .72),
            Colors.transparent,
            _quente.withValues(alpha: .78),
            _brilho.withValues(alpha: .94),
            Colors.transparent,
          ],
          stops: const [0, .11, .28, .49, .68, .82, 1],
          transform: GradientRotation(giro),
        ).createShader(ret),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PintorVortice old) =>
      old.segundos != segundos || old.compacto != compacto;
}
