// FerramentasHomeCarousel convertido do Vacatio real:
// carrossel infinito com o card do meio visivel em escala 1.05,
// esquerda e direita em 0.95 com opacidade 0.8, autoavanco de
// 3.5s, elemento da funcao vazado flutuando em todos os
// cards visiveis (2.6s, o do meio sobe 4 e os laterais um
// pouco menos) e borda direita livre, sem margem, sensacao
// de infinito. Correcao de Mason em 2026-12-19: o zoom e do
// card do meio, nunca do card ancorado a esquerda. Cada uma
// das 8 ferramentas tem cena propria no elemento vazado, sem
// repetir: Locais Juridicos e pin pontuando no mapa e
// Tematica e pipoca de cinema, ordem de Mason em 2026-12-19.
// Chat Juridico saiu de Ferramentas em 2026-12-19, mora ao
// lado do Professor no Inicio. Dicionario e livro
// grosso aberto com verbetes, abas de indice e pagina
// virando, sem lupa, correcao de Mason em 2026-12-19.
// Desktop so com o computador, monitor, cursor clicando
// e confirmacao, sem celular na cena, correcao de Wesley
// em 2026-12-23.
// Todos os icones se mexendo, ordem de Mason em 2026-12-19
// a partir do print de Ferramentas e Pratique e fixe: cada
// uma das 8 ferramentas tem gesto tipico proprio e todos os
// cards visiveis recebem o relogio vivo, nao so o do meio.
// Noticias escreve a manchete e as linhas, Boletins bate a
// claquete, Radar varre os aneis e Blog escreve as linhas do
// artigo. Horus e Offline sairam de Ferramentas em
// 2026-12-23, ordem de Wesley, regra 534.
// O autoavanco do carrossel continua so em foco, regra 135;
// quem se mexe sempre, visivel na tela, e o icone.
import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'card_animacao_elegante.dart';
import 'catalogo_ferramentas.dart';
import 'design_vacatio.dart';
import 'rolagem_fluida.dart'
    show
        CarrosselInicioEstudos,
        RegistroFocoCarrosselInicio,
        ToqueResponsivoCarrosselEstudos,
        retanguloGlobalSeguroEstudos;

/// Carrossel consome o catalogo unico de Ferramentas: id, rotulo
/// curto, descricao curta, cor e icone vem de
/// catalogo_ferramentas.dart, iguais aos da tela de Ferramentas.
/// A lista visivel filtra o card Desktop no desktop, ordem de
/// Mason em 2026-12-21, pela largura real em cada build.

/// Medida unica do card de Ferramentas, ordem de Mason em
/// 2026-12-21: Pratique e fixe usa exatamente este tamanho e
/// este respiro, nunca uma copia dos numeros que diverge depois.
const respiroCardFerramentasEstudos = 14.0;

Size tamanhoCardFerramentasEstudos(double larguraTela) {
  var largura = larguraTela >= 640 ? 136.0 : 128.0;
  final altura = larguraTela >= 640 ? 114.0 : 106.0;
  // Em telas largas de celular o passo cresce um pouco para o
  // terceiro card sempre atravessar a borda mesmo com a escala
  // 0.95 dos laterais de Ferramentas.
  if (larguraTela < 640) {
    final passoMinimo = larguraTela / 2.975 + 2;
    if (passoMinimo > largura + respiroCardFerramentasEstudos) {
      largura = passoMinimo - respiroCardFerramentasEstudos;
    }
  }
  return Size(largura, altura);
}

/// Icone pequeno do card. Pilulas usa capsula normal desenhada,
/// nunca maletinha medica, igual ao Pill do real.
class _IconeFerramenta extends StatelessWidget {
  const _IconeFerramenta(this.ferramenta, {required this.tamanho, this.alfa = 1});
  final FerramentaCatalogo ferramenta;
  final double tamanho;
  final double alfa;
  @override
  Widget build(BuildContext context) {
    if (ferramenta.id == 'pilulas') {
      return SizedBox(
        width: tamanho,
        height: tamanho,
        child: CustomPaint(painter: _CapsulaPainter(alfa)),
      );
    }
    return Icon(ferramenta.icone,
        size: tamanho, color: Colors.white.withValues(alpha: alfa));
  }
}

class _CapsulaPainter extends CustomPainter {
  const _CapsulaPainter(this.alfa);
  final double alfa;
  @override
  void paint(Canvas canvas, Size size) {
    final cor = Colors.white.withValues(alpha: alfa);
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-math.pi / 4);
    final w = size.width * .92;
    final h = size.height * .46;
    final rrect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        Radius.circular(h / 2));
    canvas.drawRRect(
        rrect,
        Paint()
          ..color = cor
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * .09);
    canvas.drawLine(Offset(0, -h / 2), Offset(0, h / 2),
        Paint()
          ..color = cor
          ..strokeWidth = size.width * .09);
  }

  @override
  bool shouldRepaint(_CapsulaPainter old) => old.alfa != alfa;
}

class FerramentasCarrosselVacatio extends StatefulWidget {
  const FerramentasCarrosselVacatio({
    super.key,
    required this.onAbrir,
    this.sementeAleatoria,
  });
  final void Function(String label) onAbrir;

  /// Semente da ordem aleatoria, so para teste conferir a
  /// abertura sem depender do sorteio. No aplicativo fica nula
  /// e vale a semente unica desta abertura, ordem de Mason em
  /// 2026-12-21: Ferramentas aleatorio a cada abertura, com
  /// funcao aleatoria centralizada, sem mudar durante o uso.
  final int? sementeAleatoria;
  @override
  State<FerramentasCarrosselVacatio> createState() =>
      _FerramentasCarrosselVacatioState();
}

