// flutter_motion_studio 0.5.0 em escala, fatia decorativa, ordem
// de Wesley em 2026-12-26. Este arquivo e o unico importador do
// pacote nesta fatia: fundos, composicoes, particulas, fluido,
// generativo, texto cinetico, luz, dimensao, digital, cenas,
// toque, papel, clima, bem-estar, casa e viagem, 56 componentes.
// So telas deferred importam este arquivo, para o pacote nao
// pesar a abertura. Nomes e parametros em portugues, tipos
// proprios convertidos aqui dentro, sem vazar tipo do pacote
// para as telas. Sem rota do pacote: a transicao do Estudos
// segue pagina solida deslizando, sem fade. Reduzir movimento
// do aparelho e respeitado pelo proprio pacote, que assenta no
// estado final. Shader de tela cheia, um por vez por tela, e
// cena em loop pausa fora de vista com CenaPausavelMotion.
import 'package:flutter/physics.dart' show SpringDescription;
import 'package:flutter_motion_studio/flutter_motion_studio.dart';
import 'package:material_ui/material_ui.dart';

// ----------------------------------------------------------------
// Tipos proprios em portugues, convertidos para os do pacote.
// ----------------------------------------------------------------

/// Solido do Genesis, GenesisSolid do pacote.
enum SolidoGenesisEstudos { tetraedro, cubo, octaedro, icosaedro }

/// Forma da particula, ParticleShape do pacote.
enum FormaParticulaEstudos { ponto, brilho, quadrado }

/// Padrao dos ladrilhos, TilePattern do pacote.
enum PadraoLadrilhoEstudos { circulos, ondas, labirinto }

/// Padrao da folha holografica, FoilPattern do pacote.
enum PadraoFolhaHolograficaEstudos { linhas, escamas, raios }

/// Estilo do floreio, FlourishStyle do pacote.
enum EstiloFloreioEstudos { voluta, onda, vinha }

/// Fase da respiracao, BreathPhase do pacote.
enum FaseRespiracaoEstudos { inspirar, segurar, expirar, descansar }

/// Condicao do ceu, WeatherKind do pacote.
enum ClimaEstudos { limpo, nublado, chuva, neve, tempestade }

/// Figura que as particulas formam, Figure do pacote. Texto ou
/// caminho desenhado no tamanho recebido.
class FiguraParticulasEstudos {
  const FiguraParticulasEstudos.texto(this.texto, {this.estilo})
      : desenhar = null;
  const FiguraParticulasEstudos.caminho(this.desenhar)
      : texto = null,
        estilo = null;
  final String? texto;
  final TextStyle? estilo;
  final Path Function(Size tamanho)? desenhar;

  Figure _converter() => desenhar != null
      ? Figure.path(desenhar!)
      : estilo == null
          ? Figure.text(texto ?? '')
          : Figure.text(texto ?? '', style: estilo!);
}

/// Pedra no fluxo, FlowStone do pacote. Centro em fracao da
/// largura e da altura, raio em fracao do lado menor.
class PedraFluxoEstudos {
  const PedraFluxoEstudos(this.centro, this.raio, this.cor);
  final Offset centro;
  final double raio;
  final Color cor;

  FlowStone _converter() => FlowStone(centro, raio, cor);
}

/// Rota no globo, GlobeRoute do pacote, graus norte e leste.
class RotaGloboEstudos {
  const RotaGloboEstudos({
    required this.deLatitude,
    required this.deLongitude,
    required this.paraLatitude,
    required this.paraLongitude,
  });
  final double deLatitude;
  final double deLongitude;
  final double paraLatitude;
  final double paraLongitude;

  GlobeRoute _converter() => GlobeRoute(
        fromLatitude: deLatitude,
        fromLongitude: deLongitude,
        toLatitude: paraLatitude,
        toLongitude: paraLongitude,
      );
}

/// Marcador do grupo, ClusterMarker do pacote. Deslocamento em
/// pixels a partir do centro do grupo.
class MarcadorGrupoEstudos {
  const MarcadorGrupoEstudos({
    required this.deslocamento,
    required this.filho,
    required this.rotulo,
    this.aoTocar,
  });
  final Offset deslocamento;
  final Widget filho;
  final String rotulo;
  final VoidCallback? aoTocar;

  ClusterMarker _converter() => ClusterMarker(
        offset: deslocamento,
        child: filho,
        label: rotulo,
        onTap: aoTocar,
      );
}

/// Mola da persiana, SpringDescription do Flutter.
class MolaEstudos {
  const MolaEstudos({
    required this.massa,
    required this.rigidez,
    required this.amortecimento,
  });
  final double massa;
  final double rigidez;
  final double amortecimento;

  SpringDescription _converter() => SpringDescription(
        mass: massa,
        stiffness: rigidez,
        damping: amortecimento,
      );
}

GenesisSolid _solidoGenesis(SolidoGenesisEstudos v) => switch (v) {
      SolidoGenesisEstudos.tetraedro => GenesisSolid.tetrahedron,
      SolidoGenesisEstudos.cubo => GenesisSolid.cube,
      SolidoGenesisEstudos.octaedro => GenesisSolid.octahedron,
      SolidoGenesisEstudos.icosaedro => GenesisSolid.icosahedron,
    };

ParticleShape _formaParticula(FormaParticulaEstudos v) => switch (v) {
      FormaParticulaEstudos.ponto => ParticleShape.dot,
      FormaParticulaEstudos.brilho => ParticleShape.glow,
      FormaParticulaEstudos.quadrado => ParticleShape.square,
    };

TilePattern _padraoLadrilho(PadraoLadrilhoEstudos v) => switch (v) {
      PadraoLadrilhoEstudos.circulos => TilePattern.circles,
      PadraoLadrilhoEstudos.ondas => TilePattern.waves,
      PadraoLadrilhoEstudos.labirinto => TilePattern.maze,
    };

FoilPattern _padraoFolha(PadraoFolhaHolograficaEstudos v) => switch (v) {
      PadraoFolhaHolograficaEstudos.linhas => FoilPattern.lines,
      PadraoFolhaHolograficaEstudos.escamas => FoilPattern.scales,
      PadraoFolhaHolograficaEstudos.raios => FoilPattern.rays,
    };

FlourishStyle _estiloFloreio(EstiloFloreioEstudos v) => switch (v) {
      EstiloFloreioEstudos.voluta => FlourishStyle.scroll,
      EstiloFloreioEstudos.onda => FlourishStyle.wave,
      EstiloFloreioEstudos.vinha => FlourishStyle.vine,
    };

BreathPhase _faseRespiracao(FaseRespiracaoEstudos v) => switch (v) {
      FaseRespiracaoEstudos.inspirar => BreathPhase.inhale,
      FaseRespiracaoEstudos.segurar => BreathPhase.hold,
      FaseRespiracaoEstudos.expirar => BreathPhase.exhale,
      FaseRespiracaoEstudos.descansar => BreathPhase.rest,
    };

FaseRespiracaoEstudos _faseRespiracaoInversa(BreathPhase v) => switch (v) {
      BreathPhase.inhale => FaseRespiracaoEstudos.inspirar,
      BreathPhase.hold => FaseRespiracaoEstudos.segurar,
      BreathPhase.exhale => FaseRespiracaoEstudos.expirar,
      BreathPhase.rest => FaseRespiracaoEstudos.descansar,
    };

WeatherKind _clima(ClimaEstudos v) => switch (v) {
      ClimaEstudos.limpo => WeatherKind.clear,
      ClimaEstudos.nublado => WeatherKind.cloudy,
      ClimaEstudos.chuva => WeatherKind.rain,
      ClimaEstudos.neve => WeatherKind.snow,
      ClimaEstudos.tempestade => WeatherKind.storm,
    };

