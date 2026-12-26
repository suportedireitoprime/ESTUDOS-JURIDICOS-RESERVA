// flutter_motion_studio 0.5.0 em escala, fatia navegacao,
// ordem de Wesley em 2026-12-26. Este arquivo e o unico
// importador do pacote nesta fatia: navigation, loading,
// feedback, advanced uteis sem shader pesado e core. So telas
// deferred importam este arquivo, para o pacote nao pesar a
// abertura. Nomes e parametros em portugues, tipos proprios
// convertidos aqui dentro, sem vazar tipo do pacote para as
// telas. Sem rota do pacote e sem trocar transicao de pagina:
// a pagina do Estudos segue solida deslizando, sem fade.
// ArcHero, ContainerMorph e SharedAxisTransition ficam fora
// porque mexem na transicao entre paginas. ShaderCanvas e
// ShaderEffect ficam fora por serem shader.
import 'dart:math' as math;

import 'package:flutter_motion_studio/flutter_motion_studio.dart';
import 'package:material_ui/material_ui.dart';

// ----------------------------------------------------------------
// Tipos proprios em portugues, convertidos para os do pacote.
// ----------------------------------------------------------------

/// Destino da doca flutuante, DockItem do pacote.
class ItemDocaMotion {
  const ItemDocaMotion({
    required this.icone,
    required this.rotulo,
    required this.cor,
  });
  final IconData icone;
  final String rotulo;
  final Color cor;
}

/// Destino da barra morfante, MorphingBarItem do pacote.
class ItemBarraMorfanteMotion {
  const ItemBarraMorfanteMotion({
    required this.icone,
    required this.rotulo,
    this.iconeSelecionado,
  });
  final IconData icone;
  final String rotulo;
  final IconData? iconeSelecionado;
}

/// Acao do menu radial, RadialAction do pacote.
class AcaoRadialMotion {
  const AcaoRadialMotion({
    required this.icone,
    required this.rotulo,
    required this.aoTocar,
    this.cor,
  });
  final IconData icone;
  final String rotulo;
  final VoidCallback aoTocar;
  final Color? cor;
}

/// Camada do cartao inclinado, ParallaxLayer do pacote.
class CamadaParallaxMotion {
  const CamadaParallaxMotion({required this.filho, this.profundidade = 0});
  final Widget filho;
  final double profundidade;
}

/// Efeito das paginas, PageEffect do pacote.
enum EfeitoPaginaMotion { cubo, profundidade, carrossel }

/// Forma do morfismo, MorphShape do pacote.
enum FormaGeometricaMotion {
  circulo,
  quadradoArredondado,
  flor,
  estrela,
  triangulo,
  trevo,
  hexagono,
  explosao,
}

/// Estilo do texto revelado, TextRevealStyle do pacote.
enum EstiloTextoReveladoMotion { subida, foco, dobradica }

/// Controle do confete, ConfettiController do pacote.
/// Quem cria descarta, igual a qualquer controlador.
typedef ControleConfeteMotion = ConfettiController;

/// Curva de mola, SpringCurve do pacote.
typedef CurvaMolaMotion = SpringCurve;

/// Molas prontas do pacote, MotionSprings.
abstract final class MolasMotion {
  static final SpringDescription suave = MotionSprings.smooth;
  static final SpringDescription rapida = MotionSprings.snappy;
  static final SpringDescription saltitante = MotionSprings.bouncy;
  static final SpringDescription elastica = MotionSprings.elastic;
}

/// Curvas prontas do pacote, MotionCurves.
abstract final class CurvasMotion {
  static const Curve entrada = MotionCurves.enter;
  static const Curve saida = MotionCurves.exit;
  static const Curve movimento = MotionCurves.move;
  static const Curve mola = MotionCurves.spring;
}

/// Leitura do movimento reduzido do aparelho, Motion do pacote.
abstract final class MovimentoMotion {
  static bool reduzido(BuildContext context) => Motion.reduced(context);
  static Duration duracao(BuildContext context, Duration duracao) =>
      Motion.duration(context, duracao);
}

PageEffect _efeitoPagina(EfeitoPaginaMotion efeito) => switch (efeito) {
      EfeitoPaginaMotion.cubo => PageEffect.cube,
      EfeitoPaginaMotion.profundidade => PageEffect.depth,
      EfeitoPaginaMotion.carrossel => PageEffect.carousel,
    };

MorphShape _forma(FormaGeometricaMotion forma) => switch (forma) {
      FormaGeometricaMotion.circulo => MorphShape.circle,
      FormaGeometricaMotion.quadradoArredondado => MorphShape.squircle,
      FormaGeometricaMotion.flor => MorphShape.flower,
      FormaGeometricaMotion.estrela => MorphShape.star,
      FormaGeometricaMotion.triangulo => MorphShape.triangle,
      FormaGeometricaMotion.trevo => MorphShape.clover,
      FormaGeometricaMotion.hexagono => MorphShape.hexagon,
      FormaGeometricaMotion.explosao => MorphShape.burst,
    };

TextRevealStyle _estiloTexto(EstiloTextoReveladoMotion estilo) =>
    switch (estilo) {
      EstiloTextoReveladoMotion.subida => TextRevealStyle.rise,
      EstiloTextoReveladoMotion.foco => TextRevealStyle.focus,
      EstiloTextoReveladoMotion.dobradica => TextRevealStyle.hinge,
    };

