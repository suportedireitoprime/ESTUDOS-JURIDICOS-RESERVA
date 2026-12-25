import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';


/// Personagens 2D parados dos cards do Inicio, ordem de Wesley
/// em 2026-12-24. Desenhados em codigo, grandes, no quadro final
/// completo e sem animar, sem imagem chapada.
class PersonagemAudioaulas2D extends StatelessWidget {
  const PersonagemAudioaulas2D({super.key, this.tamanho = 190});
  final double tamanho;
  @override
  Widget build(BuildContext context) => _PersonagemAnimadoInicio(
        tamanho: tamanho,
        painter: (t) => _AudioaulasPainter(t),
      );
}

/// Cena das Pilulas no Aprenda do seu jeito, ordem de Mason em
/// 2026-12-19: capsula diagonal grande com play no meio, metade
/// ambar, notas de musica subindo e ondas de som, a mesma leitura
/// da cena antiga do Pratique e fixe, agora morando no Aprenda.
class PersonagemPilulas2D extends StatelessWidget {
  const PersonagemPilulas2D({super.key, this.tamanho = 190});
  final double tamanho;
  @override
  Widget build(BuildContext context) => _PersonagemAnimadoInicio(
        tamanho: tamanho,
        painter: (t) => _PilulasPainter(t),
      );
}

/// Cena das Sumulas em audio, funcao nova do Aprenda em audio,
/// ordem de Mason em 2026-12-23: folha da sumula com o martelo
/// batendo, o selo SV assentando e ondas de som saindo do play,
/// sem brilho nem faisca, correcao de Mason no mesmo dia.
class PersonagemSumulas2D extends StatelessWidget {
  const PersonagemSumulas2D({super.key, this.tamanho = 190});
  final double tamanho;
  @override
  Widget build(BuildContext context) => _PersonagemAnimadoInicio(
        tamanho: tamanho,
        painter: (t) => _SumulasPainter(t),
      );
}

/// Cena da Lei Seca em audio, funcao nova do Aprenda em
/// audio, ordem de Mason em 2026-12-23: livro da lei aberto
/// com a pagina virando, o selo da lei assentando e ondas de
/// som saindo do play, sem brilho nem faisca.
class PersonagemLeiSeca2D extends StatelessWidget {
  const PersonagemLeiSeca2D({super.key, this.tamanho = 190});
  final double tamanho;
  @override
  Widget build(BuildContext context) => _PersonagemAnimadoInicio(
        tamanho: tamanho,
        painter: (t) => _LeiSecaPainter(t),
      );
}

/// Cena das Questoes Comentadas em audio, funcao nova do
/// Aprenda em audio, ordem de Mason em 2026-12-23: folha da
/// questao com as alternativas, o certo assentando na correta
/// e ondas de som saindo do play, sem brilho nem faisca.
class PersonagemQuestoesComentadas2D extends StatelessWidget {
  const PersonagemQuestoesComentadas2D({super.key, this.tamanho = 190});
  final double tamanho;
  @override
  Widget build(BuildContext context) => _PersonagemAnimadoInicio(
        tamanho: tamanho,
        painter: (t) => _QuestoesComentadasPainter(t),
      );
}

class PersonagemResumos2D extends StatelessWidget {
  const PersonagemResumos2D(
      {super.key, this.tamanho = 190, this.paradoCompleto = false});
  final double tamanho;

  /// Cena parada no quadro final completo, sem relogio nem
  /// animacao, ordem de Wesley em 2026-12-23 para os Resumos:
  /// o desenho inteiro ja pronto, sem precisar animar.
  final bool paradoCompleto;
  @override
  Widget build(BuildContext context) => paradoCompleto
      ? _CenaParadaCompletaInicio(
          tamanho: tamanho,
          painter: (t) => _ResumosPainter(t),
        )
      : _PersonagemAnimadoInicio(
          tamanho: tamanho,
          painter: (t) => _ResumosPainter(t),
        );
}

/// Mesma cena animada de Mapas Mentais ja usada no Explorar: cerebro
/// central ligado aos nos do mapa. Fonte unica para Inicio e Explorar,
/// sem foto hero no card.
class PersonagemMapasMentais2D extends StatelessWidget {
  const PersonagemMapasMentais2D(
      {super.key, this.tamanho = 190, this.paradoCompleto = false});
  final double tamanho;

  /// Cena parada no quadro final completo, sem relogio nem
  /// animacao, ordem de Wesley em 2026-12-23 para os Resumos:
  /// o desenho inteiro ja pronto, sem precisar animar.
  final bool paradoCompleto;
  @override
  Widget build(BuildContext context) => paradoCompleto
      ? _CenaParadaCompletaInicio(
          tamanho: tamanho,
          painter: (t) => _MapasMentaisPainter(t),
        )
      : _PersonagemAnimadoInicio(
          tamanho: tamanho,
          painter: (t) => _MapasMentaisPainter(t),
        );
}

/// Cenas proprias de cada metodo do carrossel Resumos, ordem de
/// Mason em 2026-12-23: animacao simples de icone parado nao
/// serve, cada metodo conta o seu gesto. Cornell escreve nas
/// tres areas da folha, Feynman explica falando ate a lampada
/// acender, SQ3R sobe os cinco degraus, Comparativas poe as
/// duas colunas na gangorra do VS, Fluxogramas acende o caminho
/// da decisao. Sem brilho
/// varrendo nem faisca, mesmo relogio e mesma trava de
/// visibilidade das outras cenas do Inicio.
class PersonagemCornell2D extends StatelessWidget {
  const PersonagemCornell2D(
      {super.key, this.tamanho = 190, this.paradoCompleto = false});
  final double tamanho;

  /// Cena parada no quadro final completo, sem relogio nem
  /// animacao, ordem de Wesley em 2026-12-23 para os Resumos:
  /// o desenho inteiro ja pronto, sem precisar animar.
  final bool paradoCompleto;
  @override
  Widget build(BuildContext context) => paradoCompleto
      ? _CenaParadaCompletaInicio(
          tamanho: tamanho,
          painter: (t) => _CornellPainter(t),
        )
      : _PersonagemAnimadoInicio(
          tamanho: tamanho,
          painter: (t) => _CornellPainter(t),
        );
}

class PersonagemFeynman2D extends StatelessWidget {
  const PersonagemFeynman2D(
      {super.key, this.tamanho = 190, this.paradoCompleto = false});
  final double tamanho;

  /// Cena parada no quadro final completo, sem relogio nem
  /// animacao, ordem de Wesley em 2026-12-23 para os Resumos:
  /// o desenho inteiro ja pronto, sem precisar animar.
  final bool paradoCompleto;
  @override
  Widget build(BuildContext context) => paradoCompleto
      ? _CenaParadaCompletaInicio(
          tamanho: tamanho,
          painter: (t) => _FeynmanPainter(t),
        )
      : _PersonagemAnimadoInicio(
          tamanho: tamanho,
          painter: (t) => _FeynmanPainter(t),
        );
}

class PersonagemComparativas2D extends StatelessWidget {
  const PersonagemComparativas2D(
      {super.key, this.tamanho = 190, this.paradoCompleto = false});
  final double tamanho;

  /// Cena parada no quadro final completo, sem relogio nem
  /// animacao, ordem de Wesley em 2026-12-23 para os Resumos:
  /// o desenho inteiro ja pronto, sem precisar animar.
  final bool paradoCompleto;
  @override
  Widget build(BuildContext context) => paradoCompleto
      ? _CenaParadaCompletaInicio(
          tamanho: tamanho,
          painter: (t) => _ComparativasPainter(t),
        )
      : _PersonagemAnimadoInicio(
          tamanho: tamanho,
          painter: (t) => _ComparativasPainter(t),
        );
}

class PersonagemFluxogramas2D extends StatelessWidget {
  const PersonagemFluxogramas2D(
      {super.key, this.tamanho = 190, this.paradoCompleto = false});
  final double tamanho;

  /// Cena parada no quadro final completo, sem relogio nem
  /// animacao, ordem de Wesley em 2026-12-23 para os Resumos:
  /// o desenho inteiro ja pronto, sem precisar animar.
  final bool paradoCompleto;
  @override
  Widget build(BuildContext context) => paradoCompleto
      ? _CenaParadaCompletaInicio(
          tamanho: tamanho,
          painter: (t) => _FluxogramasPainter(t),
        )
      : _PersonagemAnimadoInicio(
          tamanho: tamanho,
          painter: (t) => _FluxogramasPainter(t),
        );
}

class PersonagemBiblioteca2D extends StatelessWidget {
  const PersonagemBiblioteca2D({super.key, this.tamanho = 190});
  final double tamanho;
  @override
  Widget build(BuildContext context) => _PersonagemAnimadoInicio(
        tamanho: tamanho,
        painter: (t) => _BibliotecaPainter(t),
      );
}

/// Cena de tirar dúvidas do Chat Jurídico: a pergunta surge com
/// pulo, os pontinhos digitam, a resposta se escreve linha a
/// linha com a balança balançando, o certo se desenha e brilhos
/// fecham o ciclo. Fonte única do card ao lado do Professor no
/// Início e no Explorar, ordem de Mason em 2026-12-18 e animação
/// melhorada em 2026-12-19, quando o Chat saiu de Ferramentas
/// porque já mora ao lado do Professor. Horus fica só em
/// Ferramentas.
class PersonagemChatJuridico2D extends StatelessWidget {
  const PersonagemChatJuridico2D({super.key, this.tamanho = 190});
  final double tamanho;
  @override
  Widget build(BuildContext context) => _PersonagemAnimadoInicio(
        tamanho: tamanho,
        painter: (t) => _ChatJuridicoPainter(t),
      );
}

/// Cena parada no quadro final completo (t = 1): todos os
/// gestos ja nascidos, certo assentado e desenho inteiro na
/// tela, sem controlador de animacao, sem ticker e sem repaint.
/// Ordem de Wesley em 2026-12-23: nos Resumos nao anima, a
/// animacao fica por completa e parada.
class _CenaParadaCompletaInicio extends StatelessWidget {
  const _CenaParadaCompletaInicio(
      {required this.tamanho, required this.painter});
  final double tamanho;
  final CustomPainter Function(double t) painter;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: tamanho,
        height: tamanho,
        child: RepaintBoundary(
          child: CustomPaint(painter: painter(1)),
        ),
      );
}