/// Escopo de movimento do pacote, MotionScope. Pausa, velocidade
/// e atraso valem para tudo dentro, e reduzir movimento do
/// aparelho continua mandando.
class EscopoCenaMotion extends StatelessWidget {
  const EscopoCenaMotion({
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

/// Cena que pausa sozinha fora de vista na rolagem, com o
/// MotionScope do pacote por dentro. Fundo e heroi em loop nao
/// gastam quadro enquanto a pessoa esta em outra parte da tela.
/// Sem rolagem em volta, fica rodando, e rota coberta ja pausa
/// pelo TickerMode da navegacao.
class CenaPausavelMotion extends StatefulWidget {
  const CenaPausavelMotion({super.key, required this.filho});
  final Widget filho;

  @override
  State<CenaPausavelMotion> createState() => _CenaPausavelMotionState();
}

class _CenaPausavelMotionState extends State<CenaPausavelMotion> {
  ScrollPosition? _posicao;
  bool _foraDeVista = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nova = Scrollable.maybeOf(context)?.position;
    if (nova != _posicao) {
      _posicao?.removeListener(_conferir);
      _posicao = nova;
      _posicao?.addListener(_conferir);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _conferir());
  }

  @override
  void dispose() {
    _posicao?.removeListener(_conferir);
    super.dispose();
  }

  void _conferir() {
    if (!mounted) return;
    final objeto = context.findRenderObject();
    if (objeto is! RenderBox || !objeto.hasSize) return;
    final topo = objeto.localToGlobal(Offset.zero).dy;
    final alturaVista = _posicao?.viewportDimension ?? 0;
    if (alturaVista <= 0) return;
    final fora = topo + objeto.size.height < 0 || topo > alturaVista;
    if (fora != _foraDeVista) setState(() => _foraDeVista = fora);
  }

  @override
  Widget build(BuildContext context) => MotionScope(
        paused: _foraDeVista,
        child: widget.filho,
      );
}


// ----------------------------------------------------------------
// Fundos: LightShafts, NorthernLights, SilkGradient.
// ----------------------------------------------------------------

/// FeixesLuz do pacote, LightShafts.
class FeixesLuzMotion extends StatelessWidget {
  const FeixesLuzMotion({
    super.key,
    required this.filho,
    this.fonte = const Alignment(-0.7, -1.35),
    this.cor = const Color(0xFFFFE2A3),
    this.intensidade = 0.9,
    this.feixes = 5,
    this.comprimento = 1.15,
    this.poeira = 70,
    this.velocidade = 1,
  });
  final Widget filho;
  final Alignment fonte;
  final Color cor;
  final double intensidade;
  final double feixes;
  final double comprimento;
  final int poeira;
  final double velocidade;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, limites) {
          LightShafts cena(Widget dentro) => LightShafts(
                child: dentro,
                source: fonte,
                color: cor,
                intensity: intensidade,
                beams: feixes,
                length: comprimento,
                dust: poeira,
                speed: velocidade,
              );
          if (limites.maxHeight.isFinite) return cena(filho);
          // StackFit.expand do pacote quebra em altura infinita
          // dentro de rolagem: o filho manda no tamanho e os
          // feixes entram por cima com altura finita.
          return Stack(
            children: [
              filho,
              Positioned.fill(child: cena(const SizedBox.expand())),
            ],
          );
        },
      );
}

/// Aurora do pacote, NorthernLights.
class AuroraMotion extends StatelessWidget {
  const AuroraMotion({
    super.key,
    this.intensidade = 1,
    this.atividade = 1,
    this.horizonte = 0.74,
    this.corBaixa = const Color(0xFF4BE3A0),
    this.corAlta = const Color(0xFF7A5BD6),
    this.coresCeu = const [Color(0xFF060B1F), Color(0xFF123447)],
    this.filho,
  });
  final double intensidade;
  final double atividade;
  final double horizonte;
  final Color corBaixa;
  final Color corAlta;
  final List<Color> coresCeu;
  final Widget? filho;

  @override
  Widget build(BuildContext context) => NorthernLights(
        intensity: intensidade,
        activity: atividade,
        horizon: horizonte,
        lowColor: corBaixa,
        highColor: corAlta,
        skyColors: coresCeu,
        child: filho,
      );
}

/// FundoSeda do pacote, SilkGradient.
class FundoSedaMotion extends StatelessWidget {
  const FundoSedaMotion({
    super.key,
    this.colunas = 3,
    this.cores = const [
      Color(0xFF20314F),
      Color(0xFF3E5C76),
      Color(0xFFF2A65A),
      Color(0xFF7A2E4D),
      Color(0xFFE4572E),
      Color(0xFFF7D08A),
      Color(0xFF2A1A3E),
      Color(0xFF9C2F4F),
      Color(0xFFF08A4B),
    ],
    this.deriva = 0.6,
    this.velocidade = 1,
    this.brilhoSeda = 0.5,
    this.duracaoTinta = const Duration(milliseconds: 1400),
    this.filho,
  });
  final int colunas;
  final List<Color> cores;
  final double deriva;
  final double velocidade;
  final double brilhoSeda;
  final Duration duracaoTinta;
  final Widget? filho;

  @override
  Widget build(BuildContext context) => SilkGradient(
        columns: colunas,
        colors: cores,
        drift: deriva,
        speed: velocidade,
        sheen: brilhoSeda,
        dyeDuration: duracaoTinta,
        child: filho,
      );
}


// ----------------------------------------------------------------
// Composicoes: Daybreak, DeepField, Genesis, PlanetDance, TideChange.
// ----------------------------------------------------------------

/// Amanhecer do pacote, Daybreak.
class AmanhecerMotion extends StatelessWidget {
  const AmanhecerMotion({
    super.key,
    this.noite = const [
      Color(0xFF0A1030),
      Color(0xFF1C2654),
      Color(0xFF3C4274),
    ],
    this.coresAmanhecer = const [
      Color(0xFF35457F),
      Color(0xFFD9758A),
      Color(0xFFFFB874),
    ],
    this.coresDia = const [
      Color(0xFF5FA9DA),
      Color(0xFFAEDBE6),
      Color(0xFFFFF0CC),
    ],
    this.corTerra = const Color(0xFF14384A),
    this.nevoa = 1,
    this.velocidade = 1,
    this.repetirSinal,
    this.aoChegar,
    this.filho,
  });
  final List<Color> noite;
  final List<Color> coresAmanhecer;
  final List<Color> coresDia;
  final Color corTerra;
  final double nevoa;
  final double velocidade;
  final Object? repetirSinal;
  final VoidCallback? aoChegar;
  final Widget? filho;

  @override
  Widget build(BuildContext context) => Daybreak(
        night: noite,
        dawn: coresAmanhecer,
        day: coresDia,
        landColor: corTerra,
        mist: nevoa,
        speed: velocidade,
        replay: repetirSinal,
        onArrived: aoChegar,
        child: filho,
      );
}

/// CampoProfundo do pacote, DeepField.
class CampoProfundoMotion extends StatelessWidget {
  const CampoProfundoMotion({
    super.key,
    this.corGas = const Color(0xFFE0567A),
    this.corVazio = const Color(0xFF3553C8),
    this.corTerra = const Color(0xFF8C4A3C),
    this.corFaixa = const Color(0xFFF2C48D),
    this.corAr = const Color(0xFF6FB2FF),
    this.estrelas = 420,
    this.velocidade = 1,
    this.repetirSinal,
    this.aoChegar,
    this.filho,
  });
  final Color corGas;
  final Color corVazio;
  final Color corTerra;
  final Color corFaixa;
  final Color corAr;
  final int estrelas;
  final double velocidade;
  final Object? repetirSinal;
  final VoidCallback? aoChegar;
  final Widget? filho;

  @override
  Widget build(BuildContext context) => DeepField(
        gasColor: corGas,
        voidColor: corVazio,
        landColor: corTerra,
        bandColor: corFaixa,
        airColor: corAr,
        stars: estrelas,
        speed: velocidade,
        replay: repetirSinal,
        onArrived: aoChegar,
        child: filho,
      );
}

/// Genesis do pacote, Genesis.
class GenesisMotion extends StatelessWidget {
  const GenesisMotion({
    super.key,
    this.solido = SolidoGenesisEstudos.icosaedro,
    this.particulas = 2600,
    this.cores = const [
      Color(0xFFFFF1D0),
      Color(0xFFFFB057),
      Color(0xFFFF5B4A),
      Color(0xFF6E5BFF),
    ],
    this.intensidade = 1,
    this.velocidade = 1,
    this.repetir = true,
    this.repetirSinal,
    this.aoChegar,
  });
  final SolidoGenesisEstudos solido;
  final int particulas;
  final List<Color> cores;
  final double intensidade;
  final double velocidade;
  final bool repetir;
  final Object? repetirSinal;
  final VoidCallback? aoChegar;

  @override
  Widget build(BuildContext context) => Genesis(
        solid: _solidoGenesis(solido),
        particles: particulas,
        colors: cores,
        intensity: intensidade,
        speed: velocidade,
        loop: repetir,
        replay: repetirSinal,
        onArrived: aoChegar,
      );
}

