import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Micro animacoes leves e elegantes da folha do artigo, ordem de
/// Mason em 2026-12-20: a cena vazada flutua de leve, os blocos
/// entram com respiro e os selos pulsam sem chamar atencao.
/// Tudo para com a reducao de movimento do aparelho e o ticker
/// da aba escondida ja pausa a flutuacao fora da tela.
class FlutuanteElegante extends StatefulWidget {
  const FlutuanteElegante({
    super.key,
    required this.child,
    this.amplitude = 5,
    this.duracao = const Duration(milliseconds: 3400),
  });

  final Widget child;
  final double amplitude;
  final Duration duracao;

  @override
  State<FlutuanteElegante> createState() => _FlutuanteEleganteState();
}

class _FlutuanteEleganteState extends State<FlutuanteElegante>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: widget.duracao,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
      _controle.value = 0;
    } else if (!_controle.isAnimating) {
      _controle.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controle,
        builder: (contexto, crianca) {
          final onda = Curves.easeInOut.transform(_controle.value);
          return Transform.translate(
            offset: Offset(0, -widget.amplitude * onda),
            child: Transform.scale(
              scale: 1 + 0.012 * onda,
              child: crianca,
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Entrada suave com atraso em cascata, sem deslocar o layout:
/// so opacidade, subida curta e escala quase imperceptivel.
class EntradaElegante extends StatelessWidget {
  const EntradaElegante({
    super.key,
    required this.child,
    this.indice = 0,
  });

  final Widget child;
  final int indice;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final atraso = math.min(indice, 8) * 70;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 520 + atraso),
      curve: Interval(
        atraso / (520 + atraso),
        1,
        curve: Curves.easeOutCubic,
      ),
      builder: (contexto, valor, crianca) => Opacity(
        opacity: valor,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - valor)),
          child: Transform.scale(
            scale: 0.985 + 0.015 * valor,
            alignment: Alignment.topLeft,
            child: crianca,
          ),
        ),
      ),
      child: child,
    );
  }
}

/// Pulso discreto para selo e numero, escala de 1 ate 1,06.
class PulsoSuave extends StatefulWidget {
  const PulsoSuave({super.key, required this.child});

  final Widget child;

  @override
  State<PulsoSuave> createState() => _PulsoSuaveState();
}

class _PulsoSuaveState extends State<PulsoSuave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
      _controle.value = 0;
    } else if (!_controle.isAnimating) {
      _controle.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controle,
      builder: (contexto, crianca) => Transform.scale(
        scale: 1 + 0.06 * Curves.easeInOut.transform(_controle.value),
        child: crianca,
      ),
      child: widget.child,
    );
  }
}

/// Ondas sonoras saindo da parte vermelha da narracao, ordem de
/// Mason em 2026-12-20: quando a pessoa aperta Ouvir e a narracao
/// esta carregando ou tocando, tres aneis vermelhos nascem no
/// circulo, crescem para fora e somem, um atras do outro, como
/// som saindo do botao. Pausou ou encerrou, as ondas somem na
/// hora e o botao volta ao desenho parado. Com reducao de
/// movimento fica um anel parado discreto, sem crescer.
class OndasSonorasNarracao extends StatefulWidget {
  const OndasSonorasNarracao({
    super.key,
    required this.child,
    required this.ativa,
    required this.cor,
    required this.tamanho,
  });

  final Widget child;

  /// Verdadeiro so com a narracao carregando ou tocando.
  final bool ativa;
  final Color cor;

  /// Diametro do circulo vermelho de onde as ondas saem.
  final double tamanho;

  @override
  State<OndasSonorasNarracao> createState() =>
      _OndasSonorasNarracaoState();
}

class _OndasSonorasNarracaoState extends State<OndasSonorasNarracao>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  void _ajustarRelogio() {
    final parado = MediaQuery.disableAnimationsOf(context);
    if (widget.ativa && !parado) {
      if (!_controle.isAnimating) _controle.repeat();
    } else {
      _controle.stop();
      _controle.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ajustarRelogio();
  }

  @override
  void didUpdateWidget(OndasSonorasNarracao anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.ativa != widget.ativa) _ajustarRelogio();
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  Widget _anel(double fase) {
    final diametro = widget.tamanho * (1 + 0.62 * fase);
    return IgnorePointer(
      child: Container(
        key: const Key('anel-onda-sonora'),
        width: diametro,
        height: diametro,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: widget.cor.withValues(alpha: 0.55 * (1 - fase)),
            width: 2,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Caixa fixa sempre, ordem de Mason em 2026-12-21: o botao
    // nunca pula ao apertar play, so a onda ao redor se mexe.
    final caixa = widget.tamanho * 1.62;
    if (!widget.ativa) {
      return SizedBox(
        width: caixa,
        height: caixa,
        child: Center(child: widget.child),
      );
    }
    final parado = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: caixa,
      height: caixa,
      child: Stack(
        key: const Key('ondas-sonoras-narracao'),
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (parado)
            _anel(0.35)
          else
            AnimatedBuilder(
              animation: _controle,
              builder: (contexto, _) => Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  for (var i = 0; i < 3; i++)
                    _anel((_controle.value + i / 3) % 1),
                ],
              ),
            ),
          widget.child,
        ],
      ),
    );
  }
}