/// Nome antigo mantido nas chamadas, mas a cena nasce parada no
/// quadro final completo, regra 587. Sem controlador de animacao,
/// sem ticker e sem repaint de relogio.
class _PersonagemAnimadoInicio extends StatelessWidget {
  const _PersonagemAnimadoInicio(
      {required this.tamanho, required this.painter});
  final double tamanho;
  final CustomPainter Function(double t) painter;
  @override
  Widget build(BuildContext context) =>
      _CenaParadaCompletaInicio(tamanho: tamanho, painter: painter);
}

abstract class _BasePainter extends CustomPainter {
  _BasePainter(this.t);
  final double t;
  double get onda => math.sin(t * math.pi * 2);
  double get onda2 => math.sin(t * math.pi * 4 + .7);

  /// Trecho do ciclo da cena, de 0 a 1, para cada gesto nascer
  /// na sua hora e a historia ter comeco, meio e fim.
  double fase(double inicio, double fim) =>
      ((t - inicio) / (fim - inicio)).clamp(0.0, 1.0);
  double suave(double v) => v * v * (3 - 2 * v);

  void texto(Canvas c, String valor, Offset centro, double tamanho,
      Color cor) {
    final tp = TextPainter(
      text: TextSpan(
        text: valor,
        style: TextStyle(
            color: cor, fontSize: tamanho, fontWeight: FontWeight.w400),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, centro - Offset(tp.width / 2, tp.height / 2));
  }

  /// Certo que se desenha traco a traco, fechando a historia
  /// da cena sem faisca.
  void certo(Canvas c, Offset centro, double raio, double desenho,
      Color fundo) {
    if (desenho <= 0) return;
    final pulo = 1 + math.sin(suave(desenho) * math.pi) * .14;
    c.drawCircle(centro, raio * pulo, p(fundo));
    final a = centro + Offset(-raio * .48, 0);
    final b = centro + Offset(-raio * .14, raio * .38);
    final d = centro + Offset(raio * .52, -raio * .42);
    final caminho = Path()..moveTo(a.dx, a.dy);
    if (desenho <= .4) {
      final meio = Offset.lerp(a, b, desenho / .4)!;
      caminho.lineTo(meio.dx, meio.dy);
    } else {
      caminho.lineTo(b.dx, b.dy);
      final meio = Offset.lerp(b, d, (desenho - .4) / .6)!;
      caminho.lineTo(meio.dx, meio.dy);
    }
    c.drawPath(caminho, p(Colors.white, raio * .24));
  }

  Paint p(Color c, [double largura = 1]) => Paint()
    ..color = c
    ..style = largura == 1 ? PaintingStyle.fill : PaintingStyle.stroke
    ..strokeWidth = largura
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void sombra(Canvas c, Offset centro, double rx, double ry) {
    for (final (escala, alfa, desfoque) in [
      (1.16, .12, 8.0),
      (1.0, .20, 8.0),
      (.68, .24, 4.0),
    ]) {
      c.drawOval(
          Rect.fromCenter(
              center: centro, width: rx * escala, height: ry * escala),
          Paint()
            ..color = Colors.black.withValues(alpha: alfa)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, desfoque));
    }
  }

  void luzAmbiente(Canvas c, Color cor) {
    final halo = Rect.fromCircle(center: const Offset(132, 58), radius: 118);
    c.drawCircle(
        halo.center,
        halo.width / 2,
        Paint()
          ..shader = RadialGradient(colors: [
            cor.withValues(alpha: .24),
            cor.withValues(alpha: .05),
            Colors.transparent,
          ], stops: const [
            0,
            .55,
            1
          ]).createShader(halo));
    final faixa = Path()
      ..moveTo(18, 200)
      ..lineTo(118, 0)
      ..lineTo(152, 0)
      ..lineTo(64, 200)
      ..close();
    c.drawPath(
        faixa,
        Paint()
          ..shader = LinearGradient(colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: .07),
            Colors.transparent,
          ]).createShader(const Rect.fromLTWH(0, 0, 200, 200)));
  }

  Paint gradiente(Rect rect, List<Color> cores) => Paint()
    ..shader = LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight, colors: cores)
        .createShader(rect);

  void rosto(Canvas c, Offset centro, double r, Color pele,
      {bool olhosFechados = false, bool barba = false}) {
    final caixa = Rect.fromCircle(center: centro, radius: r);
    c.drawCircle(
        centro,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.38, -.42),
            radius: 1.05,
            colors: [
              Color.lerp(pele, Colors.white, .28)!,
              pele,
              Color.lerp(pele, const Color(0xFF7C2D12), .24)!,
            ],
            stops: const [0, .55, 1],
          ).createShader(caixa));
    c.drawArc(
        Rect.fromCircle(center: centro, radius: r * .96),
        -.72,
        1.25,
        false,
        p(Colors.white.withValues(alpha: .34), math.max(1.6, r * .035)));
    c.drawCircle(centro + Offset(-r * .34, r * .24), r * .18,
        p(const Color(0xFFF2A18E).withValues(alpha: .55)));
    c.drawCircle(centro + Offset(r * .34, r * .24), r * .18,
        p(const Color(0xFFF2A18E).withValues(alpha: .55)));
    final olho = p(const Color(0xFF2B211C), math.max(2, r * .055));
    for (final lado in [-1.0, 1.0]) {
      final o = centro + Offset(lado * r * .34, -r * .08);
      if (olhosFechados) {
        c.drawArc(Rect.fromCenter(center: o, width: r * .34, height: r * .22),
            .15, math.pi - .3, false, olho);
      } else {
        c.drawOval(Rect.fromCenter(center: o, width: r * .25, height: r * .31),
            p(Colors.white));
        c.drawCircle(o + Offset(onda * r * .025, 0), r * .085,
            p(const Color(0xFF3B2416)));
        c.drawCircle(o + Offset(r * .035, -r * .04), r * .028,
            p(Colors.white));
      }
      c.drawArc(
          Rect.fromCenter(
              center: o + Offset(0, -r * .24),
              width: r * .38,
              height: r * .24),
          math.pi * 1.12,
          math.pi * .76,
          false,
          p(const Color(0xFF4A2E20), math.max(2, r * .06)));
    }
    c.drawLine(centro + Offset(0, r * .08), centro + Offset(-r * .06, r * .3),
        p(pele.withValues(alpha: .65), math.max(2, r * .05)));
    c.drawArc(
        Rect.fromCenter(
            center: centro + Offset(0, r * .34),
            width: r * .52,
            height: r * .38),
        .25,
        math.pi - .5,
        false,
        p(const Color(0xFF8A3B2E), math.max(2.4, r * .065)));
    if (barba) {
      final caminho = Path()
        ..moveTo(centro.dx - r * .82, centro.dy + r * .12)
        ..quadraticBezierTo(centro.dx - r * .72, centro.dy + r * 1.25,
            centro.dx, centro.dy + r * 1.48)
        ..quadraticBezierTo(centro.dx + r * .72, centro.dy + r * 1.25,
            centro.dx + r * .82, centro.dy + r * .12)
        ..quadraticBezierTo(centro.dx + r * .38, centro.dy + r * .72,
            centro.dx, centro.dy + r * .68)
        ..quadraticBezierTo(centro.dx - r * .38, centro.dy + r * .72,
            centro.dx - r * .82, centro.dy + r * .12)
        ..close();
      c.drawPath(caminho, p(const Color(0xFFE8E2D5)));
      for (var i = -3; i <= 3; i++) {
        c.drawLine(
            centro + Offset(i * r * .18, r * .78),
            centro + Offset(i * r * .13, r * (1.28 - i.abs() * .06)),
            p(const Color(0xFFCFC5B2), math.max(1.4, r * .035)));
      }
    }
  }

  void notaMusical(Canvas c, Offset o, double s, Color cor, double giro) {
    c.save();
    c.translate(3, 5);
    c.rotate(giro);
    c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: s, height: s * .72),
        Paint()
          ..color = Colors.black.withValues(alpha: .26)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    c.restore();
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(giro);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: s, height: s * .72),
        p(cor));
    c.drawLine(Offset(s * .42, -s * .05), Offset(s * .42, -s * 1.45),
        p(cor, s * .16));
    final bandeira = Path()
      ..moveTo(s * .42, -s * 1.45)
      ..quadraticBezierTo(s * 1.05, -s * 1.25, s * .92, -s * .72)
      ..quadraticBezierTo(s * .68, -s * .98, s * .42, -s * .9)
      ..close();
    c.drawPath(bandeira, p(cor));
    c.restore();
  }

  void icone(Canvas c, IconData icone, Offset centro, double tamanho,
      Color cor) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icone.codePoint),
        style: TextStyle(
          fontFamily: icone.fontFamily,
          package: icone.fontPackage,
          fontSize: tamanho,
          color: cor,
          shadows: [
            Shadow(
                color: Colors.black.withValues(alpha: .34),
                blurRadius: tamanho * .14,
                offset: Offset(0, tamanho * .055)),
            Shadow(
                color: Colors.white.withValues(alpha: .22),
                blurRadius: tamanho * .08,
                offset: Offset(0, -tamanho * .025)),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, centro - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _BasePainter oldDelegate) => oldDelegate.t != t;
}

class _AudioaulasPainter extends _BasePainter {
  _AudioaulasPainter(super.t);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    final balanco = onda * 3;
    luzAmbiente(c, const Color(0xFFF59E0B));
    sombra(c, const Offset(102, 188), 118, 20);
    for (var i = 0; i < 3; i++) {
      final fase = (t + i / 3) % 1;
      c.drawArc(
          Rect.fromCenter(
              center: const Offset(100, 82), width: 112 + fase * 58, height: 112 + fase * 58),
          -1.15,
          .72,
          false,
          p(const Color(0xFFFDE68A).withValues(alpha: (1 - fase) * .5), 3));
      c.drawArc(
          Rect.fromCenter(
              center: const Offset(100, 82), width: 112 + fase * 58, height: 112 + fase * 58),
          math.pi - .43,
          .72,
          false,
          p(const Color(0xFFFDE68A).withValues(alpha: (1 - fase) * .5), 3));
    }
    notaMusical(c, Offset(34, 58 + onda * 7), 13, const Color(0xFFFDE68A), -.18);
    notaMusical(c, Offset(168, 42 - onda2 * 6), 11, Colors.white, .16);
    notaMusical(c, Offset(178, 112 + onda * 5), 9, const Color(0xFFFBBF24), -.1);

