import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Animacoes da lista de artigos iguais as do aplicativo real.
///
/// Cascata de entrada de 0,42 segundo, atraso de 22 milissegundos por item
/// ate o nono, subindo 14 pixels e crescendo de 0,985 para 1. Reflexo
/// percorrendo o card e o selo do numero nos seis primeiros itens, em
/// 2,6 segundos, uma unica vez. So os primeiros itens animam, para a lista
/// longa nao engasgar, e reducao de movimento deixa tudo parado.
class CascataArtigoVacatio extends StatefulWidget {
  const CascataArtigoVacatio({
    super.key,
    required this.indice,
    required this.child,
    this.hover = false,
  });

  final int indice;
  final Widget child;
  final bool hover;

  @override
  State<CascataArtigoVacatio> createState() => _CascataArtigoVacatioState();
}

class _CascataArtigoVacatioState extends State<CascataArtigoVacatio>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  Timer? _atraso;
  bool _iniciou = false;
  bool _sobre = false;

  bool get _anima => widget.indice < 13;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciou) return;
    _iniciou = true;
    if (!_anima || MediaQuery.disableAnimationsOf(context)) {
      _controle.value = 1;
      return;
    }
    final espera = (widget.indice.clamp(0, 8)) * 22;
    _atraso = Timer(Duration(milliseconds: espera), () {
      if (mounted) _controle.forward();
    });
  }

  @override
  void dispose() {
    _atraso?.cancel();
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_anima || MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    Widget conteudo = widget.child;
    if (widget.hover) {
      conteudo = MouseRegion(
        onEnter: (_) => setState(() => _sobre = true),
        onExit: (_) => setState(() => _sobre = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _sobre ? -1 : 0, 0),
          child: conteudo,
        ),
      );
    }
    // Transicoes nativas do Flutter: FadeTransition e ScaleTransition
    // evitam o saveLayer do Opacity animado e nao reconstroem o card.
    // O deslocamento continua em pixels, igual ao visual aprovado.
    final curva = CurvedAnimation(
      parent: _controle,
      curve: Curves.easeOutCubic,
    );
    final filhoAnimado = FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _controle,
          curve: const Interval(0, .6, curve: Curves.linear),
        ),
      ),
      child: ScaleTransition(
        scale: Tween<double>(begin: .985, end: 1).animate(curva),
        child: conteudo,
      ),
    );
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: curva,
        child: filhoAnimado,
        builder: (context, filho) => Transform.translate(
          offset: Offset(0, 14 * (1 - curva.value)),
          child: filho,
        ),
      ),
    );
  }
}

/// Reflexo que percorre o card ou o selo, igual ao animate-card-shine do
/// Aplicativo real, na cor clara do vermelho dos Estudos Juridicos.
/// Reflexo uma unica vez, sem repetir e sem pesar a rolagem.
class ReflexoArtigoVacatio extends StatefulWidget {
  const ReflexoArtigoVacatio({
    super.key,
    required this.ativo,
    required this.child,
    this.raio = 16,
    this.fracao = 1 / 3,
    this.intensidade = .15,
  });

  final bool ativo;
  final Widget child;
  final double raio;
  final double fracao;
  final double intensidade;

  @override
  State<ReflexoArtigoVacatio> createState() => _ReflexoArtigoVacatioState();
}

class _ReflexoArtigoVacatioState extends State<ReflexoArtigoVacatio>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  Timer? _atraso;
  bool _iniciou = false;

  void _tentarIniciar() {
    // So marca como iniciado quando o reflexo foi de fato agendado.
    // Antes, nascer inativo ou com reducao de movimento desligava o
    // reflexo para sempre, mesmo ativando depois.
    if (_iniciou || !widget.ativo) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _iniciou = true;
    _atraso = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _controle.forward();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tentarIniciar();
  }

  @override
  void didUpdateWidget(ReflexoArtigoVacatio oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.ativo && widget.ativo) _tentarIniciar();
  }

  @override
  void dispose() {
    _atraso?.cancel();
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.ativo || MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(widget.raio),
                // Medir uma vez fora da animacao: o LayoutBuilder dentro
                // do AnimatedBuilder remedía o card a cada quadro.
                child: LayoutBuilder(
                  builder: (context, limites) {
                    if (!limites.maxWidth.isFinite || limites.maxWidth <= 0) {
                      return const SizedBox.shrink();
                    }
                    final faixa = limites.maxWidth *
                        widget.fracao.clamp(0.05, 1.0);
                    final intensidade = widget.intensidade.clamp(0.0, 1.0);
                    return RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _controle,
                        builder: (context, _) {
                          final t =
                              Curves.easeInOut.transform(_controle.value);
                          final opacidade = _controle.value < .2
                              ? _controle.value / .2
                              : 1 - ((_controle.value - .2) / .8);
                          return Stack(
                            children: [
                              Positioned(
                                key: const Key('reflexo-artigo-vacatio'),
                                top: 0,
                                bottom: 0,
                                left: -faixa + t * faixa * 5,
                                width: faixa,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        const Color(0xFFFFC2CE).withValues(
                                          alpha: intensidade *
                                              opacidade.clamp(0.0, 1.0),
                                        ),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
