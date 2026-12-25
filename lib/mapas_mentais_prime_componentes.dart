// Parte de mapas_mentais_prime.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar mapas_mentais_prime.dart.

part of 'mapas_mentais_prime.dart';

/// Botao Acessar amarelo da escolha de formato, ordem de Mason
/// em 2026-12-19: sai o check amarelo de pronto e entram os
/// quatro formatos com Acessar e seta. Um reflexo claro varre
/// o botao uma vez so, em cascata pela ordem dos cards, sem
/// repetir, e para de verdade com reducao de movimento.
class _BotaoAcessarFormato extends StatefulWidget {
  const _BotaoAcessarFormato({
    super.key,
    required this.principal,
    required this.pronto,
    required this.ordem,
  });

  final bool principal;
  final bool pronto;
  final int ordem;

  @override
  State<_BotaoAcessarFormato> createState() => _BotaoAcessarFormatoState();
}

class _BotaoAcessarFormatoState extends State<_BotaoAcessarFormato>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle;
  late final Animation<double> _reflexo;
  bool _iniciou = false;

  @override
  void initState() {
    super.initState();
    _controle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1750),
    );
    final inicio = (widget.ordem * 0.16).clamp(0.0, 0.55);
    _reflexo = CurvedAnimation(
      parent: _controle,
      curve: Interval(inicio, inicio + 0.42, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciou) return;
    _iniciou = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.value = 1;
    } else {
      _controle.forward();
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final principal = widget.principal;
    return AnimatedBuilder(
      animation: _reflexo,
      builder: (context, _) {
        final t = _reflexo.value;
        return Container(
          height: principal ? 38 : 32,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFE14D), Color(0xFFFFD400)],
            ),
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFD400)
                    .withValues(alpha: widget.pronto ? 0.32 : 0.18),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: principal ? 16 : 12,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Acessar',
                        style: TextStyle(
                          color: const Color(0xFF062A5E),
                          fontSize: principal ? 13 : 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: const Color(0xFF062A5E),
                        size: principal ? 17 : 15,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: -12,
                  bottom: -12,
                  left: -56 + t * 190,
                  child: Transform.rotate(
                    angle: 0.32,
                    child: Container(
                      width: 34,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: 0.55),
                            Colors.white.withValues(alpha: 0),
                          ],
                        ),
                      ),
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

/// Termos juridicos subindo atras do conteudo do card grande
/// roxo do Mapa Mental, ordem de Mason em 2026-12-19: o card
/// principal ganha vida com palavras do Direito subindo devagar
/// em segundo plano, sem capturar toque, sem entrar na
/// semantica e parando de verdade com reducao de movimento.
/// So no card principal, nunca nos outros formatos.
class _TermosJuridicosSubindo extends StatefulWidget {
  const _TermosJuridicosSubindo();

  @override
  State<_TermosJuridicosSubindo> createState() =>
      _TermosJuridicosSubindoState();
}

class _TermosJuridicosSubindoState extends State<_TermosJuridicosSubindo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle;
  bool _iniciou = false;

  // Termo, posicao horizontal, atraso no ciclo, tamanho e cor.
  static const _termos = <(String, double, double, double, Color)>[
    ('JUSTIÇA', 0.04, 0.00, 11, Color(0xFFC084FC)),
    ('LEI', 0.78, 0.14, 10, Color(0xFFFFD400)),
    ('ARTIGO', 0.58, 0.28, 9.5, Color(0xFFFFFFFF)),
    ('DOUTRINA', 0.10, 0.42, 9.5, Color(0xFFC084FC)),
    ('JURISPRUDÊNCIA', 0.46, 0.56, 9, Color(0xFFFFFFFF)),
    ('CONSTITUIÇÃO', 0.06, 0.70, 9, Color(0xFFFFD400)),
    ('DIREITO', 0.72, 0.82, 10.5, Color(0xFFC084FC)),
    ('PROCESSO', 0.34, 0.92, 9.5, Color(0xFFFFFFFF)),
  ];

  @override
  void initState() {
    super.initState();
    _controle = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciou) return;
    _iniciou = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      // Pose parada com termos visiveis, nao cena vazia.
      _controle.value = 0.35;
    } else {
      _controle.repeat();
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controle,
            builder: (context, _) => LayoutBuilder(
              builder: (context, caixa) {
                final largura = caixa.maxWidth;
                final altura = caixa.maxHeight;
                return Stack(
                  children: [
                    for (final (termo, x, atraso, tamanho, cor) in _termos)
                      _termoSubindo(
                        termo,
                        x,
                        atraso,
                        tamanho,
                        cor,
                        largura,
                        altura,
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _termoSubindo(
    String termo,
    double x,
    double atraso,
    double tamanho,
    Color cor,
    double largura,
    double altura,
  ) {
    final fase = (_controle.value + atraso) % 1;
    // Nasce transparente embaixo, ganha presenca no meio da
    // subida e some no topo, sem piscar ao reiniciar o ciclo.
    final presenca = fase < 0.18
        ? fase / 0.18
        : fase > 0.82
        ? (1 - fase) / 0.18
        : 1.0;
    // Deriva lateral curta de ida e volta, sem sair do card.
    final deriva = (fase < 0.5 ? fase : 1 - fase) * 16 - 4;
    return Positioned(
      left: x * largura + deriva,
      bottom: -20 + fase * (altura + 40),
      child: Transform.rotate(
        angle: -0.06 + fase * 0.12,
        child: Text(
          termo,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            color: cor.withValues(alpha: 0.05 + 0.14 * presenca),
            fontSize: tamanho,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.4,
          ),
        ),
      ),
    );
  }
}

