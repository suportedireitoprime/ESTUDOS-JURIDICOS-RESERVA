// Conversao fiel dos componentes reais do Vacatio atual para Flutter:
// HomeHeaderHero, HomeBrandBanner, HomeAmbientGlow, HomeSearchSpotlight,
// HomeMaisAcessadosGrid, HomeExplorarCatalogo e HomeActionShortcuts.
// Mesmos valores, cores, tamanhos, animacoes e assets do codigo React.
import 'dart:math' as math;

import 'package:flutter/scheduler.dart' show SchedulerPhase;
import 'package:material_ui/material_ui.dart';

import 'tema_estudos.dart' show BotaoVoltarEstudos;
import 'transicoes_pagina.dart' show estiloFolhaResponsivaEstudos;

import 'notificacoes_conta.dart';
import 'rolagem_fluida.dart'
    show MarcaBarraFlutuanteEstudos, retanguloGlobalSeguroEstudos;
import 'vade_mecum_capa.dart';
import 'zoom_entrada_capa.dart';

const corPrincipalVacatio = Color(0xFFE61942);
const corFundoVacatio = Color(0xFF181819);
// Botoes do Explorar Catalogo e Areas do Direito do Vade, ordem de
// Mason em 2026-12-19 a partir do print: fundo cinza mais claro que
// a pagina, para a pessoa ver a diferenca, e a mesma cor nas duas
// secoes para combinar. Token unico, nunca literal solto em cada
// secao, senao catalogo e areas divergem de novo. E o mesmo cinza
// de superficie corCard do tema, com a borda corBorda dele.
const corFundoBotaoCatalogoAreaVacatio = Color(0xFF2E3036);
const corBordaBotaoCatalogoAreaVacatio = Color(0xFF444852);

/// Contorno de sombra unico dos titulos dentro dos cards, ordem de
/// Mason em 2026-12-18. Oito sombras curtas ao redor da letra
/// desenham o contorno e a nona da profundidade, para o titulo
/// branco continuar legivel sobre degradê, cena 2D e imagem.
/// Card novo usa esta constante, nunca sombra solta diferente.
const sombrasContornoTituloCardEstudos = <Shadow>[
  Shadow(color: Color(0x4D000000), blurRadius: 8, offset: Offset(0, 2)),
];

/// Medidas unicas do design, para painel, busca, cards e botoes nao
/// divergirem de tela em tela. Margem de seguranca de 16 dos dois
/// lados, canto de card 16, canto inferior de painel 32, alvo de
/// toque minimo de 48 e busca com 60 de altura.
abstract final class DesignVacatioTokens {
  static const double margemTela = 16;
  static const double raioCard = 16;
  static const double raioPainel = 32;
  static const double toqueMinimo = 48;
  static const double alturaBusca = 60;
  static const double alturaCardCatalogo = 68;
  static const double alturaCardCatalogoDesktop = 68;
  static const double alturaPainelCelular = 250;
  static const double alturaPainelDesktop = 225;
  static const double encaixeBuscaPainel = 32;
}

/// Peso normal de verdade, regra 416 reforçada em 2026-12-23:
/// o Flutter troca qualquer Text para FontWeight.w400 quando o
/// aparelho ou a acessibilidade do aplicativo pede texto em
/// negrito, mesmo com FontWeight.w400 escrito na tela. Foi isso
/// que deixou enunciado e alternativas em negrito no Galaxy,
/// embora o codigo ja pedisse peso normal e tamanho 15. Este
/// componente desliga so esse empurrao dentro do trecho envolvido.
/// Titulo e rotulo que nascem em negrito continuam em negrito,
/// porque o peso deles esta no proprio estilo.
class PesoNormalSemNegritoForcadoEstudos extends StatelessWidget {
  const PesoNormalSemNegritoForcadoEstudos({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Sempre com a mesma forma de arvore, mesmo sem negrito
    // forcado: tirar e por o MediaQuery quando a acessibilidade
    // muda remontava o trecho e perdia o estado dele, como o
    // tema expandido do flashcard. Com boldText ja desligado,
    // o copyWith nao muda nada e ninguem e avisado a toa.
    final mq = MediaQuery.of(context);
    return MediaQuery(data: mq.copyWith(boldText: false), child: child);
  }
}

/// Altura unica do painel com imagem, igual ao Inicio, regra 472:
/// celular 250 mais area segura, desktop 225. A faixa clara da
/// busca sobe 32 por tras dos cantos arredondados no celular e
/// comeca na base do painel no desktop, mesmo tamanho em toda rota.
double alturaPainelImagemEstudos(BuildContext context) {
  final desktop = MediaQuery.sizeOf(context).width >= 1024;
  return desktop
      ? DesignVacatioTokens.alturaPainelDesktop
      : DesignVacatioTokens.alturaPainelCelular +
            MediaQuery.paddingOf(context).top;
}

double topoBuscaEncaixadaPainelEstudos(BuildContext context) {
  final desktop = MediaQuery.sizeOf(context).width >= 1024;
  final altura = alturaPainelImagemEstudos(context);
  return desktop ? altura : altura - DesignVacatioTokens.encaixeBuscaPainel;
}

/// Faixa clara atras da busca, igual ao Inicio: gradiente grafite
/// 1B1B1F para 242429 e raio inferior de 32 no celular.
const decoracaoFaixaBuscaPainelEstudos = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1B1B1F), Color(0xFF242429)],
  ),
  borderRadius: BorderRadius.vertical(
    bottom: Radius.circular(DesignVacatioTokens.raioPainel),
  ),
);

/// Voltar padrao de pagina, ordem de Mason em 2026-12-18.
/// Callback da tela manda quando existe. Sem callback, fecha a
/// rota atual no navegador mais perto e, se ela for a unica ou
/// estiver embutida sem rota propria, volta para o Inicio na
/// raiz. Botao voltar nunca nasce morto nem depende de cada
/// entrada lembrar de passar onVoltar.
void voltarEstudos(BuildContext context, {VoidCallback? onVoltar}) {
  if (onVoltar != null) {
    onVoltar();
    return;
  }
  final navegador = Navigator.of(context);
  if (navegador.canPop()) {
    navegador.pop();
    return;
  }
  final raiz = Navigator.of(context, rootNavigator: true);
  if (!identical(raiz, navegador) && raiz.canPop()) {
    raiz.pop();
    return;
  }
  raiz.pushNamedAndRemoveUntil('/', (_) => false);
}

Color shadeVacatio(Color cor, double amt) {
  final t = amt < 0 ? 0 : 255;
  final p = amt.abs();
  int canal(double c) => ((t - c * 255) * p + c * 255).round().clamp(0, 255);
  return Color.fromARGB(255, canal(cor.r), canal(cor.g), canal(cor.b));
}

/// Fundo para texto branco ler bem, regra 634: cor clara
/// demais, como o amarelo forte do print de Wesley em
/// 2026-12-25 as 17:51, escurece em passos ate o contraste
/// com branco chegar a 4,5 para 1. A cor viva continua nos
/// acentos sobre fundo escuro, so o fundo com branco muda.
Color corFundoBrancoEstudos(Color cor) {
  var fundo = cor;
  for (var i = 0; i < 10 && fundo.computeLuminance() > 0.183; i++) {
    fundo = shadeVacatio(fundo, -0.18);
  }
  return fundo;
}

/// Movimento ligado so com a tela ativa e sem reducao de movimento
/// do sistema. Fora da tela, em aba vizinha ou com reducao ligada,
/// brilho e grade param de verdade, sem ticker girando escondido.
bool movimentoDesignLigado(BuildContext context) =>
    TickerMode.valuesOf(context).enabled &&
    !MediaQuery.disableAnimationsOf(context);

/// Desliga tickers decorativos fora da area visivel da rolagem e
/// com o aplicativo em segundo plano. Sem isto, brilhos e cenas 2D
/// abaixo da dobra continuavam repintando a 60 fps e competiam
/// com o toque, a transicao de pagina e a rolagem no Galaxy.
class SomenteVisivelEstudos extends StatefulWidget {
  const SomenteVisivelEstudos({
    super.key,
    required this.child,
    this.margem = 40,
    this.aoMudar,
  });

  final Widget child;
  final double margem;

  /// Avisa o dono do controlador de animacao. TickerMode so alcanca
  /// descendentes, entao controlador criado no pai nao parava
  /// quando este widget ficava abaixo dele na arvore.
  final ValueChanged<bool>? aoMudar;

  @override
  State<SomenteVisivelEstudos> createState() => _SomenteVisivelEstudosState();
}

class _SomenteVisivelEstudosState extends State<SomenteVisivelEstudos>
    with WidgetsBindingObserver {
  // Nasce desligado e so liga depois da primeira conferencia
  // de dobra no pos-quadro. Item montado abaixo da dobra, no
  // cache da lista, nao anima nem um quadro a toa.
  bool _visivel = false;
  // Rolando a pagina (vertical ou o proprio carrossel), animacao
  // decorativa pausa, ordem de Mason em 2026-12-23 pelo travamento
  // ao rolar: quadro da rolagem e para a rolagem, cena retoma
  // quando para. Regra 419.
  bool _rolando = false;
  // Nasce com o estado real do aplicativo: montado em segundo
  // plano, nao anima ate a pessoa voltar para ele.
  bool _appAtivo =
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  bool _rotaAtual = true;
  // TickerMode de cima: aba vizinha do rodape e rota coberta
  // desligam ele. Sem entrar na conta, o aoMudar avisava
  // visivel na aba escondida (Offstage mantem o retangulo na
  // tela) e o dono religava o repeat atras da outra aba.
  // Regra 421, ordem de Mason em 2026-12-23.
  bool _tickerAncestral = true;
  // Nulo ate o primeiro aviso: dono que nasce achando que esta
  // na tela precisa receber o falso inicial quando o trecho ja
  // nasce abaixo da dobra. Com falso guardado desde o inicio,
  // esse aviso nunca saia e brilho, onda e cena seguiam
  // repetindo fora da tela ate entrar e sair uma vez.
  bool? _ultimoAviso;
  Size _tela = Size.zero;
  final Set<ScrollPosition> _rolagens = {};
  bool _conferenciaAgendada = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _atualizar());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Folha modal e dialogo nao sao opacos: a tela de baixo
    // continua com retangulo sobre a tela e animava atras da
    // folha, competindo com a abertura dela. Rota que nao e a
    // atual desliga a animacao decorativa de verdade.
    _rotaAtual = ModalRoute.of(context)?.isCurrent ?? true;
    _tickerAncestral = TickerMode.valuesOf(context).enabled;
    _tela = MediaQuery.sizeOf(context);
    // Ouve todas as rolagens ancestrais, nao so a mais proxima:
    // card dentro de carrossel horizontal tambem precisa parar
    // quando a pagina vertical rola para longe dele.
    final rolagens = <ScrollPosition>{};
    context.visitAncestorElements((elemento) {
      if (elemento is StatefulElement && elemento.state is ScrollableState) {
        rolagens.add((elemento.state as ScrollableState).position);
      }
      return true;
    });
    for (final antiga in _rolagens.difference(rolagens)) {
      antiga.removeListener(_atualizar);
      antiga.isScrollingNotifier.removeListener(_aoMudarRolagem);
    }
    for (final nova in rolagens.difference(_rolagens)) {
      nova.addListener(_atualizar);
      nova.isScrollingNotifier.addListener(_aoMudarRolagem);
    }
    _rolando = rolagens.any((r) => r.isScrollingNotifier.value);
    _rolagens
      ..clear()
      ..addAll(rolagens);
    // Ticker de cima desligou (aba vizinha) ou rota cobriu:
    // avisar no pos-quadro sem depender da conferencia de
    // geometria, que pode sair cedo rolando ou sem retangulo
    // e deixava o dono animando atras da outra aba.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _avisar();
      _atualizar();
    });
  }

  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _atualizar());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ativo = state == AppLifecycleState.resumed;
    if (ativo != _appAtivo && mounted) {
      setState(() => _appAtivo = ativo);
      _avisar();
    }
  }

  bool _mudancaRolagemAgendada = false;

  void _aoMudarRolagem() {
    // isScrollingNotifier dispara dentro do layout do viewport
    // (applyContentDimensions chama goBallistic): setState aqui
    // estourava Build scheduled during frame e o dono do
    // controlador tambem recebia o aviso no meio do layout.
    // Fora da fase ociosa, a mudanca espera o pos-quadro,
    // agrupada, igual a conferencia de dobra.
    final fase = WidgetsBinding.instance.schedulerPhase;
    if (fase != SchedulerPhase.idle &&
        fase != SchedulerPhase.postFrameCallbacks) {
      if (_mudancaRolagemAgendada) return;
      _mudancaRolagemAgendada = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mudancaRolagemAgendada = false;
        _aoMudarRolagem();
      });
      return;
    }
    final rolando = _rolagens.any((r) => r.isScrollingNotifier.value);
    if (rolando == _rolando || !mounted) return;
    setState(() => _rolando = rolando);
    _avisar();
    // Parou de rolar: conferir a dobra de novo, a geometria nao
    // foi conferida durante a rolagem para nao gastar quadro.
    if (!rolando) _atualizar();
  }

  void _avisar() {
    final efetivo =
        _visivel && _appAtivo && _rotaAtual && !_rolando && _tickerAncestral;
    if (efetivo == _ultimoAviso) return;
    _ultimoAviso = efetivo;
    widget.aoMudar?.call(efetivo);
  }

  // Ouvinte de rolagem dispara durante o layout do viewport:
  // conferir aqui chamava setState e lia tamanho no meio do
  // layout, assertion debugNeedsLayout na abertura. A
  // conferencia sempre espera o fim do quadro, agrupada.
  void _atualizar() {
    if (_conferenciaAgendada) return;
    _conferenciaAgendada = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _conferenciaAgendada = false;
      _conferirVisibilidade();
    });
  }

  void _conferirVisibilidade() {
    // Durante a rolagem nao mede geometria de cada animacao a
    // cada quadro: dezenas de ouvintes medindo retangulo no
    // pos-quadro competiam com o gesto. Parando, _aoMudarRolagem
    // agenda a conferencia.
    if (!mounted || _tela.isEmpty || _rolando) return;
    final retangulo = retanguloGlobalSeguroEstudos(context.findRenderObject());
    if (retangulo == null) {
      // Sem retangulo seguro, como em aba escondida, nao esta
      // visivel: avisar o falso em vez de guardar o verdadeiro
      // velho e deixar o dono animando escondido.
      if (_visivel) setState(() => _visivel = false);
      _avisar();
      return;
    }
    final visivel = retangulo.overlaps(
      (Offset.zero & _tela).inflate(widget.margem),
    );
    if (visivel != _visivel) {
      setState(() => _visivel = visivel);
      _avisar();
    } else {
      _avisar();
    }
  }

  @override
  void dispose() {
    for (final rolagem in _rolagens) {
      rolagem.removeListener(_atualizar);
      rolagem.isScrollingNotifier.removeListener(_aoMudarRolagem);
    }
    _rolagens.clear();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TickerMode(
    enabled:
        _visivel && _appAtivo && _rotaAtual && !_rolando && _tickerAncestral,
    child: widget.child,
  );
}