// ----------------------------------------------------------------
// Core: escopo, molas e tamanho.
// ----------------------------------------------------------------

/// Escopo de movimento do pacote, MotionScope. Pausa, acelera
/// ou reduz tudo que esta dentro, sem controlador por item.
class EscopoMovimentoMotion extends StatelessWidget {
  const EscopoMovimentoMotion({
    super.key,
    this.pausado = false,
    this.velocidade = 1,
    this.atraso = Duration.zero,
    this.reduzirMovimento = false,
    required this.filho,
  });
  final bool pausado;
  final double velocidade;
  final Duration atraso;
  final bool reduzirMovimento;
  final Widget filho;
  @override
  Widget build(BuildContext context) => MotionScope(
        paused: pausado,
        speed: velocidade,
        delay: atraso,
        reduceMotion: reduzirMovimento,
        child: filho,
      );
}

/// Numero animado por mola de verdade, SpringBuilder do pacote.
class MolaNumeroMotion extends StatelessWidget {
  const MolaNumeroMotion({
    super.key,
    required this.valor,
    required this.construir,
    this.de,
    this.mola,
    this.filho,
    this.aoAssentar,
  });
  final double valor;
  final ValueWidgetBuilder<double> construir;
  final double? de;
  final SpringDescription? mola;
  final Widget? filho;
  final VoidCallback? aoAssentar;
  @override
  Widget build(BuildContext context) => SpringBuilder(
        value: valor,
        builder: construir,
        from: de,
        spring: mola,
        child: filho,
        onSettled: aoAssentar,
      );
}

/// Deslocamento animado por mola, SpringOffsetBuilder do pacote.
class MolaDeslocamentoMotion extends StatelessWidget {
  const MolaDeslocamentoMotion({
    super.key,
    required this.valor,
    required this.construir,
    this.mola,
    this.filho,
  });
  final Offset valor;
  final Widget Function(BuildContext, Offset, Widget?) construir;
  final SpringDescription? mola;
  final Widget? filho;
  @override
  Widget build(BuildContext context) => SpringOffsetBuilder(
        value: valor,
        builder: construir,
        spring: mola,
        child: filho,
      );
}

/// Tamanho animado do pacote, MotionSize. Aceita duracao zero,
/// que o AnimatedSize do Flutter recusa.
class TamanhoMovimentoMotion extends StatelessWidget {
  const TamanhoMovimentoMotion({
    super.key,
    required this.duracao,
    required this.filho,
    this.curva = Curves.linear,
    this.alinhamento = Alignment.center,
    this.recorte = Clip.hardEdge,
  });
  final Duration duracao;
  final Widget? filho;
  final Curve curva;
  final AlignmentGeometry alinhamento;
  final Clip recorte;
  @override
  Widget build(BuildContext context) => MotionSize(
        duration: duracao,
        curve: curva,
        alignment: alinhamento,
        clipBehavior: recorte,
        child: filho,
      );
}

/// Lista de numeros animados juntos, ValuesBuilder do pacote.
class ValoresAnimadosMotion extends StatelessWidget {
  const ValoresAnimadosMotion({
    super.key,
    required this.valores,
    required this.construir,
    this.duracao = const Duration(milliseconds: 700),
    this.curva = MotionCurves.move,
    this.escalonamento = 0,
    this.deZero = false,
  });
  final List<double> valores;
  final Widget Function(BuildContext, List<double>) construir;
  final Duration duracao;
  final Curve curva;
  final double escalonamento;
  final bool deZero;
  @override
  Widget build(BuildContext context) => ValuesBuilder(
        values: valores,
        builder: construir,
        duration: duracao,
        curve: curva,
        stagger: escalonamento,
        fromZero: deZero,
      );
}

// ----------------------------------------------------------------
// Loading: progresso, carregando, atualizar e esqueleto.
// ----------------------------------------------------------------

/// Barra de progresso com fluxo, FlowProgressBar do pacote.
/// Valor de 0 a 1, preso nas pontas para nunca passar.
class BarraFluxoMotion extends StatelessWidget {
  const BarraFluxoMotion({
    super.key,
    required this.valor,
    this.altura = 14,
    this.cor,
    this.corCompleta = const Color(0xFF1C9A62),
    this.corTrilha,
    this.mostrarRotulo = true,
    this.duracao = const Duration(milliseconds: 700),
    this.curva = MotionCurves.move,
    this.periodoFluxo = const Duration(milliseconds: 1100),
    this.rotuloSemantico = 'Progresso',
  });
  final double valor;
  final double altura;
  final Color? cor;
  final Color corCompleta;
  final Color? corTrilha;
  final bool mostrarRotulo;
  final Duration duracao;
  final Curve curva;
  final Duration periodoFluxo;
  final String rotuloSemantico;
  @override
  Widget build(BuildContext context) => FlowProgressBar(
        value: valor.clamp(0.0, 1.0).toDouble(),
        height: altura,
        color: cor,
        completeColor: corCompleta,
        trackColor: corTrilha,
        showLabel: mostrarRotulo,
        duration: duracao,
        curve: curva,
        flowPeriod: periodoFluxo,
        semanticLabel: rotuloSemantico,
      );
}