class _FerramentasCarrosselVacatioState
    extends State<FerramentasCarrosselVacatio>
    with WidgetsBindingObserver {
  static const _gap = respiroCardFerramentasEstudos;
  // Multiplo de 10 e de 9 ferramentas: o carrossel abre com
  // a pagina da base centralizada no meio da tela, com zoom
  // nela, ordem de Mason em 2026-12-23, e o loop infinito
  // nao tem emenda nem em tela larga sem Desktop.
  static const _base = 1080;
  PageController? _controller;
  double _fracao = -1;
  int _pagina = _base;
  bool _pausado = false;
  Timer? _auto;
  Timer? _retoma;
  bool _tickerAtivo = true;
  bool _reduzirMovimento = false;
  bool _appAtivo = true;
  bool _visivel = true;
  // Folha ou dialogo por cima: rota nao atual para
  // autoavanco e flutuacao, igual aos outros carrosseis.
  // Regra 421, ordem de Mason em 2026-12-23.
  bool _rotaAtual = true;
  bool _paginaMexendo = false;
  Timer? _retomaRolagem;
  // Foco unico dos carrosseis do Inicio: Ferramentas so avanca
  // quando e o foco. Rolando, ele apenas para, sem ofuscar.
  // Preguicoso pelo mesmo motivo do player, erro de Mason em
  // 2026-12-23: campo novo em tela ja aberta fica nulo no hot
  // reload. O getter cria e liga o ouvinte na primeira leitura.
  RegistroFocoCarrosselInicio? _registroFocoCache;
  RegistroFocoCarrosselInicio get _registroFoco => _registroFocoCache ??=
      RegistroFocoCarrosselInicio(CarrosselInicioEstudos.ferramentas)
        ..addListener(_sincronizarAnimacoes);
  bool _trocaControllerAgendada = false;
  bool _visibilidadeAgendada = false;
  Size _tamanhoTela = Size.zero;
  ScrollPosition? _rolagemDaPagina;
  // Autoavanco do carrossel so com a pagina parada e
  // Ferramentas em foco. Ao rolar, ele para no lugar, sem
  // opacidade, parallax, encolhimento nem bloqueio de toque,
  // correcao de Mason em 2026-12-19. O avanco passa ao
  // Pratique e ao Aprenda, regra 135.
  bool get _podeAvancar =>
      _tickerAtivo &&
      !_reduzirMovimento &&
      _appAtivo &&
      _rotaAtual &&
      _visivel &&
      !_paginaMexendo &&
      _registroFoco.podeMover;

  // Regra 584: icone e cena de cada card parados na imagem pronta.

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _atualizarVisibilidade();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerAtivo = TickerMode.valuesOf(context).enabled;
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    _rotaAtual = ModalRoute.of(context)?.isCurrent ?? true;
    _tamanhoTela = MediaQuery.sizeOf(context);
    final rolagem = Scrollable.maybeOf(context)?.position;
    if (rolagem != _rolagemDaPagina) {
      _rolagemDaPagina?.removeListener(_aoRolarPagina);
      _rolagemDaPagina = rolagem;
      _rolagemDaPagina?.addListener(_aoRolarPagina);
    }
    _registroFoco.anexar(context);
    _sincronizarAnimacoes();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _atualizarVisibilidade();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appAtivo = state == AppLifecycleState.resumed;
    _sincronizarAnimacoes();
  }

  /// Fora da tela, rolado para longe, em aba vizinha, com o app em
  /// segundo plano ou com reducao de movimento, o carrossel para:
  /// sem autoavanco escondido e sem elemento flutuando a toa.
  // Ouvinte de rolagem e timer nunca leem geometria direto:
  // disparam durante o layout do viewport e disparavam a
  // assertion debugNeedsLayout na abertura. Conferencia
  // agrupada no fim do quadro, igual SomenteVisivelEstudos.
  void _atualizarVisibilidade() {
    if (_visibilidadeAgendada) return;
    _visibilidadeAgendada = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _visibilidadeAgendada = false;
      _conferirVisibilidade();
    });
  }

  void _conferirVisibilidade() {
    if (!mounted) return;
    final retangulo =
        retanguloGlobalSeguroEstudos(context.findRenderObject());
    if (retangulo == null) return;
    final tela = Offset.zero & _tamanhoTela;
    final visivel = retangulo.overlaps(tela.inflate(24));
    if (visivel != _visivel) {
      _visivel = visivel;
      _sincronizarAnimacoes();
    }
  }

  /// Dinamica corrigida por Mason em 2026-12-19: a pessoa rola
  /// a tela e Ferramentas apenas para de se mexer, no lugar e
  /// sem ofuscar. O foco passa ao Pratique e fixe e, descendo
  /// mais, ao Aprenda do seu jeito. Voltando ao topo, o foco
  /// volta a Ferramentas e ele se mexe de novo sozinho.
  void _aoRolarPagina() {
    _atualizarVisibilidade();
    if (!_paginaMexendo) {
      _paginaMexendo = true;
      _sincronizarAnimacoes();
    }
    _retomaRolagem?.cancel();
    _retomaRolagem = Timer(const Duration(milliseconds: 450), () {
      _paginaMexendo = false;
      _atualizarVisibilidade();
      _sincronizarAnimacoes();
    });
  }

  void _sincronizarAnimacoes() {
    // Regra 584: icone e cena de Ferramentas parados na imagem
    // pronta. O relogio antigo nunca repete, so a rolagem e o
    // autoavanco do carrossel continuam.
    // Autoavanco: so em foco e com a pagina parada.
    if (_podeAvancar) {
      _auto ??= Timer.periodic(const Duration(milliseconds: 3500), (_) {
        if (_pausado || !mounted || _controller == null) return;
        _atualizarVisibilidade();
        if (!_podeAvancar || !_controller!.hasClients) return;
        _controller!.nextPage(
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic);
      });
    } else {
      _auto?.cancel();
      _auto = null;
    }
  }

  Duration get _duracaoPagina => _reduzirMovimento
      ? Duration.zero
      : const Duration(milliseconds: 450);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _rolagemDaPagina?.removeListener(_aoRolarPagina);
    _auto?.cancel();
    _retoma?.cancel();
    _retomaRolagem?.cancel();
    _controller?.dispose();
    _registroFocoCache?.removeListener(_sincronizarAnimacoes);
    _registroFocoCache?.dispose();
    _registroFocoCache = null;
    super.dispose();
  }

  void _pausar() {
    _retoma?.cancel();
    _pausado = true;
  }

  void _retomarDepois() {
    _retoma?.cancel();
    _retoma = Timer(const Duration(milliseconds: 1500), () {
      _pausado = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, limites) {
      final larguraTela = MediaQuery.sizeOf(context).width;
      final ferramentas = ferramentasCarrosselAbertura(
        larguraTela,
        semente: widget.sementeAleatoria,
      );
      final desktop = larguraTela >= 768;
      // Sem margem esquerda nem direita no celular, ordem do
      // Mason em 2026-12-23: viewport de borda a borda, card
      // cortado dos dois lados, destaque com zoom no card do
      // meio. A medida vem da funcao unica compartilhada com
      // Pratique e fixe.
      final tamanhoCard = tamanhoCardFerramentasEstudos(larguraTela);
      final cardW = tamanhoCard.width;
      final cardH = tamanhoCard.height;
      // A secao Ferramentas na home nao tem padding lateral no
      // celular: o viewport vai da borda fisica esquerda a
      // direita e quem corta o card e a borda, margem zero dos
      // dois lados. OverflowBox aqui dentro da coluna da home
      // colapsou as secoes vizinhas no preview, nao usar.
      final larguraTotal = limites.maxWidth;
      final fracao = (cardW + _gap) / larguraTotal;
      if (_controller == null) {
        _fracao = fracao;
        _controller =
            PageController(initialPage: _pagina, viewportFraction: fracao);
      } else if ((fracao - _fracao).abs() > .001 &&
          !_trocaControllerAgendada) {
        // Trocar de controller dentro do build descartava o antigo
        // ainda ligado ao PageView. A troca espera o fim do quadro,
        // mantendo a pagina atual, como numa rotacao de tela.
        _trocaControllerAgendada = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _trocaControllerAgendada = false;
          if (!mounted) return;
          final paginaAtual = _controller?.hasClients == true &&
                  _controller!.position.hasPixels &&
                  _controller!.position.hasViewportDimension
              ? _controller!.page?.round() ?? _pagina
              : _pagina;
          _controller?.dispose();
          _fracao = fracao;
          _controller = PageController(
              initialPage: paginaAtual, viewportFraction: fracao);
          setState(() {});
        });
      }
      final conteudo =
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Cabecalho igual ao real: titulo 22, subtitulo 12.5 recuado.
        // No celular a secao nao tem padding esquerdo, entao o
        // titulo recua 16 aqui dentro e alinha com as outras
        // secoes, enquanto o carrossel sangra ate a borda. No
        // desktop o pai recua 28.2 e 3.8 fecha os 32.
        Padding(
          padding: EdgeInsets.only(left: desktop ? 3.8 : 16),
          child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(children: [
                  Container(
                      width: 4,
                      height: 20,
                      decoration: BoxDecoration(
                          color: corPrincipalVacatio,
                          borderRadius: BorderRadius.circular(999))),
                  const SizedBox(width: 8),
                  const Flexible(
                    child: Text('FERRAMENTAS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontFamily: 'BebasNeue',
                            fontSize: 22,
                            letterSpacing: 1.65,
                            color: Color(0xFFFAFAFA),
                            height: 1)),
                  ),
                  const Spacer(),
                  if (desktop) ...[
                    _BotaoSeta(
                        icone: Icons.chevron_left,
                        rotulo: 'Ferramenta anterior',
                        onTap: () => _controller?.previousPage(
                            duration: _duracaoPagina,
                            curve: Curves.easeOutCubic)),
                    const SizedBox(width: 4),
                    _BotaoSeta(
                        icone: Icons.chevron_right,
                        rotulo: 'Próxima ferramenta',
                        onTap: () => _controller?.nextPage(
                            duration: _duracaoPagina,
                            curve: Curves.easeOutCubic)),
                  ],
                ]),
              ]),
          ),
        ),
        const SizedBox(height: 12),
        // Altura reservada explicita na coluna da home, sem
        // OverflowBox: viewport da borda esquerda a direita da
        // tela, card cortado nas duas, margem zero dos dois
        // lados. O zoom 1.05 fica no card do meio.
        SizedBox(
          height: cardH + 24 + 16,
          child: Transform.translate(
          offset: Offset.zero,
          child: SizedBox(
            width: larguraTotal,
            // pt-6 e pb-4 do real, com o elemento vazado saindo
            // 16 acima do card sem cortar.
            height: cardH + 24 + 16,
            // Toque integral: respiro entre cards tambem
            // arrasta e limiar menor responde cedo, correcao
            // de Wesley em 2026-12-24.
            child: ToqueResponsivoCarrosselEstudos(
              controle: _controller,
              onPointerDown: (_) => _pausar(),
              onPointerUp: (_) => _retomarDepois(),
              onPointerCancel: (_) => _retomarDepois(),
              child: PageView.builder(
                controller: _controller,
                padEnds: true,
                allowImplicitScrolling: false,
                // Sem setState: quem anima escala e opacidade ja escuta
                // o controller, reconstruir a secao inteira a cada
                // pagina so pesava a rolagem.
                onPageChanged: (p) => _pagina = p,
                itemBuilder: (context, index) {
                  final ferramenta =
                      ferramentas[index % ferramentas.length];
                  // Regra 688: card estatico fora do
                  // AnimatedBuilder. Antes o builder remontava
                  // gradiente, recorte, cena desenhada e titulo
                  // de todos os cards visiveis a cada quadro do
                  // avanco do carrossel, bem abaixo de Resumos,
                  // e a rolagem vertical lagava nessa altura.
                  // Agora so escala, opacidade e a contra-escala
                  // do titulo remontam por quadro, visual igual.
                  // Cena e icone parados na pose pronta, regra
                  // 584, fase fixa de sempre.
                  const sobe = 0.0;
                  const faseIcone = .55;
                  const faseCena = faseIcone;
                  final cartaoEstatico = SizedBox(
                    width: cardW,
                    height: cardH,
                    child: Stack(clipBehavior: Clip.none, children: [
                                Positioned.fill(
                                  child: Semantics(
                                    label:
                                        ferramenta.labelCurto,
                                    button: true,
                                    onTap: () =>
                                        widget.onAbrir(ferramenta.labelCurto),
                                    child: ExcludeSemantics(
                                      child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      // Copia repetida do carrossel
                                      // infinito nao repete a chave da
                                      // copia da base: chave igual fazia
                                      // o Flutter reaproveitar elemento
                                      // errado entre copias e disparava
                                      // assertion _dependents.isEmpty na
                                      // abertura, igual ao Pratique.
                                      key: Key(
                                          'ferramenta-card-${ferramenta.id}${index >= _base && index < _base + ferramentas.length ? '' : '-copia-$index'}'),
                                      borderRadius: BorderRadius.circular(
                                          DesignVacatioTokens.raioCard),
                                      onTap: () =>
                                          widget.onAbrir(ferramenta.labelCurto),
                                      hoverColor:
                                          Colors.white.withValues(alpha: .08),
                                      focusColor:
                                          Colors.white.withValues(alpha: .12),
                                      child: Ink(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              corFundoBrancoEstudos(
                                                  shadeVacatio(
                                                      ferramenta.cor, .22)),
                                              corFundoBrancoEstudos(
                                                  ferramenta.cor),
                                              shadeVacatio(
                                                  corFundoBrancoEstudos(
                                                      ferramenta.cor),
                                                  -.22),
                                            ],
                                            stops: const [0, .55, 1],
                                          ),
                                          boxShadow: const [
                                            AnimacaoCardEleganteEstudos
                                                .sombraCard
                                          ],
                                        ),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          child: Stack(children: [
                                            Positioned(
                                              right: -8,
                                              bottom: -8,
                                              child: _IconeFerramenta(
                                                  ferramenta,
                                                  tamanho:
                                                      larguraTela >= 640
                                                          ? 80
                                                          : 64,
                                                  alfa: .15),
                                            ),
                                          ]),
                                        ),
                                      ),
                                    ),
                                      ),
                                    ),
                                  ),
                                ),
                                // Elemento da funcao vazado flutuando.
                                Positioned(
                                  top: -16 + sobe,
                                  right: 0,
                                  child: IgnorePointer(
                                    child: ExcludeSemantics(
                                      child: RepaintBoundary(
                                        child: SizedBox(
                                          width: 76,
                                          height: 92,
                                          child: CustomPaint(
                                              painter: _ElementoPainter(
                                                  ferramenta,
                                                  // So o central anima a
                                                  // cena, regra 419.
                                                  progresso: faseCena)),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                    ]),
                  );
                  return KeyedSubtree(
                    key: ValueKey('ferramenta-item-$index'),
                    child: AnimatedBuilder(
                      animation: _controller!,
                      child: cartaoEstatico,
                      builder: (context, filho) {
                        final pagina = _controller!.hasClients &&
                                _controller!.position.hasPixels &&
                                _controller!.position.hasViewportDimension
                            ? (_controller!.page ?? _pagina.toDouble())
                            : _pagina.toDouble();
                        // Zoom acompanha o card que esta chegando
                        // ao meio, igual Pratique, Aprenda e
                        // Audiobooks, ordem de Mason em
                        // 2026-12-23.
                        final distancia =
                            (index - pagina).abs().clamp(0.0, 1.0);
                        final escala = 1.05 - .10 * distancia;
                        final opacidade = 1 - .2 * distancia;
                        return Center(
                          child: Opacity(
                            opacity: opacidade,
                            child: Transform.scale(
                              scale: escala,
                              child: SizedBox(
                                width: cardW,
                                height: cardH,
                                child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      filho!,
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: ExcludeSemantics(
                                      child: MediaQuery.withClampedTextScaling(
                                        minScaleFactor: 1,
                                        maxScaleFactor: 1.3,
                                        child: Padding(
                                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 14),
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            // Sem icone branco no canto superior esquerdo, ordem de Wesley em 2026-12-25.
                                            const Spacer(),
                                            Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  Expanded(
                                                    child: Transform.scale(
                                                      scale: 1 / escala,
                                                      alignment: Alignment
                                                          .bottomLeft,
                                                      child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            // Carrossel usa o rotulo curto do catalogo:
                                                            // Dicionario e Blog. O longo fica na tela
                                                            // de Ferramentas e no menu desktop.
                                                            Text(
                                                                ferramenta
                                                                    .labelCurto,
                                                                maxLines: 1,
                                                                softWrap:
                                                                    false,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                                style: TextStyle(
                                                                    fontFamily:
                                                                        'PlusJakartaSans',
                                                                    // Mesma regua do
                                                                    // Pratique, ordem
                                                                    // de Wesley em
                                                                    // 2026-12-23:
                                                                    // fonte responsiva
                                                                    // um pouco maior.
                                                                    fontSize:
                                                                        (cardW *
                                                                                .129)
                                                                            .clamp(16.0,
                                                                                18.0),
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w900,
                                                                    letterSpacing:
                                                                        -.4,
                                                                    height: 1,
                                                                    color: Colors
                                                                        .white,
                                                                    shadows:
                                                                        sombrasContornoTituloCardEstudos)),
                                                          ]),
                                                    ),
                                                  ),
                                                  const Padding(
                                                    padding: EdgeInsets.only(
                                                        bottom: 2),
                                                    child: Icon(
                                                        Icons.chevron_right,
                                                        size: 14,
                                                        color:
                                                            Color(0xB3FFFFFF)),
                                                  ),
                                                ]),
                                          ]),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                    ]),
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
        ),
      ]);
      // Sem ofuscar ao rolar, correcao de Mason em 2026-12-19:
      // nada de opacidade, parallax, encolhimento, IgnorePointer
      // ou ExcludeSemantics sobre Ferramentas. Ele so para de
      // avancar quando perde o foco para Pratique ou Aprenda.
      return RepaintBoundary(
        key: const Key('ferramentas-carrossel-sem-ofuscar'),
        child: conteudo,
      );
    });
  }
}