/// DancaPlanetas do pacote, PlanetDance.
class DancaPlanetasMotion extends StatelessWidget {
  const DancaPlanetasMotion({
    super.key,
    this.voltasExternas = 8,
    this.voltasInternas = 13,
    this.raioInterno = 0.62,
    this.linhas = 620,
    this.cores = const [
      Color(0xFF6C7BFF),
      Color(0xFFE879A6),
      Color(0xFFFFC470),
    ],
    this.corSolo = const Color(0xFF0D0B1E),
    this.velocidade = 1,
    this.repetirSinal,
    this.aoChegar,
  });
  final int voltasExternas;
  final int voltasInternas;
  final double raioInterno;
  final int linhas;
  final List<Color> cores;
  final Color corSolo;
  final double velocidade;
  final Object? repetirSinal;
  final VoidCallback? aoChegar;

  @override
  Widget build(BuildContext context) => PlanetDance(
        outerLaps: voltasExternas,
        innerLaps: voltasInternas,
        innerRadius: raioInterno,
        lines: linhas,
        colors: cores,
        groundColor: corSolo,
        speed: velocidade,
        replay: repetirSinal,
        onArrived: aoChegar,
      );
}

/// Mare do pacote, TideChange.
class MareMotion extends StatelessWidget {
  const MareMotion({
    super.key,
    required this.filho,
    this.corAgua = const Color(0xFF0E6E8C),
    this.corEspuma = const Color(0xFFE9FBF6),
    this.ondulacao = 1,
    this.aoVivo = false,
    this.duracao = const Duration(milliseconds: 3200),
    this.aoAssentar,
  });
  final Widget filho;
  final Color corAgua;
  final Color corEspuma;
  final double ondulacao;
  final bool aoVivo;
  final Duration duracao;
  final VoidCallback? aoAssentar;

  @override
  Widget build(BuildContext context) => TideChange(
        child: filho,
        waterColor: corAgua,
        foamColor: corEspuma,
        swell: ondulacao,
        live: aoVivo,
        duration: duracao,
        onSettled: aoAssentar,
      );
}

/// SequenciaTitulo do pacote, TitleSequence.
class SequenciaTituloMotion extends StatelessWidget {
  const SequenciaTituloMotion({
    super.key,
    required this.palavras,
    this.estilo = const TextStyle(fontWeight: FontWeight.w900),
    this.tintas = const [
      Color(0xFFF6EFE0),
      Color(0xFF17161C),
      Color(0xFFF6EFE0),
    ],
    this.fundos = const [
      Color(0xFFE23D28),
      Color(0xFFF4B731),
      Color(0xFF1F4FD8),
    ],
    this.compasso = const Duration(milliseconds: 1500),
    this.velocidade = 1,
    this.repetirSinal,
    this.aoChegar,
  });
  final List<String> palavras;
  final TextStyle estilo;
  final List<Color> tintas;
  final List<Color> fundos;
  final Duration compasso;
  final double velocidade;
  final Object? repetirSinal;
  final VoidCallback? aoChegar;

  @override
  Widget build(BuildContext context) => TitleSequence(
        words: palavras,
        style: estilo,
        inks: tintas,
        fields: fundos,
        beat: compasso,
        speed: velocidade,
        replay: repetirSinal,
        onArrived: aoChegar,
      );
}


// ----------------------------------------------------------------
// Particulas: Disintegrate, Fireflies, Murmuration, ParticleFigure.
// ----------------------------------------------------------------

/// Desintegrar do pacote, Disintegrate.
class DesintegrarMotion extends StatelessWidget {
  const DesintegrarMotion({
    super.key,
    required this.sumiu,
    required this.filho,
    this.grao = 3,
    this.direcao = const Offset(1, -0.55),
    this.distancia = 130,
    this.turbulencia = 1,
    this.duracao = const Duration(milliseconds: 1700),
    this.aoSumir,
    this.aoVoltar,
  });
  final bool sumiu;
  final Widget filho;
  final double grao;
  final Offset direcao;
  final double distancia;
  final double turbulencia;
  final Duration duracao;
  final VoidCallback? aoSumir;
  final VoidCallback? aoVoltar;

  @override
  Widget build(BuildContext context) => Disintegrate(
        gone: sumiu,
        child: filho,
        grain: grao,
        direction: direcao,
        distance: distancia,
        turbulence: turbulencia,
        duration: duracao,
        onGone: aoSumir,
        onReturned: aoVoltar,
      );
}

/// Vagalumes do pacote, Fireflies.
class VagalumesMotion extends StatelessWidget {
  const VagalumesMotion({
    super.key,
    this.quantidade = 90,
    this.cor = const Color(0xFFE6F26B),
    this.harmonia = 1,
    this.periodo = const Duration(milliseconds: 1500),
    this.brilho = 46,
    this.velocidade = 1,
    this.filho,
  });
  final int quantidade;
  final Color cor;
  final double harmonia;
  final Duration periodo;
  final double brilho;
  final double velocidade;
  final Widget? filho;

  @override
  Widget build(BuildContext context) => Fireflies(
        count: quantidade,
        color: cor,
        harmony: harmonia,
        period: periodo,
        glow: brilho,
        speed: velocidade,
        child: filho,
      );
}

/// Revoada do pacote, Murmuration.
class RevoadaMotion extends StatelessWidget {
  const RevoadaMotion({
    super.key,
    this.quantidade = 900,
    this.cor = const Color(0xFF231B2B),
    this.velocidade = 1,
    this.tamanhoPassaro = 3.6,
    this.uniao = 1,
    this.filho,
  });
  final int quantidade;
  final Color cor;
  final double velocidade;
  final double tamanhoPassaro;
  final double uniao;
  final Widget? filho;

  @override
  Widget build(BuildContext context) => Murmuration(
        count: quantidade,
        color: cor,
        speed: velocidade,
        birdSize: tamanhoPassaro,
        togetherness: uniao,
        child: filho,
      );
}

/// FiguraParticulas do pacote, ParticleFigure.
class FiguraParticulasMotion extends StatelessWidget {
  const FiguraParticulasMotion({
    super.key,
    required this.figura,
    this.quantidade = 2200,
    this.cores = const [
      Color(0xFFFFB454),
      Color(0xFFFF7A5C),
      Color(0xFFE9E3D2),
    ],
    this.tamanhoParticula = 2.6,
    this.forma = FormaParticulaEstudos.ponto,
    this.alcance = 62,
    this.respiro = const EdgeInsets.all(36),
    this.rotuloSemantico,
  });
  final FiguraParticulasEstudos? figura;
  final int quantidade;
  final List<Color> cores;
  final double tamanhoParticula;
  final FormaParticulaEstudos forma;
  final double alcance;
  final EdgeInsets respiro;
  final String? rotuloSemantico;

  @override
  Widget build(BuildContext context) => ParticleFigure(
        figure: figura?._converter(),
        count: quantidade,
        colors: cores,
        particleSize: tamanhoParticula,
        shape: _formaParticula(forma),
        reach: alcance,
        padding: respiro,
        semanticLabel: rotuloSemantico,
      );
}


// ----------------------------------------------------------------
// Fluido: InkWater, LiquidMetal, WaterRipple.
// ----------------------------------------------------------------

/// TintaAgua do pacote, InkWater.
class TintaAguaMotion extends StatelessWidget {
  const TintaAguaMotion({
    super.key,
    this.tintas = const [
      Color(0xFF1B3A8C),
      Color(0xFFC72C48),
      Color(0xFF11806A),
      Color(0xFFE08A1E),
    ],
    this.corAgua = const Color(0xFFF5F3EC),
    this.espalhar = 0.42,
    this.redemoinho = 1,
    this.velocidade = 1,
    this.tempoVida = const Duration(seconds: 14),
    this.gotasIniciais = const [Offset(0.36, 0.36), Offset(0.66, 0.6)],
    this.filho,
  });
  final List<Color> tintas;
  final Color corAgua;
  final double espalhar;
  final double redemoinho;
  final double velocidade;
  final Duration tempoVida;
  final List<Offset> gotasIniciais;
  final Widget? filho;

  @override
  Widget build(BuildContext context) => InkWater(
        inks: tintas,
        waterColor: corAgua,
        spread: espalhar,
        swirl: redemoinho,
        speed: velocidade,
        lifetime: tempoVida,
        initialDrops: gotasIniciais,
        child: filho,
      );
}

/// MetalLiquido do pacote, LiquidMetal.
class MetalLiquidoMotion extends StatelessWidget {
  const MetalLiquidoMotion({
    super.key,
    this.quantidade = 6,
    this.tamanho = 0.13,
    this.tom = const Color(0xFFFFFFFF),
    this.corCeu = const Color(0xFFE9EBEE),
    this.corChao = const Color(0xFFC9B8A6),
    this.velocidade = 1,
    this.puxada = 1,
    this.filho,
  });
  final int quantidade;
  final double tamanho;
  final Color tom;
  final Color corCeu;
  final Color corChao;
  final double velocidade;
  final double puxada;
  final Widget? filho;