/// Carregando de gotas que se fundem, GooeyLoader do pacote.
class CarregandoGotasMotion extends StatelessWidget {
  const CarregandoGotasMotion({
    super.key,
    this.tamanho = 120,
    this.cor,
    this.gotas = 3,
    this.periodo = const Duration(milliseconds: 2400),
    this.viscosidade = 1,
    this.rotuloSemantico = 'Carregando',
  });
  final double tamanho;
  final Color? cor;
  final int gotas;
  final Duration periodo;
  final double viscosidade;
  final String rotuloSemantico;
  @override
  Widget build(BuildContext context) => GooeyLoader(
        size: tamanho,
        color: cor,
        drops: gotas,
        period: periodo,
        viscosity: viscosidade,
        semanticLabel: rotuloSemantico,
      );
}

/// Puxar para atualizar liquido, LiquidRefresh do pacote.
/// O filho precisa ser rolavel, igual ao RefreshIndicator.
class AtualizarLiquidoMotion extends StatelessWidget {
  const AtualizarLiquidoMotion({
    super.key,
    required this.aoAtualizar,
    required this.filho,
    this.distanciaDisparo = 96,
    this.alturaSegurada = 72,
    this.cor,
    this.corIndicador,
    this.rotuloSemantico = 'Atualizando',
  });
  final Future<void> Function() aoAtualizar;
  final Widget filho;
  final double distanciaDisparo;
  final double alturaSegurada;
  final Color? cor;
  final Color? corIndicador;
  final String rotuloSemantico;
  @override
  Widget build(BuildContext context) => LiquidRefresh(
        onRefresh: aoAtualizar,
        triggerDistance: distanciaDisparo,
        holdExtent: alturaSegurada,
        color: cor,
        indicatorColor: corIndicador,
        semanticLabel: rotuloSemantico,
        child: filho,
      );
}

/// Esqueleto com brilho, SkeletonShimmer do pacote. A troca
/// para o conteudo tem fade do proprio pacote, entao ligar so
/// onde o esqueleto ja nasce e sai pelo pai, sem trocar aqui.
class EsqueletoBrilhoMotion extends StatelessWidget {
  const EsqueletoBrilhoMotion({
    super.key,
    required this.carregando,
    required this.esqueleto,
    required this.filho,
    this.corBase,
    this.corBrilho,
    this.periodo = const Duration(milliseconds: 1500),
    this.angulo = 0.35,
    this.troca = const Duration(milliseconds: 480),
  });
  final bool carregando;
  final Widget esqueleto;
  final Widget filho;
  final Color? corBase;
  final Color? corBrilho;
  final Duration periodo;
  final double angulo;
  final Duration troca;
  @override
  Widget build(BuildContext context) => SkeletonShimmer(
        loading: carregando,
        skeleton: esqueleto,
        baseColor: corBase,
        highlightColor: corBrilho,
        period: periodo,
        angle: angulo,
        crossFade: troca,
        child: filho,
      );
}

/// Caixa do esqueleto, SkeletonBox do pacote.
class CaixaEsqueletoMotion extends StatelessWidget {
  const CaixaEsqueletoMotion({
    super.key,
    this.largura = double.infinity,
    this.altura = 14,
    this.raio = 7,
  });
  final double largura;
  final double altura;
  final double raio;
  @override
  Widget build(BuildContext context) =>
      SkeletonBox(width: largura, height: altura, radius: raio);

  /// Circulo do esqueleto, para avatar.
  static Widget circulo(double diametro, {Key? key}) =>
      SkeletonBox.circle(diametro, key: key);
}

/// Progresso em onda dentro de circulo, WaveProgress do pacote.
class ProgressoOndaMotion extends StatelessWidget {
  const ProgressoOndaMotion({
    super.key,
    required this.valor,
    this.tamanho = 180,
    this.cor,
    this.corFundo,
    this.estiloTexto,
    this.periodo = const Duration(milliseconds: 2200),
    this.duracaoNivel = const Duration(milliseconds: 1200),
    this.curva = MotionCurves.move,
    this.mostrarRotulo = true,
  });
  final double valor;
  final double tamanho;
  final Color? cor;
  final Color? corFundo;
  final TextStyle? estiloTexto;
  final Duration periodo;
  final Duration duracaoNivel;
  final Curve curva;
  final bool mostrarRotulo;
  @override
  Widget build(BuildContext context) => WaveProgress(
        value: valor.clamp(0.0, 1.0).toDouble(),
        size: tamanho,
        color: cor,
        backgroundColor: corFundo,
        textStyle: estiloTexto,
        period: periodo,
        levelDuration: duracaoNivel,
        curve: curva,
        showLabel: mostrarRotulo,
      );
}

// ----------------------------------------------------------------
// Feedback: conexao, avisos e envio.
// ----------------------------------------------------------------

/// Faixa de conexao, ConnectionStrip do pacote. Quem chama
/// guarda o estado online, o componente guarda a animacao.
class FaixaConexaoMotion extends StatelessWidget {
  const FaixaConexaoMotion({
    super.key,
    required this.online,
    this.rotuloOffline = 'Você está offline',
    this.rotuloOnline = 'Conexão de volta',
    this.altura = 48,
    this.corOffline = const Color(0xFF3A3F4B),
    this.corOnline = const Color(0xFF1F7A53),
    this.corTexto = Colors.white,
    this.permanencia = const Duration(milliseconds: 1500),
    this.aoEsconder,
  });
  final bool online;
  final String rotuloOffline;
  final String rotuloOnline;
  final double altura;
  final Color corOffline;
  final Color corOnline;
  final Color corTexto;
  final Duration permanencia;
  final VoidCallback? aoEsconder;
  @override
  Widget build(BuildContext context) => ConnectionStrip(
        online: online,
        offlineLabel: rotuloOffline,
        onlineLabel: rotuloOnline,
        height: altura,
        offlineColor: corOffline,
        onlineColor: corOnline,
        textColor: corTexto,
        linger: permanencia,
        onHidden: aoEsconder,
      );
}