class _BotaoSeta extends StatelessWidget {
  const _BotaoSeta(
      {required this.icone, required this.rotulo, required this.onTap});
  final IconData icone;
  final String rotulo;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        label: rotulo,
        button: true,
        onTap: onTap,
        child: ExcludeSemantics(
          child: Tooltip(
            message: rotulo,
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                hoverColor: Colors.white.withValues(alpha: .06),
                focusColor: Colors.white.withValues(alpha: .10),
                // Circulo visual de 32, alvo de toque de 48.
                child: SizedBox(
                  width: DesignVacatioTokens.toqueMinimo,
                  height: DesignVacatioTokens.toqueMinimo,
                  child: Center(
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E3036),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withValues(alpha: .1)),
                      ),
                      child: Icon(icone, size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Elemento vazado de cada ferramenta, mesmas cenas SVG do real
/// no viewBox 76 por 92, com sombra projetada.
class _ElementoPainter extends CustomPainter {
  const _ElementoPainter(this.ferramenta, {this.progresso = .55});
  final FerramentaCatalogo ferramenta;

  /// Relogio da cena, 0 a 1 no ciclo de flutuacao de 2,6s.
  /// Todos os cards visiveis recebem o valor vivo, cada um na
  /// sua fase; so reducao de movimento recebe a pose legivel
  /// de .55.
  final double progresso;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 76, size.height / 92);
    final c = ferramenta.cor;
    final escuro = shadeVacatio(c, -.35);
    const claro = Colors.white;
    Paint fill(Color cor, [double alfa = 1]) =>
        Paint()..color = cor.withValues(alpha: alfa);
    Paint linha(Color cor, double largura, [double alfa = 1]) => Paint()
      ..color = cor.withValues(alpha: alfa)
      ..style = PaintingStyle.stroke
      ..strokeWidth = largura
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void rrect(double x, double y, double w, double h, double r, Paint p) =>
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
            p);
    void circulo(double x, double y, double r, Paint p) =>
        canvas.drawCircle(Offset(x, y), r, p);
    void caminho(List<Offset> pontos, Paint p, {bool fechar = false}) {
      final path = Path()..moveTo(pontos.first.dx, pontos.first.dy);
      for (final ponto in pontos.skip(1)) {
        path.lineTo(ponto.dx, ponto.dy);
      }
      if (fechar) path.close();
      canvas.drawPath(path, p);
    }

    final t = progresso.clamp(0.0, 1.0);
    double fase(double inicio, double fim) =>
        ((t - inicio) / (fim - inicio)).clamp(0.0, 1.0);
    double suave(double x) => x * x * (3 - 2 * x);

    switch (ferramenta.id) {
      case 'pilulas':
        canvas.save();
        canvas.translate(38, 46);
        canvas.rotate(-32 * math.pi / 180);
        canvas.translate(-38, -46);
        rrect(14, 34, 48, 24, 12, fill(claro));
        canvas.drawPath(
            Path()
              ..moveTo(38, 34)
              ..lineTo(50, 34)
              ..arcToPoint(const Offset(50, 58),
                  radius: const Radius.circular(12))
              ..lineTo(38, 58)
              ..close(),
            fill(escuro));
        canvas.restore();
        circulo(58, 24, 7, fill(claro, .9));
        circulo(18, 70, 5, fill(claro, .7));
      case 'audioaulas':
        canvas.drawArc(const Rect.fromLTWH(16, 28, 44, 44), math.pi, math.pi,
            false, linha(claro, 7));
        caminho([const Offset(16, 50), const Offset(16, 58)], linha(claro, 7));
        caminho([const Offset(60, 50), const Offset(60, 58)], linha(claro, 7));
        rrect(10, 52, 14, 26, 7, fill(escuro));
        rrect(52, 52, 14, 26, 7, fill(escuro));
        canvas.drawArc(const Rect.fromLTWH(42, 70, 20, 16), 0, math.pi / 2,
            false, linha(claro, 4));
        circulo(44, 86, 4, fill(claro));
      case 'biblioteca':
        rrect(14, 66, 48, 12, 3, fill(escuro));
        rrect(18, 52, 42, 12, 3, fill(claro));
        rrect(22, 38, 36, 12, 3, fill(escuro, .85));
        canvas.save();
        canvas.translate(33, 29);
        canvas.rotate(14 * math.pi / 180);
        canvas.translate(-33, -29);
        rrect(28, 20, 10, 18, 2, fill(claro));
        canvas.restore();
      case 'documentos':
        // Pasta de modelos do APP.PRIME: peticao saindo da pasta
        // aberta, linhas de texto e selo, subindo no ciclo.
        final sobe = suave(fase(.1, .9)) * 6;
        canvas.drawOval(
            Rect.fromCenter(
                center: const Offset(38, 84), width: 54, height: 7),
            fill(escuro, .28));
        rrect(24, 16 - sobe, 30, 40, 3, fill(claro));
        for (final y in [26.0, 32.0, 38.0]) {
          caminho([Offset(29, y - sobe), Offset(49, y - sobe)],
              linha(escuro, 2.4, .5));
        }
        caminho([Offset(29, 44 - sobe), Offset(42, 44 - sobe)],
            linha(escuro, 2.4, .5));
        circulo(48, 48 - sobe, 5, fill(const Color(0xFFF59E0B)));
        canvas.drawPath(
            Path()
              ..moveTo(8, 38)
              ..lineTo(28, 38)
              ..lineTo(34, 46)
              ..lineTo(68, 46)
              ..lineTo(68, 78)
              ..lineTo(8, 78)
              ..close(),
            fill(escuro));
        canvas.drawPath(
            Path()
              ..moveTo(8, 52)
              ..lineTo(68, 52)
              ..lineTo(62, 78)
              ..lineTo(14, 78)
              ..close(),
            fill(claro, .92));
        rrect(30, 60, 16, 4, 2, fill(escuro, .55));
      case 'dicionario':
        // Dicionario grosso aberto de verdade, correcao de Mason
        // em 2026-12-19: capa e lombada atras das paginas,
        // verbetes com Aa e linhas de definicao, abas de indice
        // na lateral, marcador de fita e pagina virando no
        // relogio da cena. Sem lupa, que era busca e nao
        // dicionario, e sem trapezio branco parado.
        canvas.drawOval(
            Rect.fromCenter(
                center: const Offset(38, 84), width: 54, height: 7),
            fill(escuro, .28));
        // Abas de indice saindo da lateral direita do bloco.
        final abaAtiva = (t * 3).floor().clamp(0, 2);
        for (var i = 0; i < 3; i++) {
          final sai = i == abaAtiva ? 3.0 : 0.0;
          rrect(58, 26.0 + i * 14, 11 + sai, 9, 3,
              fill(i == 1 ? claro : escuro, i == 1 ? .8 : .95));
        }
        // Capa grossa e bloco de paginas atras da pagina aberta.
        rrect(9, 20, 58, 60, 6, fill(escuro));
        rrect(13, 17, 50, 60, 4, fill(claro, .72));
        for (final y in [70.0, 73.0]) {
          caminho([Offset(15, y), Offset(61, y)], linha(escuro, 1.4, .35));
        }
        // Paginas abertas com curva na lombada.
        canvas.drawPath(
            Path()
              ..moveTo(15, 20)
              ..quadraticBezierTo(26, 15, 38, 19)
              ..lineTo(38, 74)
              ..quadraticBezierTo(26, 71, 15, 74)
              ..close(),
            fill(claro));
        canvas.drawPath(
            Path()
              ..moveTo(61, 20)
              ..quadraticBezierTo(50, 15, 38, 19)
              ..lineTo(38, 74)
              ..quadraticBezierTo(50, 71, 61, 74)
              ..close(),
            fill(claro, .93));
        caminho([const Offset(38, 19), const Offset(38, 74)],
            linha(escuro, 3, .55));
        // Verbete da esquerda: Aa grande, palavra e definicao.
        final aa = TextPainter(
          text: TextSpan(
              text: 'Aa',
              style: TextStyle(
                  color: escuro,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  height: 1)),
          textDirection: TextDirection.ltr,
        )..layout();
        aa.paint(canvas, const Offset(18, 21));
        rrect(19, 37, 13, 3.6, 1.8, fill(escuro));
        for (final y in [44.0, 49.0, 54.0]) {
          caminho([Offset(19, y), Offset(33, y)], linha(escuro, 2.4, .5));
        }
        rrect(19, 60, 10, 3.6, 1.8, fill(escuro, .85));
        caminho([const Offset(19, 67), const Offset(31, 67)],
            linha(escuro, 2.4, .5));
        // Verbete da direita, atras da pagina que vira.
        rrect(44, 24, 12, 3.6, 1.8, fill(escuro));
        for (final y in [31.0, 36.0, 41.0]) {
          caminho([Offset(44, y), Offset(57, y)], linha(escuro, 2.4, .5));
        }
        rrect(44, 48, 10, 3.6, 1.8, fill(escuro, .85));
        for (final y in [55.0, 60.0]) {
          caminho([Offset(44, y), Offset(56, y)], linha(escuro, 2.4, .5));
        }
        // Marcador de fita saindo da lombada.
        caminho([
          const Offset(35, 17),
          const Offset(41, 17),
          const Offset(41, 35),
          const Offset(38, 31),
          const Offset(35, 35),
        ], fill(const Color(0xFFF59E0B)), fechar: true);
        // Pagina virando da direita para a esquerda no ciclo.
        final vira = suave(fase(.06, .86));
        final pontaX = 38 + 23 * math.cos(vira * math.pi);
        final levanta = 7 * math.sin(vira * math.pi);
        final folha = Path()
          ..moveTo(38, 19)
          ..quadraticBezierTo(38 + (pontaX - 38) * .55, 14 - levanta,
              pontaX, 21 - levanta * .6)
          ..quadraticBezierTo(38 + (pontaX - 38) * .8, 47 - levanta,
              pontaX, 72 - levanta * .6)
          ..quadraticBezierTo(38 + (pontaX - 38) * .55, 76 - levanta * .4,
              38, 74)
          ..close();
        canvas.drawPath(folha, fill(claro, vira < .5 ? .97 : .88));
        canvas.drawPath(
            Path()
              ..moveTo(pontaX, 21 - levanta * .6)
              ..quadraticBezierTo(38 + (pontaX - 38) * .8, 47 - levanta,
                  pontaX, 72 - levanta * .6),
            linha(escuro, 1.6, .4));
      case 'resumos':
        rrect(18, 14, 36, 64, 5, fill(claro));
        for (final y in [28.0, 38.0]) {
          caminho([Offset(26, y), Offset(46, y)], linha(escuro, 4));
        }
        caminho([const Offset(26, 48), const Offset(40, 48)], linha(escuro, 4));
        canvas.save();
        canvas.translate(58, 62);
        canvas.rotate(24 * math.pi / 180);
        canvas.translate(-58, -62);
        rrect(53, 38, 9, 34, 3, fill(escuro));
        caminho([
          const Offset(53, 72),
          const Offset(62, 72),
          const Offset(57.5, 81),
        ], fill(claro), fechar: true);
        canvas.restore();
      case 'mapas-mentais':
        caminho([
          const Offset(38, 46),
          const Offset(18, 24),
        ], linha(claro, 4));
        caminho([
          const Offset(38, 46),
          const Offset(58, 24),
        ], linha(claro, 4));
        caminho([
          const Offset(38, 46),
          const Offset(18, 70),
        ], linha(claro, 4));
        caminho([
          const Offset(38, 46),
          const Offset(58, 70),
        ], linha(claro, 4));
        circulo(38, 46, 11, fill(claro));
        circulo(38, 46, 5, fill(escuro));
        circulo(18, 24, 8, fill(escuro));
        circulo(58, 24, 8, fill(claro));
        circulo(18, 70, 8, fill(claro));
        circulo(58, 70, 8, fill(escuro));
      case 'noticias':
        // Jornal do dia se escrevendo: a manchete cresce, a
        // foto pulsa com o ponto ao vivo, as linhas da noticia
        // nascem uma a uma e a ponta da pagina dobra no fim.
        canvas.drawOval(
            Rect.fromCenter(
                center: const Offset(38, 84), width: 52, height: 7),
            fill(escuro, .28));
        rrect(56, 24, 8, 54, 4, fill(claro, .65));
        rrect(12, 18, 46, 60, 4, fill(claro));
        final manchete = suave(fase(.04, .30));
        rrect(18, 25, 34 * manchete, 9, 2, fill(escuro));
        // Foto da noticia com sol subindo e ponto ao vivo.
        rrect(18, 39, 16, 16, 2, fill(c));
        final sol = suave(fase(.10, .55));
        circulo(26, 52 - 7 * sol, 3.4, fill(claro, .95));
        caminho([
          const Offset(18, 55),
          const Offset(24, 48),
          const Offset(29, 52),
          const Offset(34, 55),
        ], fill(escuro, .8), fechar: true);
        final vivo = .5 + .5 * math.sin(t * math.pi * 4);
        circulo(52, 29.5, 2.6 + 1.1 * vivo, fill(c, .35 + .65 * vivo));
        circulo(52, 29.5, 1.8, fill(claro));
        // Linhas ao lado da foto e embaixo, escrevendo em fila.
        final linhas = <(double, double, double, double)>[
          (39, 42, 52, .30),
          (39, 49, 52, .42),
          (18, 62, 52, .54),
          (18, 69, 44, .66),
        ];
        for (final (x1, y, x2, inicio) in linhas) {
          final escreve = suave(fase(inicio, inicio + .16));
          if (escreve > 0) {
            caminho([Offset(x1, y), Offset(x1 + (x2 - x1) * escreve, y)],
                linha(escuro, 3.5, .75));
          }
        }
        // Ponta da pagina dobrando e voltando.
        final dobra = math.sin(suave(fase(.74, 1)) * math.pi);
        if (dobra > .02) {
          final d = 11 * dobra;
          caminho([
            Offset(58 - d, 78),
            Offset(58, 78 - d),
            Offset(58 - d, 78 - d),
          ], fill(c, .85), fechar: true);
        }
      case 'boletins':
        // Claquete batendo para comecar o boletim, play
        // pulsando no meio e barra do video enchendo embaixo.
        rrect(12, 34, 52, 42, 5, fill(claro));
        final bate = math.sin(suave(fase(.06, .42)) * math.pi);
        canvas.save();
        canvas.translate(14, 34);
        canvas.rotate((-4 - 16 * bate) * math.pi / 180);
        canvas.translate(-14, -34);
        rrect(12, 20, 52, 13, 4, fill(escuro));
        for (final x in [20.0, 34.0, 48.0]) {
          caminho([Offset(x, 20), Offset(x + 7, 33)], linha(claro, 4));
        }
        canvas.restore();
        circulo(15, 34, 3, fill(escuro));
        final pulsoPlay = 1 + .13 * math.sin(t * math.pi * 2);
        canvas.save();
        canvas.translate(40, 53);
        canvas.scale(pulsoPlay, pulsoPlay);
        caminho([
          const Offset(-7, -9),
          const Offset(11, 0),
          const Offset(-7, 9),
        ], fill(c), fechar: true);
        canvas.restore();
        rrect(18, 69, 40, 4, 2, fill(escuro, .25));
        rrect(18, 69, 40 * suave(fase(.18, .92)), 4, 2, fill(c));
      case 'radar-juridico':
        // Radar varrendo os aneis e lei nova acendendo no ponto
        // onde a varredura passa, ordem de Wesley em 2026-12-23.
        for (final raio in [30.0, 21.0, 12.0]) {
          canvas.drawCircle(
              const Offset(38, 48), raio, linha(claro, 3, .55));
        }
        caminho([const Offset(8, 48), const Offset(68, 48)],
            linha(claro, 2, .35));
        caminho([const Offset(38, 18), const Offset(38, 78)],
            linha(claro, 2, .35));
        final angulo = -math.pi / 2 + t * math.pi * 2;
        canvas.drawPath(
            Path()
              ..moveTo(38, 48)
              ..lineTo(38 + 30 * math.cos(angulo - .55),
                  48 + 30 * math.sin(angulo - .55))
              ..arcTo(
                  const Rect.fromLTWH(8, 18, 60, 60),
                  angulo - .55,
                  .55,
                  false)
              ..close(),
            fill(claro, .35));
        caminho([
          const Offset(38, 48),
          Offset(38 + 30 * math.cos(angulo), 48 + 30 * math.sin(angulo)),
        ], linha(claro, 4));
        // Lei nova surgindo quando a varredura alcanca o ponto.
        final acende = suave(fase(.52, .78));
        if (acende > 0) {
          circulo(56, 30, 4 + 5 * acende, fill(claro, .35 * (1 - acende) + .2));
          rrect(50, 18 - 4 * acende, 13, 17, 3, fill(claro));
          caminho([const Offset(53, 24 - 4), const Offset(60, 20)],
              linha(escuro, 2.4));
          caminho([const Offset(53, 29 - 4), const Offset(60, 25)],
              linha(escuro, 2.4, .6));
        }
        circulo(24, 62, 3.5, fill(claro, .8));
        circulo(38, 48, 5, fill(escuro));
        circulo(38, 48, 2.4, fill(claro));
      case 'filmes-juridicos':
        rrect(14, 14, 48, 64, 6, fill(escuro));
        caminho([const Offset(24, 14), const Offset(24, 78)],
            linha(claro, 3, .7));
        caminho([const Offset(52, 14), const Offset(52, 78)],
            linha(claro, 3, .7));
        for (final y in [24.0, 38.0, 52.0, 66.0]) {
          circulo(20, y, 2.5, fill(claro));
          circulo(56, y, 2.5, fill(claro));
        }
        caminho([
          const Offset(32, 36),
          const Offset(48, 46),
          const Offset(32, 56),
        ], fill(claro), fechar: true);
      case 'professor':
        caminho([
          const Offset(8, 38),
          const Offset(38, 24),
          const Offset(68, 38),
          const Offset(38, 52),
        ], fill(claro), fechar: true);
        caminho([
          const Offset(22, 46),
          const Offset(22, 62),
          const Offset(38, 70),
          const Offset(54, 62),
          const Offset(54, 46),
          const Offset(38, 54),
        ], fill(escuro), fechar: true);
        caminho([const Offset(68, 38), const Offset(68, 58)], linha(claro, 4));
        circulo(68, 64, 4, fill(claro));
      case 'locais-juridicos':
        // Mapa dobrado embaixo e pin de local pulando e
        // pontuando com ondas no ponto, ordem de Mason.
        caminho([
          const Offset(8, 64),
          const Offset(25, 58),
          const Offset(25, 82),
          const Offset(8, 86),
        ], fill(claro, .68), fechar: true);
        caminho([
          const Offset(25, 58),
          const Offset(44, 64),
          const Offset(44, 86),
          const Offset(25, 82),
        ], fill(claro, .92), fechar: true);
        caminho([
          const Offset(44, 64),
          const Offset(66, 58),
          const Offset(66, 82),
          const Offset(44, 86),
        ], fill(claro, .68), fechar: true);
        caminho([const Offset(12, 76), const Offset(34, 68)],
            linha(escuro, 3, .45));
        caminho([const Offset(34, 68), const Offset(60, 72)],
            linha(escuro, 3, .45));
        for (var k = 0; k < 2; k++) {
          final onda = (t + k * .5) % 1;
          final rx = 7 + 19 * onda;
          canvas.drawOval(
              Rect.fromCenter(
                  center: const Offset(38, 74),
                  width: rx * 2,
                  height: rx * .64),
              linha(claro, 3, .6 * (1 - onda)));
        }
        final salto = -8 * math.sin(math.pi * t).abs();
        canvas.drawOval(
            Rect.fromCenter(
                center: const Offset(38, 75),
                width: 22 + salto,
                height: 6),
            fill(escuro, .3));
        caminho([
          Offset(25, 40 + salto),
          Offset(51, 40 + salto),
          Offset(38, 70 + salto),
        ], fill(claro), fechar: true);
        circulo(38, 36 + salto, 17, fill(claro));
        circulo(38, 36 + salto, 8, fill(escuro));
        circulo(38, 36 + salto, 3 + math.sin(math.pi * t).abs() * 1.2,
            fill(claro));
      case 'tematica':
        // Balde de pipoca de cinema com graos pulando e play no
        // meio, ordem de Mason, nunca claquete igual a Boletins.
        for (var i = 0; i < 3; i++) {
          final pulo =
              math.max(0.0, math.sin((t * 2 - i * .3) * math.pi));
          circulo(24.0 + i * 14, 18 - 7 * pulo, 4.5,
              fill(claro, .55 + .45 * pulo));
        }
        for (final p in const [
          Offset(21, 32),
          Offset(32, 26),
          Offset(44, 26),
          Offset(55, 32),
          Offset(27, 37),
          Offset(38, 33),
          Offset(49, 37),
        ]) {
          circulo(p.dx, p.dy, 9, fill(claro));
          circulo(p.dx - 2, p.dy - 2, 2.2, fill(escuro, .4));
        }
        caminho([
          const Offset(17, 40),
          const Offset(59, 40),
          const Offset(53, 82),
          const Offset(23, 82),
        ], fill(claro), fechar: true);
        caminho([
          const Offset(27, 40),
          const Offset(34, 40),
          const Offset(33, 82),
          const Offset(28, 82),
        ], fill(escuro, .9), fechar: true);
        caminho([
          const Offset(42, 40),
          const Offset(49, 40),
          const Offset(48, 82),
          const Offset(43, 82),
        ], fill(escuro, .9), fechar: true);
        rrect(14, 36, 48, 10, 5, fill(escuro));
        circulo(38, 63, 11, fill(escuro));
        caminho([
          const Offset(35, 57),
          const Offset(45, 63),
          const Offset(35, 69),
        ], fill(claro), fechar: true);
      case 'desktop':
        // Desktop so o computador, sem celular, correcao de
        // Wesley em 2026-12-23: monitor centralizado com
        // conteudo juridico, cursor clicando e selo.
        canvas.drawOval(
            Rect.fromCenter(
                center: const Offset(38, 85), width: 58, height: 7),
            fill(escuro, .28));
        canvas.save();
        canvas.translate(-9, 0);
        // Monitor grande com navegador e conteudo juridico.
        rrect(23, 15, 49, 42, 6, fill(claro));
        rrect(27, 19, 41, 31, 3, fill(escuro));
        circulo(31, 23, 1.7, fill(claro, .9));
        circulo(36, 23, 1.7, fill(claro, .65));
        circulo(41, 23, 1.7, fill(claro, .4));
        caminho([const Offset(45, 23), const Offset(64, 23)],
            linha(claro, 3, .55));
        final conteudo = suave(fase(.08, .48));
        // Balanca simples no centro da tela.
        caminho([const Offset(47.5, 29), const Offset(47.5, 43)],
            linha(claro, 3));
        caminho([
          Offset(47.5 - 11 * conteudo, 31),
          Offset(47.5 + 11 * conteudo, 31)
        ], linha(claro, 3));
        for (final lado in [-1.0, 1.0]) {
          final cx = 47.5 + lado * 11 * conteudo;
          caminho([
            Offset(cx, 31),
            Offset(cx - 4, 38),
            Offset(cx + 4, 38),
          ], linha(claro, 2.2, .9));
          canvas.drawArc(Rect.fromLTWH(cx - 5, 36, 10, 6), 0,
              math.pi, false, linha(claro, 2.2, .9));
        }
        caminho([const Offset(42, 45), const Offset(53, 45)],
            linha(claro, 3));
        // Linhas de estudo surgindo embaixo da balanca.
        caminho([
          const Offset(33, 48),
          Offset(33 + 29 * conteudo, 48)
        ], linha(claro, 2.6, .65));
        // Suporte e teclado do computador.
        rrect(43, 57, 9, 8, 2, fill(claro));
        rrect(34, 64, 27, 4, 2, fill(claro));
        caminho([
          const Offset(20, 73),
          const Offset(70, 73),
          const Offset(74, 82),
          const Offset(16, 82),
        ], fill(claro), fechar: true);
        for (final x in [27.0, 37.0, 47.0, 57.0]) {
          caminho([Offset(x, 76), Offset(x + 5, 76)],
              linha(escuro, 2.4, .65));
        }
        caminho([const Offset(37, 80), const Offset(54, 80)],
            linha(escuro, 2.4, .65));
        // Cursor clicando na tela, com onda do clique.
        final clique = suave(fase(.14, .55));
        final cursor = Offset(
            66 - 13 * clique, 67 - 18 * clique);
        final onda = fase(.55, .8);
        if (onda > 0 && onda < 1) {
          circulo(cursor.dx, cursor.dy, 4 + 8 * onda,
              linha(claro, 2.4, .75 * (1 - onda)));
        }
        caminho([
          cursor,
          Offset(cursor.dx + 11, cursor.dy + 8),
          Offset(cursor.dx + 6, cursor.dy + 9),
          Offset(cursor.dx + 8, cursor.dy + 15),
          Offset(cursor.dx + 5, cursor.dy + 16),
          Offset(cursor.dx + 3, cursor.dy + 10),
          Offset(cursor.dx, cursor.dy + 14),
        ], fill(claro), fechar: true);
        // Selo de confirmacao surgindo depois do clique.
        final selo = suave(fase(.62, .84));
        if (selo > 0) {
          circulo(67, 18, 8 * selo, fill(escuro));
          circulo(67, 18, 8 * selo, linha(claro, 2.2));
          caminho([
            Offset(67 - 4 * selo, 18),
            Offset(67 - 1 * selo, 18 + 3 * selo),
            Offset(67 + 4.5 * selo, 18 - 3.5 * selo),
          ], linha(claro, 2.6));
        }
        canvas.restore();
      case 'blog':
      default: // blog e qualquer id futuro sem cena ainda
        // Artigo se escrevendo: titulo e linhas nascem em
        // fila, a folha de tras escorrega e o selo de
        // publicado surge com pulo no fim.
        final escorrega = 3 * math.sin(t * math.pi * 2);
        rrect(14 + escorrega, 16, 44, 60, 6, fill(claro, .85));
        rrect(22, 16, 36, 60, 6, fill(claro));
        final linhasBlog = <(double, double, double)>[
          (32, 50, .06),
          (43, 50, .30),
          (54, 43, .54),
        ];
        for (final (y, x2, inicio) in linhasBlog) {
          final escreve = suave(fase(inicio, inicio + .20));
          if (escreve > 0) {
            caminho([Offset(30, y), Offset(30 + (x2 - 30) * escreve, y)],
                linha(escuro, 4, .8));
          }
        }
        final seloBlog = suave(fase(.76, .94));
        if (seloBlog > 0) {
          circulo(58, 70, 9 * seloBlog, fill(escuro));
          caminho([
            Offset(58 - 4 * seloBlog, 70),
            Offset(58 - 1 * seloBlog, 70 + 3 * seloBlog),
            Offset(58 + 5 * seloBlog, 70 - 3 * seloBlog),
          ], linha(claro, 3));
        }
    }
  }

  @override
  bool shouldRepaint(_ElementoPainter old) =>
      old.ferramenta.id != ferramenta.id || old.progresso != progresso;
}