  @override
  Widget build(BuildContext context) => LiquidMetal(
        count: quantidade,
        size: tamanho,
        tint: tom,
        skyColor: corCeu,
        floorColor: corChao,
        speed: velocidade,
        pull: puxada,
        child: filho,
      );
}

/// OndulacaoAgua do pacote, WaterRipple.
class OndulacaoAguaMotion extends StatelessWidget {
  const OndulacaoAguaMotion({
    super.key,
    required this.filho,
    this.forca = 16,
    this.velocidade = 150,
    this.comprimentoOnda = 30,
    this.brilhoSuperficie = 0.7,
    this.movendo = false,
    this.ativado = true,
  });
  final Widget filho;
  final double forca;
  final double velocidade;
  final double comprimentoOnda;
  final double brilhoSuperficie;
  final bool movendo;
  final bool ativado;

  @override
  Widget build(BuildContext context) => WaterRipple(
        child: filho,
        strength: forca,
        speed: velocidade,
        waveLength: comprimentoOnda,
        gloss: brilhoSuperficie,
        moving: movendo,
        enabled: ativado,
      );
}


// ----------------------------------------------------------------
// Generativo: FlowLines, LivingContours, TurningTiles.
// ----------------------------------------------------------------

/// LinhasFluxo do pacote, FlowLines.
class LinhasFluxoMotion extends StatelessWidget {
  const LinhasFluxoMotion({
    super.key,
    this.semente = 3,
    this.pedras = const [
      PedraFluxoEstudos(Offset(0.63, 0.36), 0.21, Color(0xFFD9431E)),
      PedraFluxoEstudos(Offset(0.27, 0.71), 0.105, Color(0xFFE9A93A)),
    ],
    this.espacamento = 7,
    this.turbulencia = 0.6,
    this.corLinha = const Color(0xFF1D2B4F),
    this.corDestaque = const Color(0xFFD9431E),
    this.corFundo = const Color(0xFFF1ECE0),
    this.duracao = const Duration(milliseconds: 2600),
  });
  final int semente;
  final List<PedraFluxoEstudos> pedras;
  final double espacamento;
  final double turbulencia;
  final Color corLinha;
  final Color corDestaque;
  final Color corFundo;
  final Duration duracao;

  @override
  Widget build(BuildContext context) => FlowLines(
        seed: semente,
        stones: [for (final p in pedras) p._converter()],
        spacing: espacamento,
        turbulence: turbulencia,
        lineColor: corLinha,
        accentColor: corDestaque,
        backgroundColor: corFundo,
        duration: duracao,
      );
}

/// CurvasNivel do pacote, LivingContours.
class CurvasNivelMotion extends StatelessWidget {
  const CurvasNivelMotion({
    super.key,
    this.semente = 5,
    this.niveis = 15,
    this.escala = 170,
    this.velocidade = 1,
    this.levantamento = 0.55,
    this.mostrarPicos = true,
    this.corLinha = const Color(0xFFB4713C),
    this.corBaixa = const Color(0xFFCFE3DC),
    this.corAlta = const Color(0xFFF6E8C6),
    this.estiloRotulo = const TextStyle(fontSize: 10.5),
  });
  final int semente;
  final int niveis;
  final double escala;
  final double velocidade;
  final double levantamento;
  final bool mostrarPicos;
  final Color corLinha;
  final Color corBaixa;
  final Color corAlta;
  final TextStyle estiloRotulo;

  @override
  Widget build(BuildContext context) => LivingContours(
        seed: semente,
        levels: niveis,
        scale: escala,
        speed: velocidade,
        lift: levantamento,
        showSummits: mostrarPicos,
        lineColor: corLinha,
        lowColor: corBaixa,
        highColor: corAlta,
        labelStyle: estiloRotulo,
      );
}

/// LadrilhosGirando do pacote, TurningTiles.
class LadrilhosGirandoMotion extends StatelessWidget {
  const LadrilhosGirandoMotion({
    super.key,
    this.padrao = PadraoLadrilhoEstudos.circulos,
    this.colunas = 5,
    this.cores = const [
      Color(0xFF17305C),
      Color(0xFFE5502B),
      Color(0xFFF6EBD3),
    ],
    this.corFundo = const Color(0xFFF2B53C),
    this.escalonamento = const Duration(milliseconds: 110),
    this.duracaoVirada = const Duration(milliseconds: 620),
    this.semente = 2,
    this.aoTocar,
  });
  final PadraoLadrilhoEstudos padrao;
  final int colunas;
  final List<Color> cores;
  final Color corFundo;
  final Duration escalonamento;
  final Duration duracaoVirada;
  final int semente;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) => TurningTiles(
        pattern: _padraoLadrilho(padrao),
        columns: colunas,
        colors: cores,
        backgroundColor: corFundo,
        stagger: escalonamento,
        turnDuration: duracaoVirada,
        seed: semente,
        onTap: aoTocar,
      );
}


// ----------------------------------------------------------------
// Texto cinetico: SlicedText, TextRing, WeightWave.
// ----------------------------------------------------------------

/// TextoFatiado do pacote, SlicedText.
class TextoFatiadoMotion extends StatelessWidget {
  const TextoFatiadoMotion(this.texto, {
    super.key,
    this.estilo = const TextStyle(fontSize: 64, fontWeight: FontWeight.w900),
    this.fatias = 7,
    this.inclinacao = 0.35,
    this.escalonamento = 0.35,
    this.duracao = const Duration(milliseconds: 900),
    this.alinhamentoTexto = TextAlign.center,
    this.aoAssentar,
  });
  final String texto;
  final TextStyle estilo;
  final int fatias;
  final double inclinacao;
  final double escalonamento;
  final Duration duracao;
  final TextAlign alinhamentoTexto;
  final VoidCallback? aoAssentar;

  @override
  Widget build(BuildContext context) => SlicedText(
        texto,
        style: estilo,
        slices: fatias,
        lean: inclinacao,
        stagger: escalonamento,
        duration: duracao,
        textAlign: alinhamentoTexto,
        onSettled: aoAssentar,
      );
}

/// AnelTexto do pacote, TextRing.
class AnelTextoMotion extends StatelessWidget {
  const AnelTextoMotion(this.texto, {
    super.key,
    required this.filho,
    this.estilo = const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
    this.raio = 0.42,
    this.inclinacao = 0.32,
    this.rolagem = -0.12,
    this.giro = 0.7,
    this.corFundoTexto,
    this.aneis = 1,
  });
  final String texto;
  final Widget filho;
  final TextStyle estilo;
  final double raio;
  final double inclinacao;
  final double rolagem;
  final double giro;
  final Color? corFundoTexto;
  final int aneis;

  @override
  Widget build(BuildContext context) => TextRing(
        texto,
        child: filho,
        style: estilo,
        radius: raio,
        tilt: inclinacao,
        roll: rolagem,
        spin: giro,
        backColor: corFundoTexto,
        rings: aneis,
      );
}

/// OndaPesoTexto do pacote, WeightWave.
class OndaPesoTextoMotion extends StatelessWidget {
  const OndaPesoTextoMotion(this.texto, {
    super.key,
    this.estilo = const TextStyle(),
    this.pesoMinimo = 400,
    this.pesoMaximo = 900,
    this.velocidade = 1,
    this.ondas = 1,
    this.alcance = 90,
    this.alturaLinha = 0.86,
  });
  final String texto;
  final TextStyle estilo;
  final double pesoMinimo;
  final double pesoMaximo;
  final double velocidade;
  final double ondas;
  final double alcance;
  final double alturaLinha;

  @override
  Widget build(BuildContext context) => WeightWave(
        texto,
        style: estilo,
        minWeight: pesoMinimo,
        maxWeight: pesoMaximo,
        speed: velocidade,
        waves: ondas,
        reach: alcance,
        lineHeight: alturaLinha,
      );
}


// ----------------------------------------------------------------
// Luz: BorderBeam, HoloFoil, PlasmaGlobe.
// ----------------------------------------------------------------

/// FeixeBorda do pacote, BorderBeam.
class FeixeBordaMotion extends StatelessWidget {
  const FeixeBordaMotion({
    super.key,
    required this.filho,
    this.ativo = true,
    this.raio = 24,
    this.cores = const [
      Color(0xFFFFE3B8),
      Color(0xFFFF9D5C),
      Color(0xFFE2486B),
    ],
    this.largura = 2,
    this.brilho = 14,
    this.comprimento = 0.34,
    this.feixes = 1,
    this.volta = const Duration(milliseconds: 3200),
  });
  final Widget filho;
  final bool ativo;
  final double raio;
  final List<Color> cores;
  final double largura;
  final double brilho;
  final double comprimento;
  final int feixes;
  final Duration volta;

