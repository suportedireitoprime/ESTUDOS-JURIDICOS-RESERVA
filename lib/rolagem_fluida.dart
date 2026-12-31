import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart'
    show DeviceGestureSettings, kPrimaryButton;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter/rendering.dart'
    show BoxHitTestResult, RenderBox, RenderObjectWithChildMixin;
import 'package:material_ui/material_ui.dart';

/// Fisica unica de todo carrossel e de toda rolagem do Estudos,
/// ordem de Mason em 2026-12-18: todos fluidos e rapidos igual
/// ao carrossel de Ferramentas, sem excecao, FPS alto maximo.
///
/// Erro que isto corrige: so o desktop tinha deslize com
/// desaceleracao rapida. No celular valia a fisica seca de
/// clamping do Android, que para de repente no fim do arrasto,
/// enquanto Ferramentas, que e PageView, deslizava e encaixava
/// suave. Cada carrossel sentia de um jeito.
///
/// Agora a mesma fisica vale em celular, tablet e desktop, em
/// carrossel horizontal, chips, lista vertical e pagina. Quem
/// declarar fisica propria usa esta constante, nunca outra.
const fisicaCarrosselEstudos = BouncingScrollPhysics(
  decelerationRate: ScrollDecelerationRate.fast,
);

/// Encaixe centralizado igual ao PageView de Ferramentas,
/// ordem de Wesley em 2026-12-23: ao passar os cards, nunca
/// parar no meio termo, sempre um card centralizado. Os
/// carrosseis em lista do Inicio, Pratique, Aprenda, Resumos
/// e Audiobooks, usam esta fisica com o passo do card e o
/// deslocamento que centraliza o indice zero. Soltar o dedo
/// desliza para o card do centro mais proximo e um empurrao
/// avanca ou volta um card, igual Ferramentas, sem travar o
/// dedo durante o arrasto e sem quebrar o infinito.
class FisicaCarrosselCentralizadoEstudos extends ScrollPhysics {
  const FisicaCarrosselCentralizadoEstudos({
    required this.passo,
    required this.deslocamentoCentro,
    super.parent = fisicaCarrosselEstudos,
  });

  /// Largura do card mais respiro.
  final double passo;

  /// Offset de rolagem que centraliza o card de indice zero.
  final double deslocamentoCentro;

  @override
  FisicaCarrosselCentralizadoEstudos applyTo(ScrollPhysics? ancestor) {
    return FisicaCarrosselCentralizadoEstudos(
      passo: passo,
      deslocamentoCentro: deslocamentoCentro,
      parent: buildParent(ancestor),
    );
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final tolerancia = toleranceFor(position);
    final pagina = (position.pixels - deslocamentoCentro) / passo;
    final paginaAlvo = velocity < -tolerancia.velocity
        ? pagina.floor()
        : velocity > tolerancia.velocity
        ? pagina.ceil()
        : pagina.round();
    final alvo = paginaAlvo * passo + deslocamentoCentro;
    if ((alvo - position.pixels).abs() < tolerancia.distance) {
      return null;
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      alvo,
      velocity,
      tolerance: tolerancia,
    );
  }
}

/// Cache curto dos carrosseis: pre-monta so o proximo card, igual
/// ao PageView de Ferramentas, em vez dos 250 padrao que montam
/// e pintam card animado e imagem fora da tela a toa.
const cacheCarrosselEstudos = 180.0;

/// Limiar de arrasto dos carrosseis do Inicio, correcao de
/// Wesley em 2026-12-24: dedo arrastando para o lado as vezes
/// nao arrastava. O limiar padrao de 18 fazia a rolagem
/// vertical da pagina ganhar o gesto diagonal antes do
/// carrossel. Com 10 so dentro do carrossel, o horizontal
/// responde cedo e o toque curto no card continua abrindo.
const limiarArrastoCarrosselInicioEstudos = 10.0;

/// Area de toque integral do carrossel: viewport inteiro
/// captura o dedo, card, respiro entre cards, respiro de
/// cima e de baixo e vizinho parcialmente visivel. Sem o
/// Listener opaco, o respiro nao tinha dono e o arrasto
/// comecando nele caia para a rolagem vertical da pagina.
///
/// Clique durante o encaixe, correcao de Wesley em
/// 2026-12-24, regra 608: arrastar, soltar e clicar no card
/// ainda a caminho do centro nao abria, so depois de
/// centralizar. Causa: o limiar de arrasto de 10, regra 589,
/// cancela o reconhecedor de clique do card quando o dedo
/// acompanha o card em movimento e anda mais de 10, o
/// arrasto ganha a arena e o clique morre. Com [controle]
/// ligado, toque curto comecado com o carrossel em
/// movimento, encaixe, autoavanco ou inercia, e com deriva
/// entre 10 e 28, vira clique no card debaixo do dedo ao
/// soltar, sem esperar o centro. Deriva ate 10 ja abre pelo
/// clique normal do card, sem duplicar. Arrasto de verdade,
/// mais de 28, demorado ou com velocidade de empurrao,
/// nunca vira clique.
class ToqueResponsivoCarrosselEstudos extends StatefulWidget {
  const ToqueResponsivoCarrosselEstudos({
    super.key,
    required this.child,
    this.controle,
    this.onPointerDown,
    this.onPointerUp,
    this.onPointerCancel,
  });

  final Widget child;

  /// Controle do carrossel, para saber se ele estava em
  /// movimento quando o dedo encostou. Sem controle, vale
  /// so a area de toque integral e o limiar de arrasto.
  final ScrollController? controle;
  final PointerDownEventListener? onPointerDown;
  final PointerUpEventListener? onPointerUp;
  final PointerCancelEventListener? onPointerCancel;

  @override
  State<ToqueResponsivoCarrosselEstudos> createState() =>
      _ToqueResponsivoCarrosselEstudosState();
}