/// Pilha de avisos que abre, NoticeStack do pacote.
class PilhaAvisosMotion extends StatelessWidget {
  const PilhaAvisosMotion({
    super.key,
    required this.avisos,
    required this.aberta,
    required this.aoMudarAberta,
    this.alturaItem = 72,
    this.espaco = 8,
    this.espiada = 9,
    this.visiveis = 3,
    this.raio = 18,
    this.cor,
    this.mola,
    this.rotuloSemantico = 'avisos',
  });
  final List<Widget> avisos;
  final bool aberta;
  final ValueChanged<bool> aoMudarAberta;
  final double alturaItem;
  final double espaco;
  final double espiada;
  final int visiveis;
  final double raio;
  final Color? cor;
  final SpringDescription? mola;
  final String rotuloSemantico;
  @override
  Widget build(BuildContext context) => NoticeStack(
        notices: avisos,
        open: aberta,
        onOpenChanged: aoMudarAberta,
        itemHeight: alturaItem,
        gap: espaco,
        peek: espiada,
        visible: visiveis,
        radius: raio,
        color: cor,
        spring: mola,
        semanticLabel: rotuloSemantico,
      );
}

/// Envio que vira aviao de papel, PlaneSend do pacote.
class EnvioAviaoMotion extends StatelessWidget {
  const EnvioAviaoMotion({
    super.key,
    required this.enviado,
    required this.filho,
    this.depois,
    this.tamanho = const Size(230, 170),
    this.corPapel = const Color(0xFFFFFDF6),
    this.voo = const Offset(210, -230),
    this.duracao = const Duration(milliseconds: 1700),
    this.aoSumir,
  });
  final bool enviado;
  final Widget filho;
  final Widget? depois;
  final Size tamanho;
  final Color corPapel;
  final Offset voo;
  final Duration duracao;
  final VoidCallback? aoSumir;
  @override
  Widget build(BuildContext context) => PlaneSend(
        sent: enviado,
        after: depois,
        size: tamanho,
        paperColor: corPapel,
        flight: voo,
        duration: duracao,
        onGone: aoSumir,
        child: filho,
      );
}

// ----------------------------------------------------------------
// Navigation: abas, barras, doca, paginas, gaveta e menu radial.
// Barra, doca e menu escondem o rotulo de quem nao esta
// selecionado, entao so ligar onde icone so ja basta.
// ----------------------------------------------------------------

/// Abas com indicador elastico, ElasticTabBar do pacote.
/// Precisa de TabController de verdade, igual a TabBar.
class AbasElasticasMotion extends StatelessWidget {
  const AbasElasticasMotion({
    super.key,
    required this.controlador,
    required this.abas,
    this.altura = 48,
    this.alturaIndicador = 4,
    this.corIndicador,
    this.corSelecionada,
    this.corNaoSelecionada,
    this.tensao = 0.55,
    this.tamanhoFonte = 15.5,
  });
  final TabController controlador;
  final List<String> abas;
  final double altura;
  final double alturaIndicador;
  final Color? corIndicador;
  final Color? corSelecionada;
  final Color? corNaoSelecionada;
  final double tensao;
  final double tamanhoFonte;
  @override
  Widget build(BuildContext context) => ElasticTabBar(
        controller: controlador,
        tabs: abas,
        height: altura,
        indicatorHeight: alturaIndicador,
        indicatorColor: corIndicador,
        selectedColor: corSelecionada,
        unselectedColor: corNaoSelecionada,
        tension: tensao,
        fontSize: tamanhoFonte,
      );
}

/// Doca flutuante que incha sob o dedo, FloatingDock do pacote.
class DocaFlutuanteMotion extends StatelessWidget {
  const DocaFlutuanteMotion({
    super.key,
    required this.itens,
    required this.aoSelecionar,
    this.indiceSelecionado,
    this.tamanhoItem = 46,
    this.espaco = 8,
    this.ampliacao = 0.65,
    this.alcance = 1.35,
    this.corFundo,
  });
  final List<ItemDocaMotion> itens;
  final ValueChanged<int> aoSelecionar;
  final int? indiceSelecionado;
  final double tamanhoItem;
  final double espaco;
  final double ampliacao;
  final double alcance;
  final Color? corFundo;
  @override
  Widget build(BuildContext context) => FloatingDock(
        items: [
          for (final item in itens)
            DockItem(icon: item.icone, label: item.rotulo, color: item.cor),
        ],
        onSelected: aoSelecionar,
        selectedIndex: indiceSelecionado,
        itemSize: tamanhoItem,
        gap: espaco,
        magnification: ampliacao,
        reach: alcance,
        backgroundColor: corFundo,
      );
}