    // Corpo, blusa e braco segurando o livro.
    final corpo = Path()
      ..moveTo(48, 202)
      ..quadraticBezierTo(52, 132, 82, 116)
      ..lineTo(122, 116)
      ..quadraticBezierTo(154, 134, 158, 202)
      ..close();
    c.drawPath(corpo, gradiente(const Rect.fromLTWH(44, 112, 118, 92), [const Color(0xFF9A3412), const Color(0xFF7C2D12), const Color(0xFF431407)]));
    c.drawPath(
        Path()
          ..moveTo(82, 116)
          ..lineTo(103, 146)
          ..lineTo(124, 116)
          ..lineTo(116, 202)
          ..lineTo(90, 202)
          ..close(),
        p(const Color(0xFFF59E0B)));
    c.drawLine(const Offset(58, 146), Offset(38, 176 + balanco),
        p(const Color(0xFF7C2D12), 20));
    c.drawLine(Offset(148, 146), Offset(168, 166 - balanco),
        p(const Color(0xFF7C2D12), 20));
    c.drawCircle(Offset(36, 179 + balanco), 10, p(const Color(0xFFF2B28C)));
    c.drawCircle(Offset(170, 169 - balanco), 10, p(const Color(0xFFF2B28C)));

    // Livro aberto com linhas e marcador.
    c.save();
    c.translate(103, 174 + onda2 * 1.5);
    c.rotate(-.035);
    final livro = Path()
      ..moveTo(-48, -18)
      ..quadraticBezierTo(-24, -27, 0, -17)
      ..quadraticBezierTo(24, -27, 48, -18)
      ..lineTo(48, 24)
      ..quadraticBezierTo(24, 15, 0, 25)
      ..quadraticBezierTo(-24, 15, -48, 24)
      ..close();
    c.drawPath(livro, p(const Color(0xFFFFFBEB)));
    c.drawPath(livro, p(const Color(0xFF92400E), 3));
    c.drawLine(const Offset(0, -17), const Offset(0, 25),
        p(const Color(0xFFD6B48A), 2));
    for (var i = 0; i < 4; i++) {
      final y = -8.0 + i * 8;
      c.drawLine(Offset(-39, y), Offset(-9, y + 2),
          p(const Color(0xFFB45309).withValues(alpha: .55), 2.4));
      c.drawLine(Offset(10, y + 2), Offset(39, y),
          p(const Color(0xFFB45309).withValues(alpha: .55), 2.4));
    }
    c.restore();

    // Cabelo, rosto sereno e fones grandes.
    final centro = Offset(103 + balanco * .45, 76 + onda2 * 1.2);
    c.drawCircle(centro + const Offset(0, -8), 48, p(const Color(0xFF2B211C)));
    c.drawRect(Rect.fromLTRB(55, 68, 151, 126), p(const Color(0xFF2B211C)));
    rosto(c, centro, 39, const Color(0xFFF2B28C), olhosFechados: true);
    final franja = Path()
      ..moveTo(centro.dx - 42, centro.dy - 18)
      ..quadraticBezierTo(centro.dx - 22, centro.dy - 52, centro.dx + 8,
          centro.dy - 46)
      ..quadraticBezierTo(centro.dx + 38, centro.dy - 42, centro.dx + 43,
          centro.dy - 12)
      ..quadraticBezierTo(centro.dx + 18, centro.dy - 29, centro.dx - 4,
          centro.dy - 24)
      ..quadraticBezierTo(centro.dx - 27, centro.dy - 31, centro.dx - 42,
          centro.dy - 18)
      ..close();
    c.drawPath(franja, p(const Color(0xFF2B211C)));
    c.drawArc(
        Rect.fromCenter(center: centro, width: 104, height: 104),
        math.pi * 1.04,
        math.pi * .92,
        false,
        p(const Color(0xFF111827), 11));
    for (final lado in [-1.0, 1.0]) {
      final o = centro + Offset(lado * 47, 8);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: o, width: 25, height: 48),
              const Radius.circular(12)),
          p(const Color(0xFF111827)));
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: o, width: 15, height: 36),
              const Radius.circular(8)),
          p(const Color(0xFFF59E0B)));
      c.drawCircle(o, 4, p(Colors.white));
    }
  }
}

class _PilulasPainter extends _BasePainter {
  _PilulasPainter(super.t);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    luzAmbiente(c, const Color(0xFFC4B5FD));
    sombra(c, const Offset(104, 190), 128, 20);
    // Ondas de som saindo da capsula, audio curto de dois minutos.
    for (var i = 0; i < 3; i++) {
      final fase = (t + i * .22) % 1;
      c.drawArc(
          Rect.fromCircle(
              center: const Offset(104, 104), radius: 58 + fase * 42),
          -.72,
          1.44,
          false,
          p(const Color(0xFFFDE68A).withValues(alpha: (1 - fase) * .5),
              3.2));
    }
    // Capsula diagonal grande, metade branca e metade ambar.
    c.save();
    c.translate(104 + onda2 * 2, 104 + onda * 3);
    c.rotate(-.65 + onda * .045);
    final capsula = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 148, height: 70),
        const Radius.circular(999));
    c.drawRRect(
        capsula.shift(const Offset(5, 10)),
        Paint()
          ..color = Colors.black.withValues(alpha: .34)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    c.drawRRect(
        capsula,
        gradiente(capsula.outerRect, [
          Colors.white,
          const Color(0xFFF8FAFC),
          const Color(0xFFCBD5E1),
        ]));
    c.save();
    c.clipRRect(capsula);
    const metade = Rect.fromLTWH(0, -40, 80, 80);
    c.drawRect(
        metade,
        gradiente(metade, [
          const Color(0xFFFBBF24),
          const Color(0xFFF59E0B),
          const Color(0xFFB45309),
        ]));
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-62, -27, 96, 11),
            const Radius.circular(999)),
        p(Colors.white.withValues(alpha: .62)));
    c.restore();
    c.drawRRect(capsula,
        p(Colors.white.withValues(alpha: .52), 1.4));
    c.restore();
    // Play no meio da capsula e notas subindo pelas laterais.
    icone(c, Icons.play_arrow, Offset(104, 104 + onda * 3), 46,
        const Color(0xFF5B21B6));
    const notas = [
      Icons.music_note,
      Icons.library_music_outlined,
      Icons.music_note_outlined,
      Icons.queue_music,
    ];
    const pistas = [30.0, 58.0, 150.0, 176.0];
    for (var i = 0; i < pistas.length; i++) {
      final fase = (t * .72 + i * .23) % 1;
      final balanco = math.sin((fase * 2 + i * .37) * math.pi) * 4;
      final alfa = math.sin(fase * math.pi).clamp(0.0, 1.0);
      icone(
          c,
          notas[i],
          Offset(pistas[i] + balanco, 184 - fase * 156),
          20 + (i % 2) * 5 + alfa * 3,
          const Color(0xFFFDE68A).withValues(alpha: .18 + alfa * .62));
    }
  }
}

class _ResumosPainter extends _BasePainter {
  _ResumosPainter(super.t);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    luzAmbiente(c, const Color(0xFF818CF8));
    sombra(c, const Offset(102, 190), 126, 20);
    // Luminaria e brilho.
    c.drawCircle(const Offset(34, 48), 30,
        p(const Color(0xFFFDE68A).withValues(alpha: .16 + onda.abs() * .05)));
    c.drawLine(const Offset(25, 104), const Offset(39, 58),
        p(const Color(0xFF312E81), 7));
    final cupula = Path()
      ..moveTo(12, 58)
      ..quadraticBezierTo(34, 24, 58, 58)
      ..close();
    c.drawPath(cupula, p(const Color(0xFFF59E0B)));
    c.drawCircle(const Offset(35, 58), 7, p(const Color(0xFFFFF7CC)));

