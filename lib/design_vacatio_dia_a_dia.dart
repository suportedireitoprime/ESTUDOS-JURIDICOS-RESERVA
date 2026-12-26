// Parte de design_vacatio.dart, regra 424: grade Dia a Dia
// separada em arquivo irmao para o principal ficar abaixo
// do teto de 4900 linhas, mesma biblioteca e mesmo
// comportamento. Nao importar direto, importar o principal.

part of 'design_vacatio.dart';

class ItemDiaADia {
  const ItemDiaADia(this.sigla, this.area, this.cor);
  final String sigla, area;
  final Color cor;
}

/// MAIS_ACESSADOS_ITEMS do homeConstants, os oito icones de cada cor.
const itensDiaADia = <ItemDiaADia>[
  ItemDiaADia('CF/88', 'Constituição', Color(0xFF10B981)),
  ItemDiaADia('CPC', 'Proc. Civil', Color(0xFF2563EB)),
  ItemDiaADia('CC', 'Civil', Color(0xFF3B82F6)),
  ItemDiaADia('CLT', 'Trabalho', Color(0xFF0D9488)),
  ItemDiaADia('CP', 'Penal', Color(0xFFDC2626)),
  ItemDiaADia('CPP', 'Proc. Penal', Color(0xFFE11D48)),
  ItemDiaADia('CTN', 'Tributário', Color(0xFFD97706)),
  ItemDiaADia('CDC', 'Consumidor', Color(0xFF0284C7)),
];

/// HomeMaisAcessadosGrid convertido: grade 4 colunas, cartao colorido com
/// gradiente, brilho no topo, horizonte pulsante e faiscas subindo.
class GradeDiaADia extends StatefulWidget {
  const GradeDiaADia({super.key, this.onItem});
  final void Function(ItemDiaADia)? onItem;
  @override
  State<GradeDiaADia> createState() => _GradeDiaADiaState();
}

class _GradeDiaADiaState extends State<GradeDiaADia>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  );
  // Nasce parado: so liga com o aviso do SomenteVisivel,
  // nunca repetindo abaixo da dobra antes da conferencia.
  bool _naTela = false;
  bool _tickerAtivo = true;
  bool _reduzirMovimento = false;

  void _sincronizar([bool? visivel]) {
    if (visivel != null) _naTela = visivel;
    if (_naTela && (_tickerAtivo && !_reduzirMovimento)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
      if (_c.value == 0) _c.value = .08;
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
  Widget build(BuildContext context) => SomenteVisivelEstudos(
    aoMudar: _sincronizar,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloSecaoVacatio('Dia a Dia', corRisquinho: corVerdeVadeMecum),
        const SizedBox(height: 10),
        AnimatedBuilder(
          animation: _c,
          builder: (context, _) => LayoutBuilder(
            builder: (context, limites) {
              // Site: grid-cols-4 md:grid-cols-8, cartao max-w-[74px]
              // aspect-[1/1.04]. Nunca esticar na largura do desktop.
              final colunas = limites.maxWidth >= 640 ? 8 : 4;
              final celula = (limites.maxWidth - (colunas - 1) * 12) / colunas;
              final larguraCartao = celula > 74 ? 74.0 : celula;
              // Rotulo cresce com a fonte do sistema ate certo ponto,
              // sem estourar a altura fixa da celula.
              final escalaRotulo =
                  (MediaQuery.textScalerOf(context).scale(11.5) / 11.5).clamp(
                    1.0,
                    2.0,
                  );
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: colunas,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: larguraCartao * 1.04 + 6 + 16 * escalaRotulo,
                ),
                itemCount: itensDiaADia.length,
                itemBuilder: (context, idx) {
                  final item = itensDiaADia[idx];
                  final t = _c.value * 60;
                  final pulso =
                      .5 + .5 * math.sin((t - idx * .15) / 2.6 * 2 * math.pi);
                  return Semantics(
                    label: '${item.sigla}, ${item.area}',
                    button: true,
                    enabled: widget.onItem != null,
                    onTap: widget.onItem == null
                        ? null
                        : () => widget.onItem!.call(item),
                    child: ExcludeSemantics(
                      child: RepaintBoundary(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            DesignVacatioTokens.raioCard,
                          ),
                          onTap: () => widget.onItem?.call(item),
                          hoverColor: Colors.white.withValues(alpha: .06),
                          focusColor: Colors.white.withValues(alpha: .10),
                          child: Column(
                            children: [
                              Container(
                                width: larguraCartao,
                                height: larguraCartao * 1.04,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: .2),
                                  ),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      shadeVacatio(item.cor, -.05),
                                      shadeVacatio(item.cor, -.22),
                                      shadeVacatio(item.cor, -.58),
                                    ],
                                    stops: const [0, .48, 1],
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x73000000),
                                      blurRadius: 18,
                                      offset: Offset(0, 8),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Stack(
                                  children: [
                                    Positioned(
                                      top: 0,
                                      left: 0,
                                      right: 0,
                                      height: 36,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.white.withValues(
                                                alpha: .2,
                                              ),
                                              Colors.transparent,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      left: 0,
                                      right: 0,
                                      height: 28,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                            colors: [
                                              shadeVacatio(
                                                item.cor,
                                                .5,
                                              ).withValues(alpha: .47),
                                              Colors.transparent,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    for (final (left, size, offset, dur) in [
                                      (.24, 2.0, 0.0, 2.4),
                                      (.52, 2.5, .7, 2.8),
                                      (.76, 2.0, 1.3, 2.6),
                                    ])
                                      Positioned(
                                        left: larguraCartao * left,
                                        bottom:
                                            2 +
                                            44 *
                                                (((t - idx * .2 - offset) %
                                                        dur) /
                                                    dur),
                                        child: Container(
                                          width: size,
                                          height: size,
                                          decoration: BoxDecoration(
                                            color: shadeVacatio(item.cor, .75)
                                                .withValues(
                                                  alpha:
                                                      (.9 *
                                                              (1 -
                                                                  ((t - idx * .2 - offset) %
                                                                          dur) /
                                                                      dur))
                                                          .clamp(0.0, 1.0),
                                                ),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                    Positioned(
                                      left: 6,
                                      right: 6,
                                      bottom: 0,
                                      child: Container(
                                        height: 2,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          gradient: LinearGradient(
                                            colors: [
                                              Colors.transparent,
                                              shadeVacatio(
                                                item.cor,
                                                .7,
                                              ).withValues(
                                                alpha:
                                                    (.8 * (.55 + .45 * pulso))
                                                        .clamp(0.0, 1.0),
                                              ),
                                              Colors.transparent,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Center(
                                      child: Text(
                                        item.sigla,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                          letterSpacing: -.4,
                                          shadows: [
                                            Shadow(
                                              color: Color(0x73000000),
                                              blurRadius: 4,
                                              offset: Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.area,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.2,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white.withValues(alpha: .8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