/// Barra com bolha liquida, LiquidNavBar do pacote.
class BarraLiquidaMotion extends StatelessWidget {
  const BarraLiquidaMotion({
    super.key,
    required this.icones,
    required this.rotulos,
    required this.indiceAtual,
    required this.aoMudar,
    this.altura = 68,
    this.tamanhoBolha = 54,
    this.corFundo,
    this.corBolha,
    this.corIcone,
    this.corIconeSelecionado,
    this.duracao = const Duration(milliseconds: 720),
  });
  final List<IconData> icones;
  final List<String> rotulos;
  final int indiceAtual;
  final ValueChanged<int> aoMudar;
  final double altura;
  final double tamanhoBolha;
  final Color? corFundo;
  final Color? corBolha;
  final Color? corIcone;
  final Color? corIconeSelecionado;
  final Duration duracao;
  @override
  Widget build(BuildContext context) => LiquidNavBar(
        icons: icones,
        labels: rotulos,
        currentIndex: indiceAtual,
        onChanged: aoMudar,
        height: altura,
        bubbleSize: tamanhoBolha,
        backgroundColor: corFundo,
        bubbleColor: corBolha,
        iconColor: corIcone,
        selectedIconColor: corIconeSelecionado,
        duration: duracao,
      );
}

/// Barra com pilula que estica, MorphingBottomBar do pacote.
class BarraMorfanteMotion extends StatelessWidget {
  const BarraMorfanteMotion({
    super.key,
    required this.itens,
    required this.indiceAtual,
    required this.aoMudar,
    this.altura = 64,
    this.corFundo,
    this.corPilula,
    this.corSelecionada,
    this.corNaoSelecionada,
    this.raio = 24,
    this.preenchimento = 8,
    this.flexSelecionado = 2.1,
  });
  final List<ItemBarraMorfanteMotion> itens;
  final int indiceAtual;
  final ValueChanged<int> aoMudar;
  final double altura;
  final Color? corFundo;
  final Color? corPilula;
  final Color? corSelecionada;
  final Color? corNaoSelecionada;
  final double raio;
  final double preenchimento;
  final double flexSelecionado;
  @override
  Widget build(BuildContext context) => MorphingBottomBar(
        items: [
          for (final item in itens)
            MorphingBarItem(
              icon: item.icone,
              label: item.rotulo,
              selectedIcon: item.iconeSelecionado,
            ),
        ],
        currentIndex: indiceAtual,
        onChanged: aoMudar,
        height: altura,
        backgroundColor: corFundo,
        pillColor: corPilula,
        selectedColor: corSelecionada,
        unselectedColor: corNaoSelecionada,
        radius: raio,
        padding: preenchimento,
        selectedFlex: flexSelecionado,
      );
}

/// Paginas com efeito 3D ao arrastar, EffectPageView do pacote.
/// E pagina interna da tela, nao transicao de rota.
class PaginasEfeitoMotion extends StatelessWidget {
  const PaginasEfeitoMotion({
    super.key,
    required this.quantidade,
    required this.construirItem,
    this.efeito = EfeitoPaginaMotion.cubo,
    this.controlador,
    this.aoMudarPagina,
    this.perspectiva = 0.0012,
    this.anguloCubo = math.pi / 2,
  });
  final int quantidade;
  final IndexedWidgetBuilder construirItem;
  final EfeitoPaginaMotion efeito;
  final PageController? controlador;
  final ValueChanged<int>? aoMudarPagina;
  final double perspectiva;
  final double anguloCubo;
  @override
  Widget build(BuildContext context) => EffectPageView(
        itemCount: quantidade,
        itemBuilder: construirItem,
        effect: _efeitoPagina(efeito),
        controller: controlador,
        onPageChanged: aoMudarPagina,
        perspective: perspectiva,
        cubeAngle: anguloCubo,
      );
}

/// Gaveta em perspectiva, PerspectiveDrawer do pacote.
/// Disputa gesto horizontal com o conteudo, ligar com cuidado.
class GavetaPerspectivaMotion extends StatelessWidget {
  const GavetaPerspectivaMotion({
    super.key,
    required this.aberta,
    required this.aoMudar,
    required this.itensMenu,
    required this.filho,
    this.corFundo = const Color(0xFF1E2A5A),
    this.deslize = 0.62,
    this.escala = 0.8,
    this.angulo = 0.42,
    this.raioPagina = 28,
    this.preenchimentoMenu =
        const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
    this.larguraBorda = 48,
  });
  final bool aberta;
  final ValueChanged<bool> aoMudar;
  final List<Widget> itensMenu;
  final Widget filho;
  final Color corFundo;
  final double deslize;
  final double escala;
  final double angulo;
  final double raioPagina;
  final EdgeInsets preenchimentoMenu;
  final double larguraBorda;
  @override
  Widget build(BuildContext context) => PerspectiveDrawer(
        isOpen: aberta,
        onChanged: aoMudar,
        menuItems: itensMenu,
        backgroundColor: corFundo,
        slide: deslize,
        scale: escala,
        angle: angulo,
        pageRadius: raioPagina,
        menuPadding: preenchimentoMenu,
        edgeWidth: larguraBorda,
        child: filho,
      );
}