    // Uma folha flutuando com grifo, sem poluir: o gesto tipico
    // de Resumos e o grifo varrendo a linha do caderno.
    for (var i = 0; i < 1; i++) {
      c.save();
      c.translate(160 + i * 7, 48 + i * 28 + math.sin(t * math.pi * 2 + i) * 5);
      c.rotate(.12 - i * .1);
      c.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(-17, -22, 34, 44), const Radius.circular(5)),
          p(Colors.white.withValues(alpha: .94)));
      c.drawRect(const Rect.fromLTWH(-12, -12, 24, 6),
          p(const Color(0xFFFDE68A)));
      for (var j = 0; j < 3; j++) {
        c.drawLine(Offset(-12, 1 + j * 8), Offset(12 - j * 3, 1 + j * 8),
            p(const Color(0xFF818CF8), 2.4));
      }
      c.restore();
    }

    // Conceitos-chave nascendo um a um ao redor da folha, cada
    // um com a sua cor, e a lampada da ideia acendendo no fim:
    // o conceito direto assentando na cabeca.
    const chips = [
      (Icons.lightbulb_outline, Color(0xFFF59E0B), Offset(24, 132)),
      (Icons.balance_outlined, Color(0xFF10B981), Offset(178, 118)),
      (Icons.gavel_outlined, Color(0xFF6366F1), Offset(186, 166)),
    ];
    for (var i = 0; i < chips.length; i++) {
      final (iconeChip, corChip, lugar) = chips[i];
      final nasce = suave(fase(.08 + i * .16, .30 + i * .16));
      if (nasce <= 0) continue;
      final flutua = math.sin(t * math.pi * 2 + i * 1.7) * 3.5;
      final centroChip = lugar + Offset(0, flutua);
      final raio = 15 * (.5 + .5 * nasce) *
          (1 + math.sin(nasce * math.pi) * .16);
      c.drawCircle(centroChip, raio + 5,
          p(corChip.withValues(alpha: .20 * nasce)));
      c.drawCircle(centroChip, raio, p(corChip.withValues(alpha: nasce)));
      icone(c, iconeChip, centroChip, raio * 1.25,
          Colors.white.withValues(alpha: nasce));
    }

    // Corpo e mesa.
    final corpo = Path()
      ..moveTo(52, 202)
      ..quadraticBezierTo(58, 134, 88, 118)
      ..lineTo(126, 118)
      ..quadraticBezierTo(154, 138, 158, 202)
      ..close();
    c.drawPath(corpo, gradiente(const Rect.fromLTWH(48, 114, 114, 90), [const Color(0xFF6366F1), const Color(0xFF4338CA), const Color(0xFF1E1B4B)]));
    c.drawPath(
        Path()
          ..moveTo(88, 118)
          ..lineTo(107, 145)
          ..lineTo(126, 118)
          ..lineTo(120, 202)
          ..lineTo(94, 202)
          ..close(),
        p(const Color(0xFFEEF2FF)));
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(24, 164, 156, 38), const Radius.circular(10)),
        p(const Color(0xFF312E81)));

    // Caderno aberto, linhas, grifo amarelo e lapis escrevendo.
    c.save();
    c.translate(104, 158);
    c.rotate(-.025);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-55, -25, 110, 52), const Radius.circular(8)),
        p(const Color(0xFFFFFBEB)));
    c.drawLine(const Offset(0, -25), const Offset(0, 27),
        p(const Color(0xFFD6B48A), 2));
    for (var i = 0; i < 4; i++) {
      final y = -14.0 + i * 10;
      if (i == 1) {
        final varre = ((t - .16) / .34).clamp(0.0, 1.0);
        final suave = varre * varre * (3 - 2 * varre);
        c.drawRect(Rect.fromLTWH(-47, y - 4, 38 * suave, 8),
            p(const Color(0xFFFDE68A)));
      }
      c.drawLine(Offset(-47, y), Offset(-9, y),
          p(const Color(0xFF6366F1).withValues(alpha: .65), 2.6));
      c.drawLine(Offset(10, y), Offset(45 - i * 4, y),
          p(const Color(0xFF6366F1).withValues(alpha: .65), 2.6));
    }
    c.restore();
    final mao = Offset(142 + onda * 7, 143 + onda2 * 3);
    c.drawLine(const Offset(148, 132), mao, p(const Color(0xFF4338CA), 19));
    c.drawCircle(mao, 10, p(const Color(0xFFC68642)));
    c.save();
    c.translate(mao.dx, mao.dy);
    c.rotate(-.72 + onda * .08);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-4, -42, 8, 44), const Radius.circular(3)),
        p(const Color(0xFFF59E0B)));
    final ponta = Path()
      ..moveTo(-4, 2)
      ..lineTo(4, 2)
      ..lineTo(0, 13)
      ..close();
    c.drawPath(ponta, p(const Color(0xFFFFE4B5)));
    c.drawCircle(const Offset(0, 12), 2, p(const Color(0xFF111827)));
    c.restore();
    c.drawLine(const Offset(62, 136), const Offset(48, 164),
        p(const Color(0xFF4338CA), 19));
    c.drawCircle(const Offset(47, 167), 10, p(const Color(0xFFC68642)));

    // Rosto concentrado, cabelo preso e oculos.
    final centro = Offset(106 + onda * 1.5, 76);
    c.drawCircle(centro + const Offset(28, -38), 17, p(const Color(0xFF1F2937)));
    c.drawCircle(centro + const Offset(0, -7), 46, p(const Color(0xFF1F2937)));
    rosto(c, centro, 38, const Color(0xFFC68642));
    final cabelo = Path()
      ..moveTo(centro.dx - 41, centro.dy - 8)
      ..quadraticBezierTo(centro.dx - 28, centro.dy - 50, centro.dx + 10,
          centro.dy - 47)
      ..quadraticBezierTo(centro.dx + 42, centro.dy - 43, centro.dx + 41,
          centro.dy - 4)
      ..quadraticBezierTo(centro.dx + 16, centro.dy - 28, centro.dx - 12,
          centro.dy - 25)
      ..quadraticBezierTo(centro.dx - 32, centro.dy - 24, centro.dx - 41,
          centro.dy - 8)
      ..close();
    c.drawPath(cabelo, p(const Color(0xFF1F2937)));
    for (final lado in [-1.0, 1.0]) {
      c.drawCircle(centro + Offset(lado * 15, -3), 14,
          p(const Color(0xFF111827), 3));
    }
    c.drawLine(centro + const Offset(-2, -4), centro + const Offset(2, -4),
        p(const Color(0xFF111827), 3));
  }
}

class _MapasMentaisPainter extends _BasePainter {
  _MapasMentaisPainter(super.t);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    luzAmbiente(c, const Color(0xFFC084FC));
    sombra(c, const Offset(104, 190), 126, 20);
    final centro = Offset(104, 100 + onda * 3);
    final nos = [
      Offset(36, 54 + onda2 * 7),
      Offset(172, 58 - onda2 * 7),
      Offset(44, 154 - onda2 * 6),
      Offset(166, 150 + onda2 * 6),
    ];
    // Ligacoes do mapa, iguais as da cena do Explorar.
    for (final no in nos) {
      c.drawLine(centro, no,
          p(Colors.white.withValues(alpha: .55), 3));
    }
    // Pulso discreto saindo do cerebro para os nos.
    final pulso = t % 1;
    c.drawCircle(
        centro,
        42 + pulso * 34,
        p(const Color(0xFFE9D5FF).withValues(alpha: (1 - pulso) * .28), 2.4));
    // A ideia viaja do centro para cada no, um de cada vez, e o
    // no acende com o seu icone quando ela chega: o tema inteiro
    // se ligando na frente da pessoa.
    const iconesNos = [
      Icons.menu_book_outlined,
      Icons.gavel_outlined,
      Icons.balance_outlined,
      Icons.lightbulb_outline,
    ];
    for (var i = 0; i < nos.length; i++) {
      final no = nos[i];
      final viagem = suave(fase(.06 + i * .20, .26 + i * .20));
      if (viagem > 0 && viagem < 1) {
        final ponto = Offset.lerp(centro, no, viagem)!;
        c.drawCircle(ponto, 7, p(const Color(0xFFFDE68A).withValues(alpha: .30)));
        c.drawCircle(ponto, 3.6, p(const Color(0xFFFDE68A)));
      }
      final chegou = viagem >= 1;
      final pulo = chegou
          ? 1 + math.sin(fase(.26 + i * .20, .40 + i * .20) * math.pi) * .16
          : 1.0;
      c.drawCircle(
          no,
          24 * pulo,
          Paint()
            ..color = const Color(0xFFC084FC)
                .withValues(alpha: chegou ? .34 : .20)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
      c.drawCircle(no, 16 * pulo,
          p(chegou ? const Color(0xFFA855F7) : const Color(0xFFC084FC)));
      icone(c, iconesNos[i], no, 19 * pulo,
          Colors.white.withValues(alpha: chegou ? 1 : .55));
    }
    icone(c, Icons.psychology_outlined, centro, 96,
        const Color(0xFFE9D5FF));
  }
}

class _BibliotecaPainter extends _BasePainter {
  _BibliotecaPainter(super.t);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    luzAmbiente(c, const Color(0xFF5EEAD4));
    sombra(c, const Offset(103, 190), 132, 20);
    // Sol, templo e colunas gregas.
    c.drawCircle(Offset(166, 34 + onda * 2), 17, p(const Color(0xFFFDE68A)));
    c.drawCircle(Offset(166, 34 + onda * 2), 27,
        p(const Color(0xFFFDE68A).withValues(alpha: .18)));
    final telhado = Path()
      ..moveTo(12, 58)
      ..lineTo(62, 28)
      ..lineTo(112, 58)
      ..close();
    c.drawPath(telhado, p(const Color(0xFFF5EFE0)));
    c.drawRect(const Rect.fromLTWH(16, 58, 92, 9), p(const Color(0xFFE7DCC3)));
    for (var i = 0; i < 4; i++) {
      final x = 24.0 + i * 25;
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, 70, 13, 82), const Radius.circular(4)),
          p(const Color(0xFFF5EFE0)));
      for (var j = 0; j < 3; j++) {
        c.drawLine(Offset(x + 3 + j * 3.5, 75), Offset(x + 3 + j * 3.5, 147),
            p(const Color(0xFFD8C9A8), 1.6));
      }
      c.drawRect(Rect.fromLTWH(x - 2, 66, 17, 6), p(const Color(0xFFE7DCC3)));
      c.drawRect(Rect.fromLTWH(x - 2, 150, 17, 7), p(const Color(0xFFE7DCC3)));
    }
    c.drawRect(const Rect.fromLTWH(10, 157, 104, 9), p(const Color(0xFFE7DCC3)));

    // Livros empilhados.
    const coresLivros = [Color(0xFF92400E), Color(0xFF065F46), Color(0xFF7F1D1D)];
    for (var i = 0; i < 3; i++) {
      c.save();
      c.translate(164, 174 - i * 15);
      c.rotate((i - 1) * .045);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(-29 + i * 3, -7, 58 - i * 6, 14),
              const Radius.circular(4)),
          p(coresLivros[i]));
      c.drawRect(Rect.fromLTWH(-22 + i * 3, -3, 42 - i * 6, 6),
          p(const Color(0xFFFFFBEB)));
      c.restore();
    }

    // Filosofo de toga, barba, louros e pergaminho.
    final centro = Offset(105 + onda * 1.4, 72 + onda2);
    final toga = Path()
      ..moveTo(58, 202)
      ..quadraticBezierTo(64, 132, 88, 112)
      ..lineTo(128, 112)
      ..quadraticBezierTo(154, 136, 160, 202)
      ..close();
    c.drawPath(toga, gradiente(const Rect.fromLTWH(54, 108, 110, 96), [Colors.white, const Color(0xFFF5EFE0), const Color(0xFFD8C9A8)]));
    final faixa = Path()
      ..moveTo(82, 114)
      ..lineTo(140, 202)
      ..lineTo(116, 202)
      ..lineTo(68, 126)
      ..close();
    c.drawPath(faixa, p(const Color(0xFFB45309)));
    for (var i = 0; i < 4; i++) {
      c.drawLine(Offset(78 + i * 18, 132 + i * 4), Offset(72 + i * 18, 198),
          p(const Color(0xFFD8C9A8), 2.2));
    }
    c.drawLine(const Offset(68, 134), Offset(42, 164 + onda * 3),
        p(const Color(0xFFF5EFE0), 20));
    c.drawLine(const Offset(148, 134), Offset(172, 112 + onda2 * 5),
        p(const Color(0xFFF5EFE0), 20));
    c.drawCircle(Offset(40, 167 + onda * 3), 10, p(const Color(0xFFE8B48C)));
    c.drawCircle(Offset(174, 110 + onda2 * 5), 10, p(const Color(0xFFE8B48C)));
    // Pergaminho aberto na mao esquerda.
    c.save();
    c.translate(43, 166 + onda * 3);
    c.rotate(-.12);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-27, -18, 54, 38), const Radius.circular(8)),
        p(const Color(0xFFFFF7D6)));
    for (var i = 0; i < 4; i++) {
      c.drawLine(Offset(-19, -9 + i * 8), Offset(18 - i * 3, -9 + i * 8),
          p(const Color(0xFF92400E).withValues(alpha: .6), 2.4));
    }
    c.drawCircle(const Offset(-27, 1), 7, p(const Color(0xFFE7C98A)));
    c.drawCircle(const Offset(27, 1), 7, p(const Color(0xFFE7C98A)));
    c.restore();

    rosto(c, centro, 38, const Color(0xFFE8B48C), barba: true);
    // Cabelo grisalho e coroa de louros.
    c.drawArc(Rect.fromCenter(center: centro, width: 82, height: 82),
        math.pi * 1.05, math.pi * .9, false, p(const Color(0xFFE8E2D5), 13));
    for (var i = 0; i < 9; i++) {
      final angulo = math.pi * (1.08 + i * .105);
      final o = centro + Offset(math.cos(angulo) * 43, math.sin(angulo) * 43);
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(angulo + .7);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: 17, height: 8),
          p(i.isEven ? const Color(0xFF65A30D) : const Color(0xFF84CC16)));
      c.restore();
    }
  }
}

