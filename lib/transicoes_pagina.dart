import 'package:material_ui/material_ui.dart';

import 'rolagem_fluida.dart';
import 'zoom_entrada_capa.dart';

/// Transicao de pagina padrao do Flutter, sem desenho proprio
/// de pagina, ordem de Mason em 2026-12-18 e correcao em
/// 2026-12-19: a pagina nova vem solida da direita para a
/// esquerda, sem fade, zoom ou transparencia mostrando a tela
/// anterior atraves dela. A unica excecao de Hero e a capa de
/// livro da Biblioteca, que voa lista, detalhe e leitor por
/// cima deste deslize solido, ordem de Mason em 2026-12-19.
///
/// O erro era delegar para o builder de cada plataforma: Zoom no
/// Android, Windows e Linux e FadeForwards no restante usam
/// opacidade e escala, entao a pagina de tras aparecia durante a
/// horizontal
/// responsivo proprio, e a pagina ganha fundo solido do tema
/// antes de deslizar. O unico
/// acrescimo continua sendo [RolagemPaginaEstudos], para troca de
/// pagina comecar no topo e lista de artigos ou de livros
/// preservar o meio ao voltar.
class TransicaoPaginaPadraoEstudos extends PageTransitionsBuilder {
  const TransicaoPaginaPadraoEstudos();

  /// Correcao de Wesley em 2026-12-24 as 00:35: o elastico
  /// clicando e indo para a esquerda estava ruim. Entrada em
  /// 240 ms e volta inversa em 200 ms, curva de desaceleracao
  /// forte sem passar do ponto final nem balancar. O toque
  /// responde na hora e a tela assenta sem segurar a pessoa.
  static const duracaoEntrada = Duration(milliseconds: 240);
  static const duracaoVolta = Duration(milliseconds: 200);
  static const curvaEntrada = Cubic(.2, 0, 0, 1);
  static const curvaVolta = Curves.easeInCubic;

  @override
  Duration get transitionDuration => duracaoEntrada;

  @override
  Duration get reverseTransitionDuration => duracaoVolta;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Auditoria de todas as rotas em 2026-12-19: a animacao
    // decorativa do destino comecava no primeiro quadro do
    // deslize e disputava o quadro com a propria transicao.
    // O ticker da pagina so liga quando ela assenta, e o da
    // pagina coberta desliga enquanto a nova entra. O desenho
    // aprovado nao muda, so o instante de comecar. A fronteira
    // de pintura isola a pagina que desliza da que ficou.
    // RotaPaginaEstudos ja traz a propria RolagemPaginaEstudos
    // por dentro, entao o tema nao empilha uma segunda camada
    // ouvindo a mesma rolagem e a mesma rota.
    final assentada = animation.status == AnimationStatus.completed &&
        secondaryAnimation.status == AnimationStatus.dismissed;
    final pagina = ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: RepaintBoundary(
        // O sinal pre-arma o zoom da capa no primeiro quadro do
        // deslize, mesmo com o ticker segurado ate assentar. Sem
        // ele a capa entrava no tamanho final e pulava de escala
        // depois, a piscada de Mason em 2026-12-21. Pagina coberta
        // por outra fica fora da frente e congela o zoom.
        child: CapaNaFrenteEstudos(
          naFrente: route.isCurrent,
          child: TickerMode(
            enabled: assentada,
            child: route is RotaPaginaEstudos
                ? child
                : RolagemPaginaEstudos(child: child),
          ),
        ),
      ),
    );
    // Reduzir movimento do aparelho: troca seca, sem deslize,
    // unica excecao da entrada da direita para a esquerda.
    if (MediaQuery.disableAnimationsOf(context)) return pagina;
    final entrada = CurvedAnimation(
      parent: animation,
      curve: curvaEntrada,
      reverseCurve: curvaVolta,
    );
    final coberta = CurvedAnimation(
      parent: secondaryAnimation,
      curve: curvaEntrada,
      reverseCurve: curvaVolta,
    );
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
          .animate(entrada),
      child: SlideTransition(
        position:
            Tween<Offset>(begin: Offset.zero, end: const Offset(-.18, 0))
                .animate(coberta),
        child: pagina,
      ),
    );
  }
}

