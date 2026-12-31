// Sem entrada hoje: personagem reserva do Horus, fora do
// grafo a partir do main. Nao apagar sem ordem de Wesley.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Coruja oficial do Horus, mesma arte de paletó, gravata vermelha,
/// broche OAB e martelo usada no Vacatio. A animação mantém a arte
/// intacta e dá vida com respiração, balanço, inclinação e brilho.
class PersonagemHorus2D extends StatefulWidget {
  const PersonagemHorus2D({super.key, this.tamanho = 170});

  final double tamanho;

  @override
  State<PersonagemHorus2D> createState() => _PersonagemHorus2DState();
}

class _PersonagemHorus2DState extends State<PersonagemHorus2D>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );

  bool _movimentoLigado(BuildContext context) =>
      TickerMode.valuesOf(context).enabled && !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Com reducao de movimento ou fora da tela o controlador para de
    // verdade. Antes ele repetia para sempre e reconstruia a coruja
    // a cada quadro mesmo com a pose fixa de reducao.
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
    final tamanho = math.max(0.0, widget.tamanho);
    final animando = _movimentoLigado(context);
    return Semantics(
      image: true,
      label: 'Horus, coruja de paletó e gravata vermelha',
      child: ExcludeSemantics(
        child: SizedBox(
          width: tamanho,
          height: tamanho,
          child: Stack(clipBehavior: Clip.none, children: [
            // Sombra parada fora da animacao: o blur dela nao repinta
            // a cada quadro junto com a coruja.
            Positioned(
              left: tamanho * .16,
              right: tamanho * .10,
              bottom: tamanho * .015,
              child: Container(
                height: tamanho * .075,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .30),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .28),
                      blurRadius: 18,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controle,
                  builder: (context, _) {
                    final t = animando ? _controle.value : .18;
                    final onda = math.sin(t * math.pi * 2);
                    final onda2 = math.sin(t * math.pi * 4 + .7);
                    return Stack(clipBehavior: Clip.none, children: [
                      Positioned.fill(
                        child: Transform.translate(
                          offset: Offset(onda * 2.2, -4 - onda2.abs() * 4.5),
                          child: Transform.rotate(
                            angle: onda * .025,
                            alignment: Alignment.bottomCenter,
                            child: Transform.scale(
                              scale: 1 + onda2 * .012,
                              alignment: Alignment.bottomCenter,
                              child: Image.asset(
                                'assets/images/horus-owl.webp',
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.medium,
                                cacheWidth: (tamanho *
                                        MediaQuery.devicePixelRatioOf(context))
                                    .round()
                                    .clamp(1, 1024),
                              ),
                            ),
                          ),
                        ),
                      ),
                      for (var i = 0; i < 3; i++)
                        Positioned(
                          left: tamanho * (.08 + i * .34),
                          top: tamanho *
                              (.12 +
                                  .08 *
                                      math
                                          .sin(t * math.pi * 2 + i * 2.1)
                                          .abs()),
                          child: Icon(
                            i == 1
                                ? Icons.auto_awesome
                                : Icons.star_rounded,
                            color: const Color(0xFFFDE68A).withValues(
                                alpha: .35 +
                                    .45 *
                                        math.sin(t * math.pi * 2 + i).abs()),
                            size: tamanho * (i == 1 ? .075 : .055),
                          ),
                        ),
                    ]);
                  },
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