class _ChatJuridicoPainter extends _BasePainter {
  _ChatJuridicoPainter(super.t);

  // Historia da cena no relogio de 5,2s, ordem de Mason em
  // 2026-12-19 para melhorar a animacao do Chat ao lado do
  // Professor: a pergunta surge com um pulo, os pontinhos
  // digitando chamam a resposta, a resposta se escreve linha
  // a linha com a balanca balanca de leve, o certo se desenha
  // e brilhos de duvida tirada fecham o ciclo. Na pose parada
  // de reducao de movimento tudo ja aparece legivel.
  void _balao(Canvas c, Rect rect, List<Color> cores, bool raboEsquerda,
      {double alfa = 1}) {
    final caminho = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(24)));
    final rabo = raboEsquerda
        ? (Path()
          ..moveTo(rect.left + 24, rect.bottom - 4)
          ..lineTo(rect.left + 8, rect.bottom + 18)
          ..lineTo(rect.left + 48, rect.bottom - 2)
          ..close())
        : (Path()
          ..moveTo(rect.right - 24, rect.bottom - 4)
          ..lineTo(rect.right - 8, rect.bottom + 18)
          ..lineTo(rect.right - 48, rect.bottom - 2)
          ..close());
    c.drawPath(rabo, p(cores.last.withValues(alpha: alfa)));
    c.drawPath(
        caminho,
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    for (final cor in cores) cor.withValues(alpha: alfa)
                  ])
              .createShader(rect));
    c.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(24)),
        p(Colors.white.withValues(alpha: .34 * alfa), 1.6));
  }

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    luzAmbiente(c, const Color(0xFF22D3EE));
    sombra(c, const Offset(104, 190), 126, 20);

    // Elementos juridicos discretos nas laterais, sem bolhas no meio.
    icone(c, Icons.account_balance_outlined, Offset(22, 112 + onda * 4), 25,
        const Color(0xFFA5F3FC).withValues(alpha: .72));
    icone(c, Icons.menu_book_outlined, Offset(181, 92 - onda2 * 4), 27,
        const Color(0xFFDDD6FE).withValues(alpha: .78));
    icone(c, Icons.gavel_outlined, Offset(178, 146 + onda * 3), 24,
        const Color(0xFFFDE68A).withValues(alpha: .72));

    // 1. A pergunta surge: balao roxo nasce pequeno com pulo
    // elastico e a interrogacao gira ate assentar.
    final surge = suave(fase(0, .14));
    final pulo = 1 + math.sin(surge * math.pi) * .12;
    final pergunta = Rect.fromLTWH(24, 24 + onda * 4, 72, 58);
    c.save();
    c.translate(pergunta.left + 14, pergunta.bottom + 14);
    c.scale((.55 + .45 * surge) * pulo);
    c.translate(-(pergunta.left + 14), -(pergunta.bottom + 14));
    _balao(c, pergunta,
        const [Color(0xFF8B5CF6), Color(0xFF6D28D9), Color(0xFF4C1D95)], true,
        alfa: .25 + .75 * surge);
    c.save();
    c.translate(pergunta.center.dx, pergunta.center.dy);
    c.rotate((1 - surge) * -.35);
    c.translate(-pergunta.center.dx, -pergunta.center.dy);
    icone(c, Icons.help_outline, pergunta.center, 38,
        Colors.white.withValues(alpha: .35 + .65 * surge));
    c.restore();
    c.restore();

    // 2 e 3. A resposta se escreve: o balao principal entra
    // deslizando de baixo, a balanca balanca enquanto pensa,
    // as linhas nascem da esquerda para a direita uma a uma e
    // os pontinhos digitando somem quando a escrita fecha.
    final entra = suave(fase(.10, .26));
    final resposta =
        Rect.fromLTWH(62, 76 - onda2 * 3 + (1 - entra) * 16, 118, 82);
    _balao(c, resposta,
        const [Colors.white, Color(0xFFE0F2FE), Color(0xFFBAE6FD)], false,
        alfa: .2 + .8 * entra);
    c.save();
    final centroBalanca =
        Offset(resposta.left + 34, resposta.center.dy - 8);
    c.translate(centroBalanca.dx, centroBalanca.dy - 20);
    c.rotate(onda * .07 * entra);
    c.translate(-centroBalanca.dx, -(centroBalanca.dy - 20));
    icone(c, Icons.balance_outlined, centroBalanca, 48,
        const Color(0xFF4338CA).withValues(alpha: .25 + .75 * entra));
    c.restore();
    for (var i = 0; i < 3; i++) {
      final larguraTotal = i == 1 ? 30.0 : 38.0;
      final escrita = suave(fase(.30 + i * .13, .48 + i * .13));
      if (escrita > 0) {
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(resposta.left + 64, resposta.top + 22 + i * 15,
                    larguraTotal * escrita, 6),
                const Radius.circular(99)),
            p(const Color(0xFF6366F1).withValues(alpha: .34 + i * .14)));
        // Ponta da caneta acesa no fim da linha sendo escrita.
        if (escrita < 1) {
          c.drawCircle(
              Offset(resposta.left + 64 + larguraTotal * escrita,
                  resposta.top + 25 + i * 15),
              3.2,
              p(const Color(0xFF22D3EE)));
        }
      }
    }
    final digitando = 1 - suave(fase(.62, .74));
    if (digitando > 0) {
      for (var i = 0; i < 3; i++) {
        final fase = (t * 3 + i / 3) % 1;
        final salto = math.sin(fase * math.pi) * 5;
        c.drawCircle(
            Offset(resposta.left + 68 + i * 17, resposta.bottom - 15 - salto),
            4.2,
            p(const Color(0xFF0891B2)
                .withValues(alpha: (.45 + fase * .45) * digitando * entra)));
      }
    }

    // 4. Confirmacao: o certo se desenha traco a traco dentro
    // do circulo que nasce com pulo, e brilhos de duvida tirada
    // sobem ao redor no fim do ciclo.
    final confirma = suave(fase(.70, .86));
    final centroCheck = Offset(151, 164 + onda * 2);
    final raioCheck = (23 + onda2 * 1.6) * (.6 + .4 * confirma);
    c.drawCircle(centroCheck, raioCheck + 7,
        p(const Color(0xFF2DD4BF).withValues(alpha: .18 * confirma)));
    c.drawCircle(
        centroCheck,
        raioCheck,
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF2DD4BF)
                        .withValues(alpha: .3 + .7 * confirma),
                    const Color(0xFF0F766E)
                        .withValues(alpha: .3 + .7 * confirma),
                  ])
              .createShader(
                  Rect.fromCircle(center: centroCheck, radius: raioCheck)));
    final desenho = suave(fase(.76, .94));
    final a = centroCheck + const Offset(-11, 1);
    final b = centroCheck + const Offset(-3, 9);
    final d = centroCheck + const Offset(13, -10);
    final check = Path()..moveTo(a.dx, a.dy);
    if (desenho <= .4) {
      final meio = Offset.lerp(a, b, desenho / .4)!;
      check.lineTo(meio.dx, meio.dy);
    } else {
      check.lineTo(b.dx, b.dy);
      final meio = Offset.lerp(b, d, (desenho - .4) / .6)!;
      check.lineTo(meio.dx, meio.dy);
    }
    c.drawPath(
        check,
        p(Colors.white.withValues(alpha: .35 + .65 * desenho), 5));
    final brilho = fase(.86, 1);
    if (brilho > 0) {
      for (var i = 0; i < 5; i++) {
        final angulo = -math.pi / 2 + (i - 2) * .62;
        final distancia = 30 + 16 * brilho;
        final o = centroCheck +
            Offset(math.cos(angulo) * distancia,
                math.sin(angulo) * distancia - 6 * brilho);
        final r = 4.5 * (1 - brilho) + 1.5;
        final estrela = Path()
          ..moveTo(o.dx, o.dy - r * 1.7)
          ..quadraticBezierTo(o.dx, o.dy, o.dx + r * 1.7, o.dy)
          ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r * 1.7)
          ..quadraticBezierTo(o.dx, o.dy, o.dx - r * 1.7, o.dy)
          ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r * 1.7)
          ..close();
        c.drawPath(
            estrela,
            p(const Color(0xFFFDE68A)
                .withValues(alpha: math.sin(brilho * math.pi) * .95)));
      }
    }
  }
}