  @override
  Widget build(BuildContext context) => BorderBeam(
        child: filho,
        active: ativo,
        radius: raio,
        colors: cores,
        width: largura,
        glow: brilho,
        length: comprimento,
        beams: feixes,
        lap: volta,
      );
}

/// FolhaHolografica do pacote, HoloFoil.
class FolhaHolograficaMotion extends StatelessWidget {
  const FolhaHolograficaMotion({
    super.key,
    required this.filho,
    this.padrao = PadraoFolhaHolograficaEstudos.linhas,
    this.intensidade = 0.8,
    this.grao = 9,
    this.raio = 18,
    this.inclinacao = 0.3,
    this.balanco = 1,
  });
  final Widget filho;
  final PadraoFolhaHolograficaEstudos padrao;
  final double intensidade;
  final double grao;
  final double raio;
  final double inclinacao;
  final double balanco;

  @override
  Widget build(BuildContext context) => HoloFoil(
        child: filho,
        pattern: _padraoFolha(padrao),
        intensity: intensidade,
        grain: grao,
        radius: raio,
        lean: inclinacao,
        sway: balanco,
      );
}

/// GloboPlasma do pacote, PlasmaGlobe.
class GloboPlasmaMotion extends StatelessWidget {
  const GloboPlasmaMotion({
    super.key,
    this.fios = 11,
    this.corNucleo = const Color(0xFFFFE9DC),
    this.corFio = const Color(0xFFFF7DB0),
    this.corNeblina = const Color(0xFF6A4DFF),
    this.intensidade = 1,
    this.velocidade = 1,
    this.rotuloSemantico = 'Globo de plasma',
  });
  final int fios;
  final Color corNucleo;
  final Color corFio;
  final Color corNeblina;
  final double intensidade;
  final double velocidade;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => PlasmaGlobe(
        threads: fios,
        coreColor: corNucleo,
        threadColor: corFio,
        hazeColor: corNeblina,
        intensity: intensidade,
        speed: velocidade,
        semanticLabel: rotuloSemantico,
      );
}


// ----------------------------------------------------------------
// Dimensao: BlockField, DotGlobe, KnotRibbon.
// ----------------------------------------------------------------

/// CampoBlocos do pacote, BlockField.
class CampoBlocosMotion extends StatelessWidget {
  const CampoBlocosMotion({
    super.key,
    this.blocos = 13,
    this.altura = 0.9,
    this.velocidade = 1,
    this.coresTopo = const [
      Color(0xFF1C3AA9),
      Color(0xFF3E6BF2),
      Color(0xFFF6F1E4),
      Color(0xFFF2643D),
    ],
    this.vao = 0.1,
    this.zoom = 1,
  });
  final int blocos;
  final double altura;
  final double velocidade;
  final List<Color> coresTopo;
  final double vao;
  final double zoom;

  @override
  Widget build(BuildContext context) => BlockField(
        blocks: blocos,
        height: altura,
        speed: velocidade,
        topColors: coresTopo,
        gap: vao,
        zoom: zoom,
      );
}

/// GloboPontos do pacote, DotGlobe.
class GloboPontosMotion extends StatelessWidget {
  const GloboPontosMotion({
    super.key,
    this.rotas = const [],
    this.ehTerra,
    this.pontos = 2600,
    this.corTerra = const Color(0xFF2B50E0),
    this.corMar = const Color(0xFFB9C4E4),
    this.corRota = const Color(0xFFE8552D),
    this.giroParado = 0.22,
    this.inclinacao = 0.36,
    this.rotuloSemantico = 'Globo',
  });
  final List<RotaGloboEstudos> rotas;
  final bool Function(double latitude, double longitude)? ehTerra;
  final int pontos;
  final Color corTerra;
  final Color corMar;
  final Color corRota;
  final double giroParado;
  final double inclinacao;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => DotGlobe(
        routes: [for (final r in rotas) r._converter()],
        isLand: ehTerra,
        dots: pontos,
        landColor: corTerra,
        seaColor: corMar,
        routeColor: corRota,
        idleSpin: giroParado,
        tilt: inclinacao,
        semanticLabel: rotuloSemantico,
      );
}

/// FitaNo do pacote, KnotRibbon.
class FitaNoMotion extends StatelessWidget {
  const FitaNoMotion({
    super.key,
    this.enrolamentos = 2,
    this.voltas = 3,
    this.espessura = 0.3,
    this.cores = const [
      Color(0xFF2B50E0),
      Color(0xFFEE6A3C),
      Color(0xFFF3C25B),
    ],
    this.brilhoSuperficie = 0.8,
    this.giroParado = 0.5,
    this.rotuloSemantico,
  });
  final int enrolamentos;
  final int voltas;
  final double espessura;
  final List<Color> cores;
  final double brilhoSuperficie;
  final double giroParado;
  final String? rotuloSemantico;

  @override
  Widget build(BuildContext context) => KnotRibbon(
        windings: enrolamentos,
        loops: voltas,
        thickness: espessura,
        colors: cores,
        gloss: brilhoSuperficie,
        idleSpin: giroParado,
        semanticLabel: rotuloSemantico,
      );
}


// ----------------------------------------------------------------
// Digital: CrtScreen, GlitchBurst, HalftonePicture, Kaleidoscope.
// ----------------------------------------------------------------

/// TelaCrt do pacote, CrtScreen.
class TelaCrtMotion extends StatelessWidget {
  const TelaCrtMotion({
    super.key,
    required this.filho,
    this.ligado = true,
    this.curva = 1,
    this.linhasVarredura = 0.55,
    this.passoLinha = 3,
    this.franja = 1,
    this.brilho = 0.8,
    this.aoVivo = false,
  });
  final Widget filho;
  final bool ligado;
  final double curva;
  final double linhasVarredura;
  final double passoLinha;
  final double franja;
  final double brilho;
  final bool aoVivo;

  @override
  Widget build(BuildContext context) => CrtScreen(
        child: filho,
        on: ligado,
        curve: curva,
        scanLines: linhasVarredura,
        linePitch: passoLinha,
        fringe: franja,
        glow: brilho,
        live: aoVivo,
      );
}

/// FalhaDigital do pacote, GlitchBurst.
class FalhaDigitalMotion extends StatelessWidget {
  const FalhaDigitalMotion({
    super.key,
    required this.filho,
    required this.disparo,
    this.intensidade = 1,
    this.separacao = 10,
    this.faixas = 14,
    this.duracao = const Duration(milliseconds: 900),
    this.aoAssentar,
  });
  final Widget filho;
  final Object disparo;
  final double intensidade;
  final double separacao;
  final int faixas;
  final Duration duracao;
  final VoidCallback? aoAssentar;

  @override
  Widget build(BuildContext context) => GlitchBurst(
        child: filho,
        trigger: disparo,
        intensity: intensidade,
        split: separacao,
        bands: faixas,
        duration: duracao,
        onSettled: aoAssentar,
      );
}

/// MeioTom do pacote, HalftonePicture.
class MeioTomMotion extends StatelessWidget {
  const MeioTomMotion({
    super.key,
    required this.filho,
    this.impresso = true,
    this.ponto = 7,
    this.corPapel = const Color(0xFFF7EFDC),
    this.lente = 62,
    this.deslize = 0.8,
    this.duracao = const Duration(milliseconds: 1100),
    this.curva = Curves.easeInOut,
  });
  final Widget filho;
  final bool impresso;
  final double ponto;
  final Color corPapel;
  final double lente;
  final double deslize;
  final Duration duracao;
  final Curve curva;

  @override
  Widget build(BuildContext context) => HalftonePicture(
        child: filho,
        printed: impresso,
        dot: ponto,
        paper: corPapel,
        lens: lente,
        slip: deslize,
        duration: duracao,
        curve: curva,
      );
}

/// Caleidoscopio do pacote, Kaleidoscope.
class CaleidoscopioMotion extends StatelessWidget {
  const CaleidoscopioMotion({
    super.key,
    required this.filho,
    this.lados = 6,
    this.velocidade = 1,
    this.zoom = 1.4,
    this.facetas = 0.6,
    this.aoVivo = false,
  });
  final Widget filho;
  final int lados;
  final double velocidade;
  final double zoom;
  final double facetas;
  final bool aoVivo;

  @override
  Widget build(BuildContext context) => Kaleidoscope(
        child: filho,
        sides: lados,
        speed: velocidade,
        zoom: zoom,
        facets: facetas,
        live: aoVivo,
      );
}