/// Rota de pagina comum do Estudos Juridicos.
///
/// E uma [MaterialPageRoute] de verdade, com a duracao e a
/// transicao padrao do Flutter pelo tema. Sem voo de pagina
/// abrindo e sem duracao propria, Hero so na capa de livro da
/// Biblioteca. O unico acrescimo
/// e [RolagemPaginaEstudos] em volta da pagina, igual ao builder
/// do tema, para a rolagem comecar no topo ou preservar o meio
/// nas listas marcadas.
class RotaPaginaEstudos<T> extends MaterialPageRoute<T> {
  RotaPaginaEstudos({
    required WidgetBuilder builder,
    bool preservarRolagemAoVoltar = false,
    super.settings,
  }) : super(
          builder: (context) => RolagemPaginaEstudos(
            preservarAoVoltar: preservarRolagemAoVoltar,
            child: builder(context),
          ),
        );
}


/// Estilo unico das folhas que sobem de baixo: 240 ms para
/// abrir, 200 ms para fechar, desaceleracao forte sem passar
/// do ponto final. Reduzir movimento abre e fecha seco.
AnimationStyle estiloFolhaResponsivaEstudos(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: TransicaoPaginaPadraoEstudos.duracaoEntrada,
            reverseDuration: TransicaoPaginaPadraoEstudos.duracaoVolta,
            curve: TransicaoPaginaPadraoEstudos.curvaEntrada,
            reverseCurve: TransicaoPaginaPadraoEstudos.curvaVolta,
          );

/// Troca de conteudo responsiva, correcao de Wesley em
/// 2026-12-24 as 00:35 no lugar do elastico com bounce da
/// regra 483: deslize curto com fade em 240 ms, saida em
/// 160 ms, curva de desaceleracao forte sem balancar nem
/// passar do ponto final. Componente unico para Flashcards,
/// rodape de Questoes e abas de estudo do player. Fronteira
/// de pintura isola quem anima e reduzir movimento troca seco.
class TransicaoConteudoResponsivaEstudos extends StatelessWidget {
  const TransicaoConteudoResponsivaEstudos({
    super.key,
    required this.child,
    this.deslocamento = const Offset(.08, .015),
    this.escalaInicial = .99,
  });

  final Widget child;
  final Offset deslocamento;
  final double escalaInicial;

  static const curvaEntrada = TransicaoPaginaPadraoEstudos.curvaEntrada;
  static const duracao = TransicaoPaginaPadraoEstudos.duracaoEntrada;
  static const duracaoSaida = Duration(milliseconds: 160);

  @override
  Widget build(BuildContext context) {
    final reduzir = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduzir ? Duration.zero : duracao,
      reverseDuration: reduzir ? Duration.zero : duracaoSaida,
      switchInCurve: curvaEntrada,
      switchOutCurve: Curves.easeInCubic,
      // Em altura infinita, dentro de rolagem como as abas do
      // player, StackFit.expand forca altura infinita e quebra
      // o layout. Ai a pilha mede pelo maior filho, igual ao
      // AnimatedSwitcher padrao. Em altura limitada, expand
      // mantem o conteudo velho e o novo na mesma caixa.
      layoutBuilder: (atual, anteriores) => LayoutBuilder(
        builder: (context, limites) => Stack(
          fit: limites.hasBoundedHeight
              ? StackFit.expand
              : StackFit.loose,
          alignment: Alignment.topLeft,
          children: [...anteriores, ?atual],
        ),
      ),
      transitionBuilder: (filho, animacao) => RepaintBoundary(
        child: FadeTransition(
          opacity: animacao,
          child: SlideTransition(
            position: Tween<Offset>(begin: deslocamento, end: Offset.zero)
                .animate(animacao),
            child: ScaleTransition(
              scale: Tween<double>(begin: escalaInicial, end: 1)
                  .animate(animacao),
              child: filho,
            ),
          ),
        ),
      ),
      child: child,
    );
  }
}