/// Martelo bate na base, a folha da sumula treme de leve, o selo
/// SV assenta e as ondas de som saem do circulo de play. Comeco,
/// meio e fim no relogio unico da cena, sem brilho nem faisca.
class _SumulasPainter extends _BasePainter {
  _SumulasPainter(super.t);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    sombra(c, const Offset(104, 190), 126, 20);
    // Batida do martelo no comeco do ciclo.
    final batida = t < .18 ? math.sin(t / .18 * math.pi) : 0.0;
    final tremor = batida * 2.2;
    // Folha da sumula, branca, levemente inclinada.
    c.save();
    c.translate(96, 104 + tremor * .4);
    c.rotate(-.05 + onda * .012);
    final folha = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-52, -66, 104, 132), const Radius.circular(12));
    c.drawRRect(
        folha.shift(const Offset(0, 6)),
        Paint()
          ..color = Colors.black.withValues(alpha: .28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    c.drawRRect(
        folha,
        gradiente(const Rect.fromLTWH(-52, -66, 104, 132),
            const [Color(0xFFFFFFFF), Color(0xFFF1E7D7)]));
    // Cabecalho vermelho da folha com o selo SV.
    c.drawRRect(
        RRect.fromRectAndCorners(const Rect.fromLTWH(-52, -66, 104, 34),
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12)),
        gradiente(const Rect.fromLTWH(-52, -66, 104, 34),
            const [Color(0xFFFF5252), Color(0xFFE61942)]));
    final selo = TextPainter(
      text: const TextSpan(
        text: 'SV',
        style: TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    selo.paint(c, Offset(-selo.width / 2, -60));
    // Linhas do enunciado nascendo uma a uma.
    for (var i = 0; i < 4; i++) {
      final nasce = ((t * 1.6) - i * .16).clamp(0.0, 1.0);
      final largura = (i == 3 ? 52.0 : 78.0) * nasce;
      if (largura <= 2) continue;
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(-39, -16 + i * 17, largura, 7),
              const Radius.circular(4)),
          p(const Color(0xFF3F3F46).withValues(alpha: .75)));
    }
    c.restore();
    // Martelo batendo na base, a direita da folha.
    final giro = -.5 + batida * .55;
    c.save();
    c.translate(158, 118);
    c.rotate(giro);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-7, -6, 14, 62), const Radius.circular(7)),
        gradiente(const Rect.fromLTWH(-7, -6, 14, 62),
            const [Color(0xFFB07A45), Color(0xFF7C4A21)]));
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-30, -34, 60, 30), const Radius.circular(9)),
        gradiente(const Rect.fromLTWH(-30, -34, 60, 30),
            const [Color(0xFF8A5A2B), Color(0xFF5C3A17)]));
    c.drawRect(const Rect.fromLTWH(-30, -24, 60, 5),
        p(const Color(0xFFF5C542)));
    c.restore();
    // Base do martelo.
    c.drawOval(
        Rect.fromCenter(center: const Offset(158, 182), width: 64, height: 14),
        gradiente(Rect.fromCenter(
            center: const Offset(158, 182), width: 64, height: 14),
            const [Color(0xFF8A5A2B), Color(0xFF5C3A17)]));
    // Circulo de play com ondas de som, audio da sumula.
    final play = Offset(46, 156 + onda * 3);
    for (var i = 0; i < 2; i++) {
      final fase = (t + i * .5) % 1;
      c.drawArc(
          Rect.fromCircle(center: play, radius: 24 + fase * 20),
          -.8,
          1.6,
          false,
          p(Colors.white.withValues(alpha: (1 - fase) * .55), 3.4));
    }
    c.drawCircle(play, 21, p(Colors.white));
    final triangulo = Path()
      ..moveTo(play.dx - 6, play.dy - 9)
      ..lineTo(play.dx + 10, play.dy)
      ..lineTo(play.dx - 6, play.dy + 9)
      ..close();
    c.drawPath(triangulo, p(const Color(0xFFE61942)));
  }
}

/// Livro da lei aberto, pagina virando no meio do ciclo, linhas
/// do artigo nascendo e ondas de som saindo do circulo de play.
/// Sem brilho nem faisca, correcao de Mason em 2026-12-23.
class _LeiSecaPainter extends _BasePainter {
  _LeiSecaPainter(super.t);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    sombra(c, const Offset(104, 190), 126, 20);
    // Capa do livro, azul profundo, levemente inclinada.
    c.save();
    c.translate(100, 104 + onda * 1.6);
    c.rotate(-.03 + onda * .01);
    final capa = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-66, -72, 132, 144), const Radius.circular(14));
    c.drawRRect(
        capa.shift(const Offset(0, 6)),
        Paint()
          ..color = Colors.black.withValues(alpha: .28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    c.drawRRect(
        capa,
        gradiente(const Rect.fromLTWH(-66, -72, 132, 144),
            const [Color(0xFF2563EB), Color(0xFF1E3A8A)]));
    // Paginas abertas sobre a capa.
    final paginaEsq = Path()
      ..moveTo(0, -56)
      ..quadraticBezierTo(-28, -64, -54, -56)
      ..lineTo(-54, 56)
      ..quadraticBezierTo(-28, 48, 0, 56)
      ..close();
    final paginaDir = Path()
      ..moveTo(0, -56)
      ..quadraticBezierTo(28, -64, 54, -56)
      ..lineTo(54, 56)
      ..quadraticBezierTo(28, 48, 0, 56)
      ..close();
    c.drawPath(
        paginaEsq,
        gradiente(const Rect.fromLTWH(-54, -64, 54, 120),
            const [Color(0xFFF1E7D7), Color(0xFFFFFFFF)]));
    c.drawPath(
        paginaDir,
        gradiente(const Rect.fromLTWH(0, -64, 54, 120),
            const [Color(0xFFFFFFFF), Color(0xFFF1E7D7)]));
    c.drawLine(const Offset(0, -56), const Offset(0, 56),
        p(const Color(0xFFB45309).withValues(alpha: .5), 2.4));
    // Pagina virando no meio do ciclo.
    final vira = ((t - .35) / .3).clamp(0.0, 1.0);
    if (vira > 0 && vira < 1) {
      final curva = math.sin(vira * math.pi);
      final folha = Path()
        ..moveTo(0, -56)
        ..quadraticBezierTo(54 * (1 - vira * 2), -64 - curva * 14,
            54 * (1 - vira * 2), 56)
        ..quadraticBezierTo(28 * (1 - vira * 2), 48, 0, 56)
        ..close();
      c.drawPath(folha, p(Colors.white.withValues(alpha: .92)));
    }
    // Linhas do artigo nascendo uma a uma nas duas paginas.
    for (var i = 0; i < 5; i++) {
      final nasce = ((t * 1.6) - i * .14).clamp(0.0, 1.0);
      final largura = (i == 4 ? 30.0 : 40.0) * nasce;
      if (largura <= 2) continue;
      final y = -38.0 + i * 17;
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(-46, y, largura, 6.5),
              const Radius.circular(3.5)),
          p(const Color(0xFF3F3F46).withValues(alpha: .7)));
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(8, y, largura, 6.5),
              const Radius.circular(3.5)),
          p(const Color(0xFF1D4ED8).withValues(alpha: .65)));
    }
    // Selo da lei no topo da capa.
    final selo = TextPainter(
      text: const TextSpan(
        text: 'LEI',
        style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.4),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: const Offset(0, -66), width: 52, height: 22),
            const Radius.circular(11)),
        gradiente(
            Rect.fromCenter(
                center: const Offset(0, -66), width: 52, height: 22),
            const [Color(0xFFF59E0B), Color(0xFFB45309)]));
    selo.paint(c, Offset(-selo.width / 2, -66 - selo.height / 2));
    c.restore();
    // Circulo de play com ondas de som, audio da lei seca.
    final play = Offset(46, 160 + onda * 3);
    for (var i = 0; i < 2; i++) {
      final fase = (t + i * .5) % 1;
      c.drawArc(
          Rect.fromCircle(center: play, radius: 24 + fase * 20),
          -.8,
          1.6,
          false,
          p(Colors.white.withValues(alpha: (1 - fase) * .55), 3.4));
    }
    c.drawCircle(play, 21, p(Colors.white));
    final triangulo = Path()
      ..moveTo(play.dx - 6, play.dy - 9)
      ..lineTo(play.dx + 10, play.dy)
      ..lineTo(play.dx - 6, play.dy + 9)
      ..close();
    c.drawPath(triangulo, p(const Color(0xFF2563EB)));
  }
}