// ----------------------------------------------------------------
// Cenas: BurnThrough, IrisShutter, TileTurn.
// ----------------------------------------------------------------

/// QueimaCena do pacote, BurnThrough.
class QueimaCenaMotion extends StatelessWidget {
  const QueimaCenaMotion({
    super.key,
    required this.filho,
    this.origem = Alignment.center,
    this.corBrasa = const Color(0xFFFF7A2B),
    this.duracao = const Duration(milliseconds: 2600),
    this.curva = Curves.easeInOutSine,
    this.aoAssentar,
  });
  final Widget filho;
  final Alignment origem;
  final Color corBrasa;
  final Duration duracao;
  final Curve curva;
  final VoidCallback? aoAssentar;

  @override
  Widget build(BuildContext context) => BurnThrough(
        child: filho,
        origin: origem,
        emberColor: corBrasa,
        duration: duracao,
        curve: curva,
        onSettled: aoAssentar,
      );
}

/// IrisCena do pacote, IrisShutter.
class IrisCenaMotion extends StatelessWidget {
  const IrisCenaMotion({
    super.key,
    required this.filho,
    this.foco = Alignment.center,
    this.laminas = 8,
    this.cor = const Color(0xFF23262E),
    this.corBorda = const Color(0xFFE9B872),
    this.torcao = 1.1,
    this.duracao = const Duration(milliseconds: 1500),
    this.aoAssentar,
  });
  final Widget filho;
  final Alignment foco;
  final int laminas;
  final Color cor;
  final Color corBorda;
  final double torcao;
  final Duration duracao;
  final VoidCallback? aoAssentar;

  @override
  Widget build(BuildContext context) => IrisShutter(
        child: filho,
        focus: foco,
        blades: laminas,
        color: cor,
        edgeColor: corBorda,
        twist: torcao,
        duration: duracao,
        onSettled: aoAssentar,
      );
}

/// ViradaLadrilhos do pacote, TileTurn.
class ViradaLadrilhosMotion extends StatelessWidget {
  const ViradaLadrilhosMotion({
    super.key,
    required this.filho,
    this.origem = Alignment.topLeft,
    this.ladrilho = 60,
    this.espalhar = 0.6,
    this.corFundoTexto = const Color(0xFF101418),
    this.duracao = const Duration(milliseconds: 1500),
    this.curva = Curves.easeInOutSine,
    this.aoAssentar,
  });
  final Widget filho;
  final Alignment origem;
  final double ladrilho;
  final double espalhar;
  final Color corFundoTexto;
  final Duration duracao;
  final Curve curva;
  final VoidCallback? aoAssentar;

  @override
  Widget build(BuildContext context) => TileTurn(
        child: filho,
        origin: origem,
        tile: ladrilho,
        spread: espalhar,
        backColor: corFundoTexto,
        duration: duracao,
        curve: curva,
        onSettled: aoAssentar,
      );
}


// ----------------------------------------------------------------
// Toque: ElasticPicture, LightPainting, StringHarp.
// ----------------------------------------------------------------

/// ImagemElastica do pacote, ElasticPicture.
class ImagemElasticaMotion extends StatelessWidget {
  const ImagemElasticaMotion({
    super.key,
    required this.filho,
    this.rigidez = 1,
    this.tremida = 0.6,
    this.sombreamento = 0.6,
    this.alcance = 0.26,
    this.aoSoltar,
  });
  final Widget filho;
  final double rigidez;
  final double tremida;
  final double sombreamento;
  final double alcance;
  final VoidCallback? aoSoltar;

  @override
  Widget build(BuildContext context) => ElasticPicture(
        child: filho,
        stiffness: rigidez,
        wobble: tremida,
        shading: sombreamento,
        reach: alcance,
        onReleased: aoSoltar,
      );
}

/// PinturaLuz do pacote, LightPainting.
class PinturaLuzMotion extends StatelessWidget {
  const PinturaLuzMotion({
    super.key,
    this.cores = const [
      Color(0xFFFF5D73),
      Color(0xFFFFB347),
      Color(0xFF4FD6C2),
      Color(0xFF7B8CFF),
    ],
    this.largura = 15,
    this.vida = const Duration(milliseconds: 3600),
    this.faiscas = true,
    this.aoRiscar,
    this.filho,
  });
  final List<Color> cores;
  final double largura;
  final Duration vida;
  final bool faiscas;
  final VoidCallback? aoRiscar;
  final Widget? filho;

  @override
  Widget build(BuildContext context) => LightPainting(
        colors: cores,
        width: largura,
        life: vida,
        sparks: faiscas,
        onStroke: aoRiscar,
        child: filho,
      );
}

/// HarpaCordas do pacote, StringHarp.
class HarpaCordasMotion extends StatelessWidget {
  const HarpaCordasMotion({
    super.key,
    this.cordas = 12,
    this.cores = const [
      Color(0xFFFF6B5E),
      Color(0xFFFFC35B),
      Color(0xFF5FD8B4),
      Color(0xFF6FA8FF),
    ],
    this.corRepouso = const Color(0xFF6D7390),
    this.sustentacao = const Duration(milliseconds: 1900),
    this.flexao = 26,
    this.aoTocarCorda,
    this.rotuloSemantico = 'Cordas',
  });
  final int cordas;
  final List<Color> cores;
  final Color corRepouso;
  final Duration sustentacao;
  final double flexao;
  final void Function(int string, double force)? aoTocarCorda;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => StringHarp(
        strings: cordas,
        colors: cores,
        restColor: corRepouso,
        sustain: sustentacao,
        give: flexao,
        onPluck: aoTocarCorda,
        semanticLabel: rotuloSemantico,
      );
}


// ----------------------------------------------------------------
// Papel: Flourish, InkReveal, LetterUnfold, WaxSeal.
// ----------------------------------------------------------------

/// Floreio do pacote, Flourish.
class FloreioMotion extends StatelessWidget {
  const FloreioMotion({
    super.key,
    required this.visivel,
    this.estilo = EstiloFloreioEstudos.voluta,
    this.cor,
    this.tamanho = const Size(240, 56),
    this.ponta = 4.5,
    this.duracao = const Duration(milliseconds: 1400),
    this.aoDesenhar,
  });
  final bool visivel;
  final EstiloFloreioEstudos estilo;
  final Color? cor;
  final Size tamanho;
  final double ponta;
  final Duration duracao;
  final VoidCallback? aoDesenhar;

  @override
  Widget build(BuildContext context) => Flourish(
        visible: visivel,
        style: _estiloFloreio(estilo),
        color: cor,
        size: tamanho,
        nib: ponta,
        duration: duracao,
        onDrawn: aoDesenhar,
      );
}

/// RevelacaoTinta do pacote, InkReveal.
class RevelacaoTintaMotion extends StatelessWidget {
  const RevelacaoTintaMotion({
    super.key,
    required this.visivel,
    required this.filho,
    this.gotas = 7,
    this.aspereza = 0.14,
    this.semente = 3,
    this.duracao = const Duration(milliseconds: 1600),
    this.aoRevelar,
  });
  final bool visivel;
  final Widget filho;
  final int gotas;
  final double aspereza;
  final int semente;
  final Duration duracao;
  final VoidCallback? aoRevelar;

  @override
  Widget build(BuildContext context) => InkReveal(
        visible: visivel,
        child: filho,
        drops: gotas,
        roughness: aspereza,
        seed: semente,
        duration: duracao,
        onRevealed: aoRevelar,
      );
}

/// CartaAbrindo do pacote, LetterUnfold.
class CartaAbrindoMotion extends StatelessWidget {
  const CartaAbrindoMotion({
    super.key,
    required this.aberta,
    required this.filho,
    this.aoTocar,
    this.tamanho = const Size(230, 300),
    this.corPapel = const Color(0xFFFBF5E6),
    this.perspectiva = 0.0012,
    this.duracao = const Duration(milliseconds: 1300),
    this.aoAbrir,
    this.rotuloSemantico = 'Carta',
  });
  final bool aberta;
  final Widget filho;
  final VoidCallback? aoTocar;
  final Size tamanho;
  final Color corPapel;
  final double perspectiva;
  final Duration duracao;
  final VoidCallback? aoAbrir;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => LetterUnfold(
        open: aberta,
        child: filho,
        onTap: aoTocar,
        size: tamanho,
        paperColor: corPapel,
        perspective: perspectiva,
        duration: duracao,
        onOpened: aoAbrir,
        semanticLabel: rotuloSemantico,
      );
}