class _ToqueResponsivoCarrosselEstudosState
    extends State<ToqueResponsivoCarrosselEstudos> {
  // Ultimo instante em que o deslocamento mudou. O dedo
  // encosta e a rolagem segura o encaixe na hora, entao o
  // movimento de agora se prova pelo deslocamento mudando
  // logo antes do toque, nao pelo estado depois dele.
  Duration? _ultimoMovimentoEm;
  int? _ponteiro;
  Offset _inicio = Offset.zero;
  Offset _ultimaPosicao = Offset.zero;
  Duration _inicioEm = Duration.zero;
  Duration _ultimoEm = Duration.zero;
  double _maiorDeriva = 0;
  bool _emMovimentoAoEncostar = false;
  static int _proximoPonteiroSintetico = 0x7fffff00;

  @override
  void initState() {
    super.initState();
    widget.controle?.addListener(_aoMover);
  }

  @override
  void didUpdateWidget(ToqueResponsivoCarrosselEstudos oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controle != widget.controle) {
      oldWidget.controle?.removeListener(_aoMover);
      widget.controle?.addListener(_aoMover);
    }
  }

  @override
  void dispose() {
    widget.controle?.removeListener(_aoMover);
    super.dispose();
  }

  void _aoMover() => _ultimoMovimentoEm =
      SchedulerBinding.instance.currentSystemFrameTimeStamp;

  bool _carrosselEmMovimento(Duration agora) {
    final controle = widget.controle;
    if (controle == null) return false;
    if (controle.hasClients && controle.position.isScrollingNotifier.value) {
      return true;
    }
    final ultimo = _ultimoMovimentoEm;
    return ultimo != null && agora - ultimo < const Duration(milliseconds: 150);
  }

  void _aoEncostar(PointerDownEvent evento) {
    if (_ponteiro == null) {
      _ponteiro = evento.pointer;
      _inicio = evento.position;
      _ultimaPosicao = evento.position;
      _inicioEm = evento.timeStamp;
      _ultimoEm = evento.timeStamp;
      _maiorDeriva = 0;
      _emMovimentoAoEncostar = _carrosselEmMovimento(evento.timeStamp);
    }
    widget.onPointerDown?.call(evento);
  }

  void _aoMoverDedo(PointerMoveEvent evento) {
    if (evento.pointer != _ponteiro) return;
    final deriva = (evento.position - _inicio).distance;
    if (deriva > _maiorDeriva) _maiorDeriva = deriva;
    _ultimaPosicao = evento.position;
    _ultimoEm = evento.timeStamp;
  }

  void _aoSoltar(PointerUpEvent evento) {
    final eraOPonteiro = evento.pointer == _ponteiro;
    final derivaFinal = (evento.position - _inicio).distance;
    if (derivaFinal > _maiorDeriva) _maiorDeriva = derivaFinal;
    final duracao = evento.timeStamp - _inicioEm;
    // Velocidade do fim do gesto: empurrao de arrasto sai
    // rapido, clique com deriva sai devagar.
    final trecho = evento.timeStamp - _ultimoEm;
    final velocidade = trecho.inMicroseconds > 0
        ? (evento.position - _ultimaPosicao).distance /
              trecho.inMicroseconds *
              1000000
        : 0.0;
    final cliqueDuranteMovimento =
        eraOPonteiro &&
        widget.controle != null &&
        _emMovimentoAoEncostar &&
        duracao <= const Duration(milliseconds: 400) &&
        _maiorDeriva > limiarArrastoCarrosselInicioEstudos &&
        _maiorDeriva <= 28 &&
        velocidade <= 600;
    if (eraOPonteiro) _ponteiro = null;
    widget.onPointerUp?.call(evento);
    if (cliqueDuranteMovimento) _clicarCardDebaixoDoDedo(evento);
  }

  void _aoCancelar(PointerCancelEvent evento) {
    if (evento.pointer == _ponteiro) _ponteiro = null;
    widget.onPointerCancel?.call(evento);
  }

  /// Clique sintetico parado no ponto em que o dedo soltou:
  /// o teste de toque acha o card debaixo do dedo agora e o
  /// clique normal dele abre, igual a clicar com o
  /// carrossel parado. Ponteiro proprio, longe dos ids do
  /// aparelho, e deriva zero, entao nao dispara esta mesma
  /// correcao de novo.
  void _clicarCardDebaixoDoDedo(PointerUpEvent evento) {
    final ponteiro = _proximoPonteiroSintetico++;
    final ligacao = WidgetsBinding.instance;
    // Para o encaixe no ponto de soltura antes do clique:
    // com a rolagem balistica viva, o reconhecedor de arrasto
    // do Scrollable ganha a arena no encostar para segurar a
    // rolagem e o toque do card morre sem abrir, build 176
    // erro 4. Clicar e a intencao, parar o encaixe aqui e o
    // comportamento certo e o card fica debaixo do dedo.
    final controle = widget.controle;
    if (controle != null && controle.hasClients) {
      controle.jumpTo(controle.offset);
    }
    // No quadro seguinte, nunca aninhado dentro do despacho do
    // dedo que soltou, para a arena do clique sintetico nascer
    // limpa, sem o gesto original ainda em despacho.
    ligacao.addPostFrameCallback((_) {
      ligacao.handlePointerEvent(PointerDownEvent(
        pointer: ponteiro,
        position: evento.position,
        kind: evento.kind,
        buttons: kPrimaryButton,
        timeStamp: evento.timeStamp + const Duration(milliseconds: 1),
      ));
      ligacao.handlePointerEvent(PointerUpEvent(
        pointer: ponteiro,
        position: evento.position,
        kind: evento.kind,
        timeStamp: evento.timeStamp + const Duration(milliseconds: 2),
      ));
    });
    ligacao.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        gestureSettings: const DeviceGestureSettings(
          touchSlop: limiarArrastoCarrosselInicioEstudos,
        ),
      ),
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _aoEncostar,
        onPointerMove: _aoMoverDedo,
        onPointerUp: _aoSoltar,
        onPointerCancel: _aoCancelar,
        child: widget.child,
      ),
    );
  }
}

/// Sangria do carrossel ate as bordas fisicas com toque
/// integral, correcao de Wesley em 2026-12-24: Pratique e
/// fixe e Aprenda em audio pareciam com area de toque
/// reduzida e o dedo no lado direito nao arrastava. Causa:
/// Transform mais OverflowBox so recebe toque dentro da
/// largura da secao, entao a faixa da direita alem da
/// margem, sobre o vizinho cortado, ficava morta, 32 pixels
/// numa tela com margem 16. Esta caixa ocupa a largura da
/// secao, desenha o filho vazando as duas margens e entrega
/// o toque na largura toda desenhada.
class SangriaCarrosselEstudos extends SingleChildRenderObjectWidget {
  const SangriaCarrosselEstudos({
    super.key,
    required this.margem,
    required this.altura,
    required super.child,
  });

  /// Margem da secao que o carrossel vaza dos dois lados.
  final double margem;

  /// Altura reservada na coluna, sem SizedBox em volta:
  /// caixa pai com a largura da secao cortaria o toque da
  /// faixa vazada antes de chegar aqui.
  final double altura;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSangriaCarrosselEstudos(margem, altura);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    final caixa = renderObject as _RenderSangriaCarrosselEstudos;
    caixa.margem = margem;
    caixa.altura = altura;
  }
}

class _RenderSangriaCarrosselEstudos extends RenderBox
    with RenderObjectWithChildMixin<RenderBox> {
  _RenderSangriaCarrosselEstudos(this._margem, this._altura);

  double _margem;
  set margem(double valor) {
    if (_margem == valor) return;
    _margem = valor;
    markNeedsLayout();
  }

  double _altura;
  set altura(double valor) {
    if (_altura == valor) return;
    _altura = valor;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final filho = child!;
    filho.layout(
      BoxConstraints(
        minWidth: 0,
        maxWidth: double.infinity,
        minHeight: _altura,
        maxHeight: _altura,
      ),
      parentUsesSize: true,
    );
    final largura = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : filho.size.width - _margem * 2;
    size = constraints.constrain(Size(largura, _altura));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    context.paintChild(child!, offset + Offset(-_margem, 0));
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    // Sem o corte pela propria largura: a faixa vazada da
    // direita tambem arrasta, igual ao desenho.
    return result.addWithPaintOffset(
      offset: Offset(-_margem, 0),
      position: position,
      hitTest: (resultado, posicaoFilho) =>
          child!.hitTest(resultado, position: posicaoFilho),
    );
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    transform.translateByDouble(-_margem, 0, 0, 1);
  }
}

/// Botao flutuante de voltar ao topo das listas longas, ordem de
/// Mason em 2026-12-23. Aparece depois de rolar, some no topo e
/// usa o mesmo desenho do botao da lei aberta: circulo de 48 na
/// cor da funcao, seta branca e subida suave. Quem usa coloca
/// dentro de um Stack sobre a lista e passa o mesmo controlador.
class BotaoVoltarTopoEstudos extends StatelessWidget {
  const BotaoVoltarTopoEstudos({
    super.key,
    required this.rolagem,
    required this.cor,
    this.chaveBotao,
    this.distancia = 600,
    this.inferior = 24,
  });