/// Folha da questao com o ponto de interrogacao no cabecalho,
/// alternativas nascendo uma a uma, o certo se desenhando na
/// correta no meio do ciclo e ondas de som saindo do play.
/// Sem brilho nem faisca, correcao de Mason em 2026-12-23.
class _QuestoesComentadasPainter extends _BasePainter {
  _QuestoesComentadasPainter(super.t);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    sombra(c, const Offset(104, 190), 126, 20);
    // Folha da questao, branca, levemente inclinada.
    c.save();
    c.translate(100, 104 + onda * 1.6);
    c.rotate(-.04 + onda * .012);
    final folha = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-54, -68, 108, 136), const Radius.circular(12));
    c.drawRRect(
        folha.shift(const Offset(0, 6)),
        Paint()
          ..color = Colors.black.withValues(alpha: .28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    c.drawRRect(
        folha,
        gradiente(const Rect.fromLTWH(-54, -68, 108, 136),
            const [Color(0xFFFFFFFF), Color(0xFFF1E7D7)]));
    // Cabecalho verde da folha com o ponto de interrogacao.
    c.drawRRect(
        RRect.fromRectAndCorners(const Rect.fromLTWH(-54, -68, 108, 34),
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12)),
        gradiente(const Rect.fromLTWH(-54, -68, 108, 34),
            const [Color(0xFF84CC16), Color(0xFF65A30D)]));
    final selo = TextPainter(
      text: const TextSpan(
        text: '?',
        style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    selo.paint(c, Offset(-selo.width / 2, -63));
    // Alternativas A, B e C nascendo uma a uma, a B e a
    // correta e ganha o certo desenhado no meio do ciclo.
    const letras = ['A', 'B', 'C'];
    for (var i = 0; i < 3; i++) {
      final nasce = ((t * 1.6) - i * .16).clamp(0.0, 1.0);
      if (nasce <= .05) continue;
      final y = -14.0 + i * 28;
      final correta = i == 1;
      final assenta = correta ? ((t - .45) / .25).clamp(0.0, 1.0) : 0.0;
      // Circulo da letra.
      c.drawCircle(
          Offset(-36, y + 7),
          10,
          p(correta && assenta > 0
              ? const Color(0xFF65A30D)
              : const Color(0xFFD4D4D8)));
      final letra = TextPainter(
        text: TextSpan(
          text: letras[i],
          style: TextStyle(
              color: correta && assenta > 0
                  ? Colors.white
                  : const Color(0xFF3F3F46),
              fontSize: 11,
              fontWeight: FontWeight.w400),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      letra.paint(c, Offset(-36 - letra.width / 2, y + 7 - letra.height / 2));
      // Linha do texto da alternativa.
      final largura = (i == 2 ? 44.0 : 58.0) * nasce;
      if (largura > 2) {
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(-18, y + 3, largura, 7),
                const Radius.circular(4)),
            p(const Color(0xFF3F3F46).withValues(alpha: .75)));
      }
      // Certo se desenhando na correta.
      if (correta && assenta > 0) {
        final marca = Path()
          ..moveTo(34, y + 7)
          ..lineTo(40, y + 13)
          ..lineTo(50, y - 1);
        final metrica = marca.computeMetrics().first;
        c.drawPath(
            metrica.extractPath(0, metrica.length * assenta),
            p(const Color(0xFF65A30D), 4.5));
      }
    }
    c.restore();
    // Circulo de play com ondas de som, audio do comentario.
    final play = Offset(46, 158 + onda * 3);
    for (var i = 0; i < 2; i++) {
      final fase = (t + i * .5) % 1;
      c.drawArc(
          Rect.fromCircle(center: play, radius: 24 + fase * 20),
          -.8,
          1.6,
          false,
          p(Colors.white.withValues(alpha: (1 - fase) * .55), 3.4));
    }
    c.drawCircle(play, 21, p(Colors.white));
    final triangulo = Path()
      ..moveTo(play.dx - 6, play.dy - 9)
      ..lineTo(play.dx + 10, play.dy)
      ..lineTo(play.dx - 6, play.dy + 9)
      ..close();
    c.drawPath(triangulo, p(const Color(0xFF65A30D)));
  }
}

/// Cornell: a folha se divide em perguntas, anotacoes e sintese.
/// As anotacoes se escrevem linha a linha, as perguntas pulam na
/// coluna da esquerda, o marcador varre a sintese no rodape e o
/// certo assenta no fim.
class _CornellPainter extends _BasePainter {
  _CornellPainter(super.t);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    luzAmbiente(c, const Color(0xFF93C5FD));
    sombra(c, const Offset(104, 190), 126, 20);
    c.save();
    c.translate(102, 102 + onda * 2.4);
    c.rotate(-.035 + onda * .014);
    final folha = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-66, -76, 132, 152), const Radius.circular(12));
    c.drawRRect(
        folha.shift(const Offset(0, 7)),
        Paint()
          ..color = Colors.black.withValues(alpha: .30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    c.drawRRect(
        folha,
        gradiente(const Rect.fromLTWH(-66, -76, 132, 152),
            const [Colors.white, Color(0xFFEFF6FF)]));
    // Cabecalho do metodo.
    c.drawRRect(
        RRect.fromRectAndCorners(const Rect.fromLTWH(-66, -76, 132, 26),
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12)),
        gradiente(const Rect.fromLTWH(-66, -76, 132, 26),
            const [Color(0xFF3B82F6), Color(0xFF2563EB)]));
    texto(c, 'CORNELL', const Offset(0, -63), 13, Colors.white);
    // Coluna de perguntas, area de anotacoes e sintese.
    c.drawRect(const Rect.fromLTWH(-66, -50, 44, 92),
        p(const Color(0xFFDBEAFE)));
    c.drawRect(const Rect.fromLTWH(-66, 42, 132, 34),
        p(const Color(0xFFFEF3C7)));
    c.drawLine(const Offset(-22, -50), const Offset(-22, 42),
        p(const Color(0xFF93C5FD), 2.4));
    c.drawLine(const Offset(-66, 42), const Offset(66, 42),
        p(const Color(0xFFF59E0B), 2.4));
    // Anotacoes se escrevendo, linha a linha.
    for (var i = 0; i < 5; i++) {
      final escrita = suave(fase(.06 + i * .10, .24 + i * .10));
      if (escrita <= 0) continue;
      final y = -36.0 + i * 17;
      final largura = (i == 4 ? 52.0 : 74.0) * escrita;
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(-12, y, largura, 6), const Radius.circular(99)),
          p(const Color(0xFF2563EB).withValues(alpha: .38 + i * .09)));
      if (escrita < 1) {
        c.drawCircle(Offset(-12 + largura, y + 3), 3.4,
            p(const Color(0xFF0EA5E9)));
      }
    }
    // Perguntas pulando na coluna, uma depois da outra.
    for (var i = 0; i < 3; i++) {
      final nasce = suave(fase(.18 + i * .16, .36 + i * .16));
      if (nasce <= 0) continue;
      final salto = math.sin(nasce * math.pi) * 7;
      final centro = Offset(-44, -32 + i * 30 - salto);
      c.drawCircle(centro, 12 * (.6 + .4 * nasce),
          p(const Color(0xFF2563EB).withValues(alpha: nasce)));
      texto(c, '?', centro, 15, Colors.white.withValues(alpha: nasce));
    }
    // Marcador varrendo a sintese e a frase dela nascendo.
    final varre = suave(fase(.58, .84));
    if (varre > 0) {
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(-56, 52, 96 * varre, 13),
              const Radius.circular(99)),
          p(const Color(0xFFFDE68A)));
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(-56, 56, 78 * varre, 5),
              const Radius.circular(99)),
          p(const Color(0xFF92400E).withValues(alpha: .65)));
      // Ponta do marcador acompanhando a varredura.
      final ponta = Offset(-56 + 96 * varre, 58);
      c.save();
      c.translate(ponta.dx, ponta.dy);
      c.rotate(-.7);
      c.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(-5, -34, 10, 34),
              const Radius.circular(4)),
          p(const Color(0xFFF59E0B)));
      c.restore();
    }
    c.restore();
    certo(c, Offset(168, 158 + onda2 * 2), 17, fase(.84, .98),
        const Color(0xFF16A34A));
  }
}

/// Feynman: o professor explica falando, o balao desenha a ideia
/// simples linha a linha e a lampada de quem ouve acende no fim.
class _FeynmanPainter extends _BasePainter {
  _FeynmanPainter(super.t);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    luzAmbiente(c, const Color(0xFFFCD34D));
    sombra(c, const Offset(104, 190), 126, 20);
    // Balao da explicacao simples, nascendo com pulo.
    final surge = suave(fase(0, .16));
    final balao = Rect.fromLTWH(66, 20 + onda * 3, 118, 86);
    c.save();
    c.translate(balao.left + 16, balao.bottom + 16);
    c.scale((.6 + .4 * surge) * (1 + math.sin(surge * math.pi) * .08));
    c.translate(-(balao.left + 16), -(balao.bottom + 16));
    final rabo = Path()
      ..moveTo(balao.left + 22, balao.bottom - 4)
      ..lineTo(balao.left + 4, balao.bottom + 20)
      ..lineTo(balao.left + 46, balao.bottom - 2)
      ..close();
    c.drawPath(rabo, p(const Color(0xFFFFFBEB)));
    c.drawRRect(
        RRect.fromRectAndRadius(balao, const Radius.circular(22)),
        gradiente(balao, const [Colors.white, Color(0xFFFFF7D6)]));
    c.drawRRect(
        RRect.fromRectAndRadius(balao, const Radius.circular(22)),
        p(const Color(0xFFF59E0B).withValues(alpha: .55), 2));
    // Desenho simples dentro do balao: a balanca se desenhando.
    final desenha = suave(fase(.18, .46));
    final centroBalanca = Offset(balao.left + 34, balao.center.dy);
    c.save();
    c.translate(centroBalanca.dx, centroBalanca.dy - 18);
    c.rotate(onda * .06);
    c.translate(-centroBalanca.dx, -(centroBalanca.dy - 18));
    icone(c, Icons.balance_outlined, centroBalanca, 52 * desenha,
        const Color(0xFFB45309).withValues(alpha: desenha));
    c.restore();
    // Frases simples se escrevendo ao lado do desenho.
    for (var i = 0; i < 3; i++) {
      final escrita = suave(fase(.34 + i * .13, .54 + i * .13));
      if (escrita <= 0) continue;
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(balao.left + 64, balao.top + 20 + i * 17,
                  (i == 1 ? 34.0 : 44.0) * escrita, 6),
              const Radius.circular(99)),
          p(const Color(0xFFD97706).withValues(alpha: .40 + i * .16)));
    }
    c.restore();
    // Ondas da voz saindo da boca de quem explica.
    for (var i = 0; i < 2; i++) {
      final faseOnda = (t * 1.6 + i * .5) % 1;
      c.drawArc(
          Rect.fromCircle(
              center: const Offset(58, 118), radius: 12 + faseOnda * 20),
          -.8,
          1.6,
          false,
          p(const Color(0xFFFDE68A)
              .withValues(alpha: (1 - faseOnda) * .75),
              3));
    }
    // Quem explica: corpo, rosto falando e braco apontando.
    final corpo = Path()
      ..moveTo(14, 202)
      ..quadraticBezierTo(18, 142, 42, 130)
      ..lineTo(74, 130)
      ..quadraticBezierTo(96, 144, 100, 202)
      ..close();
    c.drawPath(
        corpo,
        gradiente(const Rect.fromLTWH(12, 128, 90, 76),
            const [Color(0xFFF59E0B), Color(0xFFB45309), Color(0xFF78350F)]));
    final aponta = Offset(104 + onda * 4, 122 + onda2 * 3);
    c.drawLine(const Offset(88, 142), aponta, p(const Color(0xFFB45309), 17));
    c.drawCircle(aponta, 9, p(const Color(0xFFF2B28C)));
    final cabeca = Offset(57 + onda * 1.6, 96 + onda2 * 1.2);
    c.drawCircle(cabeca + const Offset(0, -6), 40, p(const Color(0xFF3B2416)));
    rosto(c, cabeca, 33, const Color(0xFFF2B28C));
    final cabelo = Path()
      ..moveTo(cabeca.dx - 35, cabeca.dy - 10)
      ..quadraticBezierTo(
          cabeca.dx - 20, cabeca.dy - 44, cabeca.dx + 8, cabeca.dy - 40)
      ..quadraticBezierTo(
          cabeca.dx + 34, cabeca.dy - 36, cabeca.dx + 35, cabeca.dy - 8)
      ..quadraticBezierTo(
          cabeca.dx + 14, cabeca.dy - 24, cabeca.dx - 10, cabeca.dy - 21)
      ..quadraticBezierTo(
          cabeca.dx - 28, cabeca.dy - 22, cabeca.dx - 35, cabeca.dy - 10)
      ..close();
    c.drawPath(cabelo, p(const Color(0xFF3B2416)));
    // Quem ouve, embaixo a direita: a duvida vira lampada acesa.
    final ouvinte = Offset(158, 160 + onda2 * 2);
    c.drawCircle(ouvinte, 25, p(const Color(0xFF92400E)));
    rosto(c, ouvinte, 21, const Color(0xFFC68642));
    final acende = suave(fase(.68, .88));
    if (acende > 0) {
      final lampada = ouvinte + Offset(26, -34 - acende * 4);
      c.drawCircle(lampada, 20 * acende,
          p(const Color(0xFFFDE68A).withValues(alpha: .30 * acende)));
      for (var i = 0; i < 6; i++) {
        final angulo = i * math.pi / 3 + onda * .12;
        c.drawLine(
            lampada + Offset(math.cos(angulo) * 15, math.sin(angulo) * 15),
            lampada +
                Offset(math.cos(angulo) * (15 + 7 * acende),
                    math.sin(angulo) * (15 + 7 * acende)),
            p(const Color(0xFFFBBF24).withValues(alpha: acende), 2.6));
      }
      icone(c, Icons.lightbulb, lampada, 27 * (.6 + .4 * acende),
          const Color(0xFFF59E0B));
    } else {
      texto(c, '?', ouvinte + const Offset(27, -32), 24,
          const Color(0xFFFDE68A));
    }
  }
}