/// SeloCera do pacote, WaxSeal.
class SeloCeraMotion extends StatelessWidget {
  const SeloCeraMotion({
    super.key,
    required this.selado,
    required this.aoMudar,
    this.icone = Icons.auto_stories_rounded,
    this.cor = const Color(0xFFA32330),
    this.tamanho = 96,
    this.duracaoSelar = const Duration(milliseconds: 1350),
    this.duracaoQuebra = const Duration(milliseconds: 700),
    this.rotuloSemantico = 'Selo de cera',
  });
  final bool selado;
  final ValueChanged<bool> aoMudar;
  final IconData icone;
  final Color cor;
  final double tamanho;
  final Duration duracaoSelar;
  final Duration duracaoQuebra;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => WaxSeal(
        sealed: selado,
        onChanged: aoMudar,
        icon: icone,
        color: cor,
        size: tamanho,
        sealDuration: duracaoSelar,
        breakDuration: duracaoQuebra,
        semanticLabel: rotuloSemantico,
      );
}


// ----------------------------------------------------------------
// Clima: SunArc, WeatherScene, WindField.
// ----------------------------------------------------------------

/// ArcoSol do pacote, SunArc.
class ArcoSolMotion extends StatelessWidget {
  const ArcoSolMotion({
    super.key,
    required this.posicao,
    this.aoMudar,
    this.altura = 250,
    this.tamanhoSol = 34,
    this.rotuloInicio = 'Nascer do sol',
    this.rotuloFim = 'Por do sol',
    this.duracao = const Duration(milliseconds: 1400),
    this.curva = MotionCurves.move,
    this.rotuloSemantico = 'Posicao do sol',
  });
  final double posicao;
  final ValueChanged<double>? aoMudar;
  final double altura;
  final double tamanhoSol;
  final String rotuloInicio;
  final String rotuloFim;
  final Duration duracao;
  final Curve curva;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => SunArc(
        position: posicao,
        onChanged: aoMudar,
        height: altura,
        sunSize: tamanhoSol,
        startLabel: rotuloInicio,
        endLabel: rotuloFim,
        duration: duracao,
        curve: curva,
        semanticLabel: rotuloSemantico,
      );
}

/// CenaClima do pacote, WeatherScene.
class CenaClimaMotion extends StatelessWidget {
  const CenaClimaMotion({
    super.key,
    required this.clima,
    this.noite = false,
    this.vento = 0.3,
    this.intensidade = 1,
    this.relampago = true,
    this.transicao = const Duration(milliseconds: 1800),
    this.filho,
  });
  final ClimaEstudos clima;
  final bool noite;
  final double vento;
  final double intensidade;
  final bool relampago;
  final Duration transicao;
  final Widget? filho;

  @override
  Widget build(BuildContext context) => WeatherScene(
        kind: _clima(clima),
        night: noite,
        wind: vento,
        intensity: intensidade,
        lightning: relampago,
        transition: transicao,
        child: filho,
      );
}

/// CampoVento do pacote, WindField.
class CampoVentoMotion extends StatelessWidget {
  const CampoVentoMotion({
    super.key,
    required this.direcao,
    required this.velocidade,
    this.quantidade = 130,
    this.rastro = 14,
    this.turbulencia = 0.5,
    this.cor = Colors.white,
    this.espessuraTraco = 2,
    this.filho,
    this.rotuloSemantico = 'Vento',
  });
  final double direcao;
  final double velocidade;
  final int quantidade;
  final int rastro;
  final double turbulencia;
  final Color cor;
  final double espessuraTraco;
  final Widget? filho;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => WindField(
        direction: direcao,
        speed: velocidade,
        count: quantidade,
        trail: rastro,
        turbulence: turbulencia,
        color: cor,
        strokeWidth: espessuraTraco,
        child: filho,
        semanticLabel: rotuloSemantico,
      );
}


// ----------------------------------------------------------------
// Bem-estar: BreathingBloom, PulseTrace, WaterFill.
// ----------------------------------------------------------------

/// FlorRespiracao do pacote, BreathingBloom.
class FlorRespiracaoMotion extends StatelessWidget {
  const FlorRespiracaoMotion({
    super.key,
    this.rodando = true,
    this.inspirar = const Duration(seconds: 4),
    this.segurar = const Duration(seconds: 2),
    this.expirar = const Duration(seconds: 6),
    this.descansar = const Duration(seconds: 1),
    this.tamanho = 260,
    this.petalas = 8,
    this.cores = const [Color(0xFF19A7A0), Color(0xFF6FD3B8)],
    this.rotulos = const {
      FaseRespiracaoEstudos.inspirar: 'Inspire',
      FaseRespiracaoEstudos.segurar: 'Segure',
      FaseRespiracaoEstudos.expirar: 'Expire',
      FaseRespiracaoEstudos.descansar: 'Descanse',
    },
    this.rotuloParado = 'Respire devagar',
    this.estiloRotulo,
    this.aoMudarFase,
  });
  final bool rodando;
  final Duration inspirar;
  final Duration segurar;
  final Duration expirar;
  final Duration descansar;
  final double tamanho;
  final int petalas;
  final List<Color> cores;
  final Map<FaseRespiracaoEstudos, String> rotulos;
  final String rotuloParado;
  final TextStyle? estiloRotulo;
  final ValueChanged<FaseRespiracaoEstudos>? aoMudarFase;

  @override
  Widget build(BuildContext context) => BreathingBloom(
        running: rodando,
        inhale: inspirar,
        hold: segurar,
        exhale: expirar,
        rest: descansar,
        size: tamanho,
        petals: petalas,
        colors: cores,
        labels: {
          for (final e in rotulos.entries)
            _faseRespiracao(e.key): e.value,
        },
        idleLabel: rotuloParado,
        labelStyle: estiloRotulo,
        onPhase: aoMudarFase == null
            ? null
            : (f) => aoMudarFase!(_faseRespiracaoInversa(f)),
      );
}

/// TracoPulso do pacote, PulseTrace.
class TracoPulsoMotion extends StatelessWidget {
  const TracoPulsoMotion({
    super.key,
    required this.frequencia,
    this.rodando = true,
    this.altura = 110,
    this.cor = const Color(0xFFE5484D),
    this.espessuraTraco = 3,
    this.janela = const Duration(milliseconds: 2600),
    this.vao = 0.12,
    this.aoBater,
    this.rotuloSemantico = 'Batimentos',
  });
  final double frequencia;
  final bool rodando;
  final double altura;
  final Color cor;
  final double espessuraTraco;
  final Duration janela;
  final double vao;
  final VoidCallback? aoBater;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => PulseTrace(
        rate: frequencia,
        running: rodando,
        height: altura,
        color: cor,
        strokeWidth: espessuraTraco,
        window: janela,
        gap: vao,
        onBeat: aoBater,
        semanticLabel: rotuloSemantico,
      );
}

/// NivelAgua do pacote, WaterFill.
class NivelAguaMotion extends StatelessWidget {
  const NivelAguaMotion({
    super.key,
    required this.nivel,
    this.largura = 170,
    this.altura = 230,
    this.cor = const Color(0xFF35A7E0),
    this.corVidro,
    this.filho,
    this.respingo = 1,
    this.amortecimento = 1.5,
    this.rotuloSemantico = 'Agua',
  });
  final double nivel;
  final double largura;
  final double altura;
  final Color cor;
  final Color? corVidro;
  final Widget? filho;
  final double respingo;
  final double amortecimento;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => WaterFill(
        level: nivel,
        width: largura,
        height: altura,
        color: cor,
        glassColor: corVidro,
        child: filho,
        splash: respingo,
        damping: amortecimento,
        semanticLabel: rotuloSemantico,
      );
}


// ----------------------------------------------------------------
// Casa: PullLamp, ThermostatDial, WindowBlinds.
// ----------------------------------------------------------------

/// LuminariaCordao do pacote, PullLamp.
class LuminariaCordaoMotion extends StatelessWidget {
  const LuminariaCordaoMotion({
    super.key,
    required this.ligado,
    required this.aoMudar,
    this.brilho = 1,
    this.corCupula = const Color(0xFF1F6B57),
    this.corLuz = const Color(0xFFFFE3A0),
    this.corCordao,
    this.distanciaPuxada = 34,
    this.balanco = 1,
    this.filho,
    this.rotuloSemantico = 'Luminaria',
  });
  final bool ligado;
  final ValueChanged<bool> aoMudar;
  final double brilho;
  final Color corCupula;
  final Color corLuz;
  final Color? corCordao;
  final double distanciaPuxada;
  final double balanco;
  final Widget? filho;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => PullLamp(
        on: ligado,
        onChanged: aoMudar,
        brightness: brilho,
        shadeColor: corCupula,
        lightColor: corLuz,
        cordColor: corCordao,
        pullDistance: distanciaPuxada,
        swing: balanco,
        child: filho,
        semanticLabel: rotuloSemantico,
      );
}

