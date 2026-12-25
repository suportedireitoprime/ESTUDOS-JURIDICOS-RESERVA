import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const _vermelhoProfessor = Color(0xFFE61942);

/// Personagem 2D compartilhado do Professor.
///
/// O mesmo desenho aparece na tela do Professor e no card grande do
/// Início, de toga. Sem mãos nem braços levantados. O corpo respira e balança
/// com suavidade, os olhos piscam e mudam o olhar. Se o sistema pede redução de movimento,
/// fica numa pose natural e parada.
class PersonagemProfessor2D extends StatefulWidget {
  const PersonagemProfessor2D({
    super.key,
    required this.falando,
    required this.ouvindo,
    required this.tamanho,
    this.animar = true,
  });

  final bool falando;
  final bool ouvindo;
  final double tamanho;
  final bool animar;

  @override
  State<PersonagemProfessor2D> createState() => _PersonagemProfessor2DState();
}

class _PersonagemProfessor2DState extends State<PersonagemProfessor2D>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5200),
  );

  bool _movimentoLigado(BuildContext context) =>
      widget.animar &&
      TickerMode.valuesOf(context).enabled &&
      !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_movimentoLigado(context)) {
      if (!_controle.isAnimating) _controle.repeat();
    } else {
      _controle.stop();
    }
  }

  @override
  void didUpdateWidget(PersonagemProfessor2D oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_movimentoLigado(context)) {
      if (!_controle.isAnimating) _controle.repeat();
    } else {
      _controle.stop();
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animando = _movimentoLigado(context);
    final tamanho = math.max(0.0, widget.tamanho);
    return Semantics(
      image: true,
      label: widget.falando
          ? 'Professor Jurídico de toga, falando'
          : widget.ouvindo
              ? 'Professor Jurídico de toga, ouvindo'
              : 'Professor Jurídico de toga',
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controle,
            builder: (_, __) {
              final fase = animando ? _controle.value * math.pi * 2 : 0.0;
              return Transform.translate(
                offset: Offset(
                  math.cos(fase) * tamanho * .008,
                  math.sin(fase) * tamanho * .014,
                ),
                child: Transform.scale(
                  scale: 1 + math.sin(fase + .7) * .008,
                  alignment: Alignment.bottomCenter,
                  child: CustomPaint(
                    size: Size(tamanho, tamanho * 1.14),
                    painter: _PintorProfessor2D(
                // O corpo e fixo e so os olhos se movem, entao o tempo
                // anda em passos de 1/250 do ciclo, perto de 48 quadros
                // por segundo: a piscada continua suave e o desenho
                // inteiro, com os blurs, nao repinta a 60 ou 120 Hz.
                // Pose de descanso expressiva quando o movimento para.
                t: animando
                    ? (_controle.value * 250).floor() / 250
                    : .16,
                      falando: widget.falando,
                      ouvindo: widget.ouvindo,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PintorProfessor2D extends CustomPainter {
  _PintorProfessor2D({
    required this.t,
    required this.falando,
    required this.ouvindo,
  });

  final double t;
  final bool falando;
  final bool ouvindo;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Pose fixa por decisão do Mason: só os olhos se movem.

    // Sombra macia no chão e halo discreto atrás do personagem.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * .50, h * .975),
        width: w * .72,
        height: h * .075,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: .28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawCircle(
      Offset(w * .50, h * .43),
      w * .43,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: .16),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(
          center: Offset(w * .50, h * .43),
          radius: w * .43,
        )),
    );

    canvas.save();


    _desenharTronco(canvas, size);
    _desenharLivro(canvas, size);

    _desenharCabeca(canvas, size, Offset(w * .50, h * .345));

    canvas.restore();
  }

  void _desenharTronco(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Pescoço com sombra do queixo.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * .50, h * .545),
          width: w * .155,
          height: h * .135,
        ),
        Radius.circular(w * .035),
      ),
      Paint()..color = const Color(0xFFE4A97E),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * .50, h * .515),
        width: w * .17,
        height: h * .055,
      ),
      Paint()..color = const Color(0xFFC98258).withValues(alpha: .55),
    );

    final tronco = Path()
      ..moveTo(w * .205, h * 1.02)
      ..cubicTo(w * .215, h * .78, w * .255, h * .63, w * .375, h * .565)
      ..quadraticBezierTo(w * .50, h * .525, w * .625, h * .565)
      ..cubicTo(w * .745, h * .63, w * .785, h * .78, w * .795, h * 1.02)
      ..close();
    canvas.drawPath(
      tronco.shift(Offset(w * .018, h * .014)),
      Paint()
        ..color = Colors.black.withValues(alpha: .22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      tronco,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A2A31), Color(0xFF15151A), Color(0xFF08080B)],
          stops: [0, .55, 1],
        ).createShader(Offset.zero & size),
    );

    // Camisa, gola e sombra central.
    final camisa = Path()
      ..moveTo(w * .405, h * .555)
      ..lineTo(w * .595, h * .555)
      ..lineTo(w * .545, h * .845)
      ..lineTo(w * .455, h * .845)
      ..close();
    canvas.drawPath(
      camisa,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFE7ECF3)],
        ).createShader(Offset.zero & size),
    );
    for (final y in const [.68, .755, .83]) {
      canvas.drawCircle(
        Offset(w * .50, h * y),
        w * .009,
        Paint()..color = const Color(0xFFB8C2D1),
      );
    }

    // Lapelas com dobra, brilho e contorno.
    for (final lado in const [-1.0, 1.0]) {
      final lapela = Path()
        ..moveTo(w * (.50 + lado * .095), h * .555)
        ..lineTo(w * (.50 + lado * .205), h * .605)
        ..lineTo(w * (.50 + lado * .105), h * .735)
        ..lineTo(w * (.50 + lado * .045), h * .845)
        ..lineTo(w * (.50 + lado * .055), h * .64)
        ..close();
      canvas.drawPath(
        lapela,
        Paint()
          ..shader = LinearGradient(
            begin: lado < 0 ? Alignment.topRight : Alignment.topLeft,
            end: lado < 0 ? Alignment.bottomLeft : Alignment.bottomRight,
            colors: const [Color(0xFF3A465C), Color(0xFF151D2A)],
          ).createShader(Offset.zero & size),
      );
      canvas.drawPath(
        lapela,
        Paint()
          ..color = Colors.white.withValues(alpha: .10)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .006,
      );
    }

    // Gravata com nó, listras diagonais e ponta.
    final gravata = Path()
      ..moveTo(w * .472, h * .575)
      ..lineTo(w * .528, h * .575)
      ..lineTo(w * .518, h * .795)
      ..lineTo(w * .50, h * .855)
      ..lineTo(w * .482, h * .795)
      ..close();
    canvas.save();
    canvas.clipPath(gravata);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF43F5E), _vermelhoProfessor, Color(0xFF991B3A)],
        ).createShader(Offset.zero & size),
    );
    for (var i = 0; i < 5; i++) {
      final y = h * (.60 + i * .055);
      canvas.drawLine(
        Offset(w * .455, y),
        Offset(w * .545, y - h * .035),
        Paint()
          ..color = Colors.white.withValues(alpha: .22)
          ..strokeWidth = w * .012,
      );
    }
    canvas.restore();
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * .50, h * .572),
          width: w * .072,
          height: h * .052,
        ),
        Radius.circular(w * .012),
      ),
      Paint()..color = const Color(0xFFBE123C),
    );

    // Lenço no bolso, botão do paletó e costura discreta.
    final lenco = Path()
      ..moveTo(w * .625, h * .705)
      ..lineTo(w * .675, h * .665)
      ..lineTo(w * .695, h * .705)
      ..lineTo(w * .72, h * .675)
      ..lineTo(w * .725, h * .72)
      ..lineTo(w * .625, h * .72)
      ..close();
    canvas.drawPath(lenco, Paint()..color = const Color(0xFFFDE68A));
    canvas.drawLine(
      Offset(w * .615, h * .72),
      Offset(w * .735, h * .72),
      Paint()
        ..color = Colors.white.withValues(alpha: .18)
        ..strokeWidth = w * .008,
    );
    canvas.drawCircle(
      Offset(w * .575, h * .865),
      w * .016,
      Paint()..color = const Color(0xFF0B1019),
    );
    canvas.drawCircle(
      Offset(w * .570, h * .860),
      w * .005,
      Paint()..color = Colors.white.withValues(alpha: .35),
    );

    // Toga preta por cima, com gola larga, jabô branco de renda, faixa
    // vermelha discreta, debrum dourado e dobras verticais do tecido.
    final toga = Path()
      ..moveTo(w * .205, h * 1.02)
      ..cubicTo(w * .215, h * .78, w * .255, h * .63, w * .375, h * .565)
      ..quadraticBezierTo(w * .50, h * .525, w * .625, h * .565)
      ..cubicTo(w * .745, h * .63, w * .785, h * .78, w * .795, h * 1.02)
      ..close();
    canvas.drawPath(
      toga,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B2B33), Color(0xFF141419), Color(0xFF070709)],
          stops: [0, .55, 1],
        ).createShader(Offset.zero & size),
    );
    for (final x in const [.285, .345, .655, .715]) {
      canvas.drawLine(
        Offset(w * x, h * .655),
        Offset(w * (x + (x < .5 ? -.025 : .025)), h * 1.0),
        Paint()
          ..color = Colors.white.withValues(alpha: .07)
          ..strokeWidth = w * .010
          ..strokeCap = StrokeCap.round,
      );
    }
    final faixa = Path()
      ..moveTo(w * .625, h * .575)
      ..lineTo(w * .705, h * .625)
      ..lineTo(w * .565, h * .985)
      ..lineTo(w * .505, h * .925)
      ..close();
    canvas.drawPath(
      faixa,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB91C3A), Color(0xFF6D0F26)],
        ).createShader(Offset.zero & size),
    );
    for (final lado in const [-1.0, 1.0]) {
      final gola = Path()
        ..moveTo(w * (.50 + lado * .035), h * .545)
        ..lineTo(w * (.50 + lado * .205), h * .600)
        ..lineTo(w * (.50 + lado * .115), h * .765)
        ..lineTo(w * (.50 + lado * .040), h * .650)
        ..close();
      canvas.drawPath(gola, Paint()..color = const Color(0xFF1D1D24));
      canvas.drawLine(
        Offset(w * (.50 + lado * .040), h * .560),
        Offset(w * (.50 + lado * .105), h * .765),
        Paint()
          ..color = const Color(0xFFD6A94A)
          ..strokeWidth = w * .008
          ..strokeCap = StrokeCap.round,
      );
    }
    // Jabô branco em camadas, como renda da toga.
    for (var i = 0; i < 6; i++) {
      final y = h * (.585 + i * .043);
      final largura = w * (.115 - i * .007);
      for (final lado in const [-1.0, 0.0, 1.0]) {
        canvas.drawCircle(
          Offset(w * .50 + lado * largura * .34, y),
          largura * .34,
          Paint()..color = i.isEven ? Colors.white : const Color(0xFFE8E2D5),
        );
      }
    }
    canvas.drawCircle(
      Offset(w * .50, h * .858),
      w * .020,
      Paint()..color = const Color(0xFFD6A94A),
    );
    canvas.drawCircle(
      Offset(w * .50, h * .858),
      w * .010,
      Paint()..color = const Color(0xFF7C2D12),
    );
  }

  void _desenharLivro(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.save();
    canvas.translate(w * .285, h * .865);
    canvas.rotate(-.10);
    final capa = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w * .31, height: h * .205),
      Radius.circular(w * .025),
    );
    canvas.drawRRect(
      capa.shift(Offset(w * .014, h * .014)),
      Paint()
        ..color = Colors.black.withValues(alpha: .28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawRRect(
      capa,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7C2D3E), Color(0xFF4C1220)],
        ).createShader(Rect.fromCenter(
          center: Offset.zero,
          width: w * .31,
          height: h * .205,
        )),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * .018, 0),
          width: w * .265,
          height: h * .17,
        ),
        Radius.circular(w * .018),
      ),
      Paint()..color = const Color(0xFFFFF7E6),
    );
    for (var i = 0; i < 4; i++) {
      final y = h * (-.052 + i * .034);
      canvas.drawLine(
        Offset(-w * .085, y),
        Offset(w * .115, y),
        Paint()
          ..color = const Color(0xFFB9A98F).withValues(alpha: .65)
          ..strokeWidth = w * .007
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawLine(
      Offset(-w * .125, -h * .09),
      Offset(-w * .125, h * .09),
      Paint()
        ..color = const Color(0xFFF59E0B)
        ..strokeWidth = w * .012,
    );
    canvas.restore();
  }

  void _desenharCabeca(Canvas canvas, Size size, Offset centro) {
    final w = size.width;
    final h = size.height;
    const pele = Color(0xFFF2C29B);
    const peleClara = Color(0xFFF8D2AE);
    const peleSombra = Color(0xFFD99A6C);
    const cabelo = Color(0xFF2B2118);

    // Orelhas com parte interna.
    for (final lado in const [-1.0, 1.0]) {
      final orelha = Offset(centro.dx + lado * w * .225, centro.dy + h * .025);
      canvas.drawOval(
        Rect.fromCenter(center: orelha, width: w * .085, height: h * .115),
        Paint()..color = peleSombra,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: orelha + Offset(-lado * w * .008, 0),
          width: w * .045,
          height: h * .07,
        ),
        Paint()..color = const Color(0xFFC98258),
      );
    }

    // Rosto com gradiente, bochechas e queixo.
    final rosto = Rect.fromCenter(
      center: centro,
      width: w * .475,
      height: h * .49,
    );
    canvas.drawOval(
      rosto.shift(Offset(w * .012, h * .012)),
      Paint()
        ..color = Colors.black.withValues(alpha: .18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawOval(
      rosto,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.45),
          radius: .95,
          colors: [peleClara, pele, peleSombra],
          stops: const [0, .62, 1],
        ).createShader(rosto),
    );
    for (final lado in const [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: centro + Offset(lado * w * .145, h * .105),
          width: w * .105,
          height: h * .055,
        ),
        Paint()..color = const Color(0xFFF0A58E).withValues(alpha: .28),
      );
    }

    // Cabelo em camadas, com mechas e brilho.
    final cabeloPath = Path()
      ..moveTo(centro.dx - w * .245, centro.dy - h * .035)
      ..cubicTo(
        centro.dx - w * .25,
        centro.dy - h * .245,
        centro.dx - w * .10,
        centro.dy - h * .285,
        centro.dx + w * .035,
        centro.dy - h * .255,
      )
      ..cubicTo(
        centro.dx + w * .19,
        centro.dy - h * .275,
        centro.dx + w * .255,
        centro.dy - h * .16,
        centro.dx + w * .235,
        centro.dy - h * .025,
      )
      ..cubicTo(
        centro.dx + w * .16,
        centro.dy - h * .105,
        centro.dx + w * .09,
        centro.dy - h * .075,
        centro.dx + w * .025,
        centro.dy - h * .13,
      )
      ..cubicTo(
        centro.dx - w * .07,
        centro.dy - h * .19,
        centro.dx - w * .16,
        centro.dy - h * .12,
        centro.dx - w * .245,
        centro.dy - h * .035,
      )
      ..close();
    canvas.drawPath(
      cabeloPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [Color(0xFF4A3423), cabelo, Color(0xFF17100B)],
        ).createShader(rosto),
    );
    for (var i = 0; i < 6; i++) {
      final x = centro.dx + w * (-.16 + i * .062);
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(x, centro.dy - h * .175),
          width: w * .13,
          height: h * .12,
        ),
        math.pi * 1.08,
        math.pi * .72,
        false,
        Paint()
          ..color = const Color(0xFF7A5638).withValues(alpha: .55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .009
          ..strokeCap = StrokeCap.round,
      );
    }

    // Barba curta desenhada por fios, sem esconder a boca.
    for (var i = 0; i < 18; i++) {
      final angulo = math.pi * (.18 + i * .037);
      final inicio = centro +
          Offset(math.cos(angulo) * w * .205, h * .055 + math.sin(angulo) * h * .145);
      final fim = inicio + Offset(math.cos(angulo) * w * .018, h * .025);
      canvas.drawLine(
        inicio,
        fim,
        Paint()
          ..color = const Color(0xFF3A2A1E).withValues(alpha: .72)
          ..strokeWidth = w * .011
          ..strokeCap = StrokeCap.round,
      );
    }

    final piscada = _fatorPiscada();
    final olhar = Offset(
      math.sin(t * math.pi * 2) * w * .008,
      math.cos(t * math.pi * 2) * h * .003,
    );
    for (final lado in const [-1.0, 1.0]) {
      final olhoCentro = centro + Offset(lado * w * .098, -h * .018);
      // Sobrancelha arqueada.
      canvas.drawArc(
        Rect.fromCenter(
          center: olhoCentro + Offset(0, -h * .045),
          width: w * .115,
          height: h * .055,
        ),
        math.pi * 1.08,
        math.pi * .84,
        false,
        Paint()
          ..color = cabelo
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .017
          ..strokeCap = StrokeCap.round,
      );
      // Branco, íris, pupila e brilho. A pálpebra fecha na piscada.
      final olhoRect = Rect.fromCenter(
        center: olhoCentro,
        width: w * .082,
        height: h * .052 * piscada,
      );
      canvas.drawOval(olhoRect, Paint()..color = Colors.white);
      if (piscada > .35) {
        canvas.drawCircle(
          olhoCentro + olhar + Offset(lado * w * .004, 0),
          w * .021,
          Paint()..color = const Color(0xFF5B341F),
        );
        canvas.drawCircle(
          olhoCentro + olhar + Offset(lado * w * .004, 0),
          w * .010,
          Paint()..color = const Color(0xFF111827),
        );
        canvas.drawCircle(
          olhoCentro + olhar + Offset(-w * .006, -h * .009),
          w * .005,
          Paint()..color = Colors.white,
        );
      }
      canvas.drawArc(
        Rect.fromCenter(
          center: olhoCentro,
          width: w * .088,
          height: h * .058,
        ),
        math.pi * 1.05,
        math.pi * .9,
        false,
        Paint()
          ..color = peleSombra.withValues(alpha: .75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .008
          ..strokeCap = StrokeCap.round,
      );
    }

    // Nariz com ponte, ponta e narinas.
    final nariz = Path()
      ..moveTo(centro.dx + w * .008, centro.dy + h * .012)
      ..quadraticBezierTo(
        centro.dx - w * .018,
        centro.dy + h * .07,
        centro.dx - w * .026,
        centro.dy + h * .092,
      )
      ..quadraticBezierTo(
        centro.dx,
        centro.dy + h * .112,
        centro.dx + w * .032,
        centro.dy + h * .094,
      );
    canvas.drawPath(
      nariz,
      Paint()
        ..color = peleSombra
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .011
        ..strokeCap = StrokeCap.round,
    );
    for (final lado in const [-1.0, 1.0]) {
      canvas.drawCircle(
        centro + Offset(lado * w * .018, h * .098),
        w * .006,
        Paint()..color = const Color(0xFFB9774E),
      );
    }

    _desenharBoca(canvas, size, centro);
    _desenharOculos(canvas, size, centro);
  }

  double _fatorPiscada() {
    // Duas piscadas naturais por ciclo, com fechamento e abertura suaves.
    for (final inicio in const [.30, .76]) {
      final distancia = (t - inicio).abs();
      if (distancia < .018) {
        return .10 + .90 * (distancia / .018);
      }
    }
    return 1;
  }

  void _desenharBoca(Canvas canvas, Size size, Offset centro) {
    final w = size.width;
    final h = size.height;
    final bocaCentro = centro + Offset(0, h * .145);

    // Boca fechada e parada, sorriso sereno. Não acompanha a fala.
    canvas.drawArc(
      Rect.fromCenter(
        center: bocaCentro - Offset(0, h * .018),
        width: w * .115,
        height: h * .055,
      ),
      .18 * math.pi,
      .64 * math.pi,
      false,
      Paint()
        ..color = const Color(0xFF8F3B47)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .012
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: bocaCentro + Offset(0, h * .010),
        width: w * .070,
        height: h * .035,
      ),
      .25 * math.pi,
      .50 * math.pi,
      false,
      Paint()
        ..color = const Color(0xFFB95C66).withValues(alpha: .55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .007
        ..strokeCap = StrokeCap.round,
    );
  }

  void _desenharOculos(Canvas canvas, Size size, Offset centro) {
    final w = size.width;
    final h = size.height;
    final arma = Paint()
      ..color = const Color(0xFF111827)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .014;
    for (final lado in const [-1.0, 1.0]) {
      final lente = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: centro + Offset(lado * w * .098, -h * .018),
          width: w * .145,
          height: h * .115,
        ),
        Radius.circular(w * .035),
      );
      canvas.drawRRect(
        lente,
        Paint()..color = Colors.white.withValues(alpha: .055),
      );
      canvas.drawRRect(lente, arma);
      canvas.drawLine(
        centro + Offset(lado * w * .170, -h * .035),
        centro + Offset(lado * w * .235, -h * .018),
        arma,
      );
      // Reflexo diagonal discreto na lente.
      canvas.drawLine(
        centro + Offset(lado * w * .070, h * .018),
        centro + Offset(lado * w * .125, -h * .052),
        Paint()
          ..color = Colors.white.withValues(alpha: .20)
          ..strokeWidth = w * .010
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawArc(
      Rect.fromCenter(
        center: centro + Offset(0, -h * .025),
        width: w * .075,
        height: h * .045,
      ),
      math.pi * 1.08,
      math.pi * .84,
      false,
      arma,
    );
  }

  @override
  bool shouldRepaint(_PintorProfessor2D oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.falando != falando ||
      oldDelegate.ouvindo != ouvindo;
}