/// SQ3R: cinco degraus, um gesto por degrau, e a bolinha do
/// estudo subindo ate a bandeira da revisao.
/// Comparativas: duas colunas na gangorra do VS, linhas se
/// preenchendo alternadas e o certo marcando a diferenca.
class _ComparativasPainter extends _BasePainter {
  _ComparativasPainter(super.t);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    luzAmbiente(c, const Color(0xFFF9A8D4));
    sombra(c, const Offset(104, 190), 128, 20);
    // Gangorra: um lado sobe enquanto o outro desce.
    final gangorra = onda * 9;
    void coluna(double x, double sobe, Color cor, String letra,
        int linhas, double atraso) {
      c.save();
      c.translate(x + 31, 104 + sobe);
      c.rotate((x < 100 ? -1 : 1) * .035 + onda * .012);
      final folha = RRect.fromRectAndRadius(
          const Rect.fromLTWH(-31, -70, 62, 140), const Radius.circular(11));
      c.drawRRect(
          folha.shift(const Offset(0, 6)),
          Paint()
            ..color = Colors.black.withValues(alpha: .28)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
      c.drawRRect(folha,
          gradiente(const Rect.fromLTWH(-31, -70, 62, 140),
              const [Colors.white, Color(0xFFF8FAFC)]));
      c.drawRRect(
          RRect.fromRectAndCorners(const Rect.fromLTWH(-31, -70, 62, 30),
              topLeft: const Radius.circular(11),
              topRight: const Radius.circular(11)),
          gradiente(Rect.fromLTWH(-31, -70, 62, 30),
              [cor, Color.lerp(cor, Colors.black, .25)!]));
      texto(c, letra, const Offset(0, -55), 17, Colors.white);
      for (var i = 0; i < linhas; i++) {
        final escrita = suave(fase(atraso + i * .14, atraso + .18 + i * .14));
        if (escrita <= 0) continue;
        final y = -28.0 + i * 21;
        c.drawCircle(Offset(-20, y + 3), 3.2, p(cor));
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(-12, y, (i == linhas - 1 ? 26.0 : 36.0) * escrita, 6),
                const Radius.circular(99)),
            p(cor.withValues(alpha: .36 + i * .12)));
      }
      c.restore();
    }

    coluna(30, gangorra, const Color(0xFF2563EB), 'A', 4, .04);
    coluna(108, -gangorra, const Color(0xFFDB2777), 'B', 3, .12);
    // Base da gangorra.
    final base = Path()
      ..moveTo(84, 190)
      ..lineTo(104, 164)
      ..lineTo(124, 190)
      ..close();
    c.drawPath(base, p(const Color(0xFF831843)));
    c.drawLine(Offset(58, 176 + gangorra * .7), Offset(150, 176 - gangorra * .7),
        p(const Color(0xFFF9A8D4), 6));
    // VS pulsando no meio, girando de leve.
    final vs = Offset(104, 92 + onda2 * 3);
    final pulso = 1 + onda.abs() * .09;
    c.drawCircle(vs, 27 * pulso, p(Colors.white.withValues(alpha: .22)));
    c.save();
    c.translate(vs.dx, vs.dy);
    c.rotate(onda * .10);
    c.drawCircle(Offset.zero, 21 * pulso,
        gradiente(Rect.fromCircle(center: Offset.zero, radius: 21),
            const [Color(0xFFF472B6), Color(0xFFBE185D)]));
    texto(c, 'VS', Offset.zero, 16, Colors.white);
    c.restore();
    certo(c, Offset(170, 162 - gangorra), 15, fase(.78, .94),
        const Color(0xFF16A34A));
  }
}

/// Fluxogramas: o caminho da decisao acende caixa a caixa, a
/// bolinha viaja pelas setas e o sim fecha a historia.
class _FluxogramasPainter extends _BasePainter {
  _FluxogramasPainter(super.t);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 200;
    c.scale(s);
    luzAmbiente(c, const Color(0xFFBEF264));
    sombra(c, const Offset(104, 192), 126, 18);
    // Nos do caminho: inicio, decisao, sim e fim.
    final inicio = const Offset(104, 34);
    final decisao = const Offset(104, 92);
    final sim = const Offset(152, 140);
    final nao = const Offset(50, 140);
    final fim = const Offset(104, 176);
    final caminho = [inicio, decisao, sim, fim];
    // Setas apagadas de fundo, incluindo o ramo do nao.
    void seta(Offset de, Offset para, Color cor, double largura) {
      c.drawLine(de, para, p(cor, largura));
      final angulo = math.atan2(para.dy - de.dy, para.dx - de.dx);
      for (final lado in [-1.0, 1.0]) {
        c.drawLine(
            para,
            para +
                Offset(math.cos(angulo + lado * 2.65) * 11,
                    math.sin(angulo + lado * 2.65) * 11),
            p(cor, largura));
      }
    }

    seta(inicio + const Offset(0, 15), decisao + const Offset(0, -24),
        Colors.white.withValues(alpha: .35), 3);
    seta(decisao + const Offset(-24, 10), nao + const Offset(16, -12),
        const Color(0xFFFCA5A5).withValues(alpha: .55), 3);
    seta(decisao + const Offset(24, 10), sim + const Offset(-16, -12),
        Colors.white.withValues(alpha: .35), 3);
    seta(sim + const Offset(-12, 14), fim + const Offset(22, -8),
        Colors.white.withValues(alpha: .35), 3);
    // Trecho aceso acompanhando a bolinha.
    final viagem = (t * 1.05).clamp(0.0, 1.0) * 3;
    final trecho = viagem.floor().clamp(0, 2);
    final entre = viagem - trecho;
    for (var i = 0; i < trecho; i++) {
      seta(caminho[i], caminho[i + 1], const Color(0xFFFDE68A), 4);
    }
    final bolinha =
        Offset.lerp(caminho[trecho], caminho[trecho + 1], suave(entre))!;
    seta(caminho[trecho], bolinha, const Color(0xFFFDE68A), 4);
    // Caixa de inicio.
    void caixa(Offset centro, double largura, String rotulo, Color cor,
        bool acesa) {
      final rect = Rect.fromCenter(center: centro, width: largura, height: 30);
      c.drawRRect(
          RRect.fromRectAndRadius(rect.shift(const Offset(0, 4)),
              const Radius.circular(10)),
          p(Colors.black.withValues(alpha: .25)));
      c.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(10)),
          gradiente(rect, [
            Color.lerp(cor, Colors.white, acesa ? .18 : .45)!,
            cor,
          ]));
      texto(c, rotulo, centro, 12.5, Colors.white);
    }

    caixa(inicio, 74, 'INÍCIO', const Color(0xFF65A30D), viagem >= 0);
    // Losango da decisao, pulsando quando a bolinha passa.
    final pulsoDecisao =
        1 + math.sin(fase(.30, .55) * math.pi) * .13;
    final losango = Path()
      ..moveTo(decisao.dx, decisao.dy - 27 * pulsoDecisao)
      ..lineTo(decisao.dx + 40 * pulsoDecisao, decisao.dy)
      ..lineTo(decisao.dx, decisao.dy + 27 * pulsoDecisao)
      ..lineTo(decisao.dx - 40 * pulsoDecisao, decisao.dy)
      ..close();
    c.drawPath(losango.shift(const Offset(0, 4)),
        p(Colors.black.withValues(alpha: .25)));
    c.drawPath(
        losango,
        gradiente(Rect.fromCenter(center: decisao, width: 80, height: 54),
            const [Color(0xFFFBBF24), Color(0xFFD97706)]));
    texto(c, '?', decisao, 24, Colors.white);
    caixa(nao, 58, 'NÃO', const Color(0xFFDC2626), false);
    caixa(sim, 58, 'SIM', const Color(0xFF16A34A), viagem >= 2);
    caixa(fim, 74, 'FIM', const Color(0xFF365314), viagem >= 2.85);
    // Bolinha viajante por cima de tudo.
    c.drawCircle(bolinha, 11, p(const Color(0xFFFDE68A).withValues(alpha: .35)));
    c.drawCircle(bolinha, 7.5, p(const Color(0xFFF59E0B)));
    c.drawCircle(bolinha + const Offset(-2.5, -2.5), 2.4, p(Colors.white));
    certo(c, Offset(168, 176 + onda2 * 2), 15, fase(.86, 1),
        const Color(0xFF16A34A));
  }
}