/// HomeAmbientGlow convertido: horizonte luminoso pulsante, feixes diagonais
/// balancando, icones juridicos subindo com deriva e brasas luminosas.
/// Mesmas posicoes, cores, tamanhos, atrasos e duracoes do CSS original,
/// inclusive a paleta customizada por cor da lei ou do painel
/// (accentColor do real) e o veu de leitura sobre capa.
class BrilhoAmbiente extends StatefulWidget {
  const BrilhoAmbiente({
    super.key,
    this.prata = false,
    this.compacto = false,
    this.corDestaque,
    this.veuLeitura = false,
    this.alturaMaximaIcones = 90,
    this.protegerTituloEsquerda = false,
    this.animar = true,
  });
  final bool prata;
  final bool compacto;

  /// accentColor do HomeAmbientGlow real: paleta inteira nasce desta cor.
  final Color? corDestaque;

  /// showReadabilityScrim do real, gradiente preto a esquerda.
  final bool veuLeitura;

  /// Teto da subida dos icones. Na busca do celular, teto menor
  /// impede icone juridico por cima do titulo.
  final double alturaMaximaIcones;

  /// Painel com titulo Playfair embaixo a esquerda, regra 523:
  /// os icones juridicos flutuantes sobem so no lado direito,
  /// sobre a foto, nunca atras do titulo atrapalhando a leitura,
  /// como o livrinho sobre o de de de Noticias nos Boletins.
  final bool protegerTituloEsquerda;

  /// Regra 587: capa do Inicio com imagem pronta parada.
  final bool animar;
  @override
  State<BrilhoAmbiente> createState() => _BrilhoAmbienteState();
}

class _IconeFlutuante {
  const _IconeFlutuante(
    this.icone,
    this.left,
    this.drift,
    this.delay,
    this.dur,
    this.size,
    this.cor,
  );
  final IconData icone;
  final double left, drift, delay, dur, size;
  final Color cor;
}

class _Brasa {
  const _Brasa(this.left, this.size, this.delay, this.dur, this.cor);
  final double left, size, delay, dur;
  final Color cor;
}

const _iconesCrimson = <_IconeFlutuante>[
  _IconeFlutuante(Icons.balance, .08, 10, .1, 5.8, 25, Color(0xFFFF4D6D)),
  _IconeFlutuante(Icons.gavel, .20, -12, 1.5, 6.2, 23, Color(0xFFFBBF24)),
  _IconeFlutuante(Icons.menu_book, .33, 9, 2.9, 6.6, 22, Color(0xFFFDA4AF)),
  _IconeFlutuante(
    Icons.account_balance,
    .46,
    8,
    .6,
    6.0,
    25,
    Color(0xFFFB7185),
  ),
  _IconeFlutuante(
    Icons.shield_outlined,
    .59,
    -9,
    2.1,
    6.4,
    22,
    Color(0xFFFBBF24),
  ),
  _IconeFlutuante(
    Icons.description_outlined,
    .72,
    -10,
    1.1,
    6.7,
    24,
    Color(0xFFFDA4AF),
  ),
  _IconeFlutuante(Icons.edit_note, .83, 10, 3.2, 6.1, 21, Color(0xFFFBBF24)),
  _IconeFlutuante(Icons.balance, .93, -8, 1.8, 6.3, 22, Color(0xFFFF4D6D)),
];

/// CRIMSON_DESKTOP_EXTRA_ICONS do real, so de md (768px) para cima.
const _iconesCrimsonDesktop = <_IconeFlutuante>[
  _IconeFlutuante(Icons.edit_note, .14, -8, 3.6, 6.5, 22, Color(0xFFFDE68A)),
  _IconeFlutuante(
    Icons.description_outlined,
    .27,
    11,
    .4,
    5.9,
    23,
    Color(0xFFFDA4AF),
  ),
  _IconeFlutuante(Icons.balance, .40, -10, 2.4, 6.8, 24, Color(0xFFFBBF24)),
  _IconeFlutuante(Icons.gavel, .53, 9, 3.9, 6.2, 22, Color(0xFFFF4D6D)),
  _IconeFlutuante(Icons.menu_book, .66, -11, .9, 6.4, 23, Color(0xFFFDE68A)),
  _IconeFlutuante(
    Icons.account_balance,
    .78,
    8,
    2.8,
    6.0,
    24,
    Color(0xFFFDA4AF),
  ),
];
const _iconesPrata = <_IconeFlutuante>[
  _IconeFlutuante(Icons.balance, .11, 10, .1, 6.2, 26, Color(0xFFE4E4E7)),
  _IconeFlutuante(Icons.gavel, .31, -12, 1.9, 6.8, 24, Color(0xFFD4D4D8)),
  _IconeFlutuante(
    Icons.account_balance,
    .53,
    8,
    .7,
    6.4,
    26,
    Color(0xFFF4F4F5),
  ),
  _IconeFlutuante(
    Icons.description_outlined,
    .72,
    -10,
    2.6,
    7.0,
    24,
    Color(0xFFD4D4D8),
  ),
  _IconeFlutuante(Icons.balance, .88, -8, 1.3, 6.5, 22, Color(0xFFE4E4E7)),
];
const _brasasCrimson = <_Brasa>[
  _Brasa(.12, 4, 0, 3.8, Color(0xFFFDA4AF)),
  _Brasa(.24, 3.5, .9, 4.4, Color(0xFFFBBF24)),
  _Brasa(.38, 4.5, .4, 4.0, Color(0xFFFB7185)),
  _Brasa(.52, 3.5, 1.4, 4.8, Color(0xFFFDE68A)),
  _Brasa(.66, 4, .7, 4.1, Color(0xFFFDA4AF)),
  _Brasa(.78, 3.5, 1.9, 4.5, Color(0xFFFBBF24)),
  _Brasa(.89, 3, 1.2, 4.2, Color(0xFFFB7185)),
];
const _brasasCompactas = <_Brasa>[
  _Brasa(.16, 3, 0, 3.8, Color(0xFFFDA4AF)),
  _Brasa(.38, 2.5, .8, 4.2, Color(0xFFFBBF24)),
  _Brasa(.62, 3, .4, 4.0, Color(0xFFFB7185)),
  _Brasa(.84, 2.5, 1.3, 4.4, Color(0xFFFDE68A)),
];
const _brasasPrata = <_Brasa>[
  _Brasa(.12, 4, 0, 3.8, Color(0xFFF4F4F5)),
  _Brasa(.24, 3.5, .9, 4.4, Color(0xFFD4D4D8)),
  _Brasa(.38, 4.5, .4, 4.0, Color(0xFFE4E4E7)),
  _Brasa(.52, 3.5, 1.4, 4.8, Color(0xFFFAFAFA)),
  _Brasa(.66, 4, .7, 4.1, Color(0xFFD4D4D8)),
  _Brasa(.78, 3.5, 1.9, 4.5, Color(0xFFF4F4F5)),
  _Brasa(.89, 3, 1.2, 4.2, Color(0xFFE4E4E7)),
];

/// vacatio-rise-icon do CSS: sobe de translateY(14px) rotate(-6deg)
/// scale(.86) ate translateY(-90px) rotate(6deg) scale(.96), ease-out,
/// opacidade 0 -> .85 em 20% -> .72 em 75% -> 0. Antes o Flutter subia
/// linear, sem escala, e a onda parecia travada em velocidade constante.
({double opacidade, double sobe, double escala, double giroGraus})
ondaIconeVacatio(double fase) {
  final f = fase.clamp(0.0, 1.0);
  final e = Curves.easeOut.transform(f);
  final opacidade = f < .2
      ? .85 * f / .2
      : f < .75
      ? .85 - .13 * (f - .2) / .55
      : .72 * (1 - f) / .25;
  return (
    opacidade: opacidade,
    sobe: -14 + 104 * e,
    escala: .86 + .10 * e,
    giroGraus: -6 + 12 * e,
  );
}