/// Termostato do pacote, ThermostatDial.
class TermostatoMotion extends StatelessWidget {
  const TermostatoMotion({
    super.key,
    required this.alvo,
    required this.aoMudar,
    required this.atual,
    this.minimo = 10,
    this.maximo = 30,
    this.passo = 0.5,
    this.tamanho = 280,
    this.corFrio = const Color(0xFF2F7DE1),
    this.corQuente = const Color(0xFFEE5A24),
    this.corParado = const Color(0xFF2E3440),
    this.unidade = '°',
    this.rotuloSemantico = 'Termostato',
  });
  final double alvo;
  final ValueChanged<double> aoMudar;
  final double atual;
  final double minimo;
  final double maximo;
  final double passo;
  final double tamanho;
  final Color corFrio;
  final Color corQuente;
  final Color corParado;
  final String unidade;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => ThermostatDial(
        target: alvo,
        onChanged: aoMudar,
        current: atual,
        minimum: minimo,
        maximum: maximo,
        step: passo,
        size: tamanho,
        coldColor: corFrio,
        warmColor: corQuente,
        idleColor: corParado,
        unit: unidade,
        semanticLabel: rotuloSemantico,
      );
}

/// Persiana do pacote, WindowBlinds.
class PersianaMotion extends StatelessWidget {
  const PersianaMotion({
    super.key,
    required this.filho,
    required this.baixada,
    required this.aoMudarBaixada,
    this.inclinacao = 0,
    this.laminas = 12,
    this.cor = const Color(0xFFF4EBDD),
    this.mola,
    this.escalonamento = 0.35,
    this.duracaoInclinacao = const Duration(milliseconds: 900),
    this.rotuloSemantico = 'Persiana',
  });
  final Widget filho;
  final double baixada;
  final ValueChanged<double> aoMudarBaixada;
  final double inclinacao;
  final int laminas;
  final Color cor;
  final MolaEstudos? mola;
  final double escalonamento;
  final Duration duracaoInclinacao;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => WindowBlinds(
        child: filho,
        lowered: baixada,
        onLoweredChanged: aoMudarBaixada,
        tilt: inclinacao,
        slats: laminas,
        color: cor,
        spring: mola?._converter(),
        stagger: escalonamento,
        tiltDuration: duracaoInclinacao,
        semanticLabel: rotuloSemantico,
      );
}


// ----------------------------------------------------------------
// Viagem: CompassDial, MapPin, MarkerCluster, RouteTrace, SplitFlap.
// ----------------------------------------------------------------

/// Bussola do pacote, CompassDial.
class BussolaMotion extends StatelessWidget {
  const BussolaMotion({
    super.key,
    required this.direcaoGraus,
    this.rumo,
    this.tamanho = 230,
    this.cor,
    this.corNorte = const Color(0xFFE0402F),
    this.corRumo,
    this.corFundo,
    this.quique = 0.42,
    this.duracao = const Duration(milliseconds: 760),
    this.mostrarLeitura = true,
  });
  final double direcaoGraus;
  final double? rumo;
  final double tamanho;
  final Color? cor;
  final Color corNorte;
  final Color? corRumo;
  final Color? corFundo;
  final double quique;
  final Duration duracao;
  final bool mostrarLeitura;

  @override
  Widget build(BuildContext context) => CompassDial(
        heading: direcaoGraus,
        bearing: rumo,
        size: tamanho,
        color: cor,
        northColor: corNorte,
        bearingColor: corRumo,
        backgroundColor: corFundo,
        bounce: quique,
        duration: duracao,
        showReadout: mostrarLeitura,
      );
}

/// AlfineteMapa do pacote, MapPin.
class AlfineteMapaMotion extends StatelessWidget {
  const AlfineteMapaMotion({
    super.key,
    required this.rotulo,
    required this.icone,
    this.selecionado = false,
    this.aoTocar,
    this.cor,
    this.corFrente,
    this.tamanho = 44,
    this.alturaQueda = 120,
    this.atraso = Duration.zero,
    this.duracao = const Duration(milliseconds: 820),
  });
  final String rotulo;
  final IconData icone;
  final bool selecionado;
  final VoidCallback? aoTocar;
  final Color? cor;
  final Color? corFrente;
  final double tamanho;
  final double alturaQueda;
  final Duration atraso;
  final Duration duracao;

  @override
  Widget build(BuildContext context) => MapPin(
        label: rotulo,
        icon: icone,
        selected: selecionado,
        onTap: aoTocar,
        color: cor,
        foregroundColor: corFrente,
        size: tamanho,
        dropHeight: alturaQueda,
        delay: atraso,
        duration: duracao,
      );
}

/// GrupoMarcadores do pacote, MarkerCluster.
class GrupoMarcadoresMotion extends StatelessWidget {
  const GrupoMarcadoresMotion({
    super.key,
    required this.marcadores,
    required this.expandido,
    required this.aoExpandir,
    this.tamanho = 60,
    this.tamanhoMarcador = 44,
    this.cor,
    this.corFrente,
    this.mostrarLigacoes = true,
    this.quique = 0.32,
    this.duracao = const Duration(milliseconds: 480),
  });
  final List<MarcadorGrupoEstudos> marcadores;
  final bool expandido;
  final VoidCallback aoExpandir;
  final double tamanho;
  final double tamanhoMarcador;
  final Color? cor;
  final Color? corFrente;
  final bool mostrarLigacoes;
  final double quique;
  final Duration duracao;

  @override
  Widget build(BuildContext context) => MarkerCluster(
        markers: [for (final m in marcadores) m._converter()],
        expanded: expandido,
        onExpand: aoExpandir,
        size: tamanho,
        markerSize: tamanhoMarcador,
        color: cor,
        foregroundColor: corFrente,
        showLinks: mostrarLigacoes,
        bounce: quique,
        duration: duracao,
      );
}

/// TracoRota do pacote, RouteTrace.
class TracoRotaMotion extends StatelessWidget {
  const TracoRotaMotion({
    super.key,
    required this.pontos,
    required this.progresso,
    this.filho,
    this.marcador,
    this.tamanhoMarcador = 34,
    this.cor,
    this.corContorno = Colors.white,
    this.espessuraTraco = 7,
    this.suavidade = 1,
    this.duracao = const Duration(milliseconds: 2600),
    this.curva = Curves.easeInOutCubic,
    this.rotuloSemantico = 'Rota',
  });
  final List<Offset> pontos;
  final double progresso;
  final Widget? filho;
  final Widget? marcador;
  final double tamanhoMarcador;
  final Color? cor;
  final Color corContorno;
  final double espessuraTraco;
  final double suavidade;
  final Duration duracao;
  final Curve curva;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => RouteTrace(
        points: pontos,
        progress: progresso,
        child: filho,
        marker: marcador,
        markerSize: tamanhoMarcador,
        color: cor,
        casingColor: corContorno,
        strokeWidth: espessuraTraco,
        smoothness: suavidade,
        duration: duracao,
        curve: curva,
        semanticLabel: rotuloSemantico,
      );
}

/// PainelLetras do pacote, SplitFlap.
class PainelLetrasMotion extends StatelessWidget {
  const PainelLetrasMotion({
    super.key,
    required this.texto,
    this.colunas,
    this.larguraCelula = 26,
    this.alturaCelula = 40,
    this.vao = 3,
    this.cor = const Color(0xFF1C2027),
    this.corTexto = const Color(0xFFF7F2E4),
    this.estiloTexto,
    this.duracaoVirada = const Duration(milliseconds: 90),
    this.maxViradas = 9,
    this.escalonamento = const Duration(milliseconds: 45),
    this.aoAssentar,
  });
  final String texto;
  final int? colunas;
  final double larguraCelula;
  final double alturaCelula;
  final double vao;
  final Color cor;
  final Color corTexto;
  final TextStyle? estiloTexto;
  final Duration duracaoVirada;
  final int maxViradas;
  final Duration escalonamento;
  final VoidCallback? aoAssentar;

  @override
  Widget build(BuildContext context) => SplitFlap(
        text: texto,
        columns: colunas,
        cellWidth: larguraCelula,
        cellHeight: alturaCelula,
        gap: vao,
        color: cor,
        textColor: corTexto,
        textStyle: estiloTexto,
        flipDuration: duracaoVirada,
        maxFlips: maxViradas,
        stagger: escalonamento,
        onSettled: aoAssentar,
      );
}