/// Menu radial de acoes, RadialMenu do pacote. Ocupa um
/// quadrado do tamanho do alcance, nao serve de FAB solto.
class MenuRadialMotion extends StatelessWidget {
  const MenuRadialMotion({
    super.key,
    required this.acoes,
    this.raio = 118,
    this.anguloInicial = -math.pi,
    this.varredura = math.pi / 2,
    this.tamanhoBotao = 60,
    this.tamanhoAcao = 50,
    this.cor,
    this.duracao = const Duration(milliseconds: 560),
    this.alinhamento = Alignment.bottomRight,
    this.rotuloAbrir = 'Abrir menu',
    this.rotuloFechar = 'Fechar menu',
  });
  final List<AcaoRadialMotion> acoes;
  final double raio;
  final double anguloInicial;
  final double varredura;
  final double tamanhoBotao;
  final double tamanhoAcao;
  final Color? cor;
  final Duration duracao;
  final Alignment alinhamento;
  final String rotuloAbrir;
  final String rotuloFechar;
  @override
  Widget build(BuildContext context) => RadialMenu(
        actions: [
          for (final acao in acoes)
            RadialAction(
              icon: acao.icone,
              label: acao.rotulo,
              onPressed: acao.aoTocar,
              color: acao.cor,
            ),
        ],
        radius: raio,
        startAngle: anguloInicial,
        sweep: varredura,
        buttonSize: tamanhoBotao,
        actionSize: tamanhoAcao,
        color: cor,
        duration: duracao,
        alignment: alinhamento,
        openLabel: rotuloAbrir,
        closeLabel: rotuloFechar,
      );
}

// ----------------------------------------------------------------
// Advanced uteis sem shader pesado. Campo de pontos, campo de
// particulas e painel de vidro tem relogio continuo ou desfoque
// de fundo, ficam so como wrapper ate medir no aparelho.
// Cartao que vira e cartao inclinado disputam gesto com a
// rolagem, tambem so wrapper por enquanto.
// ----------------------------------------------------------------

/// Explosao de confete, ConfettiBurst do pacote. Dispara com
/// ControleConfeteMotion.fire, quem cria o controle descarta.
class ConfeteMotion extends StatelessWidget {
  const ConfeteMotion({
    super.key,
    required this.controlador,
    this.filho,
    this.quantidade = 90,
    this.cores = const [
      Color(0xFFF0442E),
      Color(0xFFFFB02E),
      Color(0xFF2FA36B),
      Color(0xFF3657E0),
      Color(0xFFE77BB4),
    ],
    this.origem = Alignment.center,
    this.direcao = -math.pi / 2,
    this.abertura = 1.5,
    this.forca = 620,
    this.gravidade = 760,
    this.tamanhoPeca = 9,
    this.duracao = const Duration(milliseconds: 2800),
  });
  final ControleConfeteMotion controlador;
  final Widget? filho;
  final int quantidade;
  final List<Color> cores;
  final Alignment origem;
  final double direcao;
  final double abertura;
  final double forca;
  final double gravidade;
  final double tamanhoPeca;
  final Duration duracao;
  @override
  Widget build(BuildContext context) => ConfettiBurst(
        controller: controlador,
        count: quantidade,
        colors: cores,
        origin: origem,
        direction: direcao,
        spread: abertura,
        power: forca,
        gravity: gravidade,
        pieceSize: tamanhoPeca,
        duration: duracao,
        child: filho,
      );
}

/// Campo de pontos que foge do dedo, DotField do pacote.
class CampoPontosMotion extends StatelessWidget {
  const CampoPontosMotion({
    super.key,
    this.espacamento = 20,
    this.tamanhoPonto = 2.6,
    this.cor,
    this.corAtiva = const Color(0xFFF0442E),
    this.alcance = 92,
    this.forca = 30,
    this.rigidez = 170,
    this.amortecimento = 11,
    this.filho,
  });
  final double espacamento;
  final double tamanhoPonto;
  final Color? cor;
  final Color corAtiva;
  final double alcance;
  final double forca;
  final double rigidez;
  final double amortecimento;
  final Widget? filho;
  @override
  Widget build(BuildContext context) => DotField(
        spacing: espacamento,
        dotSize: tamanhoPonto,
        color: cor,
        activeColor: corAtiva,
        reach: alcance,
        force: forca,
        stiffness: rigidez,
        damping: amortecimento,
        child: filho,
      );
}

/// Cartao que vira frente e verso, FlipCard do pacote.
class CartaoViradaMotion extends StatelessWidget {
  const CartaoViradaMotion({
    super.key,
    required this.frente,
    required this.verso,
    this.eixo = Axis.horizontal,
    this.perspectiva = 0.0012,
    this.elevacao = 0.08,
    this.mola,
    this.aoVirar,
    this.rotuloSemantico = 'Virar cartão',
  });
  final Widget frente;
  final Widget verso;
  final Axis eixo;
  final double perspectiva;
  final double elevacao;
  final SpringDescription? mola;
  final ValueChanged<bool>? aoVirar;
  final String rotuloSemantico;
  @override
  Widget build(BuildContext context) => FlipCard(
        front: frente,
        back: verso,
        axis: eixo,
        perspective: perspectiva,
        lift: elevacao,
        spring: mola,
        onFlipped: aoVirar,
        semanticLabel: rotuloSemantico,
      );
}