/// Transicao direcional entre as abas principais do rodape.
///
/// Inicio, Vade Mecum, Aulas, Biblioteca e Tutoriais continuam
/// montados depois da primeira visita, entao busca, conversa e
/// estado de cada tela sobrevivem a troca. A rolagem nao: trocar
/// de aba e troca de pagina e comeca no topo, regra de Mason.
/// O destino recebe o sinal de topo na troca e a aba que saiu
/// tambem e resetada escondida, depois do deslize, para a
/// proxima entrada ja nascer no topo durante a animacao, sem
/// aparecer no meio e pular depois. So a aba em
/// [preservarIndices], a Biblioteca, guarda o meio ao voltar do
/// detalhe ou do leitor de um livro, nunca ao alternar pelo
/// rodape. Como nas paginas empurradas, a aba nova entra da
/// direita para a esquerda em 240 ms com desaceleracao forte,
/// sem elastico nem balanco, e a anterior recua em parallax
/// sem ser desmontada. Voltar para aba anterior inverte o
/// sentido: entra da esquerda para a direita.
///
/// So a aba escolhida recebe toque, semantica e ticker, inclusive
/// durante os 240 ms da troca: a aba que esta saindo ignora toque,
/// mas a escolhida nunca fica com IgnorePointer ligado esperando a
/// animacao terminar. Erro de Mason em 2026-12-19: com _animando
/// no IgnorePointer, se a animacao nao completava no preview, a
/// tela visivel ficava sem clique e sem rolagem. Com reducao de
/// movimento, a troca e seca.
class TransicaoAbasEstudos extends StatefulWidget {
  static const duracao = TransicaoPaginaPadraoEstudos.duracaoEntrada;
  static const curva = TransicaoPaginaPadraoEstudos.curvaEntrada;

  const TransicaoAbasEstudos({
    super.key,
    required this.index,
    required this.children,
    this.preservarIndices = const {},
    this.geracaoTopo = 0,
  });

  final int index;
  final List<Widget> children;

  /// Abas que guardam o meio ao voltar de uma pagina empurrada.
  /// No Estudos Juridicos e so a Biblioteca, lista de livros.
  final Set<int> preservarIndices;

  /// Muda quando a pessoa toca na aba ja escolhida: volta ao topo.
  final int geracaoTopo;

  @override
  State<TransicaoAbasEstudos> createState() =>
      _TransicaoAbasEstudosState();
}