  final ScrollController rolagem;
  final Color cor;
  final Key? chaveBotao;
  final double distancia;
  final double inferior;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: rolagem,
      builder: (context, _) {
        final mostrar =
            rolagem.hasClients && rolagem.position.pixels > distancia;
        return Positioned(
          right: 16,
          bottom: inferior,
          child: IgnorePointer(
            ignoring: !mostrar,
            child: AnimatedOpacity(
              opacity: mostrar ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              child: AnimatedSlide(
                offset: mostrar ? Offset.zero : const Offset(0, .25),
                duration: const Duration(milliseconds: 250),
                child: Semantics(
                  button: true,
                  label: 'Voltar ao topo',
                  child: Material(
                    color: cor,
                    shape: CircleBorder(
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: .25),
                      ),
                    ),
                    elevation: 10,
                    child: InkWell(
                      key: chaveBotao,
                      customBorder: const CircleBorder(),
                      onTap: () => rolagem.animateTo(
                        0,
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                      ),
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.arrow_upward,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Voltar e pesquisar flutuantes das listas com painel, ordem
/// de Mason em 2026-12-23: painel, cabecalho e barra de busca
/// rolam junto com a lista, sem nada fixo. Ao descer, aparece
/// so este flutuante no topo, voltar a esquerda e pesquisar
/// ao lado. Tocar em pesquisar volta ao topo e foca a busca
/// original da tela, sem uma segunda barra fixa.
class AcoesFlutuantesVoltarPesquisarEstudos extends StatelessWidget {
  const AcoesFlutuantesVoltarPesquisarEstudos({
    super.key,
    required this.rolagem,
    required this.cor,
    required this.placeholder,
    required this.onPesquisar,
    this.onVoltar,
    this.chavePrefixo = 'flutuante',
    this.distancia = 320,
  });

  final ScrollController rolagem;
  final Color cor;
  final String placeholder;
  final VoidCallback onPesquisar;
  final VoidCallback? onVoltar;
  final String chavePrefixo;
  final double distancia;

  @override
  Widget build(BuildContext context) {
    final topo = MediaQuery.paddingOf(context).top + 10;
    final corIcone = cor.computeLuminance() > .45
        ? const Color(0xFF1C1603)
        : Colors.white;
    return AnimatedBuilder(
      animation: rolagem,
      builder: (context, _) {
        final mostrar =
            rolagem.hasClients && rolagem.position.pixels > distancia;
        return Positioned(
          top: topo,
          left: 16,
          right: 16,
          child: IgnorePointer(
            ignoring: !mostrar,
            child: AnimatedOpacity(
              opacity: mostrar ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              child: AnimatedSlide(
                offset: mostrar ? Offset.zero : const Offset(0, -.35),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Row(
                      children: [
                        Semantics(
                          button: true,
                          label: 'Voltar',
                          child: Material(
                            color: const Color(0xE60A0A0C),
                            shape: CircleBorder(
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: .28),
                              ),
                            ),
                            elevation: 12,
                            child: InkWell(
                              key: Key('$chavePrefixo-voltar-flutuante'),
                              customBorder: const CircleBorder(),
                              onTap:
                                  onVoltar ??
                                  () => Navigator.of(context).maybePop(),
                              child: const SizedBox(
                                width: 48,
                                height: 48,
                                child: Icon(
                                  Icons.arrow_back_rounded,
                                  color: Colors.white,
                                  size: 21,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Semantics(
                            button: true,
                            label: 'Pesquisar. $placeholder',
                            child: Material(
                              color: const Color(0xE60A0A0C),
                              borderRadius: BorderRadius.circular(999),
                              elevation: 12,
                              child: InkWell(
                                key: Key('$chavePrefixo-pesquisar-flutuante'),
                                borderRadius: BorderRadius.circular(999),
                                onTap: onPesquisar,
                                child: Container(
                                  height: 48,
                                  padding: const EdgeInsets.fromLTRB(
                                    6,
                                    4,
                                    16,
                                    4,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: cor.withValues(alpha: .45),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: cor,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.search,
                                          color: corIcone,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          placeholder,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: .82,
                                            ),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w400,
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
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Sobe a lista ate a busca original e foca o campo dela.
/// Usado pelo pesquisar flutuante, para nao duplicar a barra.
Future<void> subirEFocarBuscaEstudos(
  ScrollController rolagem,
  FocusNode foco,
) async {
  if (rolagem.hasClients && rolagem.position.pixels > 0) {
    await rolagem.animateTo(
      0,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }
  foco.requestFocus();
}

/// Voltar e pesquisar flutuantes em coluna, ordem de Wesley em
/// 2026-12-23: ao rolar a tela para baixo aparece o botao
/// flutuante voltar e, abaixo dele, o pesquisar, padrao das
/// listas aplicado na folha do Fluxograma e na tela de Resumos.
/// Some perto do topo, onde voltar e busca originais ja estao
/// visiveis. Pesquisar e da tela: focar a busca dela ou abrir a
/// busca propria dela, nunca botao decorativo.
class BotoesFlutuantesVoltarPesquisarColunaEstudos extends StatelessWidget {
  const BotoesFlutuantesVoltarPesquisarColunaEstudos({
    super.key,
    required this.rolagem,
    required this.cor,
    required this.onPesquisar,
    this.onVoltar,
    this.chavePrefixo = 'flutuante',
    this.distancia = 320,
    this.topoExtra = 0,
  });

  final ScrollController rolagem;
  final Color cor;
  final VoidCallback onPesquisar;
  final VoidCallback? onVoltar;
  final String chavePrefixo;
  final double distancia;

  /// Respiro extra abaixo da area segura, para tela com painel
  /// ou cabecalho proprio nao cobrir o conteudo dela.
  final double topoExtra;

  @override
  Widget build(BuildContext context) {
    final topo = MediaQuery.paddingOf(context).top + 10 + topoExtra;
    final corIconePesquisar = cor.computeLuminance() > .45
        ? const Color(0xFF1C1603)
        : Colors.white;
    Widget botao({
      required String chave,
      required String rotulo,
      required IconData icone,
      required Color fundo,
      required Color corIcone,
      required VoidCallback onTap,
      Color? borda,
    }) {
      return Semantics(
        button: true,
        label: rotulo,
        child: Material(
          color: fundo,
          shape: CircleBorder(
            side: BorderSide(
              color: borda ?? Colors.white.withValues(alpha: .28),
            ),
          ),
          elevation: 12,
          child: InkWell(
            key: Key(chave),
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(icone, color: corIcone, size: 21),
            ),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: rolagem,
      builder: (context, _) {
        final mostrar =
            rolagem.hasClients && rolagem.position.pixels > distancia;
        return Positioned(
          top: topo,
          left: 16,
          child: IgnorePointer(
            ignoring: !mostrar,
            child: AnimatedOpacity(
              opacity: mostrar ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              child: AnimatedSlide(
                offset: mostrar ? Offset.zero : const Offset(0, -.35),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Column(
                  children: [
                    botao(
                      chave: '$chavePrefixo-voltar-flutuante',
                      rotulo: 'Voltar',
                      icone: Icons.arrow_back_rounded,
                      fundo: const Color(0xE60A0A0C),
                      corIcone: Colors.white,
                      onTap: onVoltar ?? () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(height: 10),
                    botao(
                      chave: '$chavePrefixo-pesquisar-flutuante',
                      rotulo: 'Pesquisar',
                      icone: Icons.search,
                      fundo: cor,
                      corIcone: corIconePesquisar,
                      borda: cor.withValues(alpha: .45),
                      onTap: onPesquisar,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Rolagem fluida igual a sensacao do Vacatio web.
///
/// Causa da rolagem seca: no Flutter a roda do mouse chama
/// pointerScroll, que troca os pixels de uma vez, sem animacao, e
/// no Windows a fisica padrao e a seca de clamping. No Vacatio
/// web o navegador desliza ate o alvo e para com inercia suave.
///
/// Aqui a roda acumula o alvo e desliza ate ele com curva suave,
/// sem perder cliques seguidos da roda. Trackpad manda muitos
/// eventos pequenos e continua direto, sem atraso. Sem barra
/// visivel, regra permanente de Mason.
class ComportamentoRolagemVacatio extends MaterialScrollBehavior {
  const ComportamentoRolagemVacatio();

  @override
  Set<ui.PointerDeviceKind> get dragDevices => const {
    ui.PointerDeviceKind.touch,
    ui.PointerDeviceKind.mouse,
    ui.PointerDeviceKind.trackpad,
    ui.PointerDeviceKind.stylus,
    ui.PointerDeviceKind.invertedStylus,
  };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

/// Controle da rolagem principal com roda suave no desktop.
class ControleRolagemFluida extends ScrollController {
  ControleRolagemFluida({super.initialScrollOffset, super.keepScrollOffset});

  /// Ligado so em tela larga, atualizado pela largura real.
  bool desktop = false;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) {
    return PosicaoRolagemFluida(
      controle: this,
      physics: physics,
      context: context,
      initialPixels: initialScrollOffset,
      keepScrollOffset: keepScrollOffset,
      oldPosition: oldPosition,
      debugLabel: debugLabel,
    );
  }
}

class PosicaoRolagemFluida extends ScrollPositionWithSingleContext {
  PosicaoRolagemFluida({
    required this.controle,
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  final ControleRolagemFluida controle;
  double? _alvoRoda;

  @override
  void pointerScroll(double delta) {
    // Celular e trackpad: direto, sem atraso. Roda de mouse manda
    // saltos grandes, esses deslizam ate o alvo acumulado.
    if (!controle.desktop || delta.abs() < 24) {
      _alvoRoda = null;
      super.pointerScroll(delta);
      return;
    }
    final base = _alvoRoda ?? pixels;
    final alvo = math.min(
      math.max(base + delta, minScrollExtent),
      maxScrollExtent,
    );
    _alvoRoda = alvo;
    if ((alvo - pixels).abs() < .5) return;
    animateTo(
      alvo,
      duration: const Duration(milliseconds: 240),
      curve: const Cubic(.22, 1, .36, 1),
    ).whenComplete(() {
      if (_alvoRoda == alvo) _alvoRoda = null;
    });
  }

  @override
  void jumpTo(double value) {
    _alvoRoda = null;
    super.jumpTo(value);
  }

  @override
  void applyUserOffset(double delta) {
    _alvoRoda = null;
    super.applyUserOffset(delta);
  }
}

/// Rolagem principal propria de cada pagina.
///
/// Erro que isto corrige: antes havia um unico controle global
/// para o aplicativo inteiro. A pessoa descia numa funcao, trocava
/// de pagina ou apertava voltar e a pagina seguinte herdava a
/// posicao do meio, obrigando a subir na mao.
///
/// Regra global de Mason em 2026-12-19: voltar entrega a pagina
/// de destino no topo, por padrao, em toda pagina, igual ao
/// exemplo de sair de Filmes Juridicos e cair no topo do Inicio,
/// nunca no meio dele. Troca de pagina e de aba tambem comeca no
/// topo. So lista de artigos e lista de livros preservam o meio
/// ao retornar do detalhe, com [preservarAoVoltar] ligado nessas
/// listas, porque ali a pessoa continua a lista de onde parou.
///
/// Segundo erro, o do preview no PC: no desktop e na web a lista
/// sem controller proprio nao gruda no [PrimaryScrollController],
/// entao mandar o controle para o topo nao mexia na lista real e
/// o Inicio continuava no meio. Por isso esta pagina tambem ouve
/// as notificacoes da rolagem vertical principal e guarda a
/// posicao de verdade dela, para voltar ao topo em qualquer
/// plataforma, com ou sem controller herdado.
///
/// Botao voltar flutuante global, ordem de Mason em 2026-12-19:
/// rolou a tela para baixo, uma barra flutuante desce do topo
/// junto com a barra de pesquisar, com Voltar de um lado e
/// Pesquisar do outro, para voltar sem precisar subir a tela
/// inteira atras do botao do painel. Pesquisar sobe de volta ao
/// topo, onde a barra de pesquisa da pagina mora. A barra so
/// aparece em pagina que tem para onde voltar, so na rota atual
/// e uma vez so, mesmo com [RolagemPaginaEstudos] aninhado.
///
/// Correcao de Mason em 2026-12-19, print das Funcoes Admin: a
/// barra so aparece quando a pagina tem algo de pesquisar ou
/// painel com imagem em cima e o voltar dentro dele, que sai da
/// tela ao rolar. Pagina com cabecalho fixo proprio, com voltar
/// sempre visivel no topo, nunca ganha a barra flutuante, porque
/// ela duplicava o voltar e inventava um Pesquisar sem busca.
/// Quem declara isso e [MarcaBarraFlutuanteEstudos], colocada
/// nos componentes compartilhados de busca, painel e cabecalho.
///
/// [geracaoTopo] e o sinal de troca de aba ou de item: quando o
/// numero muda, esta pagina volta ao topo mesmo continuando
/// montada, como acontece nas abas do rodape.
class RolagemPaginaEstudos extends StatefulWidget {
  const RolagemPaginaEstudos({
    super.key,
    required this.child,
    this.preservarAoVoltar = false,
    this.geracaoTopo = 0,
  });

  final Widget child;
  final bool preservarAoVoltar;
  final int geracaoTopo;

  @override
  State<RolagemPaginaEstudos> createState() => _RolagemPaginaEstudosState();
}

/// O que a pagina declara para a barra flutuante global.
/// [buscaOuPainelImagem] libera a barra: tem o que pesquisar ou
/// painel com imagem em cima e o voltar dentro dele.
/// [cabecalhoFixo] bloqueia a barra: o cabecalho fixo ja tem o
/// voltar proprio sempre visivel, igual as Funcoes Admin.
enum TipoMarcaBarraFlutuante { buscaOuPainelImagem, cabecalhoFixo }

/// Marca invisivel, tamanho zero, colocada dentro dos
/// componentes compartilhados: BuscaVacatio, buraco negro da
/// busca, painel hero e painel de funcao liberam a barra;
/// cabecalho fixo de pagina bloqueia. Sem marca nenhuma, a
/// pagina nao ganha barra flutuante. Cabecalho fixo vence
/// qualquer marca de busca da mesma pagina.
class MarcaBarraFlutuanteEstudos extends StatefulWidget {
  const MarcaBarraFlutuanteEstudos({super.key, required this.tipo});

  const MarcaBarraFlutuanteEstudos.buscaOuPainelImagem({super.key})
    : tipo = TipoMarcaBarraFlutuante.buscaOuPainelImagem;

  const MarcaBarraFlutuanteEstudos.cabecalhoFixo({super.key})
    : tipo = TipoMarcaBarraFlutuante.cabecalhoFixo;

  final TipoMarcaBarraFlutuante tipo;

  @override
  State<MarcaBarraFlutuanteEstudos> createState() =>
      _MarcaBarraFlutuanteEstudosState();
}

class _MarcaBarraFlutuanteEstudosState
    extends State<MarcaBarraFlutuanteEstudos> {
  _RolagemPaginaEstudosState? _pagina;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pagina = context
        .dependOnInheritedWidgetOfExactType<_EscopoBarraFlutuante>()
        ?.estado;
    if (pagina == _pagina) return;
    _pagina?._desregistrarMarca(widget.tipo);
    _pagina = pagina;
    _pagina?._registrarMarca(widget.tipo);
  }

  @override
  void dispose() {
    _pagina?._desregistrarMarca(widget.tipo);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Escopo da [RolagemPaginaEstudos] de fora, dona da barra. A
/// aninhada nao cria escopo novo, para a marca de dentro da
/// pagina registrar na dona certa, uma barra so por pagina.
class _EscopoBarraFlutuante extends InheritedWidget {
  const _EscopoBarraFlutuante({required this.estado, required super.child});

  final _RolagemPaginaEstudosState estado;

  @override
  bool updateShouldNotify(_EscopoBarraFlutuante oldWidget) =>
      estado != oldWidget.estado;
}

/// Marca de que ja existe uma [RolagemPaginaEstudos] acima nesta
/// rota. A de dentro nao desenha segunda barra flutuante, quem
/// desenha e a de fora, uma barra so por pagina.
class _MarcaRolagemPagina extends InheritedWidget {
  const _MarcaRolagemPagina({required super.child});

  @override
  bool updateShouldNotify(_MarcaRolagemPagina oldWidget) => false;
}

class _RolagemPaginaEstudosState extends State<RolagemPaginaEstudos> {
  // Sem guardar deslocamento: lista que remonta dentro da pagina
  // comeca no topo. Lista montada preserva a posicao normalmente.
  final _controle = ControleRolagemFluida(keepScrollOffset: false);
  ModalRoute<dynamic>? _rota;
  bool _coberta = false;
  // Anulavel pelo hot reload: nulo vale topo ainda nao preparado
  // nesta volta. Preparar e zerar a rolagem no primeiro tick da
  // saida da pagina de cima, antes de qualquer quadro revelar o
  // meio da pagina de baixo.
  bool? _topoPreparadoNaVoltaGuardado;

  bool get _topoPreparadoNaVolta => _topoPreparadoNaVoltaGuardado ?? false;
  // Posicao real da rolagem vertical principal, ouvida pelas
  // notificacoes. No desktop a lista nao usa o controle herdado,
  // entao e esta posicao que garante o topo ao voltar.
  ScrollPosition? _posicaoPrincipal;
  int? _profundidadePrincipal;
  // A posicao capturada pode ser de lista interna que preserva
  // o meio, como a Biblioteca dentro da casca comum. Anulavel
  // pelo hot reload, nulo vale nao preserva.
  bool? _preservarCapturadaGuardado;

  bool get _preservarCapturada => _preservarCapturadaGuardado ?? false;
  // Anulaveis de proposito: campo novo em State ja montado entra
  // nulo no hot reload do preview. Nulo vale escondido.
  bool? _mostrarFlutuanteGuardado;
  // Marcas declaradas pela pagina, anulaveis pelo hot reload.
  int? _marcasBuscaOuPainelGuardadas;
  int? _marcasCabecalhoFixoGuardadas;

  bool get _mostrarFlutuante => _mostrarFlutuanteGuardado ?? false;

  int get _marcasBuscaOuPainel => _marcasBuscaOuPainelGuardadas ?? 0;

  int get _marcasCabecalhoFixo => _marcasCabecalhoFixoGuardadas ?? 0;

  /// So libera a barra quem tem busca ou painel com imagem, e
  /// cabecalho fixo com voltar proprio bloqueia sempre.
  bool get _barraLiberada =>
      _marcasBuscaOuPainel > 0 && _marcasCabecalhoFixo == 0;

  void _registrarMarca(TipoMarcaBarraFlutuante tipo) {
    if (tipo == TipoMarcaBarraFlutuante.buscaOuPainelImagem) {
      _marcasBuscaOuPainelGuardadas = _marcasBuscaOuPainel + 1;
    } else {
      _marcasCabecalhoFixoGuardadas = _marcasCabecalhoFixo + 1;
    }
    _avisarMarcaMudou();
  }

  void _desregistrarMarca(TipoMarcaBarraFlutuante tipo) {
    if (tipo == TipoMarcaBarraFlutuante.buscaOuPainelImagem) {
      if (_marcasBuscaOuPainel > 0) {
        _marcasBuscaOuPainelGuardadas = _marcasBuscaOuPainel - 1;
      }
    } else if (_marcasCabecalhoFixo > 0) {
      _marcasCabecalhoFixoGuardadas = _marcasCabecalhoFixo - 1;
    }
    _avisarMarcaMudou();
  }

  void _avisarMarcaMudou() {
    // Marca nasce e morre durante a construcao da pagina, entao o
    // aviso espera o fim do quadro, igual ao da rolagem.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  bool _reduzirMovimento = false;
  bool _tickerAtivo = true;

  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    _tickerAtivo = TickerMode.valuesOf(context).enabled;
    final rota = ModalRoute.of(context);
    if (rota == _rota) return;
    _rota?.secondaryAnimation?.removeListener(_ouvirRota);
    _rota = rota;
    _coberta = false;
    _rota?.secondaryAnimation?.addListener(_ouvirRota);
  }

  void _ouvirRota() {
    final animacao = _rota?.secondaryAnimation;
    if (animacao == null) return;
    if (animacao.value > .001) {
      // Sair da funcao, correcao de Mason em 2026-12-21: a
      // pagina de baixo aparecia no meio e so depois pulava
      // para o topo, quebrando a imersao, porque o reset
      // esperava a transicao terminar e mais um quadro. No
      // primeiro tick da volta, antes da pintura revelar o
      // Inicio, a rolagem ja zera. Lista que preserva o meio
      // continua preservando.
      if (_coberta &&
          animacao.status == AnimationStatus.reverse &&
          !_topoPreparadoNaVolta) {
        _topoPreparadoNaVoltaGuardado = true;
        if (!widget.preservarAoVoltar) {
          _voltarAoTopo(preservarCapturada: _preservarCapturada);
        }
      }
      if (!_coberta) {
        _coberta = true;
        _topoPreparadoNaVoltaGuardado = false;
        // Coberta por folha ou pagina: a barra flutuante some na
        // hora e nao volta durante a saida da cobertura. Sem
        // isto, ao fechar a folha de Desempenho das Aulas a
        // barra aparecia no meio da animacao de saida, com
        // canPop ainda verdadeiro, e interceptava o toque no
        // atalho Em Alta embaixo dela (build 162.4).
        if (mounted) setState(() {});
      }
    } else if (_coberta && animacao.status == AnimationStatus.dismissed) {
      // Outra pagina cobriu esta e a pessoa voltou: pagina comum
      // recomeca no topo, sem herdar o meio de onde saiu. Lista
      // que preserva o meio nao sobe, mas a barra volta a poder
      // aparecer do mesmo jeito.
      _coberta = false;
      _topoPreparadoNaVoltaGuardado = false;
      if (mounted) setState(() {});
      // Casca comum por fora e lista que preserva por dentro,
      // como a Biblioteca na aba e no tema da transicao: quem
      // manda na posicao capturada e a lista interna. Voltar
      // comum sobe ao topo, voltar do item preserva o meio.
      // Sem esta distincao, capturar a posicao real no desktop
      // fez a casca comum zerar a lista de livros ao voltar do
      // detalhe (build 162.7).
      if (!widget.preservarAoVoltar) {
        _voltarAoTopo(preservarCapturada: _preservarCapturada);
      }
    }
  }

  @override
  void didUpdateWidget(RolagemPaginaEstudos oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.geracaoTopo != oldWidget.geracaoTopo) _voltarAoTopo();
  }

  bool _ouvirRolagem(ScrollNotification notificacao) {
    final metricas = notificacao.metrics;
    // Carrossel horizontal nunca manda na pagina nem na barra.
    if (metricas.axis != Axis.vertical) return false;
    final profundidade = notificacao.depth;
    final conhecida = _profundidadePrincipal;
    // Lista vertical de dentro da pagina, como grade ou trilho,
    // nao rouba o lugar da rolagem principal, que e a de fora.
    if (conhecida != null && profundidade > conhecida) return false;
    if (conhecida == null &&
        profundidade > 0 &&
        metricas.viewportDimension < 300) {
      return false;
    }
    // A metrica da notificacao e copia dos numeros, nunca a
    // posicao de verdade: conferir o tipo dela nunca casava, a
    // posicao real nunca era guardada e no desktop, onde a
    // lista nao gruda no controle herdado, Pesquisar e voltar
    // ao topo nao mexiam em lista nenhuma (build 162.6, a
    // integracao da build 165 trouxe a conferencia de volta e
    // a lista de Filmes ficou nos 600 no toque em Pesquisar).
    // A posicao real sai do contexto da notificacao, que nasce
    // dentro da rolagem dona dela.
    final contextoNotificacao = notificacao.context;
    final posicaoReal = contextoNotificacao == null
        ? null
        : contextoNotificacao
              .findAncestorStateOfType<ScrollableState>()
              ?.position;
    if (posicaoReal != null) {
      _posicaoPrincipal = posicaoReal;
      _profundidadePrincipal = profundidade;
      // A RolagemPaginaEstudos mais perto da lista e a dona
      // dela. Se a dona interna preserva o meio, a casca comum
      // de fora, que tambem ouve a notificacao e desenha a
      // barra flutuante, nao pode zerar essa lista ao voltar.
      final dona = contextoNotificacao
          ?.findAncestorStateOfType<_RolagemPaginaEstudosState>();
      _preservarCapturadaGuardado =
          dona?.widget.preservarAoVoltar ?? widget.preservarAoVoltar;
    }
    // A barra desce quando o painel e a pesquisa ja sairam da
    // tela, e some de novo perto do topo, onde o voltar do
    // painel e a barra de pesquisa ja estao visiveis. O aviso
    // espera o fim do quadro, notificacao de rolagem pode nascer
    // no meio da construcao da tela.
    final mostrar = metricas.pixels > 240;
    if (mostrar != _mostrarFlutuante) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _mostrarFlutuante != mostrar) {
          setState(() => _mostrarFlutuanteGuardado = mostrar);
        }
      });
    }
    return false;
  }

  void _voltarAoTopo({bool preservarCapturada = false}) {
    // Sincrono, antes da pintura, correcao de Mason em
    // 2026-12-21: com post-frame a pagina ja nascia visivel no
    // meio e pulava para o topo no quadro seguinte, tanto ao
    // sair de uma funcao para o Inicio quanto ao alternar pelo
    // rodape. Zerar aqui entrega o primeiro quadro ja no topo.
    // A barra flutuante so muda o campo, sem setState: quem
    // chama pode estar no meio da construcao, e a construcao
    // seguinte, ou a propria transicao, ja le o valor novo.
    if (!mounted) return;
    final posicao = _posicaoPrincipal;
    if (!preservarCapturada) {
      _mostrarFlutuanteGuardado = false;
    }
    // Controle herdado e posicao real: no celular os dois sao a
    // mesma lista, no desktop so a posicao real existe. Lista
    // interna que preserva o meio nao sobe nem pelo controle,
    // quando o controle e o dela. Troca de aba chama sem
    // preservar, porque aba nova comeca no topo mesmo na
    // Biblioteca.
    if (_controle.hasClients &&
        !(preservarCapturada &&
            posicao != null &&
            _controle.positions.contains(posicao))) {
      _controle.jumpTo(0);
    }
    if (!preservarCapturada &&
        posicao != null &&
        posicao.hasPixels &&
        posicao.context.notificationContext != null &&
        posicao.pixels != 0) {
      posicao.jumpTo(0);
    }
  }

  void _subirParaPesquisa() {
    final posicao = _posicaoPrincipal;
    // Ticker segurado durante a transicao da pagina: animateTo
    // nunca anda e o toque em Pesquisar parecia morto. Sem
    // ticker, sobe seco igual a reducao de movimento. A
    // conferencia e no contexto da lista real, dona do ticker
    // que anima a rolagem, nao no desta pagina: com rolagem
    // aninhada e a transicao segurando o ticker da lista, o
    // contexto da pagina dizia ligado, o animateTo congelava
    // e a lista ficava nos 600 (build 162.4, trava removida na
    // integracao da build 165 e restaurada aqui).
    final contextoLista = posicao?.context.notificationContext;
    final reduzir =
        _reduzirMovimento ||
        (contextoLista != null &&
            contextoLista.mounted &&
            !TickerMode.valuesOf(contextoLista).enabled) ||
        !_tickerAtivo;
    if (posicao != null &&
        posicao.hasPixels &&
        posicao.context.notificationContext != null) {
      if (reduzir) {
        posicao.jumpTo(0);
      } else {
        posicao.animateTo(
          0,
          duration: const Duration(milliseconds: 320),
          curve: const Cubic(.22, 1, .36, 1),
        );
      }
      return;
    }
    if (_controle.hasClients) {
      if (reduzir) {
        _controle.jumpTo(0);
      } else {
        _controle.animateTo(
          0,
          duration: const Duration(milliseconds: 320),
          curve: const Cubic(.22, 1, .36, 1),
        );
      }
    }
  }

  @override
  void dispose() {
    _rota?.secondaryAnimation?.removeListener(_ouvirRota);
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _controle.desktop =
        MediaQuery.sizeOf(context).width >= 900 &&
        !MediaQuery.disableAnimationsOf(context);
    final jaTemAcima =
        context.dependOnInheritedWidgetOfExactType<_MarcaRolagemPagina>() !=
        null;
    final rotaAtual = _rota?.isCurrent ?? true;
    final podeVoltar = Navigator.of(context).canPop();
    final mostrarBarra =
        !jaTemAcima &&
        rotaAtual &&
        !_coberta &&
        podeVoltar &&
        _mostrarFlutuante &&
        _barraLiberada;
    final reduzir = MediaQuery.disableAnimationsOf(context);
    final conteudo = PrimaryScrollController(
      controller: _controle,
      child: NotificationListener<ScrollNotification>(
        onNotification: _ouvirRolagem,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            widget.child,
            if (!jaTemAcima)
              Positioned(
                top: MediaQuery.paddingOf(context).top + 12,
                left: 16,
                right: 16,
                child: AnimatedSwitcher(
                  duration: reduzir
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  switchInCurve: const Cubic(.22, 1, .36, 1),
                  switchOutCurve: const Cubic(.22, 1, .36, 1),
                  transitionBuilder: (filho, animacao) => SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, -1.8),
                      end: Offset.zero,
                    ).animate(animacao),
                    child: FadeTransition(opacity: animacao, child: filho),
                  ),
                  child: mostrarBarra
                      ? Align(
                          key: const ValueKey('barra-flutuante-visivel'),
                          alignment: Alignment.centerLeft,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: _BarraVoltarPesquisaFlutuante(
                              onVoltar: () => Navigator.of(context).maybePop(),
                              onPesquisar: _subirParaPesquisa,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(
                          key: ValueKey('barra-flutuante-escondida'),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
    return _MarcaRolagemPagina(
      child: jaTemAcima
          ? conteudo
          : _EscopoBarraFlutuante(estado: this, child: conteudo),
    );
  }
}

/// Barra flutuante global: Voltar e Pesquisar descendo juntos do
/// topo quando a pessoa rola a tela, no mesmo desenho de pilula
/// escura da barra de pesquisa, com lupa em circulo vermelho.
class _BarraVoltarPesquisaFlutuante extends StatelessWidget {
  const _BarraVoltarPesquisaFlutuante({
    required this.onVoltar,
    required this.onPesquisar,
  });

  final VoidCallback onVoltar;
  final VoidCallback onPesquisar;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('barra-voltar-pesquisa-flutuante'),
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xF217181C),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: .14)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            label: 'Voltar',
            onTap: onVoltar,
            child: ExcludeSemantics(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const Key('voltar-flutuante-global'),
                  onTap: onVoltar,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Center(
                      widthFactor: 1,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.arrow_back, size: 20, color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            'Voltar',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Container(
              width: 1,
              color: Colors.white.withValues(alpha: .14),
            ),
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: 'Pesquisar, subir para a barra de pesquisa no topo',
              onTap: onPesquisar,
              child: ExcludeSemantics(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const Key('pesquisa-flutuante-global'),
                    onTap: onPesquisar,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Center(
                        widthFactor: 1,
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE61942),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.search,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Flexible(
                              child: Text(
                                'Pesquisar',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white,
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
            ),
          ),
        ],
      ),
    );
  }
}

/// Maestro unico dos carrosseis do Inicio, ordem de Mason em
/// 2026-12-23: todos com a mesma mecanica, card centralizado no
/// meio com zoom, vizinho parado na pose, e a animacao do card
/// central por etapas, comecando por cima e descendo, Pratique
/// e fixe, Aprenda em audio, Resumos, Ferramentas e Audiobooks,
/// um carrossel animando por vez, nunca tres ou quatro juntos.
/// Cada etapa dura 4,6 segundos, tempo de a cena respirar e o
/// autoavanco assentar, e a vez passa para o proximo carrossel
/// visivel na ordem de cima para baixo, voltando ao primeiro
/// visivel depois do ultimo. Rolando a pagina, ninguem anima
/// nem avanca; parou, a etapa retoma de onde estava, sem salto,
/// porque cada cena congela na pose e continua dela. Fora do
/// Inicio, atras de folha ou dialogo, em segundo plano e com
/// reducao de movimento cada carrossel para pelas travas dele,
/// regras 419, 421 e 424.

/// Retangulo global so quando objeto e ancestrais estao com o
/// layout assentado. localToGlobal sobe a cadeia inteira: um
/// ancestral marcado para layout disparava a assertion
/// debugNeedsLayout na abertura, mesmo com o objeto limpo.
/// Nulo vale conferir de novo no proximo quadro.
Rect? retanguloGlobalSeguroEstudos(RenderObject? objeto) {
  if (objeto is! RenderBox || !objeto.hasSize || !objeto.attached) {
    return null;
  }
  RenderObject? atual = objeto;
  while (atual != null) {
    if (atual.debugNeedsLayout) return null;
    atual = atual.parent;
  }
  return objeto.localToGlobal(Offset.zero) & objeto.size;
}

/// Ordem das etapas do maestro, de cima para baixo no Inicio.
// Resumos virou lista de 2 por linha na regra 488 e saiu do
// maestro: etapa sem carrossel pausaria os outros a toa.
enum CarrosselInicioEstudos { pratique, aprenda, ferramentas, audiobooks }

/// Tempo de cada etapa do maestro: um carrossel por vez.
const duracaoEtapaMaestroInicioEstudos = Duration(milliseconds: 4600);

class _RegistroFocoCarrosseis extends ChangeNotifier {
  _RegistroFocoCarrosseis(this.posicao, this.contextoRolagem) {
    posicao.addListener(_aoRolarPagina);
  }

  final ScrollPosition posicao;
  final BuildContext contextoRolagem;
  final _contextos = <CarrosselInicioEstudos, BuildContext>{};
  CarrosselInicioEstudos? _etapa;
  bool _paginaMexendo = false;
  bool _descartado = false;
  Timer? _retoma;
  Timer? _trocaEtapa;

  /// So o carrossel da etapa avanca e anima a cena do central.
  bool podeMover(CarrosselInicioEstudos id) => !_paginaMexendo && _etapa == id;

  void registrar(CarrosselInicioEstudos id, BuildContext contexto) {
    _contextos[id] = contexto;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_descartado) return;
      _avaliar();
      notifyListeners();
    });
  }

  void remover(CarrosselInicioEstudos id, BuildContext contexto) {
    if (_contextos[id] == contexto) _contextos.remove(id);
    if (_etapa == id) _etapa = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_descartado) return;
      _avaliar();
      notifyListeners();
    });
  }

  bool get vazio => _contextos.isEmpty;

  void _aoRolarPagina() {
    if (!_paginaMexendo) {
      _paginaMexendo = true;
      _trocaEtapa?.cancel();
      _trocaEtapa = null;
      notifyListeners();
    }
    _retoma?.cancel();
    _retoma = Timer(const Duration(milliseconds: 350), () {
      _paginaMexendo = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_descartado) return;
        _avaliar();
        notifyListeners();
      });
    });
  }

  /// Carrosseis visiveis na tela, na ordem das etapas.
  List<CarrosselInicioEstudos> _visiveis() {
    if (!contextoRolagem.mounted) return const [];
    final objetoRolagem = contextoRolagem.findRenderObject();
    if (objetoRolagem is! RenderBox ||
        !objetoRolagem.hasSize ||
        !objetoRolagem.attached ||
        objetoRolagem.debugNeedsLayout) {
      return const [];
    }
    if (!posicao.hasViewportDimension) return const [];
    final retanguloRolagem = retanguloGlobalSeguroEstudos(objetoRolagem);
    if (retanguloRolagem == null) return const [];
    final topo = retanguloRolagem.top;
    final altura = posicao.viewportDimension;
    if (altura <= 0) return const [];
    final minimo = topo + altura * .08;
    final maximo = topo + altura * .92;
    final visiveis = <CarrosselInicioEstudos>[];
    for (final id in CarrosselInicioEstudos.values) {
      final contexto = _contextos[id];
      if (contexto == null || !contexto.mounted) continue;
      // Fora da frente nao conta como visivel: outra aba, pagina
      // coberta, transicao assentando e atras da splash tem o
      // ticker desligado. Sem isto o maestro seguia trocando de
      // etapa escondido e voltava no meio de outra etapa.
      if (!TickerMode.getValuesNotifier(contexto).value.enabled) {
        continue;
      }
      final retangulo = retanguloGlobalSeguroEstudos(
        contexto.findRenderObject(),
      );
      if (retangulo == null) continue;
      final centro = retangulo.top + retangulo.height / 2;
      if (centro >= minimo && centro <= maximo) visiveis.add(id);
    }
    return visiveis;
  }

  void _avaliar() {
    final visiveis = _visiveis();
    if (visiveis.isEmpty) {
      // Nenhum na frente: pausa o relogio e guarda a etapa,
      // voltar retoma dela sem salto, regra 421.
      _trocaEtapa?.cancel();
      _trocaEtapa = null;
      return;
    }
    // Etapa atual continua se segue visivel; senao recomeca
    // pelo carrossel visivel mais de cima, sem salto de cena.
    if (_etapa == null || !visiveis.contains(_etapa)) {
      _etapa = visiveis.first;
    }
    _agendarTroca();
  }

  void _agendarTroca() {
    if (_paginaMexendo || _descartado) return;
    if (_trocaEtapa?.isActive ?? false) return;
    _trocaEtapa = Timer(duracaoEtapaMaestroInicioEstudos, () {
      _trocaEtapa = null;
      if (_descartado || _paginaMexendo) return;
      final visiveis = _visiveis();
      if (visiveis.isEmpty) {
        // Pausa guardando a etapa, igual ao _avaliar.
        return;
      }
      final atual = visiveis.indexOf(_etapa ?? visiveis.first);
      _etapa = visiveis[(atual + 1) % visiveis.length];
      notifyListeners();
      _agendarTroca();
    });
  }

  @override
  void dispose() {
    _descartado = true;
    _retoma?.cancel();
    _trocaEtapa?.cancel();
    posicao.removeListener(_aoRolarPagina);
    super.dispose();
  }
}

/// Registro do maestro para um carrossel do Inicio. Sem rolagem
/// vertical acima, como num teste isolado, o carrossel pode
/// avancar e animar pelas outras travas dele. Com rolagem, so
/// na etapa dele e com a pagina parada.
class RegistroFocoCarrosselInicio extends ChangeNotifier {
  RegistroFocoCarrosselInicio(this.id);

  final CarrosselInicioEstudos id;
  static final _registros = <ScrollPosition, _RegistroFocoCarrosseis>{};
  _RegistroFocoCarrosseis? _registro;
  BuildContext? _contexto;
  bool _semRolagem = true;
  // Ultimo podeMover avisado. Nulo no hot reload vale avisar.
  bool? _ultimoAviso;

  bool get podeMover => _semRolagem || (_registro?.podeMover(id) ?? false);

  // So avisa quando o podeMover deste carrossel muda de
  // verdade: troca de etapa entre os outros, registro de
  // vizinho e comeco de rolagem fora da etapa nao reconstruem
  // os cinco carrosseis a toa a cada 4,6 segundos.
  void _aoRegistroMudar() {
    final atual = podeMover;
    if (atual == _ultimoAviso) return;
    _ultimoAviso = atual;
    notifyListeners();
  }

  /// Cena do card central so anima na etapa deste carrossel.
  bool get podeAnimarCena => podeMover;

  void anexar(BuildContext contexto) {
    final rolavel = Scrollable.maybeOf(contexto);
    final posicao = rolavel?.position;
    if (rolavel == null || posicao == null || posicao.axis != Axis.vertical) {
      _desanexar();
      _semRolagem = true;
      _aoRegistroMudar();
      return;
    }
    if (_registro?.posicao == posicao && _contexto == contexto) {
      // Mesmo registro, mas a frente pode ter mudado, aba,
      // folha ou splash: reavaliar no pos-quadro religa o
      // relogio da etapa pausada sem reconstruir a toa.
      _registro!.registrar(id, contexto);
      return;
    }
    _desanexar();
    _semRolagem = false;
    _contexto = contexto;
    _registro = _registros.putIfAbsent(
      posicao,
      () => _RegistroFocoCarrosseis(posicao, rolavel.context),
    );
    _registro!.addListener(_aoRegistroMudar);
    _registro!.registrar(id, contexto);
  }

  void _desanexar() {
    final registro = _registro;
    final contexto = _contexto;
    if (registro != null) {
      registro.removeListener(_aoRegistroMudar);
      if (contexto != null) registro.remover(id, contexto);
      if (registro.vazio) {
        _registros.remove(registro.posicao);
        registro.dispose();
      }
    }
    _registro = null;
    _contexto = null;
  }

  @override
  void dispose() {
    _desanexar();
    super.dispose();
  }
}

/// Carrossel automatico unico do Pratique e fixe e do Aprenda do
/// seu jeito, mesma altura de card, mesma altura de carrossel,
/// mesmo passo e mesma pausa ao tocar. So o carrossel em foco
/// avanca; o outro fica parado, sem ofuscar nem mudar de tamanho.
///
/// Cada copia nasce construida na hora, com sufixo de chave
/// proprio fora da base, igual Ferramentas e Audiobooks.
/// Reutilizar a mesma instancia de card em varias copias ao
/// mesmo tempo repetia todas as chaves internas do card e o
/// Flutter reaproveitava elemento errado entre copias,
/// disparando assertion _dependents.isEmpty na abertura do
/// Galaxy em 2026-12-23, tela vermelha sem splash.
class CarrosselAutomaticoInicioEstudos extends StatefulWidget {
  const CarrosselAutomaticoInicioEstudos({
    super.key,
    required this.chaveLista,
    required this.foco,
    required this.construtores,
    required this.larguraCard,
    required this.larguraTotal,
    required this.alturaCard,
    this.respiro = 10,
    this.destaqueCentral = false,
    this.margemEsquerda = 0,
  });

  final Key chaveLista;
  final CarrosselInicioEstudos foco;

  /// Um construtor por card. Recebe o sufixo de chave da
  /// copia: vazio na base, '-copia-<indice>' fora dela.
  final List<Widget Function(String sufixoChave)> construtores;
  final double larguraCard;
  final double larguraTotal;
  final double alturaCard;
  // Pratique usa o respiro de Ferramentas, 14. Aprenda mantem
  // o respiro proprio de 10 pelo padrao.
  final double respiro;
  // Pratique e fixe igual Ferramentas, ordem de Mason em
  // 2026-12-21: card central um pouco maior, laterais
  // menores, efeito zoom acompanhando a rolagem.
  final bool destaqueCentral;
  // Sangria esquerda, ordem de Mason em 2026-12-23: o
  // viewport vaza a margem da secao e encosta na borda
  // fisica esquerda, igual ja fazia na direita. Sem isto
  // sobrava faixa preta antes do card cortado. O titulo
  // continua alinhado na margem e, com destaque central,
  // o card de abertura nasce no meio da tela com zoom.
  final double margemEsquerda;

  @override
  State<CarrosselAutomaticoInicioEstudos> createState() =>
      _CarrosselAutomaticoInicioEstudosState();
}

class _CarrosselAutomaticoInicioEstudosState
    extends State<CarrosselAutomaticoInicioEstudos>
    with WidgetsBindingObserver {
  // Infinito, ordem de Mason em 2026-12-21: nasce numa base
  // multipla da quantidade e repete por modulo, depois do
  // ultimo volta o primeiro sem rebobinar.
  late final int _base = widget.construtores.length * 270;
  late final _controle = ScrollController(
    initialScrollOffset: _offsetDoIndice(_base),
  );
  late final _registroFoco = RegistroFocoCarrosselInicio(widget.foco);
  Timer? _timer;
  late int _indice = _base;
  bool _pausadoManual = false;
  bool _animando = false;
  bool _appAtivo = true;
  bool _tickerAtivo = true;
  bool _reduzirMovimento = false;
  // Folha ou dialogo por cima nao desliga o TickerMode da
  // pagina: sem conferir a rota atual, o timer seguia
  // avancando o carrossel atras da folha. Regra 421.
  bool _rotaAtual = true;
  Size _tamanhoTela = Size.zero;

  double get _passo => widget.larguraCard + widget.respiro;

  // Abertura centralizada, ordem de Mason em 2026-12-23:
  // toda vez que entra no Inicio, Pratique e Aprenda ja
  // nascem com um card no meio da tela e o zoom central
  // nele, laterais cortados dos dois lados. Sem destaque
  // central, mantem o alinhamento antigo na margem.
  double get _deslocamentoCentro => widget.destaqueCentral
      ? widget.larguraCard / 2 - widget.larguraTotal / 2
      : -widget.margemEsquerda;

  double _offsetDoIndice(int indice) => indice * _passo + _deslocamentoCentro;

  int get _indiceAtual =>
      ((_controle.offset - _deslocamentoCentro) / _passo).round();

  bool get _visivel {
    if (!_tickerAtivo || !_appAtivo || !_rotaAtual) return false;
    final retangulo = retanguloGlobalSeguroEstudos(context.findRenderObject());
    if (retangulo == null) return false;
    final tela = Offset.zero & _tamanhoTela;
    return retangulo.overlaps(tela.inflate(24));
  }

  bool get _podeAvancar =>
      !_reduzirMovimento &&
      !_pausadoManual &&
      !_animando &&
      _registroFoco.podeMover &&
      _visivel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _registroFoco.addListener(_sincronizar);
    _registroFoco.addListener(_aoTrocarEtapa);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerAtivo = TickerMode.valuesOf(context).enabled;
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    _rotaAtual = ModalRoute.of(context)?.isCurrent ?? true;
    _tamanhoTela = MediaQuery.sizeOf(context);
    _registroFoco.anexar(context);
    // Geometria nunca na fase de construcao: sincronizar so
    // depois do quadro, com o layout assentado.
    WidgetsBinding.instance.addPostFrameCallback((_) => _sincronizar());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appAtivo = state == AppLifecycleState.resumed;
    _sincronizar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _registroFoco.removeListener(_sincronizar);
    _registroFoco.removeListener(_aoTrocarEtapa);
    _registroFoco.dispose();
    _controle.dispose();
    super.dispose();
  }

  // Troca de etapa do maestro: reconstruir para ligar a cena
  // do central so neste carrossel, ou congelar na pose.
  void _aoTrocarEtapa() {
    if (mounted) setState(() {});
  }

  void _sincronizar() {
    if (!mounted) return;
    if (_podeAvancar) {
      if (!(_timer?.isActive ?? false)) _agendar();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _agendar([Duration espera = const Duration(seconds: 4)]) {
    _timer?.cancel();
    if (!_podeAvancar) return;
    _timer = Timer(espera, _avancar);
  }

  Future<void> _avancar() async {
    _timer = null;
    if (!mounted || !_podeAvancar || !_controle.hasClients) {
      _sincronizar();
      return;
    }
    _indice = _indiceAtual + 1;
    _animando = true;
    await _controle.animateTo(
      _offsetDoIndice(_indice),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOutCubic,
    );
    _animando = false;
    if (mounted) _sincronizar();
  }

  void _pausarManual() {
    _pausadoManual = true;
    _timer?.cancel();
    _timer = null;
  }

  void _retomarManual() {
    if (!_pausadoManual) return;
    _pausadoManual = false;
    if (_controle.hasClients) {
      _indice = _indiceAtual;
    }
    if (_podeAvancar) _agendar(const Duration(milliseconds: 2800));
  }

  @override
  Widget build(BuildContext context) {
    // Altura do card mais respiro da sombra. No Pratique
    // destaqueCentral soma 40, igual Ferramentas, para a
    // cena vazada sair 16 acima do card sem o viewport
    // cortar, ordem de Mason em 2026-12-21. Sangria ate as
    // bordas fisicas com toque integral: OverflowBox
    // deixava a faixa da direita morta para o dedo,
    // correcao de Wesley em 2026-12-24.
    return SangriaCarrosselEstudos(
      margem: widget.margemEsquerda,
      altura: widget.alturaCard + (widget.destaqueCentral ? 40 : 12),
      child: SizedBox(
        width: widget.larguraTotal,
        child: ToqueResponsivoCarrosselEstudos(
          controle: _controle,
          onPointerDown: (_) => _pausarManual(),
          onPointerUp: (_) => _retomarManual(),
          onPointerCancel: (_) => _retomarManual(),
          child: NotificationListener<ScrollNotification>(
            onNotification: (notificacao) {
              if (notificacao is ScrollStartNotification &&
                  notificacao.dragDetails != null) {
                _pausarManual();
              } else if (notificacao is ScrollEndNotification) {
                _retomarManual();
              }
              return false;
            },
            // ListView.builder sem itemCount: infinito nos dois
            // sentidos. separated exige itemCount neste Flutter e
            // quebrava a compilacao do preview. O respiro vai na
            // largura de cada item, passo igual ao de antes.
            child: ListView.builder(
              key: widget.chaveLista,
              controller: _controle,
              scrollDirection: Axis.horizontal,
              cacheExtent: cacheCarrosselEstudos,
              itemExtent: _passo,
              // Encaixe igual Ferramentas, regra 451: soltar
              // nunca para no meio, sempre card centralizado.
              physics: FisicaCarrosselCentralizadoEstudos(
                passo: _passo,
                deslocamentoCentro: _deslocamentoCentro,
              ),
              padding: EdgeInsets.zero,
              itemBuilder: (_, i) {
                final total = widget.construtores.length;
                final sufixo = i >= _base && i < _base + total
                    ? ''
                    : '-copia-$i';
                final card = SizedBox(
                  width: widget.larguraCard,
                  height: widget.alturaCard,
                  child: widget.construtores[i % total](sufixo),
                );
                if (!widget.destaqueCentral) {
                  return SizedBox(
                    key: ValueKey('carrossel-item-$i'),
                    width: _passo,
                    child: Align(alignment: Alignment.topLeft, child: card),
                  );
                }
                return SizedBox(
                  key: ValueKey('carrossel-item-$i'),
                  width: _passo,
                  child: AnimatedBuilder(
                    animation: _controle,
                    // Regra 688: card como filho estatico, so
                    // escala e opacidade remontam por quadro.
                    child: card,
                    builder: (context, filho) {
                      final deslocamento =
                          _controle.hasClients && _controle.position.hasPixels
                          ? _controle.offset
                          : _offsetDoIndice(_base);
                      final centroTela = deslocamento + widget.larguraTotal / 2;
                      final centroCard = i * _passo + widget.larguraCard / 2;
                      final distancia =
                          ((centroCard - centroTela).abs() / _passo).clamp(
                            0.0,
                            1.0,
                          );
                      final escala = _reduzirMovimento
                          ? 1.0
                          : 1.06 - .12 * distancia;
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Opacity(
                          opacity: _reduzirMovimento ? 1 : 1 - .18 * distancia,
                          child: Transform.scale(
                            key: Key('carrossel-zoom-central-$i'),
                            scale: escala,
                            // So o card central anima, ordem de Mason
                            // em 2026-12-23 pelo travamento ao rolar:
                            // vizinho e copia do cache ficam na pose
                            // parada, sem ticker repintando cena.
                            // Rolando a pagina, o SomenteVisivel da
                            // cena pausa ate o central. Regra 419.
                            // Regra 422: fronteira de repintura
                            // dentro do zoom e da transparencia,
                            // para rolar nao repintar o conteudo
                            // do card a cada quadro, so compor.
                            child: RepaintBoundary(
                              key: Key('carrossel-card-isolado-$i'),
                              child: TickerMode(
                                key: Key('carrossel-central-animacao-$i'),
                                // Central, na etapa, sem folha ou
                                // dialogo por cima, com o aplicativo
                                // na frente e sem reduzir movimento.
                                enabled:
                                    distancia < .5 &&
                                    _registroFoco.podeAnimarCena &&
                                    _rotaAtual &&
                                    _appAtivo &&
                                    !_reduzirMovimento,
                                child: filho!,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