/// Painel de vidro com desfoque, GlassPanel do pacote.
class PainelVidroMotion extends StatelessWidget {
  const PainelVidroMotion({
    super.key,
    required this.filho,
    this.desfoque = 18,
    this.desfoquePressionado = 7,
    this.tinta = const Color(0x2EFFFFFF),
    this.raio = 28,
    this.preenchimento = const EdgeInsets.all(20),
    this.larguraBorda = 1.4,
    this.corLuz = Colors.white,
    this.aoTocar,
  });
  final Widget filho;
  final double desfoque;
  final double desfoquePressionado;
  final Color tinta;
  final double raio;
  final EdgeInsets preenchimento;
  final double larguraBorda;
  final Color corLuz;
  final VoidCallback? aoTocar;
  @override
  Widget build(BuildContext context) => GlassPanel(
        blur: desfoque,
        pressedBlur: desfoquePressionado,
        tint: tinta,
        radius: raio,
        padding: preenchimento,
        rimWidth: larguraBorda,
        lightColor: corLuz,
        onTap: aoTocar,
        child: filho,
      );
}

/// Paginas com deslize liquido, LiquidSwipe do pacote.
class DeslizeLiquidoMotion extends StatelessWidget {
  const DeslizeLiquidoMotion({
    super.key,
    required this.paginas,
    this.aoMudarPagina,
    this.repetir = true,
    this.corAlca = Colors.white,
    this.espiadaBorda = 18,
    this.distanciaConfirmar = 0.32,
    this.rotuloSemantico = 'Próxima página',
  });
  final List<Widget> paginas;
  final ValueChanged<int>? aoMudarPagina;
  final bool repetir;
  final Color corAlca;
  final double espiadaBorda;
  final double distanciaConfirmar;
  final String rotuloSemantico;
  @override
  Widget build(BuildContext context) => LiquidSwipe(
        pages: paginas,
        onPageChanged: aoMudarPagina,
        loop: repetir,
        handleColor: corAlca,
        edgePeek: espiadaBorda,
        commitDistance: distanciaConfirmar,
        semanticLabel: rotuloSemantico,
      );
}

/// Botao que segue o dedo, MagneticButton do pacote. O alcance
/// vira margem em volta, usar pequeno dentro de lista.
class BotaoMagneticoMotion extends StatelessWidget {
  const BotaoMagneticoMotion({
    super.key,
    required this.filho,
    required this.aoTocar,
    this.alcance = 56,
    this.forca = 0.42,
    this.forcaRotulo = 0.24,
    this.cor,
    this.preenchimento =
        const EdgeInsets.symmetric(horizontal: 34, vertical: 20),
    this.raio = 40,
    this.rotuloSemantico,
  });
  final Widget filho;
  final VoidCallback? aoTocar;
  final double alcance;
  final double forca;
  final double forcaRotulo;
  final Color? cor;
  final EdgeInsets preenchimento;
  final double raio;
  final String? rotuloSemantico;
  @override
  Widget build(BuildContext context) => MagneticButton(
        onPressed: aoTocar,
        reach: alcance,
        strength: forca,
        labelStrength: forcaRotulo,
        color: cor,
        padding: preenchimento,
        radius: raio,
        semanticLabel: rotuloSemantico,
        child: filho,
      );
}

/// Campo de particulas ligadas, ParticleField do pacote.
class CampoParticulasMotion extends StatelessWidget {
  const CampoParticulasMotion({
    super.key,
    this.quantidade = 46,
    this.cor = const Color(0xFFBBD3FF),
    this.corLigacao,
    this.distanciaLigacao = 78,
    this.velocidade = 16,
    this.raioRepulsao = 96,
    this.forcaRepulsao = 900,
    this.tamanhoParticula = 2.4,
    this.semente = 7,
    this.filho,
  });
  final int quantidade;
  final Color cor;
  final Color? corLigacao;
  final double distanciaLigacao;
  final double velocidade;
  final double raioRepulsao;
  final double forcaRepulsao;
  final double tamanhoParticula;
  final int semente;
  final Widget? filho;
  @override
  Widget build(BuildContext context) => ParticleField(
        count: quantidade,
        color: cor,
        linkColor: corLigacao,
        linkDistance: distanciaLigacao,
        speed: velocidade,
        repelRadius: raioRepulsao,
        repelForce: forcaRepulsao,
        particleSize: tamanhoParticula,
        seed: semente,
        child: filho,
      );
}

/// Revela ao entrar na rolagem, RevealOnScroll do pacote.
/// Tem fade interno, nao ligar enquanto vale nada de fade.
class RevelaRolagemMotion extends StatelessWidget {
  const RevelaRolagemMotion({
    super.key,
    required this.filho,
    this.indice = 0,
    this.escalonamento = const Duration(milliseconds: 60),
    this.duracao = const Duration(milliseconds: 720),
    this.deslocamento = const Offset(0, 56),
    this.escalaInicial = 0.92,
    this.inclinacaoInicial = 0.35,
    this.limiar = 0.12,
    this.curva = MotionCurves.enter,
  });
  final Widget filho;
  final int indice;
  final Duration escalonamento;
  final Duration duracao;
  final Offset deslocamento;
  final double escalaInicial;
  final double inclinacaoInicial;
  final double limiar;
  final Curve curva;
  @override
  Widget build(BuildContext context) => RevealOnScroll(
        index: indice,
        stagger: escalonamento,
        duration: duracao,
        offset: deslocamento,
        beginScale: escalaInicial,
        beginTilt: inclinacaoInicial,
        threshold: limiar,
        curve: curva,
        child: filho,
      );
}