class _TransicaoAbasEstudosState extends State<TransicaoAbasEstudos>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: TransicaoAbasEstudos.duracao,
    value: 1,
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted && _animando) {
        setState(() {
          _animando = false;
          _anterior = widget.index;
          _resetarAbasQueSairam();
        });
      }
    });
  late int _anterior = widget.index;
  int _direcao = 1;
  bool _animando = false;
  // Nullable de proposito: campo novo em State ja montado entra
  // nulo no hot reload do preview. A lista nasce no primeiro uso.
  List<int>? _geracoesTopoGuardadas;
  // Abas que sairam e ainda nao foram resetadas escondidas.
  // Nullable pelo mesmo motivo do campo acima.
  Set<int>? _abasParaResetarAoSairGuardadas;

  List<int> get _geracoesTopo => _geracoesTopoGuardadas ??=
      List<int>.filled(widget.children.length, 0);

  set _geracoesTopo(List<int> v) => _geracoesTopoGuardadas = v;

  Set<int> get _abasParaResetarAoSair =>
      _abasParaResetarAoSairGuardadas ??= <int>{};

  /// Depois do deslize, a aba que saiu volta ao topo escondida.
  /// Assim, alternar de Aulas para Biblioteca, ou entre qualquer
  /// aba do rodape, ja entra no topo desde o primeiro quadro da
  /// animacao, sem mostrar o meio guardado e pular depois.
  void _resetarAbasQueSairam() {
    for (final i in _abasParaResetarAoSair) {
      if (i != widget.index && i >= 0 && i < _geracoesTopo.length) {
        _geracoesTopo[i]++;
      }
    }
    _abasParaResetarAoSair.clear();
  }

  bool _reduzirMovimento = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(TransicaoAbasEstudos oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_geracoesTopo.length != widget.children.length) {
      _geracoesTopo = List<int>.filled(widget.children.length, 0);
      _abasParaResetarAoSair.clear();
    }
    if (widget.index == oldWidget.index) {
      // Tocar na aba ja escolhida volta ao topo dela.
      if (widget.geracaoTopo != oldWidget.geracaoTopo &&
          widget.index >= 0 &&
          widget.index < _geracoesTopo.length) {
        _geracoesTopo[widget.index]++;
      }
      return;
    }
    // Troca de aba e troca de pagina: destino comeca no topo,
    // mesmo a Biblioteca, que so preserva o meio ao voltar de
    // um livro aberto por cima dela. A aba que saiu entra na
    // fila de reset escondido ao fim do deslize, para a proxima
    // entrada dela ja nascer no topo. Voltar rapido para uma aba
    // ainda na fila tira ela da fila, porque o destino ja
    // recebeu o sinal de topo agora e a pessoa pode rolar
    // durante o deslize sem ser puxada de volta no fim dele.
    if (widget.index >= 0 && widget.index < _geracoesTopo.length) {
      _geracoesTopo[widget.index]++;
    }
    _abasParaResetarAoSair.remove(widget.index);
    if (oldWidget.index >= 0 &&
        oldWidget.index < widget.children.length) {
      _abasParaResetarAoSair.add(oldWidget.index);
    }
    _anterior = oldWidget.index;
    _direcao = widget.index > oldWidget.index ? 1 : -1;
    // Le na hora: quando o MediaQuery muda junto com a aba, o
    // didChangeDependencies ainda nao rodou e o cache velho
    // animava mesmo com reducao de movimento ligada.
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    if (_reduzirMovimento) {
      _animando = false;
      _anterior = widget.index;
      _controle.value = 1;
      _resetarAbasQueSairam();
    } else {
      _animando = true;
      _controle.forward(from: 0);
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
      builder: (context, _) {
        final t = TransicaoAbasEstudos.curva.transform(_controle.value);
        // A aba escolhida e sempre a ultima do Stack, ou seja, a
        // de cima. Sem isto, voltar para uma aba de indice menor
        // deixava a aba anterior, de indice maior, pintada por
        // cima e a pagina nova entrava por baixo dela, erro que
        // Mason viu alternando paginas em 2026-12-19. A chave por
        // indice em cada Positioned preserva o State ao reordenar.
        final ordem = [
          for (var i = 0; i < widget.children.length; i++)
            if (i != widget.index) i,
          if (widget.index >= 0 &&
              widget.index < widget.children.length)
            widget.index,
        ];
        return Stack(
          fit: StackFit.expand,
          children: [for (final i in ordem) _aba(context, i, t)],
        );
      },
    );
  }

  Widget _aba(BuildContext context, int i, double t) {
    final escolhida = i == widget.index;
    final saindo = _animando && i == _anterior && !escolhida;
    final visivel = escolhida || saindo;
    // Fundo solido e sem fade, igual a pagina empurrada: a aba
    // nova entra inteira da direita cobrindo a anterior, que so
    // recua em parallax. Opacidade e escala ficam neutras para a
    // arvore nao mudar de forma e preservar o State das abas.
    final opacidade = visivel ? 1.0 : 0.0;
    final deslocamento = escolhida
        ? Offset(_direcao * (1 - t), 0)
        : Offset(-_direcao * .18 * t, 0);
    const escala = 1.0;
    // A arvore de wrappers nunca muda de forma entre visivel e
    // oculta. E isso que preserva o State da aba ao esconder e
    // mostrar de novo, em vez de remontar a tela.
    return Positioned.fill(
      key: ValueKey('aba-posicao-$i'),
      // O sinal marca a aba escolhida ja no primeiro quadro do
      // deslize, com o ticker ainda segurado, para o zoom da capa
      // nascer grande deslizando e nao pular depois de assentar,
      // piscada que Mason viu no Inicio e em Aulas em 2026-12-21.
      child: CapaNaFrenteEstudos(
        naFrente: escolhida,
        child: Offstage(
          offstage: !visivel,
          child: TickerMode(
          // A aba escolhida recebe toque e rolagem na hora, mas
          // a animacao decorativa dela so comeca quando o
          // deslize de 240 ms assenta, igual a pagina empurrada.
          // Brilho, onda e carrossel nao disputam o quadro com a
          // troca de aba. O zoom da capa e a excecao pre-armada
          // pelo sinal acima: nasce grande no deslize e assenta
          // depois, sem pular de escala com a tela parada.
          enabled: escolhida && !_animando,
          child: ExcludeSemantics(
            excluding: !escolhida,
            child: IgnorePointer(
              // A escolhida recebe toque e rolagem na hora, mesmo
              // no meio do deslize. So quem nao foi escolhida ignora.
              ignoring: !escolhida,
              child: Opacity(
                opacity: opacidade.clamp(0.0, 1.0),
                child: FractionalTranslation(
                  translation: visivel ? deslocamento : Offset.zero,
                  child: Transform.scale(
                    scale: visivel ? escala : 1,
                    child: KeyedSubtree(
                      key: ValueKey('aba-conteudo-$i'),
                      child: RolagemPaginaEstudos(
                        preservarAoVoltar:
                            widget.preservarIndices.contains(i),
                        geracaoTopo: i < _geracoesTopo.length
                            ? _geracoesTopo[i]
                            : 0,
                        child: ColoredBox(
                          color:
                              Theme.of(context).scaffoldBackgroundColor,
                          child:
                              RepaintBoundary(child: widget.children[i]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }
}