class _BrilhoAmbienteState extends State<BrilhoAmbiente>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  );
  List<_IconeFlutuante>? _iconesCache;
  List<_Brasa>? _brasasCache;
  Object? _chaveCache;
  // Nasce parado: so liga com o aviso do SomenteVisivel,
  // nunca repetindo abaixo da dobra antes da conferencia.
  bool _naTela = false;
  bool _tickerAtivo = true;
  bool _reduzirMovimento = false;

  void _sincronizar([bool? visivel]) {
    if (visivel != null) _naTela = visivel;
    if (widget.animar && _naTela && (_tickerAtivo && !_reduzirMovimento)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
      // Pose parada com icones e horizonte visiveis, nao cena vazia.
      _c.value = .08;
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

  double _fase(double delay, double dur) {
    final t = _c.value * 60;
    if (t < delay) return -1;
    return ((t - delay) % dur) / dur;
  }

  // Paleta customizada do real: deep shade(-.45), bright shade(.35),
  // soft shade(.58), warm shade(.74).
  List<_IconeFlutuante> _iconesCor(Color base) {
    final bright = shadeVacatio(base, .35);
    final soft = shadeVacatio(base, .58);
    final warm = shadeVacatio(base, .74);
    return [
      _IconeFlutuante(Icons.balance, .08, 10, .1, 5.8, 25, bright),
      _IconeFlutuante(Icons.gavel, .20, -12, 1.5, 6.2, 23, warm),
      _IconeFlutuante(Icons.menu_book, .33, 9, 2.9, 6.6, 22, soft),
      _IconeFlutuante(Icons.account_balance, .46, 8, .6, 6.0, 25, bright),
      _IconeFlutuante(Icons.shield_outlined, .59, -9, 2.1, 6.4, 22, warm),
      _IconeFlutuante(Icons.description_outlined, .72, -10, 1.1, 6.7, 24, soft),
      _IconeFlutuante(Icons.edit_note, .83, 10, 3.2, 6.1, 21, warm),
      _IconeFlutuante(Icons.balance, .93, -8, 1.8, 6.3, 22, bright),
    ];
  }

  List<_Brasa> _brasasCor(Color base) {
    final bright = shadeVacatio(base, .35);
    final soft = shadeVacatio(base, .58);
    final warm = shadeVacatio(base, .74);
    if (widget.compacto) {
      return [
        _Brasa(.16, 3, 0, 3.8, soft),
        _Brasa(.38, 2.5, .8, 4.2, warm),
        _Brasa(.62, 3, .4, 4.0, bright),
        const _Brasa(.84, 2.5, 1.3, 4.4, Colors.white),
      ];
    }
    return [
      _Brasa(.12, 4, 0, 3.8, soft),
      _Brasa(.24, 3.5, .9, 4.4, warm),
      _Brasa(.38, 4.5, .4, 4.0, bright),
      const _Brasa(.52, 3.5, 1.4, 4.8, Colors.white),
      _Brasa(.66, 4, .7, 4.1, soft),
      _Brasa(.78, 3.5, 1.9, 4.5, warm),
      _Brasa(.89, 3, 1.2, 4.2, bright),
    ];
  }

  @override
  Widget build(BuildContext context) => SomenteVisivelEstudos(
    aoMudar: _sincronizar,
    child: IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth, h = box.maxHeight;
                final prata = widget.prata && widget.corDestaque == null;
                final base = widget.corDestaque;
                // vacatio-horizon-pulse: 3.8s carmesim ou cor, 4.2s prata.
                final durHorizonte = prata ? 4.2 : 3.8;
                final pulso =
                    .5 +
                    .5 * math.sin(_c.value * 60 / durHorizonte * 2 * math.pi);
                // Listas de icones e brasas sao as mesmas a cada quadro:
                // montar uma vez por combinacao, nao 60 vezes por segundo.
                final chave = (widget.compacto, widget.prata, base, w >= 768);
                if (_chaveCache != chave) {
                  _chaveCache = chave;
                  _iconesCache = widget.compacto
                      ? const <_IconeFlutuante>[]
                      : base != null
                      ? _iconesCor(base)
                      : prata
                      ? _iconesPrata
                      : [
                          ..._iconesCrimson,
                          if (w >= 768) ..._iconesCrimsonDesktop,
                        ];
                  _brasasCache = base != null
                      ? _brasasCor(base)
                      : widget.compacto
                      ? _brasasCompactas
                      : prata
                      ? _brasasPrata
                      : _brasasCrimson;
                }
                final icones = _iconesCache!;
                final brasas = _brasasCache!;
                final corHorizonte = base ?? const Color(0xFFE61942);
                final corLinha = base != null
                    ? shadeVacatio(base, .35)
                    : prata
                    ? Colors.white.withValues(alpha: .75)
                    : const Color(0xFFFF4D6D);
                return Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    if (widget.veuLeitura)
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: w * (w >= 640 ? .46 : .62),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.black.withValues(alpha: .82),
                                Colors.black.withValues(alpha: .38),
                                Colors.transparent,
                              ],
                              stops: const [0, .55, 1],
                            ),
                          ),
                        ),
                      ),
                    // Brilho de horizonte na base, h-32, gradiente carmesim ou prata
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: widget.compacto ? 80 : 128,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: prata
                                ? [
                                    Colors.white.withValues(alpha: .22),
                                    Colors.white.withValues(alpha: .08),
                                    Colors.transparent,
                                  ]
                                : [
                                    corHorizonte.withValues(
                                      alpha: widget.compacto ? .45 : .75,
                                    ),
                                    shadeVacatio(corHorizonte, -.45).withValues(
                                      alpha: widget.compacto ? .20 : .35,
                                    ),
                                    Colors.transparent,
                                  ],
                            stops: const [0, .48, 1],
                          ),
                        ),
                      ),
                    ),
                    // Feixes de luz diagonais balancando, 6.5s e 7.5s reverso
                    if (!widget.compacto) ...[
                      _feixe(
                        w * .08,
                        208,
                        256,
                        20,
                        6.5,
                        false,
                        base != null
                            ? shadeVacatio(base, .35)
                            : prata
                            ? Colors.white
                            : const Color(0xFFFF2E58),
                        base != null
                            ? shadeVacatio(base, .58)
                            : prata
                            ? const Color(0xFFD4D4D8)
                            : const Color(0xFFFB7185),
                        .42,
                        .14,
                      ),
                      Positioned(
                        right: w * .12,
                        bottom: -32,
                        width: 192,
                        height: 240,
                        child: _feixeBox(
                          -18,
                          7.5,
                          true,
                          base != null
                              ? shadeVacatio(base, .74)
                              : prata
                              ? const Color(0xFFD4D4D8)
                              : const Color(0xFFF59E0B),
                          base ?? const Color(0xFFE61942),
                          base != null ? .30 : .32,
                          .16,
                        ),
                      ),
                    ],
                    // Icones juridicos subindo em onda, vacatio-rise-icon
                    for (final i in icones)
                      if (_fase(i.delay, i.dur) >= 0)
                        Builder(
                          builder: (context) {
                            final fase = _fase(i.delay, i.dur);
                            final onda = ondaIconeVacatio(fase);
                            return Positioned(
                              left:
                                  w *
                                      (widget.protegerTituloEsquerda
                                          ? .66 + i.left * .28
                                          : i.left) +
                                  i.drift * Curves.easeOut.transform(fase),
                              bottom:
                                  8 +
                                  onda.sobe * (widget.alturaMaximaIcones / 90),
                              child: Transform.rotate(
                                angle: onda.giroGraus * math.pi / 180,
                                child: Transform.scale(
                                  scale: onda.escala,
                                  child: Icon(
                                    i.icone,
                                    size: i.size,
                                    color: i.cor.withValues(
                                      alpha: (i.cor.a * onda.opacidade).clamp(
                                        0.0,
                                        1.0,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    // Brasas luminosas subindo, vacatio-rise-ember
                    for (final b in brasas)
                      if (_fase(b.delay, b.dur) >= 0)
                        Builder(
                          builder: (context) {
                            final fase = _fase(b.delay, b.dur);
                            final subida = Curves.easeOut.transform(fase);
                            return Positioned(
                              left: w * b.left,
                              bottom:
                                  6 +
                                  (widget.compacto ? 84 : 120) * subida -
                                  12 * (1 - subida),
                              child: Container(
                                width: b.size,
                                height: b.size,
                                decoration: BoxDecoration(
                                  color: b.cor.withValues(
                                    alpha:
                                        (b.cor.a *
                                                (fase < .18
                                                    ? .92 * fase / .18
                                                    : .92 * (1 - fase)))
                                            .clamp(0.0, 1.0),
                                  ),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            );
                          },
                        ),
                    // Linha de horizonte luminosa pulsante, vacatio-horizon-pulse
                    Positioned(
                      left: widget.compacto ? 24 : 16,
                      right: widget.compacto ? 24 : 16,
                      bottom: 0,
                      child: Transform.scale(
                        scaleX: .95 + .10 * pulso,
                        child: Container(
                          height: widget.compacto ? 2 : 3,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                corLinha.withValues(
                                  alpha: (corLinha.a * (.55 + .45 * pulso))
                                      .clamp(0.0, 1.0),
                                ),
                                Colors.transparent,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: prata
                                    ? Colors.white.withValues(
                                        alpha: .35 * (.55 + .45 * pulso),
                                      )
                                    : corHorizonte.withValues(
                                        alpha:
                                            (widget.compacto ? .70 : .75) *
                                            (.55 + .45 * pulso),
                                      ),
                                blurRadius: prata ? 16 : 18,
                                spreadRadius: prata ? 3 : 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: w, height: h),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );

  Widget _feixe(
    double left,
    double w,
    double h,
    double rot,
    double dur,
    bool reverso,
    Color cor,
    Color cor2,
    double a1,
    double a2,
  ) => Positioned(
    left: left,
    bottom: -32,
    width: w,
    height: h,
    child: _feixeBox(rot, dur, reverso, cor, cor2, a1, a2),
  );

  Widget _feixeBox(
    double rot,
    double dur,
    bool reverso,
    Color cor,
    Color cor2,
    double a1,
    double a2,
  ) {
    final f = .5 + .5 * math.sin(_c.value * 60 / dur * 2 * math.pi);
    final g = reverso ? 1 - f : f;
    final alfa = .24 + .26 * g;
    return Transform.translate(
      offset: Offset(-12 + 24 * g, 0),
      child: Transform.rotate(
        angle: rot * math.pi / 180,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, .7),
              radius: .9,
              colors: [
                cor.withValues(alpha: (a1 * alfa).clamp(0.0, 1.0)),
                cor2.withValues(alpha: (a2 * alfa).clamp(0.0, 1.0)),
                Colors.transparent,
              ],
              stops: const [0, .45, .75],
            ),
          ),
        ),
      ),
    );
  }
}

/// Brilho discreto varrendo, planos-shine do CSS real: faixa inclinada
/// -12 graus atravessando em 3.2s ease-in-out, opacidade 0 -> 1 em 15%
/// -> 0 no fim. Usado no menu (linha Planos do SideMenu, 3.2s em loop)
/// e nos paineis com alfa baixo, sem virar faixa branca gritante.
class BrilhoDiscretoVacatio extends StatefulWidget {
  const BrilhoDiscretoVacatio({
    super.key,
    this.duracao = const Duration(milliseconds: 3200),
    this.alfa = .18,
    this.repetir = true,
    this.animar = true,
  });
  final Duration duracao;
  final double alfa;
  final bool repetir;
  final bool animar;
  @override
  State<BrilhoDiscretoVacatio> createState() => _BrilhoDiscretoVacatioState();
}

class _BrilhoDiscretoVacatioState extends State<BrilhoDiscretoVacatio>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duracao,
  );
  // Nasce parado: so liga com o aviso do SomenteVisivel,
  // nunca repetindo abaixo da dobra antes da conferencia.
  bool _naTela = false;
  bool _tickerAtivo = true;
  bool _reduzirMovimento = false;

  void _sincronizar([bool? visivel]) {
    if (visivel != null) _naTela = visivel;
    if (!widget.animar || !_naTela || !(_tickerAtivo && !_reduzirMovimento)) {
      _c.stop();
      _c.value = 0;
      return;
    }
    if (_c.isAnimating) return;
    if (widget.repetir) {
      _c.repeat();
    } else if (_c.value < 1) {
      _c.forward();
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
  void didUpdateWidget(BrilhoDiscretoVacatio oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duracao != widget.duracao) _c.duration = widget.duracao;
    if (oldWidget.repetir != widget.repetir) {
      _c.stop();
      _c.value = 0;
    }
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
    child: IgnorePointer(
      child: ExcludeSemantics(
        child: ClipRect(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => LayoutBuilder(
                builder: (context, box) {
                  final f = Curves.easeInOut.transform(_c.value);
                  // Some aos poucos no fim, sem corte seco no meio da faixa.
                  final opacidade = _c.value < .15
                      ? _c.value / .15
                      : _c.value > .72
                      ? (1 - _c.value) / .28
                      : 1.0;
                  final larguraFaixa = box.maxWidth / 3;
                  return Stack(
                    children: [
                      Positioned(
                        left: -larguraFaixa + (box.maxWidth + larguraFaixa) * f,
                        top: -box.maxHeight * .25,
                        width: larguraFaixa,
                        height: box.maxHeight * 1.5,
                        child: Transform.rotate(
                          angle: -12 * math.pi / 180,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Colors.white.withValues(
                                    alpha:
                                        (widget.alfa *
                                                opacidade.clamp(0.0, 1.0))
                                            .clamp(0.0, 1.0),
                                  ),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: box.maxWidth, height: box.maxHeight),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Logo real com brilho varrendo, .logo-shine do CSS, 1.8s uma vez.
class LogoVacatio extends StatefulWidget {
  const LogoVacatio({super.key, this.tamanho = 70});
  final double tamanho;
  @override
  State<LogoVacatio> createState() => _LogoVacatioState();
}

class _LogoVacatioState extends State<LogoVacatio>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (movimentoDesignLigado(context)) {
      if (!_c.isAnimating && _c.value < 1) _c.forward();
    } else {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final altura = math.max(0.0, widget.tamanho);
    final imagem = Image.asset(
      'assets/images/logo-estudos-juridicos.webp',
      height: altura,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      cacheHeight: (altura * MediaQuery.devicePixelRatioOf(context))
          .round()
          .clamp(1, 1024),
    );
    // Brilho varrendo uma vez, preso ao desenho da logo pelo
    // srcATop: a faixa so aparece onde a arte e opaca, sem
    // retangulo de luz flutuando no fundo transparente.
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          height: altura,
          child: AnimatedBuilder(
            animation: _c,
            child: imagem,
            builder: (context, filho) {
              final v = _c.value;
              if (v <= 0 || v >= 1) return filho!;
              final centro = -0.25 + 1.5 * Curves.easeInOut.transform(v);
              final alfa = .38 * math.sin(math.pi * v);
              return ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: (rect) => LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.transparent,
                    Colors.white.withValues(alpha: alfa),
                    Colors.transparent,
                  ],
                  stops: [
                    (centro - .18).clamp(0.0, 1.0),
                    centro.clamp(0.0, 1.0),
                    (centro + .18).clamp(0.0, 1.0),
                  ],
                ).createShader(rect),
                child: filho,
              );
            },
          ),
        ),
      ),
    );
  }
}

/// HomeBrandBanner do APP.PRIME: logo Themis dourada, Estudos em
/// branco, Juridicos em carmesim italico, USO PROFISSIONAL e slogan
/// oficial com divisor vertical carmesim.
class MarcaVacatio extends StatelessWidget {
  const MarcaVacatio({super.key, this.perfil = 'USO PROFISSIONAL'});
  final String perfil;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 220,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: 220,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(
              height: 64,
              child: Align(
                alignment: Alignment.centerLeft,
                child: LogoVacatio(tamanho: 64),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Estudos',
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'PlayfairDisplay',
                fontSize: 24,
                height: 1.04,
                fontWeight: FontWeight.w500,
                color: Colors.white,
                shadows: [
                  Shadow(
                    color: Color(0xF2000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
            // Juridicos em Cormorant Garamond italica semibold, serifada
            // elegante combinando com Estudos em Playfair, ordem de
            // Wesley em 2026-12-23: a Playfair italica com brilho forte
            // ficava estranha. Fonte recortada so nas letras da palavra,
            // 2,9 KB, corpo maior porque a Cormorant e mais baixa.
            const Text(
              'Jurídicos',
              key: Key('marca-juridicos'),
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'CormorantGaramond',
                fontStyle: FontStyle.italic,
                fontSize: 31,
                height: 1,
                letterSpacing: .3,
                fontWeight: FontWeight.w600,
                color: corPrincipalVacatio,
                shadows: [
                  Shadow(
                    color: Color(0x66000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              perfil.toUpperCase(),
              maxLines: 1,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 2.8,
                color: Color(0xF2FFFFFF),
                shadows: [
                  Shadow(
                    color: Color(0xCC000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 3,
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [corPrincipalVacatio, Color(0xFF701526)],
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(width: 8),
                const Flexible(
                  child: Text(
                    'Conteúdo de qualidade\npara sua jornada no Direito.',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontStyle: FontStyle.italic,
                      fontSize: 12.5,
                      height: 1.3,
                      color: Color(0xE6FFFFFF),
                      shadows: [
                        Shadow(
                          color: Color(0xCC000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Botoes circulares do painel: w-12 h-12, fundo #4a0512/90 e borda
/// #ff4d6d/30 por padrao. Painel com cor propria, como o Vade Mecum
/// verde, passa fundo, borda e selo na cor da capa, sem vermelho.
class BotaoPainel extends StatelessWidget {
  const BotaoPainel({
    super.key,
    required this.icone,
    required this.rotulo,
    this.onTap,
    this.badge = 0,
    this.corFundo,
    this.corBorda,
    this.corBadge,
  });
  final IconData icone;
  final String rotulo;
  final VoidCallback? onTap;
  final int badge;
  final Color? corFundo;
  final Color? corBorda;
  final Color? corBadge;
  @override
  Widget build(BuildContext context) => Semantics(
    label: badge > 0 ? '$rotulo, $badge não lidas' : rotulo,
    button: true,
    enabled: onTap != null,
    onTap: onTap,
    child: ExcludeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: DesignVacatioTokens.toqueMinimo,
            height: DesignVacatioTokens.toqueMinimo,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (corFundo ?? const Color(0xFF4A0512)).withValues(
                alpha: .92,
              ),
              border: Border.all(
                color: (corBorda ?? const Color(0xFFFF4D6D)).withValues(
                  alpha: .45,
                ),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                hoverColor: Colors.white.withValues(alpha: .08),
                focusColor: Colors.white.withValues(alpha: .12),
                splashColor: Colors.white.withValues(alpha: .16),
                child: Icon(icone, size: 24, color: Colors.white),
              ),
            ),
          ),
          if (badge > 0)
            Positioned(
              top: -4,
              right: -4,
              // Reel 20 animacoes regra 507: selo do sino pula
              // elastico quando o numero muda, tile sino com 1.
              child: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 380),
                transitionBuilder: (filho, animacao) => ScaleTransition(
                  scale: CurvedAnimation(
                    parent: animacao,
                    curve: Curves.elasticOut,
                  ),
                  child: filho,
                ),
                child: Container(
                  key: ValueKey('selo-sino-$badge'),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: corBadge ?? corPrincipalVacatio,
                    shape: BoxShape.rectangle,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFF171717)),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badge > 99 ? '99+' : '$badge',
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      color: Colors.white,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Identidade desktop do IndexDesktop real: logo 74 ao lado do titulo
/// Estudos Juridicos 28, selo USO PROFISSIONAL e slogan oficial.
class _MarcaDesktopVacatio extends StatelessWidget {
  const _MarcaDesktopVacatio();
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const LogoVacatio(tamanho: 74),
      const SizedBox(width: 20),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Estudos Jurídicos',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontStyle: FontStyle.italic,
                      fontSize: 28,
                      height: 1,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .3),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .2),
                      ),
                    ),
                    child: const Text(
                      'USO PROFISSIONAL',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2.2,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 2,
                  height: 20,
                  color: Colors.white.withValues(alpha: .45),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'Conteúdo de qualidade para sua jornada no Direito.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontStyle: FontStyle.italic,
                      fontSize: 14,
                      height: 1.25,
                      color: Colors.white.withValues(alpha: .85),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}

/// Titulo da capa do Vade Mecum sobre a imagem da Constituicao.
/// Mesmo tamanho, mesma posicao e mesma descricao ate o fim do
/// painel das Aulas Interativas, ordem de Mason em 2026-12-19:
/// primeira linha branca, segunda em italico na cor principal
/// verde e descricao abaixo, ancorados no fim do painel. Leitura
/// vem do degrade meio preto da esquerda para a direita dentro da
/// imagem, somado a sombra do texto, sem cobrir rostos. Sem marca
/// Estudos Juridicos, sem icone acima e sem risquinho entre titulo
/// e descricao, igual ao painel das Aulas.
class _MarcaVadeMecumVacatio extends StatelessWidget {
  const _MarcaVadeMecumVacatio({required this.desktop});
  final bool desktop;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          'Vade',
          key: const Key('vade-titulo-primeira-linha'),
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontFamily: 'PlayfairDisplay',
            fontSize: desktop ? 32 : 28,
            fontWeight: FontWeight.w400,
            height: 1.02,
            color: Colors.white,
            shadows: const [
              Shadow(
                color: Color(0xF2000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          'Comentado',
          key: const Key('vade-titulo-segunda-linha'),
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontFamily: 'PlayfairDisplay',
            fontStyle: FontStyle.italic,
            fontSize: desktop ? 34 : 30,
            fontWeight: FontWeight.w400,
            height: 1.02,
            color: corVerdeVadeMecum,
            shadows: const [
              Shadow(
                color: Color(0xB3022C1B),
                blurRadius: 14,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      const Text(
        'As leis, artigo por artigo.',
        key: Key('vade-titulo-descricao'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'PlayfairDisplay',
          fontStyle: FontStyle.italic,
          fontSize: 12.5,
          height: 1.3,
          color: Color(0xE6FFFFFF),
          shadows: [
            Shadow(
              color: Color(0xCC000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Onda animada da base do painel, a mesma da Biblioteca
/// (HeroAnimatedWave de duas camadas, 46 de altura e ciclo de
/// 6 segundos), promovida a componente comum em 2026-12-19,
/// ordem de Mason: Inicio vermelho, Vade verde do CF/88, Aulas
/// amarelo e Tutoriais azul, cada painel na cor da propria capa.
/// Atras do titulo e dos botoes, sem capturar toque, parada fora
/// da tela e com reducao de movimento, igual a da Biblioteca.
class OndaPainelVacatio extends StatefulWidget {
  const OndaPainelVacatio({
    super.key,
    required this.cor,
    this.corClara,
    this.animar = true,
  });

  /// Cor da primeira camada, a cor da capa do painel.
  final Color cor;

  /// Cor da segunda camada. Sem ela, nasce clareando a primeira.
  final Color? corClara;
  final bool animar;
  @override
  State<OndaPainelVacatio> createState() => _OndaPainelVacatioState();
}

class _OndaPainelVacatioState extends State<OndaPainelVacatio>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  // Nasce parado: so liga com o aviso do SomenteVisivel,
  // nunca repetindo abaixo da dobra antes da conferencia.
  bool _naTela = false;
  bool _tickerAtivo = true;
  bool _reduzirMovimento = false;

  void _sincronizar([bool? visivel]) {
    if (visivel != null) _naTela = visivel;
    if (!widget.animar || !_naTela || !(_tickerAtivo && !_reduzirMovimento)) {
      _c.stop();
      _c.value = .08;
    } else if (!_c.isAnimating) {
      _c.repeat();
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
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: SomenteVisivelEstudos(
        aoMudar: _sincronizar,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            size: const Size(double.infinity, 46),
            painter: _PintorOndaPainelVacatio(
              _c.value,
              widget.cor,
              widget.corClara ?? shadeVacatio(widget.cor, .35),
            ),
          ),
        ),
      ),
    ),
  );
}

class _PintorOndaPainelVacatio extends CustomPainter {
  _PintorOndaPainelVacatio(this.t, this.cor, this.corClara);
  final double t;
  final Color cor;
  final Color corClara;
  @override
  void paint(Canvas canvas, Size size) {
    for (var camada = 0; camada < 2; camada++) {
      final fase = t * 2 * math.pi + camada * 1.4;
      final amp = camada == 0 ? 9.0 : 6.0;
      final base = size.height - 12 - camada * 7;
      final path = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 6) {
        final y = base + math.sin(x / size.width * 2 * math.pi + fase) * amp;
        path.lineTo(x, y);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = camada == 0
              ? cor.withValues(alpha: 0.55)
              : corClara.withValues(alpha: 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(_PintorOndaPainelVacatio old) =>
      old.t != t || old.cor != cor || old.corClara != corClara;
}

/// HomeHeaderHero convertido: capa hero-themis-v4, brilho ambiente,
/// menu no topo direito, notificacao, favoritos e desktop embaixo a direita,
/// marca a esquerda, altura minima 250 e cantos inferiores de 32.
class PainelHeroVacatio extends StatelessWidget {
  const PainelHeroVacatio({
    super.key,
    this.titulo,
    this.icone,
    this.onMenu,
    this.onNotificacoes,
    this.onFavoritos,
    this.onDesktop,
    this.badgeNotificacoes = 0,
    this.acoes,
    this.mostrarMenu = true,
    this.capaVadeMecum = false,
    this.mostrarLogo = false,
    this.animarCapa = true,
    this.chaveBotaoMenu,
  });
  final String? titulo;
  final IconData? icone;
  final VoidCallback? onMenu, onNotificacoes, onFavoritos, onDesktop;
  final int badgeNotificacoes;
  final List<(IconData, String, VoidCallback?)>? acoes;
  final bool mostrarMenu;

  /// Chave do botao de menu so onde ela e unica. O Inicio passa
  /// Key('inicio-menu'); as outras abas ficam sem chave, porque
  /// aba visitada continua viva na arvore e a mesma chave em
  /// dois paineis duplicaria o botao. Vade Mecum nem mostra o
  /// menu e Aulas, Biblioteca e Tutoriais nao usam este painel.
  final Key? chaveBotaoMenu;

  /// Capa propria do Vade Mecum: imagem existente da Constituicao na
  /// cor real, sem veu verde por cima, verde so no brilho de baixo e
  /// nos botoes, titulo completo e animacoes do Inicio e da Biblioteca.
  final bool capaVadeMecum;

  /// Regra 625, ordem de Wesley em 2026-12-25: logo nos paineis
  /// somente no do Inicio. Painel com titulo mostra icone e
  /// titulo, sem a marca acima.
  final bool mostrarLogo;

  /// Regra 587: Inicio sem zoom, brilho nem onda animados na capa.
  final bool animarCapa;
  @override
  Widget build(BuildContext context) {
    // Capa propria de cada tela igual ao Vacatio real: desktop usa
    // hero-pillars-desktop (IndexDesktop, altura 215 a 235, veu
    // horizontal), celular usa hero-themis-v4 (HomeHeaderHero, 250).
    // Nunca a imagem do mobile esticada no desktop.
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    // Painel grudado no topo igual ao real: min-h 250 + safe area, com o
    // inset por dentro do painel. Antes o SafeArea global empurrava o
    // painel para baixo e sobrava faixa vazia acima da capa.
    final insetTopo = desktop ? 0.0 : MediaQuery.paddingOf(context).top;
    final listaAcoes =
        acoes ??
        <(IconData, String, VoidCallback?)>[
          (Icons.notifications_none, 'Notificações', onNotificacoes),
          // No painel do Vade so fica o sino, ordem de Mason em
          // 2026-12-19: Favoritos virou funcao da fileira abaixo
          // da busca, com Em Alta, Recentes e Radar.
          // Coracao do painel vermelho virou estatistica, ordem de
          // Mason em 2026-12-20: tocar abre a tela dedicada com
          // livros escutando, radar de areas e questoes praticadas.
          if (!capaVadeMecum)
            (Icons.bar_chart_outlined, 'Estatística', onFavoritos),
          // No painel do Vade o icone Desktop sai, ordem de Mason
          // em 2026-12-19. No desktop ele tambem sai, ordem de
          // 2026-12-21: quem ja esta no computador nao precisa
          // do convite. Celular mantem o botao no Inicio.
          if (!capaVadeMecum && !desktop)
            (Icons.monitor_outlined, 'Versão para Computador', onDesktop),
        ];
    return Container(
      width: double.infinity,
      // Vade com altura fechada igual ao painel das Aulas
      // Interativas, ordem de Mason em 2026-12-20: dentro da
      // rolagem a altura e livre, e so com minHeight o bloco
      // do titulo nascia no topo, sem espaco para o Align em
      // baixo descer. Os demais paineis seguem crescendo com
      // o conteudo, como a Biblioteca com fonte ampliada.
      // Mesma medida unica de todo painel com imagem, regra
      // 472, sem numero solto divergindo do Inicio.
      height: capaVadeMecum ? alturaPainelImagemEstudos(context) : null,
      constraints: capaVadeMecum
          ? null
          : BoxConstraints(minHeight: alturaPainelImagemEstudos(context)),
      decoration: BoxDecoration(
        color: capaVadeMecum
            ? shadeVacatio(corVerdeVadeMecum, -.82)
            : const Color(0xFF1C1C1E),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(DesignVacatioTokens.raioPainel),
        ),
        boxShadow: [
          BoxShadow(
            color: capaVadeMecum
                ? shadeVacatio(corVerdeVadeMecum, -.82).withValues(alpha: .6)
                : const Color(0x99000000),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        // Titulo do Vade sempre embaixo, seguindo o painel
        // das Aulas Interativas, ordem de Mason em
        // 2026-12-20: o bloco do titulo e o unico filho sem
        // posicao fixa, entao ancorar o Stack embaixo coloca
        // Vade, Comentado e a descricao no fim do painel,
        // com o respiro de 24 da base. Sem isto ele nascia
        // no topo dentro da rolagem, como no print.
        alignment: capaVadeMecum
            ? Alignment.bottomLeft
            : AlignmentDirectional.topStart,
        children: [
          // Painel com imagem em cima: libera a barra flutuante
          // de voltar e pesquisar ao rolar, regra de Mason.
          const MarcaBarraFlutuanteEstudos.buscaOuPainelImagem(),
          Positioned.fill(
            child: capaVadeMecum
                ? const CapaVadeMecumConstituicao()
                : ZoomEntradaCapa(
                    animar: animarCapa,
                    alinhamento: desktop
                        ? Alignment.topCenter
                        : Alignment.topRight,
                    child: Image.asset(
                      desktop
                          ? 'assets/images/hero-pillars-desktop.webp'
                          : 'assets/images/hero-themis-v4.webp',
                      fit: BoxFit.cover,
                      cacheWidth: 1080,
                      filterQuality: FilterQuality.medium,
                      gaplessPlayback: true,
                      alignment: desktop
                          ? Alignment.topCenter
                          : Alignment.topRight,
                    ),
                  ),
          ),
          if (desktop && !capaVadeMecum)
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xF5400612),
                      Color(0xE05C091A),
                      Color(0x734A0512),
                      Color(0xA61C040A),
                    ],
                    stops: [0, .38, .72, 1],
                  ),
                ),
              ),
            ),
          // Vade Mecum no mesmo desenho do Inicio e da Biblioteca,
          // ordem de Mason em 2026-12-18: imagem existente da
          // Constituicao na cor real, sem veu verde cobrindo a capa.
          // O verde vem somente de baixo para cima, no horizonte
          // luminoso, nos feixes, nas brasas e nos elementozinhos
          // juridicos do BrilhoAmbiente, mais o brilho discreto de
          // entrada e os botoes verdes do painel. Nada de vermelho
          // neste painel e nenhuma imagem nova criada.
          Positioned.fill(
            child: RepaintBoundary(
              child: BrilhoAmbiente(
                animar: animarCapa,
                protegerTituloEsquerda: true,
                corDestaque: capaVadeMecum ? corVerdeVadeMecum : null,
              ),
            ),
          ),
          Positioned.fill(
            child: RepaintBoundary(
              child: BrilhoDiscretoVacatio(
                animar: animarCapa,
                duracao: Duration(milliseconds: 3200),
                alfa: .10,
                repetir: false,
              ),
            ),
          ),
          // Onda animada da base igual a da Biblioteca, ordem de
          // Mason em 2026-12-19: vermelha no Inicio e verde do
          // CF/88 no Vade, atras do titulo e dos botoes.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: OndaPainelVacatio(
              key: Key(
                capaVadeMecum ? 'painel-onda-vade' : 'painel-onda-inicio',
              ),
              cor: capaVadeMecum ? corVerdeVadeMecum : corPrincipalVacatio,
              corClara: capaVadeMecum ? null : const Color(0xFFFF4D6D),
              animar: animarCapa,
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              desktop ? 32 : DesignVacatioTokens.margemTela,
              // Mesma geometria do bloco das Aulas Interativas:
              // respiro de cima 12 mais area segura, laterais 16
              // no celular e 32 no desktop, fim do painel em 24.
              capaVadeMecum ? 12 + insetTopo : (desktop ? 24 : 32 + insetTopo),
              capaVadeMecum && desktop ? 32 : DesignVacatioTokens.margemTela,
              24,
            ),
            child: capaVadeMecum
                ? Align(
                    // Mais embaixo, igual ao bloco de titulo das
                    // Aulas Interativas ancorado no fim do painel.
                    alignment: Alignment.bottomLeft,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (context, f, child) => FadeTransition(
                        opacity: AlwaysStoppedAnimation<double>(f),
                        child: Transform.translate(
                          offset: Offset(-18 * (1 - f), 0),
                          child: child,
                        ),
                      ),
                      child: _MarcaVadeMecumVacatio(desktop: desktop),
                    ),
                  )
                : mostrarLogo && desktop
                ? const Align(
                    alignment: Alignment.centerLeft,
                    child: _MarcaDesktopVacatio(),
                  )
                : mostrarLogo
                ? const Align(
                    alignment: Alignment.centerLeft,
                    child: MarcaVacatio(),
                  )
                : Align(
                    alignment: Alignment.bottomLeft,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (icone != null)
                          Icon(icone, color: Colors.white, size: 30),
                        const SizedBox(height: 8),
                        Text(
                          titulo ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontStyle: FontStyle.italic,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: Color(0x99000000),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          if (!desktop && mostrarMenu)
            Positioned(
              // Real: header pt calc(.75rem + safe area) e pt-2 interno.
              top: insetTopo + 20,
              right: 16,
              child: BotaoPainel(
                key: chaveBotaoMenu,
                icone: Icons.menu,
                rotulo: 'Abrir menu',
                onTap: onMenu,
                corFundo: capaVadeMecum ? corVerdeVadeMecum : null,
                corBorda: capaVadeMecum ? corVerdeVadeMecum : null,
                corBadge: capaVadeMecum ? corVerdeVadeMecum : null,
              ),
            ),
          Positioned(
            bottom: desktop ? null : 20,
            top: desktop ? 86 : null,
            right: desktop ? 32 : 16,
            child: ValueListenableBuilder<int>(
              valueListenable: quantidadeNotificacoesNaoLidasEstudos,
              builder: (_, __, ___) => Row(
                children: [
                  for (var i = 0; i < listaAcoes.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    BotaoPainel(
                      icone: listaAcoes[i].$1,
                      rotulo: listaAcoes[i].$2,
                      badge: listaAcoes[i].$2 == 'Notificações'
                          ? (badgeNotificacoes > 0
                                ? badgeNotificacoes
                                : quantidadeNotificacoesNaoLidasEstudos.value)
                          : 0,
                      onTap: listaAcoes[i].$3,
                      corFundo: capaVadeMecum ? corVerdeVadeMecum : null,
                      corBorda: capaVadeMecum ? corVerdeVadeMecum : null,
                      corBadge: capaVadeMecum ? corVerdeVadeMecum : null,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Titulo de secao da home: Bebas Neue 22 caixa alta e risquinho
/// w-1 h-5 na cor da area. Vermelho no Inicio e verde do CF/88
/// no Vade Mecum, ordem de Mason em 2026-12-19.
class TituloSecaoVacatio extends StatelessWidget {
  const TituloSecaoVacatio(
    this.texto, {
    super.key,
    this.acao,
    this.corRisquinho = corPrincipalVacatio,
  });
  final String texto;
  final Widget? acao;
  final Color? corRisquinho;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Row(
      children: [
        Container(
          key: const Key('titulo-secao-risquinho'),
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: corRisquinho ?? corPrincipalVacatio,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'BebasNeue',
              fontSize: 22,
              letterSpacing: 1.65,
              color: Color(0xFFFAFAFA),
              height: 1,
            ),
          ),
        ),
        if (acao != null) acao!,
      ],
    ),
  );
}

/// Fileira de funcoes do Vade Mecum abaixo da busca, ordem de
/// Mason em 2026-12-19 a partir do print das Aulas Interativas:
/// mesmo desenho, so icone e texto sem caixa atras, no verde do
/// CF/88. Favoritos, Em Alta, Recentes e Radar, o Radar mostrando
/// as movimentacoes legislativas do dia. No painel do Vade fica
/// so o sino de notificacoes.
class AcoesVadeMecumVacatio extends StatelessWidget {
  const AcoesVadeMecumVacatio({
    super.key,
    required this.onFavoritos,
    required this.onEmAlta,
    required this.onRecentes,
    required this.onRadar,
  });
  final VoidCallback onFavoritos, onEmAlta, onRecentes, onRadar;

  Widget _atalho(IconData icone, String rotulo, VoidCallback onTap) => Expanded(
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('vade-atalho-${rotulo.toLowerCase()}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, size: 28, color: corVerdeVadeMecum),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  rotulo,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 12,
                    // Correcao de Mason em 2026-12-19: titulo de
                    // funcao sem negrito, peso medio.
                    fontWeight: FontWeight.w400,
                    color: Color(0xE6FFFFFF),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _atalho(Icons.bookmark_border, 'Favoritos', onFavoritos),
      _atalho(Icons.local_fire_department_outlined, 'Em Alta', onEmAlta),
      _atalho(Icons.history, 'Recentes', onRecentes),
      _atalho(Icons.radar_outlined, 'Radar', onRadar),
    ],
  );
}

/// Icone do WhatsApp desenhado, sem fonte de marca no projeto:
/// balao cheio e fechado com rabinho e telefone vazado dentro,
/// vermelho principal igual aos outros atalhos, ordem de Mason
/// em 2026-12-23. Nunca contorno aberto nem verde no Horus.
class IconeWhatsAppEstudos extends StatelessWidget {
  const IconeWhatsAppEstudos({
    super.key,
    this.tamanho = 28,
    this.cor = corPrincipalVacatio,
  });
  final double tamanho;
  // Nulo so acontece em instancia antiga de hot reload estrutural,
  // quando o campo cor ainda nao existia. Sem isso o preview cai
  // com Null subtype of Color. Cai no vermelho principal.
  final Color? cor;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: tamanho,
    height: tamanho,
    child: CustomPaint(
      painter: _PintorWhatsAppEstudos(cor ?? corPrincipalVacatio),
    ),
  );
}

class _PintorWhatsAppEstudos extends CustomPainter {
  const _PintorWhatsAppEstudos(this.cor);
  final Color cor;
  @override
  void paint(Canvas canvas, Size size) {
    final escala = size.width / 24;
    canvas.scale(escala);
    // Balao completo: circulo fechado unido ao rabinho de baixo,
    // preenchido inteiro, sem abertura no contorno.
    final circulo = Path()..addOval(const Rect.fromLTWH(2.2, 1.6, 19.6, 19.6));
    final rabinho = Path()
      ..moveTo(6.4, 18.2)
      ..lineTo(3.0, 22.4)
      ..lineTo(9.0, 20.4)
      ..close();
    final balao = Path.combine(PathOperation.union, circulo, rabinho);
    final telefone = Path()
      ..moveTo(8.6, 7.2)
      ..quadraticBezierTo(8.2, 7.2, 7.9, 7.6)
      ..quadraticBezierTo(7.2, 8.6, 7.7, 10.2)
      ..quadraticBezierTo(8.6, 13.2, 11.2, 15.2)
      ..quadraticBezierTo(13.2, 16.7, 15.1, 16.5)
      ..quadraticBezierTo(16.1, 16.3, 16.4, 15.4)
      ..quadraticBezierTo(16.5, 14.9, 16.0, 14.6)
      ..lineTo(14.2, 13.8)
      ..quadraticBezierTo(13.7, 13.6, 13.3, 14.0)
      ..lineTo(12.7, 14.6)
      ..quadraticBezierTo(10.9, 13.5, 9.7, 11.5)
      ..lineTo(10.4, 10.9)
      ..quadraticBezierTo(10.8, 10.5, 10.6, 10.0)
      ..lineTo(9.7, 8.0)
      ..quadraticBezierTo(9.4, 7.3, 8.6, 7.2)
      ..close();
    // Telefone vazado no balao cheio: o fundo aparece dentro dele
    // e o icone continua reconhecivel em qualquer fundo.
    canvas.drawPath(
      Path.combine(PathOperation.difference, balao, telefone),
      Paint()..color = cor,
    );
  }

  @override
  bool shouldRepaint(_PintorWhatsAppEstudos old) => old.cor != cor;
}

/// Fileira de funcoes do Inicio abaixo da busca, ordem de Mason
/// em 2026-12-23 igual ao desenho das Aulas Interativas: so icone
/// e texto sem caixa atras. Horus com icone do WhatsApp no lugar
/// das Notificacoes, que voltaram para o painel da capa, mais
/// Desempenho, Professor e Chat Juridico na mesma fileira, ordem
/// de Wesley em 2026-12-23: Professor saiu do Para agora de baixo
/// e entrou no lugar do Desktop, que foi para o painel ao lado
/// da notificacao.
class AcoesInicioVacatio extends StatelessWidget {
  const AcoesInicioVacatio({
    super.key,
    required this.onHorus,
    required this.onDesempenho,
    required this.onProfessor,
    required this.onChatJuridico,
    this.compactoLinhaBusca = false,
  });
  final VoidCallback onHorus, onDesempenho, onProfessor, onChatJuridico;
  // Regra 629: desktop, funcoes na mesma linha da busca, fundo
  // circular cinza para mostrar que e botao.
  final bool compactoLinhaBusca;

  Widget _atalho(
    IconData? icone,
    String rotulo,
    VoidCallback onTap, {
    Widget? iconeWidget,
  }) => Expanded(
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('inicio-atalho-${rotulo.toLowerCase()}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (compactoLinhaBusca)
                Container(
                  key: Key('inicio-atalho-circulo-${rotulo.toLowerCase()}'),
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2E3036),
                    shape: BoxShape.circle,
                  ),
                  child:
                      iconeWidget ??
                      Icon(icone, size: 24, color: corPrincipalVacatio),
                )
              else
                iconeWidget ??
                    Icon(icone, size: 28, color: corPrincipalVacatio),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  rotulo,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Color(0xE6FFFFFF),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _atalho(
        null,
        'Horus',
        onHorus,
        iconeWidget: const IconeWhatsAppEstudos(
          key: Key('inicio-horus-whatsapp'),
        ),
      ),
      _atalho(Icons.bar_chart_outlined, 'Desempenho', onDesempenho),
      _atalho(Icons.record_voice_over_outlined, 'Professor', onProfessor),
      _atalho(Icons.chat_bubble_outline, 'Chat Jurídico', onChatJuridico),
    ],
  );
}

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

class ItemCatalogoVacatio {
  const ItemCatalogoVacatio(this.nome, this.icone, this.cor);
  final String nome;
  final IconData icone;
  final Color cor;
}

/// CATALOGO_ITEMS do homeConstants, mesmas cores e icones Lucide equivalentes.
/// Sem descricao de tema: embaixo do titulo vai so a quantidade,
/// ordem de Mason em 2026-12-19 a partir do print do Explorar
/// Catalogo cortando 17 leis e Grandes codigos no card estreito.
const itensCatalogoVacatio = <ItemCatalogoVacatio>[
  ItemCatalogoVacatio(
    'Constituições',
    Icons.account_balance,
    Color(0xFF10B981),
  ),
  ItemCatalogoVacatio('Códigos', Icons.menu_book, Color(0xFF3B82F6)),
  ItemCatalogoVacatio(
    'Estatutos',
    Icons.description_outlined,
    Color(0xFFF59E0B),
  ),
  ItemCatalogoVacatio('Leis Penais', Icons.gavel, Color(0xFFEF4444)),
  ItemCatalogoVacatio('Súmulas', Icons.balance, Color(0xFF8B5CF6)),
  ItemCatalogoVacatio('OAB', Icons.school_outlined, Color(0xFFEC4899)),
  ItemCatalogoVacatio('Ordinárias', Icons.article_outlined, Color(0xFF06B6D4)),
  ItemCatalogoVacatio(
    'Complementares',
    Icons.bookmark_border,
    Color(0xFF6366F1),
  ),
  ItemCatalogoVacatio('Decretos', Icons.approval_outlined, Color(0xFF14B8A6)),
  ItemCatalogoVacatio(
    'Decretos-Leis',
    Icons.fact_check_outlined,
    Color(0xFFF97316),
  ),
  ItemCatalogoVacatio(
    'Leis Especiais',
    Icons.auto_awesome_outlined,
    Color(0xFFE11D48),
  ),
];

/// HomeExplorarCatalogo convertido, carrossel de 2 paginas com indicadores.
class ExplorarCatalogoVacatio extends StatefulWidget {
  const ExplorarCatalogoVacatio({
    super.key,
    this.onItem,
    this.onVerTodos,
    this.contagens = const {},
    this.corDestaque,
    this.itens = itensCatalogoVacatio,
  });
  final void Function(ItemCatalogoVacatio)? onItem;
  final VoidCallback? onVerTodos;

  /// Cor do risquinho do titulo, do botao Ver todos e da
  /// alternancia de paginas. Nos Resumos segue a cor do painel
  /// do metodo aberto, Cornell azul, Feynman ambar, Fluxogramas
  /// verde e assim por diante, correcao de Mason em 2026-12-23.
  /// Sem cor, mantem o verde do Vade Mecum. Nulo tambem protege
  /// instancia antiga de hot reload estrutural.
  final Color? corDestaque;

  /// Quantidade real por categoria, calculada do catalogo pelo
  /// Vade Mecum, para a descricao nao nascer com numero escrito a
  /// mao que envelhece quando lei entra ou sai. Sumulas conta as
  /// colecoes de jurisprudencia, porque nao e categoria de leis.
  final Map<String, int> contagens;

  /// Categorias mostradas. Sem passar, as do Vade Mecum. Pilulas
  /// passa as dela, sem Sumulas e com Medidas Provisorias, no
  /// mesmo desenho, ordem de Wesley em 2026-12-23.
  final List<ItemCatalogoVacatio> itens;
  @override
  State<ExplorarCatalogoVacatio> createState() =>
      _ExplorarCatalogoVacatioState();
}

class _ExplorarCatalogoVacatioState extends State<ExplorarCatalogoVacatio> {
  int _pagina = 0;
  final PageController _paginas = PageController();

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  void _irParaPagina(int pagina) {
    if (!_paginas.hasClients) return;
    if (context
            .getInheritedWidgetOfExactType<MediaQuery>()
            ?.data
            .disableAnimations ??
        false) {
      _paginas.jumpToPage(pagina);
    } else {
      _paginas.animateToPage(
        pagina,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// Descricao so com a quantidade, sem titulo de tema depois do
  /// numero, ordem de Mason em 2026-12-19: 8 leis, 17 leis e assim
  /// por diante. Sumulas mostra a quantidade de colecoes de
  /// jurisprudencia, nunca 0 leis nem STF e STJ como descricao.
  String _descricaoCatalogo(ItemCatalogoVacatio c) {
    final total = widget.contagens[c.nome] ?? 0;
    if (c.nome == 'Súmulas') {
      return '$total ${total == 1 ? 'coleção' : 'coleções'}';
    }
    return '$total ${total == 1 ? 'lei' : 'leis'}';
  }

  /// Card unico do Explorar Catalogo do Vade, igual ao da Biblioteca,
  /// ordem de Mason em 2026-12-19: icone a esquerda, titulo em
  /// negrito, so a quantidade embaixo e chevron a direita, card de
  /// 68, raio 16 e fundo cinza claro do token unico, igual ao das
  /// Areas do Direito. Celular e desktop usam o mesmo
  /// card para o padrao nao divergir de tela em tela. O titulo
  /// encolhe so quando precisa, para Constituicoes e Leis Especiais
  /// nao cortarem em 360 com icone e chevron no mesmo card.
  Widget _cardCatalogo(ItemCatalogoVacatio c) {
    final descricao = _descricaoCatalogo(c);
    return Semantics(
      label: '${c.nome}, $descricao',
      button: true,
      enabled: widget.onItem != null,
      onTap: widget.onItem == null ? null : () => widget.onItem!.call(c),
      child: ExcludeSemantics(
        child: InkWell(
          key: Key('catalogo-vade-${c.nome}'),
          borderRadius: BorderRadius.circular(DesignVacatioTokens.raioCard),
          onTap: () => widget.onItem?.call(c),
          hoverColor: Colors.white.withValues(alpha: .05),
          focusColor: Colors.white.withValues(alpha: .09),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: corFundoBotaoCatalogoAreaVacatio,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: corBordaBotaoCatalogoAreaVacatio),
            ),
            child: Row(
              children: [
                Icon(c.icone, color: c.cor, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          c.nome,
                          maxLines: 1,
                          softWrap: false,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        descricao,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: .55),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: Colors.white.withValues(alpha: .40),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final corDestaque = widget.corDestaque ?? corVerdeVadeMecum;
    final paginas = [
      for (var i = 0; i < widget.itens.length; i += 6)
        widget.itens.skip(i).take(6).toList(),
    ];
    // Site desktop: grade completa lg 3 colunas, xl 6, sem carrossel e
    // sem Ver todos. Carrossel de 2 paginas e so do celular.
    final larguraTela = MediaQuery.sizeOf(context).width;
    if (larguraTela >= 1024) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TituloSecaoVacatio('Explorar Catálogo', corRisquinho: corDestaque),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: larguraTela >= 1280 ? 6 : 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: DesignVacatioTokens.alturaCardCatalogoDesktop,
            ),
            itemCount: widget.itens.length,
            itemBuilder: (context, i) => _cardCatalogo(widget.itens[i]),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TituloSecaoVacatio(
          'Explorar Catálogo',
          corRisquinho: corDestaque,
          acao: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: corDestaque,
              foregroundColor: corDestaque.computeLuminance() > .45
                  ? const Color(0xFF181819)
                  : Colors.white,
              minimumSize: const Size(48, 44),
              tapTargetSize: MaterialTapTargetSize.padded,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
              ),
            ),
            onPressed: widget.onVerTodos,
            child: const Text('Ver todos'),
          ),
        ),
        const SizedBox(height: 16),
        // Celular: grade 2 colunas, 3 a partir de 640, card igual ao
        // da Biblioteca com icone e descricao, ordem de Mason em
        // 2026-12-19. Altura calculada das linhas, sem caixa fixa
        // cortando Sumulas, OAB e Leis Especiais na ultima linha.
        LayoutBuilder(
          builder: (context, limites) {
            final colunas = limites.maxWidth >= 608 ? 3 : 2;
            final linhas = (6 / colunas).ceil();
            final altura =
                linhas * DesignVacatioTokens.alturaCardCatalogo +
                (linhas - 1) * 10 +
                2;
            return SizedBox(
              height: altura,
              child: PageView.builder(
                controller: _paginas,
                clipBehavior: Clip.none,
                itemCount: paginas.length,
                onPageChanged: (p) => setState(() => _pagina = p),
                itemBuilder: (context, p) => GridView.builder(
                  padding: const EdgeInsets.only(bottom: 2),
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: colunas,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    mainAxisExtent: DesignVacatioTokens.alturaCardCatalogo,
                  ),
                  itemCount: paginas[p].length,
                  itemBuilder: (context, i) => _cardCatalogo(paginas[p][i]),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < paginas.length; i++)
              Semantics(
                label: 'Página ${i + 1} de ${paginas.length} do catálogo',
                button: true,
                selected: _pagina == i,
                onTap: () => _irParaPagina(i),
                child: ExcludeSemantics(
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _irParaPagina(i),
                    child: SizedBox(
                      width: 44,
                      height: 36,
                      child: Center(
                        child: AnimatedContainer(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 250),
                          width: _pagina == i ? 20 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: _pagina == i
                                ? corDestaque
                                : Colors.white.withValues(alpha: .25),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Atalhos da home: Audioaulas, Blog e Novidades,
/// mesmas cores, caixa preta translucida arredondada.
class AtalhosVacatio extends StatelessWidget {
  const AtalhosVacatio({super.key, this.onItem});
  final void Function(String)? onItem;
  static const itens = <(IconData, String, Color)>[
    (Icons.headphones_outlined, 'Áudio Aulas', Color(0xFF38BDF8)),
    (Icons.description_outlined, 'Blog', Color(0xFFF87171)),
    (Icons.warning_amber_outlined, 'Novidades', Color(0xFFFACC15)),
  ];
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 4),
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .4),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colors.white.withValues(alpha: .1)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x99000000),
          blurRadius: 30,
          offset: Offset(0, 12),
        ),
      ],
    ),
    child: Row(
      children: [
        for (final item in itens)
          Expanded(
            child: Semantics(
              label: item.$2,
              button: true,
              enabled: onItem != null,
              onTap: onItem == null ? null : () => onItem!.call(item.$2),
              child: ExcludeSemantics(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onItem?.call(item.$2),
                  hoverColor: Colors.white.withValues(alpha: .06),
                  focusColor: Colors.white.withValues(alpha: .10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
                    child: Column(
                      children: [
                        Icon(item.$1, size: 24, color: item.$3),
                        const SizedBox(height: 6),
                        Text(
                          item.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: .95),
                            shadows: sombrasContornoTituloCardEstudos,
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
  );
}

/// Painel padrao do Aprenda em audio, ordem de Mason em
/// 2026-12-23: todas as funcoes de audio com o mesmo painel das
/// Aulas Interativas, foto de capa, titulo em duas linhas
/// ancorado embaixo, descricao curta, busca preta padrao
/// encaixada atras do painel, com a base arredondada na cor
/// da funcao visivel por cima da faixa, e fileira de funcoes so icone e
/// texto, igual Desempenho, Favoritos, Recentes e Em Alta das
/// Aulas. So mudam foto, cor, titulo e textos de cada funcao.

/// Item da folha de atalho do Aprenda em audio.
class ItemFolhaAtalhoAprendaAudio {
  const ItemFolhaAtalhoAprendaAudio({
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    this.cor,
    this.onTap,
  });
  final String titulo;
  final String subtitulo;
  final IconData icone;
  final Color? cor;
  final VoidCallback? onTap;
}

/// Folha de baixo para cima dos atalhos Desempenho, Favoritos,
/// Recentes e Em Alta, ordem de Wesley em 2026-12-23: clicar no
/// atalho abre tela nova subindo de baixo, com o conteudo real
/// ou estado honesto, fechar arrastando para baixo, no botao de
/// fechar ou voltando. Vale para todo painel do Aprenda em audio.
Future<void> abrirFolhaAtalhoAprendaAudioEstudos(
  BuildContext context, {
  required String chave,
  required String titulo,
  required String descricao,
  required IconData icone,
  required Color cor,
  List<ItemFolhaAtalhoAprendaAudio> itens = const [],
  String textoVazio = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    sheetAnimationStyle: estiloFolhaResponsivaEstudos(context),
    // Detalhe 6 do reel, regra 476: escurecer o fundo atras da
    // folha para o olho ficar no conteudo aberto.
    barrierColor: const Color(0xB8000000),
    backgroundColor: Colors.transparent,
    builder: (contextoFolha) => DraggableScrollableSheet(
      initialChildSize: .72,
      minChildSize: .4,
      maxChildSize: .94,
      expand: false,
      builder: (_, rolagem) => Container(
        key: Key('folha-atalho-aprenda-audio-$chave'),
        decoration: const BoxDecoration(
          color: Color(0xFF1F2126),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListView(
          controller: rolagem,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(icone, color: cor, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    titulo,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  key: Key('fechar-folha-atalho-$chave'),
                  tooltip: 'Fechar',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(contextoFolha).pop(),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              descricao,
              style: const TextStyle(
                color: Color(0xFFB8BCC6),
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            if (itens.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Text(
                  textoVazio,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFB8BCC6),
                    height: 1.45,
                  ),
                ),
              )
            else
              for (final item in itens) ...[
                Material(
                  color: corFundoBotaoCatalogoAreaVacatio,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: item.onTap == null
                        ? null
                        : () {
                            Navigator.of(contextoFolha).pop();
                            item.onTap!();
                          },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(item.icone, color: item.cor ?? cor, size: 26),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.titulo,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.subtitulo,
                                  style: const TextStyle(
                                    color: Color(0xFFB8BCC6),
                                    fontSize: 12.5,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (item.onTap != null)
                            const Icon(
                              Icons.chevron_right,
                              color: Color(0xFF9E9E9E),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    ),
  );
}

class PainelAprendaAudioEstudos extends StatelessWidget {
  const PainelAprendaAudioEstudos({
    super.key,
    required this.chave,
    required this.tituloPrimeiraLinha,
    required this.tituloSegundaLinha,
    required this.descricao,
    required this.imagem,
    required this.cor,
    required this.corClara,
    required this.buscaPlaceholder,
    required this.buscaSubtitulo,
    this.buscaController,
    this.buscaFocusNode,
    this.onBuscaChanged,
    this.onBuscaTap,
    this.acoes = const [],
    this.onVoltar,
    this.semCapa = false,
  });
  final String chave;
  final String tituloPrimeiraLinha;
  final String tituloSegundaLinha;
  final String descricao;
  final String imagem;
  final Color cor;
  final Color corClara;
  final String buscaPlaceholder;
  final String buscaSubtitulo;
  final TextEditingController? buscaController;
  final FocusNode? buscaFocusNode;
  final ValueChanged<String>? onBuscaChanged;
  final VoidCallback? onBuscaTap;

  /// Funcoes abaixo da busca: icone, rotulo, toque e ativa.
  final List<(IconData, String, VoidCallback?, bool)> acoes;

  /// Voltar proprio da tela, quando o voltar nao e sair da rota,
  /// como Pilulas aberta numa lei voltando para a lista de leis.
  /// Sem passar, volta a rota normalmente.
  final VoidCallback? onVoltar;

  /// Regra 635, piloto Constituicao sem capa: painel limpo sem
  /// imagem, so cor da lei, brilho subindo e tipografia.
  final bool semCapa;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final insetTopo = desktop ? 0.0 : MediaQuery.paddingOf(context).top;
    // Altura responsiva, ordem de Wesley em 2026-12-24: fonte
    // ampliada e tela estreita ganham respiro na capa, titulo,
    // descricao e busca nunca rente a barra de notificacao.
    final escalaFonte = MediaQuery.textScalerOf(context).scale(1);
    final respiroFonte = ((escalaFonte - 1) * 56).clamp(0.0, 44.0);
    final respiroEstreita = MediaQuery.sizeOf(context).width < 360 ? 14.0 : 0.0;
    final altura = semCapa
        ? (desktop ? 198.0 : 224.0 + insetTopo + respiroFonte)
        : desktop
        ? 225.0
        : 258.0 + insetTopo + respiroFonte + respiroEstreita;
    final corIconeBusca = cor.computeLuminance() > .45
        ? const Color(0xFF1C1603)
        : Colors.white;
    return Column(
      children: [
        // Busca atras do painel, igual Aulas Interativas: o painel
        // fica por cima e a base arredondada na cor da funcao
        // aparece inteira, sem a faixa cortando a descricao.
        Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: EdgeInsets.only(top: altura - (desktop ? 0 : 32)),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF1B1B1F), Color(0xFF242429)],
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(DesignVacatioTokens.raioPainel),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    const MarcaBarraFlutuanteEstudos.buscaOuPainelImagem(),
                    // Compacto sem icones subindo: na faixa da busca os
                    // icones prateados passavam por cima do subtitulo e
                    // do titulo, print de Wesley em 2026-12-23. Fica so
                    // o brilho de horizonte e as brasas, texto legivel.
                    const Positioned.fill(
                      child: RepaintBoundary(
                        child: BrilhoAmbiente(prata: true, compacto: true),
                      ),
                    ),
                    Padding(
                      padding: desktop
                          ? const EdgeInsets.fromLTRB(32, 20, 32, 20)
                          : const EdgeInsets.fromLTRB(16, 48, 16, 20),
                      child: Column(
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: DesignVacatioTokens.alturaBusca,
                            ),
                            child: TextField(
                              key: Key('$chave-busca-preta-padrao'),
                              textInputAction: TextInputAction.search,
                              controller: buscaController,
                              focusNode: buscaFocusNode,
                              onChanged: onBuscaChanged,
                              onTap: onBuscaTap,
                              readOnly:
                                  onBuscaTap != null && buscaController == null,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                              decoration: InputDecoration(
                                hintText: buscaPlaceholder,
                                hintStyle: TextStyle(
                                  color: Colors.white.withValues(alpha: .55),
                                  fontSize: 14,
                                ),
                                prefixIcon: Container(
                                  width: 40,
                                  height: 40,
                                  margin: const EdgeInsets.fromLTRB(
                                    10,
                                    10,
                                    12,
                                    10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cor,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.search,
                                    size: 20,
                                    color: corIconeBusca,
                                  ),
                                ),
                                suffixIcon: buscaController == null
                                    ? null
                                    : ValueListenableBuilder<TextEditingValue>(
                                        valueListenable: buscaController!,
                                        builder: (context, valor, _) =>
                                            valor.text.isEmpty
                                            ? const SizedBox.shrink()
                                            : IconButton(
                                                tooltip: 'Limpar busca',
                                                onPressed: () {
                                                  buscaController!.clear();
                                                  onBuscaChanged?.call('');
                                                },
                                                icon: const Icon(
                                                  Icons.clear,
                                                  color: Color(0xFFA1A1AA),
                                                ),
                                              ),
                                      ),
                                filled: true,
                                fillColor: const Color(0xFF0A0A0C),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(999),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(999),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(999),
                                  borderSide: BorderSide(
                                    color: cor,
                                    width: 1.6,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            buscaSubtitulo,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.white.withValues(alpha: .5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              key: Key('$chave-painel-padrao-aulas'),
              height: altura,
              width: double.infinity,
              decoration: BoxDecoration(
                color: shadeVacatio(cor, -.82),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(DesignVacatioTokens.raioPainel),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x99000000),
                    blurRadius: 24,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  const MarcaBarraFlutuanteEstudos.buscaOuPainelImagem(),
                  if (semCapa)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              shadeVacatio(cor, -.68),
                              shadeVacatio(cor, -.86),
                              const Color(0xFF101613),
                            ],
                            stops: const [0, .55, 1],
                          ),
                        ),
                      ),
                    ),
                  if (semCapa)
                    Positioned(
                      right: -34,
                      top: -54,
                      child: Container(
                        width: 190,
                        height: 190,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: cor.withValues(alpha: .28),
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                  if (semCapa)
                    Positioned(
                      right: 18,
                      top: 34 + insetTopo,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: cor.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: cor.withValues(alpha: .45),
                          ),
                        ),
                        child: Text(
                          'Pílulas em áudio',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: corClara,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  if (!semCapa)
                    Positioned.fill(
                    child: ZoomEntradaCapa(
                      alinhamento: desktop
                          ? const Alignment(0.35, -0.18)
                          : Alignment.centerRight,
                      child: Image.asset(
                        imagem,
                        key: Key('$chave-capa'),
                        fit: BoxFit.cover,
                        alignment: desktop
                            ? const Alignment(0.35, -0.18)
                            : Alignment.centerRight,
                        filterQuality: FilterQuality.medium,
                        gaplessPlayback: true,
                        errorBuilder: (_, __, ___) => DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [
                                cor,
                                shadeVacatio(cor, -.45),
                                shadeVacatio(cor, -.82),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: altura * .52,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0x00000000),
                            cor.withValues(alpha: .18),
                            cor.withValues(alpha: .40),
                            shadeVacatio(cor, -.82).withValues(alpha: .90),
                          ],
                          stops: const [0, .38, .72, 1],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: BrilhoAmbiente(
                      corDestaque: cor,
                      veuLeitura: true,
                      protegerTituloEsquerda: true,
                    ),
                  ),
                  const Positioned.fill(
                    child: BrilhoDiscretoVacatio(
                      duracao: Duration(milliseconds: 3200),
                      alfa: .10,
                      repetir: false,
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: OndaPainelVacatio(
                      key: Key('$chave-painel-onda'),
                      cor: cor,
                      corClara: corClara,
                    ),
                  ),
                  Positioned(
                    // Margem de seguranca do voltar, ordem de Wesley em
                    // 2026-12-24: 16 da esquerda e 16 abaixo da barra de
                    // notificacao, nunca rente.
                    left: desktop ? 24 : 16,
                    top: 16 + insetTopo,
                    child: BotaoVoltarEstudos(
                      key: Key('$chave-voltar'),
                      onPressed: onVoltar ?? () => voltarEstudos(context),
                    ),
                  ),
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        desktop ? 32 : 16,
                        12 + insetTopo,
                        desktop ? 32 : 16,
                        24,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            tituloPrimeiraLinha,
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: desktop ? 32 : 28,
                              fontWeight: FontWeight.w400,
                              height: 1.02,
                              color: Colors.white,
                              shadows: const [
                                Shadow(
                                  color: Color(0xF2000000),
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            tituloSegundaLinha,
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontStyle: FontStyle.italic,
                              fontSize: desktop ? 34 : 30,
                              fontWeight: FontWeight.w400,
                              height: 1.02,
                              color: corClara,
                              shadows: const [
                                Shadow(
                                  color: Color(0xB3000000),
                                  blurRadius: 14,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            descricao,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontStyle: FontStyle.italic,
                              fontSize: 12.5,
                              height: 1.3,
                              color: Color(0xE6FFFFFF),
                              shadows: [
                                Shadow(
                                  color: Color(0xCC000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (acoes.isNotEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: desktop ? 32 : 16),
            child: Row(
              children: [
                for (final acao in acoes)
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        key: Key('$chave-atalho-${acao.$2.toLowerCase()}'),
                        onTap: acao.$3,
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 4,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                acao.$1,
                                size: 28,
                                color: acao.$4 ? corClara : cor,
                              ),
                              const SizedBox(height: 8),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  acao.$2,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                    color: acao.$4
                                        ? Colors.white
                                        : const Color(0xE6FFFFFF),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Padrao unico das telas de audio, ordem de Wesley em
/// 2026-12-24 a partir das Pilulas: capa e busca do
/// PainelAprendaAudioEstudos, atalhos Em Alta, Favoritos,
/// Recentes e Desempenho nesta ordem, codigos principais em
/// blocos de sigla, titulos ou capitulos em cards horizontais,
/// progresso da lista aberta, filtros Todos, Concluidos e
/// Favoritos, item com play ou relogio, Ouvir ou EM BREVE,
/// favorito no fim e esqueleto imediato carregando. Lei Seca,
/// Pilulas, Sumulas, Audiobooks, Audioaulas, Questoes
/// Comentadas, Resumos e Biblioteca usam estes componentes,
/// mudando so conteudo, cor, contagem e destino do toque.
List<(IconData, String, VoidCallback?, bool)> acoesPadraoAudioEstudos({
  required VoidCallback? onEmAlta,
  required VoidCallback? onFavoritos,
  required VoidCallback? onRecentes,
  required VoidCallback? onDesempenho,
}) => [
  (Icons.local_fire_department_outlined, 'Em Alta', onEmAlta, false),
  (Icons.favorite_border, 'Favoritos', onFavoritos, false),
  (Icons.history, 'Recentes', onRecentes, false),
  (Icons.bar_chart_outlined, 'Desempenho', onDesempenho, false),
];

class TituloSecaoAudioEstudos extends StatelessWidget {
  const TituloSecaoAudioEstudos({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.icone = Icons.menu_book,
    required this.cor,
  });
  final String titulo;
  final String? subtitulo;
  final IconData icone;
  final Color cor;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icone, size: 20, color: cor),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (subtitulo != null && subtitulo!.isNotEmpty)
              Text(
                subtitulo!,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .55),
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class ItemCodigoAudioEstudos {
  const ItemCodigoAudioEstudos({
    required this.sigla,
    required this.rotulo,
    required this.cor,
    required this.onTap,
    this.destaquePlay = false,
    this.chave,
  });
  final String sigla;
  final String rotulo;
  final Color cor;
  final VoidCallback onTap;
  final bool destaquePlay;
  final Key? chave;
}

/// Grade de codigos principais das Pilulas: bloco de sigla
/// colorido, nome curto embaixo, quatro no celular e oito na
/// tela larga, sem contorno no card.
class GradeCodigosAudioEstudos extends StatelessWidget {
  const GradeCodigosAudioEstudos({super.key, required this.itens});
  final List<ItemCodigoAudioEstudos> itens;

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final colunas = largura >= 1024 ? 8 : (largura >= 640 ? 6 : 4);
    return LayoutBuilder(
      builder: (context, constraints) {
        final celula = (constraints.maxWidth - 12 * (colunas - 1)) / colunas;
        final bloco = math.min(celula, 74.0);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: itens.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: colunas,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: bloco * 1.04 + 36,
          ),
          itemBuilder: (context, i) {
            final item = itens[i];
            return InkWell(
              key: item.chave,
              borderRadius: BorderRadius.circular(16),
              onTap: item.onTap,
              child: Column(
                children: [
                  Container(
                    width: bloco,
                    height: bloco * 1.04,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [item.cor, shadeVacatio(item.cor, -.28)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black45,
                          blurRadius: 14,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: bloco * .52,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: .2),
                                  Colors.transparent,
                                ],
                              ),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(16),
                              ),
                            ),
                          ),
                        ),
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.sigla,
                                maxLines: 1,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -.3,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black54,
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (item.destaquePlay)
                          Positioned(
                            right: 6,
                            bottom: 6,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.play_arrow,
                                size: 13,
                                color: Color(0xFF171717),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 30,
                    child: Text(
                      item.rotulo,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .8),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class ItemTituloAudioEstudos {
  const ItemTituloAudioEstudos({
    required this.nome,
    required this.faixa,
    required this.ativo,
    required this.onTap,
    this.chave,
  });
  final String nome;
  final String faixa;
  final bool ativo;
  final VoidCallback onTap;
  final Key? chave;
}

/// Titulos ou capitulos das Pilulas, regra 633: card
/// horizontal de 140 so com Titulo I, Titulo II dentro e a
/// faixa de artigos pequena. O nome do titulo fica fora do
/// card, na linha da lista aberta, por conta do tamanho.
/// O carrossel sangra ate as bordas ao rolar, tipo
/// infinito, mas o primeiro card segue a linha da margem
/// lateral esquerda da tela, regra 634, ordem de Wesley em
/// 2026-12-25 as 17:50 com print.
class TitulosCapitulosAudioEstudos extends StatelessWidget {
  const TitulosCapitulosAudioEstudos({
    super.key,
    required this.itens,
    required this.cor,
    this.margemEsquerda = 0,
    this.margemDireita = 0,
    this.brilhoAtivo = false,
  });
  final List<ItemTituloAudioEstudos> itens;
  final Color cor;
  final double margemEsquerda;
  final double margemDireita;

  /// Regra 636: animacao da cor subindo com elementos dentro
  /// do card selecionado, no lugar do painel de cima.
  final bool brilhoAtivo;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final largura = constraints.maxWidth.isFinite
          ? constraints.maxWidth + margemEsquerda + margemDireita
          : constraints.maxWidth;
      return SizedBox(
        height: 76,
        child: OverflowBox(
          alignment: Alignment.centerLeft,
          minWidth: 0,
          maxWidth: largura,
          child: Transform.translate(
            offset: Offset(-margemEsquerda, 0),
            child: SizedBox(
              width: largura,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                cacheExtent: 180,
                padding: EdgeInsets.only(
                  left: margemEsquerda,
                  right: margemDireita,
                ),
                itemCount: itens.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final item = itens[i];
                  return SizedBox(
                    width: 140,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: item.chave,
                        borderRadius: BorderRadius.circular(16),
                        onTap: item.onTap,
                        child: Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            gradient: item.ativo
                                ? LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      corFundoBrancoEstudos(cor),
                                      shadeVacatio(
                                        corFundoBrancoEstudos(cor),
                                        -.28,
                                      ),
                                    ],
                                  )
                                : null,
                            color: item.ativo
                                ? null
                                : Colors.white.withValues(
                                    alpha: i.isEven ? .055 : .02,
                                  ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Stack(
                            children: [
                              if (brilhoAtivo && item.ativo)
                                Positioned.fill(
                                  child: BrilhoAmbiente(
                                    corDestaque: cor,
                                    compacto: true,
                                    alturaMaximaIcones: 56,
                                  ),
                                ),
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.nome,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                                    Text(
                                      item.faixa,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: .7,
                                        ),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Progresso da lista aberta das Pilulas, com percentual e
/// botao opcional de estrutura da lei, livro ou categoria.
class ProgressoListaAudioEstudos extends StatelessWidget {
  const ProgressoListaAudioEstudos({
    super.key,
    required this.texto,
    required this.fracao,
    required this.cor,
    this.percentual,
    this.rotuloEstrutura,
    this.onEstrutura,
    this.chaveEstrutura,
    this.rotuloMetas,
    this.onMetas,
    this.chaveMetas,
    this.chaveBarra,
    this.segmentos = const [],
  });
  final String texto;
  final double fracao;
  final Color cor;
  final int? percentual;
  final String? rotuloEstrutura;
  final VoidCallback? onEstrutura;
  final Key? chaveEstrutura;

  /// Botao Ver metas amarelo com setinha, regra 634,
  /// abre a tela toda de metas da pessoa na lei.
  final String? rotuloMetas;
  final VoidCallback? onMetas;
  final Key? chaveMetas;
  final Key? chaveBarra;

  /// Grafico por item, regra 632: uma barrinha por pilula com
  /// a fracao ouvida dela. Vazio mantem a barra unica.
  final List<double> segmentos;

  @override
  Widget build(BuildContext context) {
    final valor = fracao.clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  texto,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              if (percentual != null)
                Text(
                  '$percentual%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
          if ((rotuloMetas != null && onMetas != null) ||
              (rotuloEstrutura != null && onEstrutura != null))
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Botoes encolhem em tela estreita, sem overflow.
                // Ver metas com setinha, regra 634: botao
                // cheio na cor da lei, Constituicao verde e
                // Administrativo amarelo, fundo escurecido
                // para o texto branco ler bem e seta para a
                // direita depois do rotulo.
                if (rotuloMetas != null && onMetas != null)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: FilledButton(
                        key: chaveMetas,
                        onPressed: onMetas,
                        style: FilledButton.styleFrom(
                          backgroundColor: corFundoBrancoEstudos(cor),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(rotuloMetas!),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (rotuloEstrutura != null && onEstrutura != null)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: TextButton.icon(
                        key: chaveEstrutura,
                        onPressed: onEstrutura,
                        icon: const Icon(Icons.list_alt_outlined, size: 18),
                        label: Text(rotuloEstrutura!),
                        style: TextButton.styleFrom(foregroundColor: cor),
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 8),
          if (segmentos.isEmpty)
            LinearProgressIndicator(
              key: chaveBarra,
              value: valor,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: .12),
              valueColor: AlwaysStoppedAnimation(cor),
              borderRadius: BorderRadius.circular(999),
            )
          else
            Row(
              key: chaveBarra,
              children: [
                for (var i = 0; i < segmentos.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: segmentos[i].clamp(0.0, 1.0),
                      minHeight: 7,
                      backgroundColor: Colors.white.withValues(alpha: .12),
                      valueColor: AlwaysStoppedAnimation(cor),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

/// Busca da lista aberta, mesmo campo preto sem contorno das
/// Pilulas, com limpar aparecendo so quando ha texto.
class BuscaListaAudioEstudos extends StatelessWidget {
  const BuscaListaAudioEstudos({
    super.key,
    required this.controller,
    required this.dica,
    required this.cor,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.chaveCampo,
    this.chaveLimpar,
  });
  final TextEditingController controller;
  final String dica;
  final Color cor;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final Key? chaveCampo;
  final Key? chaveLimpar;

  @override
  Widget build(BuildContext context) => TextField(
    key: chaveCampo,
    controller: controller,
    focusNode: focusNode,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    autofocus: autofocus,
    textInputAction: TextInputAction.search,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(
      hintText: dica,
      hintStyle: TextStyle(color: Colors.white.withValues(alpha: .55)),
      prefixIcon: Icon(Icons.search, color: cor),
      suffixIcon: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, valor, _) => valor.text.isEmpty
            ? const SizedBox.shrink()
            : IconButton(
                key: chaveLimpar,
                tooltip: 'Limpar busca',
                icon: Icon(
                  Icons.close,
                  color: Colors.white.withValues(alpha: .7),
                ),
                onPressed: () {
                  controller.clear();
                  onChanged?.call('');
                },
              ),
      ),
      filled: true,
      fillColor: const Color(0xFF2E3036),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: cor, width: 1.4),
      ),
    ),
  );
}

/// Filtros da lista aberta: Todos, Concluidos e Favoritos,
/// ativo na cor da funcao e sem contorno no inativo.
class FiltrosListaAudioEstudos extends StatelessWidget {
  const FiltrosListaAudioEstudos({
    super.key,
    required this.selecionado,
    required this.cor,
    required this.onSelecionar,
    this.rotulos = const [
      ('todos', 'Todos'),
      ('concluidos', 'Concluídos'),
      ('favoritos', 'Favoritos'),
    ],
    this.chavePrefixo,
  });
  final String selecionado;
  final Color cor;
  final ValueChanged<String> onSelecionar;
  final List<(String, String)> rotulos;
  final String? chavePrefixo;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < rotulos.length; i++) ...[
        Expanded(
          child: ChoiceChip(
            key: chavePrefixo == null
                ? null
                : Key('$chavePrefixo-${rotulos[i].$1}'),
            label: Center(child: Text(rotulos[i].$2)),
            selected: selecionado == rotulos[i].$1,
            selectedColor: cor,
            backgroundColor: const Color(0xFF2E3036),
            side: BorderSide.none,
            showCheckmark: false,
            labelStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w400,
            ),
            onSelected: (_) => onSelecionar(rotulos[i].$1),
          ),
        ),
        if (i != rotulos.length - 1) const SizedBox(width: 8),
      ],
    ],
  );
}

/// Item da lista aberta das Pilulas: circulo play na cor ou
/// relogio no em breve, titulo, subtitulo, progresso fino,
/// Ouvir ou EM BREVE e favorito opcional no fim, sem contorno.
class ItemListaAudioEstudos extends StatelessWidget {
  const ItemListaAudioEstudos({
    super.key,
    required this.titulo,
    required this.cor,
    this.subtitulo = '',
    this.disponivel = true,
    this.concluido = false,
    this.progresso,
    this.onTap,
    this.favorito,
    this.onFavorito,
    this.rotuloAcao,
    this.icone,
    this.trailing,
    this.chaveItem,
    this.chaveFavorito,
    this.alturaMinima = 56,
  });
  final String titulo;
  final String subtitulo;
  final Color cor;
  final bool disponivel;
  final bool concluido;
  final double? progresso;
  final VoidCallback? onTap;
  final bool? favorito;
  final VoidCallback? onFavorito;
  final String? rotuloAcao;
  final IconData? icone;
  final Widget? trailing;
  final Key? chaveItem;
  final Key? chaveFavorito;

  /// Altura minima da linha, regra 632: Pilulas usa 64, um
  /// pouquinho maior, sem exagerar.
  final double alturaMinima;

  @override
  Widget build(BuildContext context) {
    final corCirculo = concluido
        ? corFundoBrancoEstudos(const Color(0xFF22C55E))
        : disponivel
        ? corFundoBrancoEstudos(cor)
        : const Color(0xFF26262B);
    return Container(
      constraints: BoxConstraints(minHeight: alturaMinima),
      decoration: BoxDecoration(
        color: disponivel
            ? Colors.white.withValues(alpha: .07)
            : Colors.white.withValues(alpha: .035),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: chaveItem,
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10 + (alturaMinima - 56) / 2,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: corCirculo,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icone ??
                            (concluido
                                ? Icons.check_rounded
                                : disponivel
                                ? Icons.play_arrow
                                : Icons.schedule),
                        size: 18,
                        color: disponivel || concluido
                            ? Colors.white
                            : Colors.white.withValues(alpha: .55),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          if (subtitulo.isNotEmpty)
                            Text(
                              subtitulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .55),
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          if (progresso != null && progresso! > 0) ...[
                            const SizedBox(height: 6),
                            LinearProgressIndicator(
                              value: progresso!.clamp(0.0, 1.0),
                              minHeight: 4,
                              backgroundColor: Colors.white.withValues(
                                alpha: .12,
                              ),
                              valueColor: AlwaysStoppedAnimation(cor),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (trailing != null)
                      trailing!
                    else if (disponivel)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            rotuloAcao ?? 'Ouvir',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            size: 16,
                            color: Colors.white,
                          ),
                        ],
                      )
                    else
                      Text(
                        rotuloAcao ?? 'EM BREVE',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .45),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: .6,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (favorito != null)
            IconButton(
              key: chaveFavorito,
              tooltip: favorito!
                  ? 'Remover dos favoritos'
                  : 'Adicionar aos favoritos',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: onFavorito,
              icon: Icon(
                favorito! ? Icons.favorite : Icons.favorite_border,
                size: 20,
                color: favorito!
                    ? const Color(0xFFF43F5E)
                    : Colors.white.withValues(alpha: .8),
              ),
            ),
        ],
      ),
    );
  }
}

/// Esqueleto imediato da lista carregando, oito linhas no
/// mesmo desenho do item, sem spinner sozinho no vazio.
class EsqueletoListaAudioEstudos extends StatelessWidget {
  const EsqueletoListaAudioEstudos({super.key, this.linhas = 8});
  final int linhas;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < linhas; i++) ...[
        Container(
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0xFF2E3036),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const SizedBox(width: 14),
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Color(0xFF3A3D45),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FractionallySizedBox(
                      widthFactor: i.isEven ? .62 : .45,
                      child: Container(
                        height: 12,
                        decoration: BoxDecoration(
                          color: const Color(0xFF3A3D45),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    FractionallySizedBox(
                      widthFactor: .3,
                      child: Container(
                        height: 9,
                        decoration: BoxDecoration(
                          color: const Color(0xFF34373E),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    ],
  );
}

/// Padrao unico de busca das cinco abas do rodape, ordem de Mason
/// em 2026-12-19 a partir do print das Aulas Interativas: titulo
/// leve acima da barra, mesmo tamanho, fundo preto como sempre
/// foi (correcao de Mason em 2026-12-19: nao era para mudar o
/// fundo da barra de pesquisar para branco), bordas,
/// bloco com brilho prata e cantos de 32 em Inicio, Vade Mecum,
/// Aulas, Biblioteca e Tutoriais. So o circulo muda de cor com a
/// capa de cada area. Tocavel abre a busca da area; com controller
/// vira campo editavel no mesmo desenho, sem uma segunda barra.
class BuscaVacatio extends StatelessWidget {
  const BuscaVacatio({
    super.key,
    this.onTap,
    this.titulo = 'Tudo do Direito, em segundos',
    this.placeholder = 'Digite lei, artigo ou tema...',
    this.subtitulo = 'Busque rapidamente por número do artigo, sigla do código ou palavra-chave',
    this.corDestaque = corPrincipalVacatio,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.chaveCampo,
    this.acoesLinhaDesktop,
  });
  final VoidCallback? onTap;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final Key? chaveCampo;
  final String titulo;
  final String placeholder;
  final String subtitulo;
  final Color corDestaque;
  // Regra 629: acoes a direita na mesma linha da busca desktop.
  final Widget? acoesLinhaDesktop;
  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    // Desktop igual IndexDesktop: texto a esquerda, busca a direita
    // max 520 com Ctrl + K, bloco grafite sem canto arredondado.
    // Mobile: titulo centralizado e busca embaixo, como o app.
    final corIcone = corDestaque.computeLuminance() > .45
        ? const Color(0xFF1C1603)
        : Colors.white;
    final circulo = Container(
      key: const Key('busca-vacatio-circulo'),
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: corDestaque, shape: BoxShape.circle),
      child: Icon(Icons.search, size: 20, color: corIcone),
    );
    final editavel = controller != null || onChanged != null;
    final campo = editavel
        ? ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: DesignVacatioTokens.alturaBusca,
            ),
            child: TextField(
              key: chaveCampo,
              textInputAction: TextInputAction.search,
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              cursorColor: corDestaque,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: placeholder,
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: .55),
                  fontSize: 14,
                ),
                prefixIcon: Container(
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.fromLTRB(10, 10, 12, 10),
                  child: circulo,
                ),
                suffixIcon: controller == null
                    ? null
                    : ValueListenableBuilder<TextEditingValue>(
                        valueListenable: controller!,
                        builder: (context, valor, _) => valor.text.isEmpty
                            ? const SizedBox.shrink()
                            : IconButton(
                                tooltip: 'Limpar busca',
                                onPressed: () {
                                  controller!.clear();
                                  onChanged?.call('');
                                },
                                icon: const Icon(
                                  Icons.clear,
                                  color: Color(0xFFA1A1AA),
                                ),
                              ),
                      ),
                filled: true,
                fillColor: const Color(0xFF0A0A0C),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(
                    color: corDestaque.withValues(alpha: .35),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(
                    color: corDestaque.withValues(alpha: .35),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: corDestaque, width: 1.6),
                ),
              ),
            ),
          )
        : Semantics(
            label: 'Buscar. $placeholder',
            button: true,
            enabled: onTap != null,
            onTap: onTap,
            child: ExcludeSemantics(
              child: Material(
                color: const Color(0xFF0A0A0C),
                borderRadius: BorderRadius.circular(999),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: onTap,
                  hoverColor: Colors.white.withValues(alpha: .04),
                  focusColor: Colors.white.withValues(alpha: .07),
                  splashColor: corDestaque.withValues(alpha: .18),
                  highlightColor: Colors.white.withValues(alpha: .04),
                  child: Container(
                    key: const Key('busca-vacatio-pilula-preta'),
                    constraints: const BoxConstraints(
                      minHeight: DesignVacatioTokens.alturaBusca,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A0A0C),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: corDestaque.withValues(alpha: .35),
                      ),
                    ),
                    child: Row(
                      children: [
                        circulo,
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            placeholder,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: .55),
                            ),
                          ),
                        ),
                        if (desktop)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .08),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .12),
                              ),
                            ),
                            child: Text(
                              'Ctrl + K',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: .55),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B1B1F), Color(0xFF242429)],
        ),
        borderRadius: desktop
            ? BorderRadius.zero
            : const BorderRadius.vertical(
                bottom: Radius.circular(DesignVacatioTokens.raioPainel),
              ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Tem o que pesquisar: libera a barra flutuante de
          // voltar e pesquisar ao rolar, regra de Mason.
          const MarcaBarraFlutuanteEstudos.buscaOuPainelImagem(),
          // Compacto sem icones subindo: na faixa da busca os
          // icones prateados passavam por cima do subtitulo e
          // do titulo, print de Wesley em 2026-12-23. Fica so
          // o brilho de horizonte e as brasas, texto legivel.
          const Positioned.fill(
            child: RepaintBoundary(
              child: BrilhoAmbiente(prata: true, compacto: true),
            ),
          ),
          Padding(
            padding: desktop
                ? const EdgeInsets.fromLTRB(32, 20, 32, 20)
                : const EdgeInsets.fromLTRB(16, 48, 16, 20),
            child: desktop && acoesLinhaDesktop != null
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              titulo,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: Colors.white.withValues(alpha: .95),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitulo,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.white.withValues(alpha: .5),
                              ),
                            ),
                            const SizedBox(height: 10),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 520),
                              child: campo,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      SizedBox(width: 380, child: acoesLinhaDesktop),
                    ],
                  )
                : desktop
                ? Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              titulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: Colors.white.withValues(alpha: .95),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.white.withValues(alpha: .5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Flexible(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: campo,
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Text(
                        titulo,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w300,
                          letterSpacing: .5,
                          color: Colors.white.withValues(alpha: .95),
                        ),
                      ),
                      const SizedBox(height: 10),
                      campo,
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

const corPrincipalEstudos = Color(0xFFE61942);