/// Forma que derrete de um contorno a outro, ShapeMorph.
class FormaMorfanteMotion extends StatelessWidget {
  const FormaMorfanteMotion({
    super.key,
    required this.forma,
    this.tamanho = 200,
    this.cores = const [Color(0xFF3657E0)],
    this.voltas = 0,
    this.duracao = const Duration(milliseconds: 900),
    this.curva = const SpringCurve(damping: 0.5),
    this.filho,
  });
  final FormaGeometricaMotion forma;
  final double tamanho;
  final List<Color> cores;
  final double voltas;
  final Duration duracao;
  final Curve curva;
  final Widget? filho;
  @override
  Widget build(BuildContext context) => ShapeMorph(
        shape: _forma(forma),
        size: tamanho,
        colors: cores,
        turns: voltas,
        duration: duracao,
        curve: curva,
        child: filho,
      );
}

/// Bolhas que seguem o dedo em fila, SpringTrail do pacote.
class RastroMolaMotion extends StatelessWidget {
  const RastroMolaMotion({
    super.key,
    required this.bolhas,
    this.tamanhoBolha = 64,
    this.rigidez = 320,
    this.amortecimento = 21,
    this.espacoRepouso = const Offset(0, 7),
    this.margem = 14,
    this.alinhamentoInicial = const Alignment(0.9, -0.2),
    this.aoTocar,
    this.filho,
  });
  final List<Widget> bolhas;
  final double tamanhoBolha;
  final double rigidez;
  final double amortecimento;
  final Offset espacoRepouso;
  final double margem;
  final Alignment alinhamentoInicial;
  final VoidCallback? aoTocar;
  final Widget? filho;
  @override
  Widget build(BuildContext context) => SpringTrail(
        bubbles: bolhas,
        bubbleSize: tamanhoBolha,
        stiffness: rigidez,
        damping: amortecimento,
        restSpacing: espacoRepouso,
        margin: margem,
        initialAlignment: alinhamentoInicial,
        onTap: aoTocar,
        child: filho,
      );
}

/// Cartoes empilhados na rolagem, StackedScrollCards do pacote.
/// Item de altura fixa, o cartao de tras some com fade interno.
class CartoesEmpilhadosMotion extends StatelessWidget {
  const CartoesEmpilhadosMotion({
    super.key,
    required this.quantidade,
    required this.construirItem,
    required this.alturaItem,
    this.controlador,
    this.preenchimento = const EdgeInsets.all(16),
    this.espaco = 14,
    this.espiada = 12,
    this.passoEscala = 0.055,
    this.maximoEmpilhados = 3,
    this.raio = 24,
  });
  final int quantidade;
  final IndexedWidgetBuilder construirItem;
  final double alturaItem;
  final ScrollController? controlador;
  final EdgeInsets preenchimento;
  final double espaco;
  final double espiada;
  final double passoEscala;
  final int maximoEmpilhados;
  final double raio;
  @override
  Widget build(BuildContext context) => StackedScrollCards(
        itemCount: quantidade,
        itemBuilder: construirItem,
        itemExtent: alturaItem,
        controller: controlador,
        padding: preenchimento,
        gap: espaco,
        peek: espiada,
        scaleStep: passoEscala,
        maxStacked: maximoEmpilhados,
        radius: raio,
      );
}

/// Titulo que se monta letra a letra, TextReveal do pacote.
/// Tem fade por letra, nao ligar enquanto vale nada de fade.
class TextoReveladoMotion extends StatelessWidget {
  const TextoReveladoMotion(
    this.texto, {
    super.key,
    this.estilo,
    this.revelacao = EstiloTextoReveladoMotion.subida,
    this.duracaoLetra = const Duration(milliseconds: 620),
    this.escalonamento = const Duration(milliseconds: 26),
    this.curva = MotionCurves.enter,
    this.alinhamento = WrapAlignment.start,
    this.visivel = true,
    this.aoCompletar,
  });
  final String texto;
  final TextStyle? estilo;
  final EstiloTextoReveladoMotion revelacao;
  final Duration duracaoLetra;
  final Duration escalonamento;
  final Curve curva;
  final WrapAlignment alinhamento;
  final bool visivel;
  final VoidCallback? aoCompletar;
  @override
  Widget build(BuildContext context) => TextReveal(
        texto,
        style: estilo,
        reveal: _estiloTexto(revelacao),
        letterDuration: duracaoLetra,
        stagger: escalonamento,
        curve: curva,
        alignment: alinhamento,
        visible: visivel,
        onCompleted: aoCompletar,
      );
}

/// Cartao que inclina com camadas, TiltParallaxCard do pacote.
class CartaoInclinadoMotion extends StatelessWidget {
  const CartaoInclinadoMotion({
    super.key,
    required this.camadas,
    this.inclinacaoMaxima = 0.32,
    this.viagem = 26,
    this.raio = 28,
    this.brilho = 0.35,
    this.corSombra = const Color(0x59000000),
    this.aoTocar,
  });
  final List<CamadaParallaxMotion> camadas;
  final double inclinacaoMaxima;
  final double viagem;
  final double raio;
  final double brilho;
  final Color corSombra;
  final VoidCallback? aoTocar;
  @override
  Widget build(BuildContext context) => TiltParallaxCard(
        layers: [
          for (final camada in camadas)
            ParallaxLayer(child: camada.filho, depth: camada.profundidade),
        ],
        maxTilt: inclinacaoMaxima,
        travel: viagem,
        radius: raio,
        glare: brilho,
        shadowColor: corSombra,
        onTap: aoTocar,
      );
}
