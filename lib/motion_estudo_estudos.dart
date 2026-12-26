// flutter_motion_studio 0.5.0 em escala, fatia estudo, ordem de
// Wesley em 2026-12-26. Este arquivo e o unico importador do
// pacote nesta fatia: aprendizado, leitura, midia, graficos,
// escrita, assistente, mensagens, conquistas, jogo, produtividade,
// colecoes, comunidade e descoberta. So telas deferred importam
// este arquivo, para o pacote nao pesar a abertura. Nomes e
// parametros em portugues, tipos proprios convertidos aqui dentro,
// sem vazar tipo do pacote para as telas. Sem rota do pacote: a
// transicao do Estudos segue pagina solida deslizando, sem fade.
import 'package:flutter_motion_studio/flutter_motion_studio.dart';
import 'package:material_ui/material_ui.dart';

// ----------------------------------------------------------------
// Tipos proprios em portugues, convertidos para os do pacote.
// ----------------------------------------------------------------

/// Capitulo da regua de leitura, ChapterSpan do pacote.
class CapituloLeituraEstudos {
  const CapituloLeituraEstudos(this.titulo, this.tamanho);
  final String titulo;

  /// Tamanho em qualquer unidade, palavras ou paginas.
  final double tamanho;
}

/// Grifo sobre trecho de texto, TextMark do pacote.
class MarcaTextoEstudos {
  const MarcaTextoEstudos(this.inicio, this.fim, this.cor);
  final int inicio;
  final int fim;
  final Color cor;
}

/// Palavra da legenda sincronizada, LyricWord do pacote.
class PalavraLegendaEstudos {
  const PalavraLegendaEstudos(this.texto, this.inicio, this.fim);
  final String texto;
  final Duration inicio;
  final Duration fim;
}

/// Fatia do grafico de rosca, DonutSlice do pacote.
class FatiaGraficoEstudos {
  const FatiaGraficoEstudos(this.rotulo, this.valor, this.cor);
  final String rotulo;
  final double valor;
  final Color cor;
}

/// Problema apontado num texto, TextIssue do pacote.
class ProblemaTextoEstudos {
  const ProblemaTextoEstudos(this.inicio, this.fim, {this.cor});
  final int inicio;
  final int fim;
  final Color? cor;
}

/// Ferramenta da barra de formatacao, FormatTool do pacote.
class FerramentaFormatoEstudos {
  const FerramentaFormatoEstudos(this.icone, this.rotulo);
  final IconData icone;
  final String rotulo;
}

/// Estado de uma etapa do assistente, StepStatus do pacote.
enum EstadoEtapaEstudos { esperando, rodando, feita, falhou }

/// Etapa do assistente, AgentStep do pacote.
class EtapaAssistenteEstudos {
  const EtapaAssistenteEstudos(this.titulo, this.estado, {this.detalhe});
  final String titulo;
  final EstadoEtapaEstudos estado;
  final String? detalhe;
}

/// Livro da torre de lidos, TowerBook do pacote.
class LivroTorreEstudos {
  const LivroTorreEstudos(
    this.titulo,
    this.cor, {
    this.corTexto = Colors.white,
    this.espessura = 30,
    this.comprimento = 190,
  });
  final String titulo;
  final Color cor;
  final Color corTexto;
  final double espessura;
  final double comprimento;
}

/// Linha do ranking, LeaderboardEntry do pacote.
class EntradaRankingEstudos {
  const EntradaRankingEstudos({
    required this.id,
    required this.nome,
    required this.pontos,
    this.avatar,
    this.destacada = false,
  });
  final Object id;
  final String nome;
  final int pontos;
  final Widget? avatar;
  final bool destacada;
}

/// Fatia da roleta, PrizeSlice do pacote.
class FatiaRoletaEstudos {
  const FatiaRoletaEstudos(this.rotulo, this.cor,
      [this.corTexto = Colors.white]);
  final String rotulo;
  final Color cor;
  final Color corTexto;
}

/// Livro da prateleira, ShelfBook do pacote.
class LivroPrateleiraEstudos {
  const LivroPrateleiraEstudos({
    required this.titulo,
    required this.capa,
    required this.cor,
    this.corTexto = Colors.white,
    this.espessura = 46,
    this.altura = 180,
  });
  final String titulo;
  final Widget capa;
  final Color cor;
  final Color corTexto;
  final double espessura;
  final double altura;
}

/// Pessoa do circulo de membros, CircleMember do pacote.
class MembroCirculoEstudos {
  const MembroCirculoEstudos({
    required this.id,
    required this.nome,
    required this.avatar,
  });
  final Object id;
  final String nome;
  final Widget avatar;
}

/// Tema da bolha de descoberta, Topic do pacote.
class TemaBolhaEstudos {
  const TemaBolhaEstudos(this.rotulo, this.cor, {this.peso = 1});
  final String rotulo;
  final Color cor;
  final double peso;
}

/// Forma do grafico que muda, ChartShape do pacote.
enum FormaGraficoEstudos { barras, linha }

/// Estado do salvamento, SaveState do pacote.
enum EstadoSalvamentoEstudos { parado, salvando, salvo, offline, falhou }

/// Estado da orbe de voz, OrbState do pacote.
enum EstadoOrbeVozEstudos { pronta, ouvindo, pensando, falando }

/// Estado de entrega da mensagem, DeliveryStatus do pacote.
enum EstadoEntregaEstudos { enviando, enviada, entregue, lida, falhou }

// ----------------------------------------------------------------
// Aprendizado: LessonPath, QuizChoices, StrokeGuide, WordBank.
// ----------------------------------------------------------------

/// Trilha de licoes do pacote, LessonPath.
class TrilhaLicoesMotion extends StatelessWidget {
  const TrilhaLicoesMotion({
    super.key,
    required this.icones,
    required this.rotulos,
    required this.atual,
    this.onTocar,
    this.espacamento = 86,
    this.ondulacao = 84,
    this.tamanhoNo = 62,
    this.cor,
    this.corBloqueada,
    this.duracao = const Duration(milliseconds: 1000),
  });
  final List<IconData> icones;
  final List<String> rotulos;
  final int atual;
  final ValueChanged<int>? onTocar;
  final double espacamento;
  final double ondulacao;
  final double tamanhoNo;
  final Color? cor;
  final Color? corBloqueada;
  final Duration duracao;

  @override
  Widget build(BuildContext context) => LessonPath(
        icons: icones,
        labels: rotulos,
        current: atual,
        onTap: onTocar,
        spacing: espacamento,
        sway: ondulacao,
        nodeSize: tamanhoNo,
        color: cor,
        lockedColor: corBloqueada,
        duration: duracao,
      );
}

/// Alternativas de questao do pacote, QuizChoices. A tela guarda a
/// escolha e a correcao, o componente so mostra.
class EscolhaQuizMotion extends StatelessWidget {
  const EscolhaQuizMotion({
    super.key,
    required this.opcoes,
    required this.correta,
    required this.escolhida,
    required this.onEscolher,
    this.espacamento = 10,
    this.raio = 16,
    this.corCorreta = const Color(0xFF14804A),
    this.corErrada = const Color(0xFFC3313A),
    this.tremida = 9,
    this.duracao = const Duration(milliseconds: 620),
  });
  final List<String> opcoes;
  final int correta;
  final int? escolhida;
  final ValueChanged<int> onEscolher;
  final double espacamento;
  final double raio;
  final Color corCorreta;
  final Color corErrada;
  final double tremida;
  final Duration duracao;

  @override
  Widget build(BuildContext context) => QuizChoices(
        options: opcoes,
        correct: correta,
        chosen: escolhida,
        onChosen: onEscolher,
        spacing: espacamento,
        radius: raio,
        correctColor: corCorreta,
        wrongColor: corErrada,
        shake: tremida,
        duration: duracao,
      );
}

/// Guia de traco para desenhar por cima, StrokeGuide do pacote.
class GuiaTracoMotion extends StatelessWidget {
  const GuiaTracoMotion({
    super.key,
    required this.tracos,
    this.tamanho = 260,
    this.espessuraTraco = 0.13,
    this.tolerancia = 0.15,
    this.cor,
    this.corGuia,
    this.demonstrar = true,
    this.duracaoDemonstracao = const Duration(milliseconds: 1100),
    this.onTraco,
    this.onConcluir,
    this.rotuloSemantico = 'Desenhe por cima do guia',
  });
  final List<Path> tracos;
  final double tamanho;
  final double espessuraTraco;
  final double tolerancia;
  final Color? cor;
  final Color? corGuia;
  final bool demonstrar;
  final Duration duracaoDemonstracao;
  final ValueChanged<int>? onTraco;
  final VoidCallback? onConcluir;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => StrokeGuide(
        strokes: tracos,
        size: tamanho,
        strokeWidth: espessuraTraco,
        tolerance: tolerancia,
        color: cor,
        guideColor: corGuia,
        demonstrate: demonstrar,
        demoDuration: duracaoDemonstracao,
        onStroke: onTraco,
        onCompleted: onConcluir,
        semanticLabel: rotuloSemantico,
      );
}

/// Banco de palavras para montar frase, WordBank do pacote.
class BancoPalavrasMotion extends StatelessWidget {
  const BancoPalavrasMotion({
    super.key,
    required this.palavras,
    required this.frase,
    required this.onMudar,
    this.linhas = 2,
    this.alturaPeca = 46,
    this.espaco = 8,
    this.raio = 13,
    this.estiloTexto,
    this.corPeca,
    this.corLinha,
    this.mola,
  });
  final List<String> palavras;

  /// Indices das palavras ja colocadas na frase, na ordem.
  final List<int> frase;
  final ValueChanged<List<int>> onMudar;
  final int linhas;
  final double alturaPeca;
  final double espaco;
  final double raio;
  final TextStyle? estiloTexto;
  final Color? corPeca;
  final Color? corLinha;
  final SpringDescription? mola;

  @override
  Widget build(BuildContext context) => WordBank(
        words: palavras,
        sentence: frase,
        onChanged: onMudar,
        lines: linhas,
        tileHeight: alturaPeca,
        gap: espaco,
        radius: raio,
        textStyle: estiloTexto,
        tileColor: corPeca,
        lineColor: corLinha,
        spring: mola,
      );
}

// ----------------------------------------------------------------
// Leitura: BookOpen, ChapterScrubber, HighlightText, PageCurl,
// ReadAlongText, ReflowText.
// ----------------------------------------------------------------

/// Livro abrindo do pacote, BookOpen.
class LivroAbrindoMotion extends StatelessWidget {
  const LivroAbrindoMotion({
    super.key,
    required this.aberto,
    required this.capa,
    required this.pagina,
    this.paginaEsquerda,
    this.onTocar,
    this.onAbrir,
    this.largura = 150,
    this.altura = 216,
    this.folhas = 3,
    this.espessura = 7,
    this.corCapa = const Color(0xFF4A2A22),
    this.corPapel = const Color(0xFFFBF6EA),
    this.duracao = const Duration(milliseconds: 1250),
    this.rotuloSemantico = 'Livro',
  });
  final bool aberto;
  final Widget capa;
  final Widget pagina;
  final Widget? paginaEsquerda;
  final VoidCallback? onTocar;
  final VoidCallback? onAbrir;
  final double largura;
  final double altura;
  final int folhas;
  final double espessura;
  final Color corCapa;
  final Color corPapel;
  final Duration duracao;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => BookOpen(
        open: aberto,
        cover: capa,
        page: pagina,
        leftPage: paginaEsquerda,
        onTap: onTocar,
        onOpened: onAbrir,
        width: largura,
        height: altura,
        leaves: folhas,
        thickness: espessura,
        boardColor: corCapa,
        paperColor: corPapel,
        duration: duracao,
        semanticLabel: rotuloSemantico,
      );
}

/// Regua de capitulos do pacote, ChapterScrubber. Posicao de 0 a 1.
class ReguaCapitulosMotion extends StatelessWidget {
  const ReguaCapitulosMotion({
    super.key,
    required this.capitulos,
    required this.posicao,
    required this.onMudar,
    this.onTerminar,
    this.alturaBarra = 8,
    this.inchaco = 22,
    this.espaco = 3,
    this.cor,
    this.corTrilha,
    this.estiloTitulo,
    this.rotuloSemantico = 'Posição de leitura',
  });
  final List<CapituloLeituraEstudos> capitulos;
  final double posicao;
  final ValueChanged<double> onMudar;
  final ValueChanged<double>? onTerminar;
  final double alturaBarra;
  final double inchaco;
  final double espaco;
  final Color? cor;
  final Color? corTrilha;
  final TextStyle? estiloTitulo;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => ChapterScrubber(
        chapters: [
          for (final c in capitulos) ChapterSpan(c.titulo, c.tamanho),
        ],
        position: posicao.clamp(0.0, 1.0).toDouble(),
        onChanged: onMudar,
        onChangeEnd: onTerminar,
        barHeight: alturaBarra,
        swell: inchaco,
        gap: espaco,
        color: cor,
        trackColor: corTrilha,
        titleStyle: estiloTitulo,
        semanticLabel: rotuloSemantico,
      );
}

/// Texto com grifo animado do pacote, HighlightText.
class TextoGrifadoMotion extends StatelessWidget {
  const TextoGrifadoMotion({
    super.key,
    required this.texto,
    required this.marcas,
    this.onMarcar,
    this.onTocarMarca,
    this.estilo,
    this.corCaneta = const Color(0xFFFFD84D),
    this.opacidade = 0.55,
    this.velocidade = 900,
  });
  final String texto;
  final List<MarcaTextoEstudos> marcas;
  final ValueChanged<MarcaTextoEstudos>? onMarcar;
  final ValueChanged<MarcaTextoEstudos>? onTocarMarca;
  final TextStyle? estilo;
  final Color corCaneta;
  final double opacidade;
  final double velocidade;

  @override
  Widget build(BuildContext context) => HighlightText(
        text: texto,
        marks: [
          for (final m in marcas) TextMark(m.inicio, m.fim, m.cor),
        ],
        onMark: onMarcar == null
            ? null
            : (m) => onMarcar!(MarcaTextoEstudos(m.start, m.end, m.color)),
        onMarkTap: onTocarMarca == null
            ? null
            : (m) =>
                onTocarMarca!(MarcaTextoEstudos(m.start, m.end, m.color)),
        style: estilo,
        penColor: corCaneta,
        opacity: opacidade,
        speed: velocidade,
      );
}

/// Virada de pagina do pacote, PageCurl.
class ViradaPaginaMotion extends StatelessWidget {
  const ViradaPaginaMotion({
    super.key,
    required this.quantidade,
    required this.montarPagina,
    required this.paginaAtual,
    required this.onMudar,
    this.corPapel,
    this.corVerso,
    this.limiar = 0.3,
    this.toqueVira = true,
    this.duracao = const Duration(milliseconds: 620),
  });
  final int quantidade;
  final IndexedWidgetBuilder montarPagina;
  final int paginaAtual;
  final ValueChanged<int> onMudar;
  final Color? corPapel;
  final Color? corVerso;
  final double limiar;
  final bool toqueVira;
  final Duration duracao;

  @override
  Widget build(BuildContext context) => PageCurl(
        itemCount: quantidade,
        itemBuilder: montarPagina,
        index: paginaAtual,
        onChanged: onMudar,
        paperColor: corPapel,
        backColor: corVerso,
        threshold: limiar,
        tapToTurn: toqueVira,
        duration: duracao,
      );
}

/// Texto acompanhado palavra a palavra, ReadAlongText do pacote.
class TextoAcompanhadoMotion extends StatelessWidget {
  const TextoAcompanhadoMotion({
    super.key,
    required this.texto,
    required this.palavraAtual,
    this.onTocarPalavra,
    this.altura,
    this.estilo,
    this.cor,
    this.apagado = 0.42,
    this.duracao = const Duration(milliseconds: 190),
    this.palavrasFolga = 6,
  });
  final String texto;
  final int? palavraAtual;
  final ValueChanged<int>? onTocarPalavra;
  final double? altura;
  final TextStyle? estilo;
  final Color? cor;
  final double apagado;
  final Duration duracao;
  final int palavrasFolga;

  @override
  Widget build(BuildContext context) => ReadAlongText(
        text: texto,
        word: palavraAtual,
        onWordTap: onTocarPalavra,
        height: altura,
        style: estilo,
        color: cor,
        dim: apagado,
        duration: duracao,
        graceWords: palavrasFolga,
      );
}

/// Texto que reflui ao mudar de estilo, ReflowText do pacote.
class TextoRefluindoMotion extends StatelessWidget {
  const TextoRefluindoMotion(
    this.texto, {
    super.key,
    this.estilo,
    this.alinhamento = TextAlign.start,
    this.duracao = const Duration(milliseconds: 520),
    this.escalonamento = 0.25,
    this.curva = MotionCurves.move,
  });
  final String texto;
  final TextStyle? estilo;
  final TextAlign alinhamento;
  final Duration duracao;
  final double escalonamento;
  final Curve curva;

  @override
  Widget build(BuildContext context) => ReflowText(
        texto,
        style: estilo,
        textAlign: alinhamento,
        duration: duracao,
        stagger: escalonamento.clamp(0.0, 0.99).toDouble(),
        curve: curva,
      );
}

// ----------------------------------------------------------------
// Midia: LyricLine, SpectrumBars, VinylPlayer, WaveformScrubber.
// ----------------------------------------------------------------

/// Linha de legenda que enche no tempo da voz, LyricLine do pacote.
class LinhaLegendaMotion extends StatelessWidget {
  const LinhaLegendaMotion({
    super.key,
    required this.palavras,
    required this.posicao,
    this.intervalo = const Duration(milliseconds: 250),
    this.estilo,
    this.cor,
    this.corAtiva,
    this.levantada = 5,
    this.alinhamento = WrapAlignment.start,
  });
  final List<PalavraLegendaEstudos> palavras;
  final Duration posicao;
  final Duration intervalo;
  final TextStyle? estilo;
  final Color? cor;
  final Color? corAtiva;
  final double levantada;
  final WrapAlignment alinhamento;

  @override
  Widget build(BuildContext context) => LyricLine(
        words: [
          for (final p in palavras) LyricWord(p.texto, p.inicio, p.fim),
        ],
        position: posicao,
        updateInterval: intervalo,
        style: estilo,
        color: cor,
        activeColor: corAtiva,
        lift: levantada,
        alignment: alinhamento,
      );
}

/// Barras de espectro do pacote, SpectrumBars. Niveis de 0 a 1.
class BarrasEspectroMotion extends StatelessWidget {
  const BarrasEspectroMotion({
    super.key,
    required this.niveis,
    this.altura = 150,
    this.espaco = 5,
    this.cores = const [Color(0xFFFF5D73), Color(0xFFFFB35C)],
    this.corTampa,
    this.mostrarTampas = true,
    this.soltura = 0.22,
    this.gravidadeTampa = 1.6,
    this.minimo = 0.03,
  });
  final List<double> niveis;
  final double altura;
  final double espaco;
  final List<Color> cores;
  final Color? corTampa;
  final bool mostrarTampas;
  final double soltura;
  final double gravidadeTampa;
  final double minimo;

  @override
  Widget build(BuildContext context) => SpectrumBars(
        levels: niveis,
        height: altura,
        gap: espaco,
        colors: cores,
        capColor: corTampa,
        showCaps: mostrarTampas,
        release: soltura,
        capGravity: gravidadeTampa,
        minimum: minimo,
      );
}

/// Toca-disco do pacote, VinylPlayer.
class TocaDiscoMotion extends StatelessWidget {
  const TocaDiscoMotion({
    super.key,
    required this.tocando,
    required this.capa,
    this.onTocar,
    this.tamanho = 180,
    this.deslize = 0.52,
    this.velocidade = 33.3,
    this.corDisco = const Color(0xFF14141A),
    this.corBraco = const Color(0xFFD9D4CC),
    this.mostrarBraco = true,
    this.duracao = const Duration(milliseconds: 900),
    this.rotuloSemantico = 'Toca-disco',
  });
  final bool tocando;
  final Widget capa;
  final VoidCallback? onTocar;
  final double tamanho;
  final double deslize;
  final double velocidade;
  final Color corDisco;
  final Color corBraco;
  final bool mostrarBraco;
  final Duration duracao;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => VinylPlayer(
        playing: tocando,
        cover: capa,
        onTap: onTocar,
        size: tamanho,
        slide: deslize,
        speed: velocidade,
        recordColor: corDisco,
        armColor: corBraco,
        showArm: mostrarBraco,
        duration: duracao,
        semanticLabel: rotuloSemantico,
      );
}

/// Onda do audio para arrastar, WaveformScrubber do pacote.
/// Posicao de 0 a 1, amostras de 0 a 1.
class OndaAudioMotion extends StatelessWidget {
  const OndaAudioMotion({
    super.key,
    required this.amostras,
    required this.posicao,
    required this.onBuscar,
    this.onTerminarBusca,
    this.altura = 88,
    this.larguraBarra = 4,
    this.espaco = 3,
    this.cor,
    this.corTocada,
    this.inchaco = 0.7,
    this.alcance = 34,
    this.rotuloSemantico = 'Posição do áudio',
  });
  final List<double> amostras;
  final double posicao;
  final ValueChanged<double> onBuscar;
  final VoidCallback? onTerminarBusca;
  final double altura;
  final double larguraBarra;
  final double espaco;
  final Color? cor;
  final Color? corTocada;
  final double inchaco;
  final double alcance;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => WaveformScrubber(
        samples: amostras,
        position: posicao.clamp(0.0, 1.0).toDouble(),
        onSeek: onBuscar,
        onSeekEnd: onTerminarBusca,
        height: altura,
        barWidth: larguraBarra,
        gap: espaco,
        color: cor,
        playedColor: corTocada,
        swell: inchaco,
        reach: alcance,
        semanticLabel: rotuloSemantico,
      );
}

// ----------------------------------------------------------------
// Graficos: DonutChart, HeatGrid, MorphChart, RadarMorph,
// TrendChart.
// ----------------------------------------------------------------

/// Grafico de rosca do pacote, DonutChart.
class GraficoRoscaMotion extends StatefulWidget {
  const GraficoRoscaMotion({
    super.key,
    required this.fatias,
    required this.selecionada,
    required this.onSelecionar,
    required this.centro,
    this.tamanho = 220,
    this.espessura = 34,
    this.levantada = 8,
    this.espaco = 2.5,
    this.duracao = const Duration(milliseconds: 900),
    this.rotuloSemantico = 'Divisão',
  });
  final List<FatiaGraficoEstudos> fatias;
  final int? selecionada;
  final ValueChanged<int?> onSelecionar;

  /// Centro da rosca, recebe a fatia escolhida ou nulo.
  final Widget Function(BuildContext, FatiaGraficoEstudos?) centro;
  final double tamanho;
  final double espessura;
  final double levantada;
  final double espaco;
  final Duration duracao;
  final String rotuloSemantico;

  @override
  State<GraficoRoscaMotion> createState() => _GraficoRoscaMotionState();
}

class _GraficoRoscaMotionState extends State<GraficoRoscaMotion> {
  int? _selecionada;

  @override
  void initState() {
    super.initState();
    _selecionada = widget.selecionada;
  }

  @override
  Widget build(BuildContext context) => DonutChart(
        slices: [
          for (final f in widget.fatias) DonutSlice(f.rotulo, f.valor, f.cor),
        ],
        selected: _selecionada,
        onSelected: (i) { setState(() => _selecionada = i); widget.onSelecionar(i); },
        center: (contexto, fatia) => widget.centro(
          contexto,
          fatia == null
              ? null
              : FatiaGraficoEstudos(fatia.label, fatia.value, fatia.color),
        ),
        size: widget.tamanho,
        thickness: widget.espessura,
        lift: widget.levantada,
        gap: widget.espaco,
        duration: widget.duracao,
        semanticLabel: widget.rotuloSemantico,
      );
}

/// Grade de calor do pacote, HeatGrid. Valores de 0 a 1.
class GradeCalorMotion extends StatelessWidget {
  const GradeCalorMotion({
    super.key,
    required this.valores,
    this.linhas = 7,
    this.espaco = 4,
    this.raio = 5,
    this.corBaixa = const Color(0xFF84B9F3),
    this.corAlta = const Color(0xFF0E3D7E),
    this.corVazia,
    this.onInspecionar,
    this.duracao = const Duration(milliseconds: 1100),
    this.curva = Curves.easeOutBack,
    this.rotuloSemantico = 'Atividade',
  });
  final List<double> valores;
  final int linhas;
  final double espaco;
  final double raio;
  final Color corBaixa;
  final Color corAlta;
  final Color? corVazia;
  final ValueChanged<int?>? onInspecionar;
  final Duration duracao;
  final Curve curva;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => HeatGrid(
        values: valores,
        rows: linhas,
        gap: espaco,
        radius: raio,
        lowColor: corBaixa,
        highColor: corAlta,
        emptyColor: corVazia,
        onInspect: onInspecionar,
        duration: duracao,
        curve: curva,
        semanticLabel: rotuloSemantico,
      );
}

/// Grafico que vira barras ou linha, MorphChart do pacote.
class GraficoFormaMotion extends StatelessWidget {
  const GraficoFormaMotion({
    super.key,
    required this.valores,
    required this.rotulos,
    required this.forma,
    this.maximo,
    this.altura = 200,
    this.larguraBarra = 22,
    this.cor = const Color(0xFF257DE0),
    this.duracao = const Duration(milliseconds: 1000),
    this.formatar,
    this.rotuloSemantico = 'Gráfico',
  });
  final List<double> valores;
  final List<String> rotulos;
  final FormaGraficoEstudos forma;
  final double? maximo;
  final double altura;
  final double larguraBarra;
  final Color cor;
  final Duration duracao;
  final String Function(double)? formatar;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => MorphChart(
        values: valores,
        labels: rotulos,
        shape: forma == FormaGraficoEstudos.barras
            ? ChartShape.bars
            : ChartShape.line,
        maximum: maximo,
        height: altura,
        barWidth: larguraBarra,
        color: cor,
        duration: duracao,
        format: formatar,
        semanticLabel: rotuloSemantico,
      );
}

/// Radar de areas do pacote, RadarMorph. Valores de 0 a 1.
class RadarAreasMotion extends StatelessWidget {
  const RadarAreasMotion({
    super.key,
    required this.eixos,
    required this.valores,
    this.tamanho = 260,
    this.aneis = 3,
    this.cor = const Color(0xFF257DE0),
    this.duracao = const Duration(milliseconds: 900),
    this.escalonamento = 0.35,
    this.curva = const SpringCurve(damping: 0.72),
    this.rotuloSemantico = 'Perfil',
  });
  final List<String> eixos;
  final List<double> valores;
  final double tamanho;
  final int aneis;
  final Color cor;
  final Duration duracao;
  final double escalonamento;
  final Curve curva;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => RadarMorph(
        axes: eixos,
        values: valores,
        size: tamanho,
        rings: aneis,
        color: cor,
        duration: duracao,
        stagger: escalonamento,
        curve: curva,
        semanticLabel: rotuloSemantico,
      );
}

/// Grafico de tendencia do pacote, TrendChart.
class GraficoTendenciaMotion extends StatelessWidget {
  const GraficoTendenciaMotion({
    super.key,
    required this.valores,
    this.rotulos = const [],
    required this.cabecalho,
    this.onArrastar,
    this.minimo,
    this.maximo,
    this.altura = 170,
    this.cor = const Color(0xFF257DE0),
    this.espessuraLinha = 2.5,
    this.duracaoDesenho = const Duration(milliseconds: 1100),
    this.curva = MotionCurves.move,
    this.rotuloSemantico = 'Tendência',
  });
  final List<double> valores;
  final List<String> rotulos;

  /// Cabecalho que recebe o indice sob o dedo.
  final Widget Function(BuildContext, int) cabecalho;
  final ValueChanged<int?>? onArrastar;
  final double? minimo;
  final double? maximo;
  final double altura;
  final Color cor;
  final double espessuraLinha;
  final Duration duracaoDesenho;
  final Curve curva;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => TrendChart(
        values: valores,
        labels: rotulos,
        header: cabecalho,
        onScrub: onArrastar,
        minimum: minimo,
        maximum: maximo,
        height: altura,
        color: cor,
        strokeWidth: espessuraLinha,
        drawDuration: duracaoDesenho,
        curve: curva,
        semanticLabel: rotuloSemantico,
      );
}

// ----------------------------------------------------------------
// Escrita: CharacterBudget, CorrectableText, FocusParagraphs,
// FormatBar, SaveIndicator.
// ----------------------------------------------------------------

/// Orcamento de caracteres do pacote, CharacterBudget.
class OrcamentoCaracteresMotion extends StatelessWidget {
  const OrcamentoCaracteresMotion({
    super.key,
    required this.usados,
    required this.limite,
    this.avisarEm = 20,
    this.tamanho = 44,
    this.cor,
    this.corAviso = const Color(0xFFC77A12),
    this.corErro = const Color(0xFFC0392B),
    this.corTrilha,
    this.estiloTexto,
  });
  final int usados;
  final int limite;
  final int avisarEm;
  final double tamanho;
  final Color? cor;
  final Color corAviso;
  final Color corErro;
  final Color? corTrilha;
  final TextStyle? estiloTexto;

  @override
  Widget build(BuildContext context) => CharacterBudget(
        used: usados,
        limit: limite,
        warnAt: avisarEm,
        size: tamanho,
        color: cor,
        warningColor: corAviso,
        errorColor: corErro,
        trackColor: corTrilha,
        textStyle: estiloTexto,
      );
}

/// Texto corrigivel do pacote, CorrectableText.
class TextoCorrigivelMotion extends StatelessWidget {
  const TextoCorrigivelMotion({
    super.key,
    required this.texto,
    this.problemas = const [],
    this.selecionado,
    this.onTocarProblema,
    this.estilo,
    this.corCorrigida = const Color(0xFF23845B),
    this.duracao = const Duration(milliseconds: 620),
  });
  final String texto;
  final List<ProblemaTextoEstudos> problemas;
  final ProblemaTextoEstudos? selecionado;
  final ValueChanged<ProblemaTextoEstudos>? onTocarProblema;
  final TextStyle? estilo;
  final Color corCorrigida;
  final Duration duracao;

  @override
  Widget build(BuildContext context) => CorrectableText(
        text: texto,
        issues: [
          for (final p in problemas)
            TextIssue(p.inicio, p.fim, color: p.cor),
        ],
        selected: selecionado == null
            ? null
            : TextIssue(selecionado!.inicio, selecionado!.fim,
                color: selecionado!.cor),
        onIssueTap: onTocarProblema == null
            ? null
            : (p) => onTocarProblema!(
                ProblemaTextoEstudos(p.start, p.end, cor: p.color)),
        style: estilo,
        correctedColor: corCorrigida,
        duration: duracao,
      );
}

/// Paragrafos em foco do pacote, FocusParagraphs.
class ParagrafosFocoMotion extends StatefulWidget {
  const ParagrafosFocoMotion({
    super.key,
    required this.paragrafos,
    required this.atual,
    required this.onFocar,
    this.altura = 320,
    this.estilo,
    this.espaco = 18,
    this.apagado = 0.5,
    this.ancora = 0.35,
    this.duracao = const Duration(milliseconds: 460),
    this.curva = MotionCurves.move,
  });
  final List<String> paragrafos;
  final int? atual;
  final ValueChanged<int?> onFocar;
  final double altura;
  final TextStyle? estilo;
  final double espaco;
  final double apagado;
  final double ancora;
  final Duration duracao;
  final Curve curva;

  @override
  State<ParagrafosFocoMotion> createState() => _ParagrafosFocoMotionState();
}

class _ParagrafosFocoMotionState extends State<ParagrafosFocoMotion> {
  int? _atual;

  @override
  void initState() {
    super.initState();
    _atual = widget.atual;
  }

  @override
  Widget build(BuildContext context) => FocusParagraphs(
        paragraphs: widget.paragrafos,
        current: _atual,
        onFocus: (i) {
          setState(() => _atual = i);
          widget.onFocar(i);
        },
        height: widget.altura,
        style: widget.estilo,
        gap: widget.espaco,
        dim: widget.apagado,
        anchor: widget.ancora,
        duration: widget.duracao,
        curve: widget.curva,
      );
}

/// Barra de formatacao do pacote, FormatBar.
class BarraFormatacaoMotion extends StatelessWidget {
  const BarraFormatacaoMotion({
    super.key,
    required this.ferramentas,
    required this.ativas,
    required this.onAlternar,
    required this.estilos,
    required this.estiloAtual,
    required this.onEstilo,
    required this.estilosAbertos,
    required this.onAbrirEstilos,
    this.cor,
    this.corAtiva,
    this.tamanhoIcone = 22,
  });
  final List<FerramentaFormatoEstudos> ferramentas;
  final Set<int> ativas;
  final ValueChanged<int> onAlternar;
  final List<String> estilos;
  final int estiloAtual;
  final ValueChanged<int> onEstilo;
  final bool estilosAbertos;
  final ValueChanged<bool> onAbrirEstilos;
  final Color? cor;
  final Color? corAtiva;
  final double tamanhoIcone;

  @override
  Widget build(BuildContext context) => FormatBar(
        tools: [
          for (final f in ferramentas) FormatTool(f.icone, f.rotulo),
        ],
        active: ativas,
        onToggle: onAlternar,
        styles: estilos,
        style: estiloAtual,
        onStyle: onEstilo,
        stylesOpen: estilosAbertos,
        onStylesOpen: onAbrirEstilos,
        color: cor,
        activeColor: corAtiva,
        iconSize: tamanhoIcone,
      );
}

/// Indicador de salvamento do pacote, SaveIndicator. So mostrar
/// salvo quando for verdade, regra do proprio componente.
class IndicadorSalvamentoMotion extends StatelessWidget {
  const IndicadorSalvamentoMotion({
    super.key,
    required this.estado,
    this.onTentarDeNovo,
    this.rotulos = const {
      EstadoSalvamentoEstudos.parado: 'Sem alterações',
      EstadoSalvamentoEstudos.salvando: 'Salvando…',
      EstadoSalvamentoEstudos.salvo: 'Salvo',
      EstadoSalvamentoEstudos.offline: 'Guardado neste aparelho',
      EstadoSalvamentoEstudos.falhou: 'Não conseguiu salvar',
    },
    this.rotuloTentarDeNovo = 'Tentar de novo',
    this.cor,
    this.corSalvo = const Color(0xFF23845B),
    this.corAviso = const Color(0xFFB4621A),
    this.corErro = const Color(0xFFC0392B),
    this.tamanho = 20,
    this.estiloTexto,
  });
  final EstadoSalvamentoEstudos estado;
  final VoidCallback? onTentarDeNovo;
  final Map<EstadoSalvamentoEstudos, String> rotulos;
  final String rotuloTentarDeNovo;
  final Color? cor;
  final Color corSalvo;
  final Color corAviso;
  final Color corErro;
  final double tamanho;
  final TextStyle? estiloTexto;

  @override
  Widget build(BuildContext context) => SaveIndicator(
        state: switch (estado) {
          EstadoSalvamentoEstudos.parado => SaveState.idle,
          EstadoSalvamentoEstudos.salvando => SaveState.saving,
          EstadoSalvamentoEstudos.salvo => SaveState.saved,
          EstadoSalvamentoEstudos.offline => SaveState.offline,
          EstadoSalvamentoEstudos.falhou => SaveState.failed,
        },
        onRetry: onTentarDeNovo,
        labels: {
          for (final e in rotulos.entries)
            switch (e.key) {
              EstadoSalvamentoEstudos.parado => SaveState.idle,
              EstadoSalvamentoEstudos.salvando => SaveState.saving,
              EstadoSalvamentoEstudos.salvo => SaveState.saved,
              EstadoSalvamentoEstudos.offline => SaveState.offline,
              EstadoSalvamentoEstudos.falhou => SaveState.failed,
            }: e.value,
        },
        retryLabel: rotuloTentarDeNovo,
        color: cor,
        savedColor: corSalvo,
        warningColor: corAviso,
        errorColor: corErro,
        size: tamanho,
        textStyle: estiloTexto,
      );
}

// ----------------------------------------------------------------
// Assistente: AgentSteps, StreamingText, VoiceOrb.
// ----------------------------------------------------------------

/// Etapas do assistente do pacote, AgentSteps.
class EtapasAssistenteMotion extends StatelessWidget {
  const EtapasAssistenteMotion({
    super.key,
    required this.etapas,
    this.cor,
    this.corFalha = const Color(0xFFFF6B6B),
    this.tamanhoMarca = 26,
    this.espacamento = 20,
    this.duracao = const Duration(milliseconds: 420),
  });
  final List<EtapaAssistenteEstudos> etapas;
  final Color? cor;
  final Color corFalha;
  final double tamanhoMarca;
  final double espacamento;
  final Duration duracao;

  @override
  Widget build(BuildContext context) => AgentSteps(
        steps: [
          for (final e in etapas)
            AgentStep(
              e.titulo,
              switch (e.estado) {
                EstadoEtapaEstudos.esperando => StepStatus.waiting,
                EstadoEtapaEstudos.rodando => StepStatus.running,
                EstadoEtapaEstudos.feita => StepStatus.done,
                EstadoEtapaEstudos.falhou => StepStatus.failed,
              },
              detail: e.detalhe,
            ),
        ],
        color: cor,
        failedColor: corFalha,
        markSize: tamanhoMarca,
        spacing: espacamento,
        duration: duracao,
      );
}

/// Texto chegando em fluxo do pacote, StreamingText.
class TextoFluxoMotion extends StatelessWidget {
  const TextoFluxoMotion({
    super.key,
    required this.texto,
    this.fluxo = true,
    this.estilo,
    this.palavrasPorSegundo = 16,
    this.desvanecer = const Duration(milliseconds: 420),
    this.corPonto,
    this.onAssentar,
  });
  final String texto;
  final bool fluxo;
  final TextStyle? estilo;
  final double palavrasPorSegundo;
  final Duration desvanecer;
  final Color? corPonto;
  final VoidCallback? onAssentar;

  @override
  Widget build(BuildContext context) => StreamingText(
        text: texto,
        streaming: fluxo,
        style: estilo,
        wordsPerSecond: palavrasPorSegundo,
        fade: desvanecer,
        dotColor: corPonto,
        onSettled: onAssentar,
      );
}

/// Orbe de voz do pacote, VoiceOrb.
class OrbeVozMotion extends StatelessWidget {
  const OrbeVozMotion({
    super.key,
    required this.estado,
    this.nivel,
    this.tamanho = 220,
    this.cores = const [
      Color(0xFFFF7A59),
      Color(0xFFFFC46B),
      Color(0xFF7C5CFF),
    ],
    this.sensibilidade = 1,
    this.rotulos = const {
      EstadoOrbeVozEstudos.pronta: 'Pronto',
      EstadoOrbeVozEstudos.ouvindo: 'Ouvindo',
      EstadoOrbeVozEstudos.pensando: 'Pensando',
      EstadoOrbeVozEstudos.falando: 'Falando',
    },
  });
  final EstadoOrbeVozEstudos estado;

  /// Nivel do audio de 0 a 1, lido enquanto ouve e fala.
  final double Function()? nivel;
  final double tamanho;
  final List<Color> cores;
  final double sensibilidade;
  final Map<EstadoOrbeVozEstudos, String> rotulos;

  @override
  Widget build(BuildContext context) => VoiceOrb(
        state: switch (estado) {
          EstadoOrbeVozEstudos.pronta => OrbState.idle,
          EstadoOrbeVozEstudos.ouvindo => OrbState.listening,
          EstadoOrbeVozEstudos.pensando => OrbState.thinking,
          EstadoOrbeVozEstudos.falando => OrbState.speaking,
        },
        level: nivel,
        size: tamanho,
        colors: cores,
        sensitivity: sensibilidade,
        labels: {
          for (final e in rotulos.entries)
            switch (e.key) {
              EstadoOrbeVozEstudos.pronta => OrbState.idle,
              EstadoOrbeVozEstudos.ouvindo => OrbState.listening,
              EstadoOrbeVozEstudos.pensando => OrbState.thinking,
              EstadoOrbeVozEstudos.falando => OrbState.speaking,
            }: e.value,
        },
      );
}

// ----------------------------------------------------------------
// Mensagens: DeliveryTicks, ReactionPicker, StoryPlayer,
// TypingBubble, VoiceRecorder.
// ----------------------------------------------------------------

/// Tiques de entrega do pacote, DeliveryTicks.
class TiquesEntregaMotion extends StatelessWidget {
  const TiquesEntregaMotion({
    super.key,
    required this.estado,
    this.tamanho = 20,
    this.espessuraLinha,
    this.cor,
    this.corLida,
    this.corFalha = const Color(0xFFD92D3A),
    this.duracao = const Duration(milliseconds: 380),
    this.periodoRelogio = const Duration(milliseconds: 1600),
  });
  final EstadoEntregaEstudos estado;
  final double tamanho;
  final double? espessuraLinha;
  final Color? cor;
  final Color? corLida;
  final Color corFalha;
  final Duration duracao;
  final Duration periodoRelogio;

  @override
  Widget build(BuildContext context) => DeliveryTicks(
        status: switch (estado) {
          EstadoEntregaEstudos.enviando => DeliveryStatus.sending,
          EstadoEntregaEstudos.enviada => DeliveryStatus.sent,
          EstadoEntregaEstudos.entregue => DeliveryStatus.delivered,
          EstadoEntregaEstudos.lida => DeliveryStatus.read,
          EstadoEntregaEstudos.falhou => DeliveryStatus.failed,
        },
        size: tamanho,
        strokeWidth: espessuraLinha,
        color: cor,
        readColor: corLida,
        failedColor: corFalha,
        duration: duracao,
        clockPeriod: periodoRelogio,
      );
}

/// Seletor de reacao do pacote, ReactionPicker.
class SeletorReacaoMotion extends StatelessWidget {
  const SeletorReacaoMotion({
    super.key,
    required this.filho,
    required this.reacoes,
    required this.rotulos,
    required this.selecionada,
    required this.onSelecionar,
    this.tamanhoItem = 44,
    this.ampliacao = 0.5,
    this.tamanhoSelo = 28,
    this.cor,
    this.alinharDireita = false,
    this.duracao = const Duration(milliseconds: 520),
  });
  final Widget filho;
  final List<Widget> reacoes;
  final List<String> rotulos;
  final int? selecionada;
  final ValueChanged<int?> onSelecionar;
  final double tamanhoItem;
  final double ampliacao;
  final double tamanhoSelo;
  final Color? cor;
  final bool alinharDireita;
  final Duration duracao;

  @override
  Widget build(BuildContext context) => ReactionPicker(
        child: filho,
        reactions: reacoes,
        labels: rotulos,
        selected: selecionada,
        onSelected: onSelecionar,
        itemSize: tamanhoItem,
        magnification: ampliacao,
        badgeSize: tamanhoSelo,
        color: cor,
        alignRight: alinharDireita,
        duration: duracao,
      );
}

/// Player de historias do pacote, StoryPlayer.
class PlayerHistoriasMotion extends StatelessWidget {
  const PlayerHistoriasMotion({
    super.key,
    required this.quantidade,
    required this.montar,
    this.duracaoHistoria = const Duration(seconds: 5),
    this.onTerminar,
    this.onMudar,
    this.cabecalho,
    this.alturaBarra = 3.5,
    this.corBarra = Colors.white,
    this.tocarSozinho = true,
    this.duracaoTransicao = const Duration(milliseconds: 320),
  });
  final int quantidade;
  final IndexedWidgetBuilder montar;
  final Duration duracaoHistoria;
  final VoidCallback? onTerminar;
  final ValueChanged<int>? onMudar;
  final Widget? cabecalho;
  final double alturaBarra;
  final Color corBarra;
  final bool tocarSozinho;
  final Duration duracaoTransicao;

  @override
  Widget build(BuildContext context) => StoryPlayer(
        count: quantidade,
        builder: montar,
        storyDuration: duracaoHistoria,
        onFinished: onTerminar,
        onChanged: onMudar,
        header: cabecalho,
        barHeight: alturaBarra,
        barColor: corBarra,
        autoplay: tocarSozinho,
        transitionDuration: duracaoTransicao,
      );
}

/// Balao digitando do pacote, TypingBubble.
class BalaoDigitandoMotion extends StatelessWidget {
  const BalaoDigitandoMotion({
    super.key,
    this.mensagem,
    this.cor,
    this.corPonto,
    this.tamanhoPonto = 8,
    this.raio = 22,
    this.respiro = const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
    this.periodo = const Duration(milliseconds: 1200),
    this.duracao = const Duration(milliseconds: 420),
    this.curva = MotionCurves.enter,
    this.alinharDireita = false,
    this.rotuloDigitando = 'Digitando',
  });
  final Widget? mensagem;
  final Color? cor;
  final Color? corPonto;
  final double tamanhoPonto;
  final double raio;
  final EdgeInsets respiro;
  final Duration periodo;
  final Duration duracao;
  final Curve curva;
  final bool alinharDireita;
  final String rotuloDigitando;

  @override
  Widget build(BuildContext context) => TypingBubble(
        message: mensagem,
        color: cor,
        dotColor: corPonto,
        dotSize: tamanhoPonto,
        radius: raio,
        padding: respiro,
        period: periodo,
        duration: duracao,
        curve: curva,
        alignRight: alinharDireita,
        typingLabel: rotuloDigitando,
      );
}

/// Gravador de voz do pacote, VoiceRecorder. A tela grava de
/// verdade, o componente cuida do gesto de segurar e deslizar.
class GravadorVozMotion extends StatelessWidget {
  const GravadorVozMotion({
    super.key,
    required this.filho,
    required this.onEnviar,
    this.onComecar,
    this.onCancelar,
    this.nivel,
    this.cor,
    this.corFundo,
    this.corGravacao = const Color(0xFFE5383B),
    this.altura = 56,
    this.distanciaCancelar = 110,
    this.distanciaTravar = 76,
    this.atrasoSegurar = const Duration(milliseconds: 160),
    this.rotuloCancelar = 'Deslize para cancelar',
    this.rotuloSemantico = 'Gravar mensagem de voz',
  });
  final Widget filho;
  final ValueChanged<Duration> onEnviar;
  final VoidCallback? onComecar;
  final VoidCallback? onCancelar;
  final double Function()? nivel;
  final Color? cor;
  final Color? corFundo;
  final Color corGravacao;
  final double altura;
  final double distanciaCancelar;
  final double distanciaTravar;
  final Duration atrasoSegurar;
  final String rotuloCancelar;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => VoiceRecorder(
        child: filho,
        onSend: onEnviar,
        onStart: onComecar,
        onCancel: onCancelar,
        level: nivel,
        color: cor,
        backgroundColor: corFundo,
        recordColor: corGravacao,
        height: altura,
        cancelDistance: distanciaCancelar,
        lockDistance: distanciaTravar,
        holdDelay: atrasoSegurar,
        cancelLabel: rotuloCancelar,
        semanticLabel: rotuloSemantico,
      );
}

// ----------------------------------------------------------------
// Conquistas: BookTower, StampCard.
// ----------------------------------------------------------------

/// Torre de livros lidos do pacote, BookTower.
class TorreLivrosMotion extends StatelessWidget {
  const TorreLivrosMotion({
    super.key,
    required this.livros,
    this.altura = 290,
    this.largura = 250,
    this.duracao = const Duration(milliseconds: 1150),
    this.balanco = 1,
    this.estiloTitulo,
    this.onPousar,
    this.rotuloSemantico = 'Livros terminados',
  });
  final List<LivroTorreEstudos> livros;
  final double altura;
  final double largura;
  final Duration duracao;
  final double balanco;
  final TextStyle? estiloTitulo;
  final VoidCallback? onPousar;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => BookTower(
        books: [
          for (final l in livros)
            TowerBook(
              l.titulo,
              l.cor,
              textColor: l.corTexto,
              thickness: l.espessura,
              length: l.comprimento,
            ),
        ],
        height: altura,
        width: largura,
        duration: duracao,
        wobble: balanco,
        titleStyle: estiloTitulo,
        onLanded: onPousar,
        semanticLabel: rotuloSemantico,
      );
}

/// Cartao de carimbos do pacote, StampCard.
class CartaoCarimbosMotion extends StatelessWidget {
  const CartaoCarimbosMotion({
    super.key,
    required this.espacos,
    required this.carimbados,
    this.rotulos,
    this.colunas = 5,
    this.tamanhoCarimbo = 50,
    this.corTinta = const Color(0xFFB03A2E),
    this.corCartao = const Color(0xFFFFF9EA),
    this.corLinha = const Color(0x33402B12),
    this.icone = Icons.auto_stories_rounded,
    this.duracao = const Duration(milliseconds: 760),
    this.onCompletar,
    this.rotuloSemantico = 'Cartão de carimbos',
  });
  final int espacos;
  final int carimbados;
  final List<String>? rotulos;
  final int colunas;
  final double tamanhoCarimbo;
  final Color corTinta;
  final Color corCartao;
  final Color corLinha;
  final IconData icone;
  final Duration duracao;
  final VoidCallback? onCompletar;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => StampCard(
        slots: espacos,
        stamped: carimbados.clamp(0, espacos),
        labels: rotulos,
        columns: colunas,
        stampSize: tamanhoCarimbo,
        inkColor: corTinta,
        cardColor: corCartao,
        lineColor: corLinha,
        icon: icone,
        duration: duracao,
        onComplete: onCompletar,
        semanticLabel: rotuloSemantico,
      );
}

// ----------------------------------------------------------------
// Jogo: Leaderboard, LevelBar, PrizeWheel, TreasureChest.
// ----------------------------------------------------------------

/// Ranking do pacote, Leaderboard.
class RankingMotion extends StatelessWidget {
  const RankingMotion({
    super.key,
    required this.entradas,
    this.alturaLinha = 62,
    this.espaco = 6,
    this.raio = 18,
    this.cor,
    this.corDestaque,
    this.corTextoDestaque,
    this.duracao = const Duration(milliseconds: 900),
  });
  final List<EntradaRankingEstudos> entradas;
  final double alturaLinha;
  final double espaco;
  final double raio;
  final Color? cor;
  final Color? corDestaque;
  final Color? corTextoDestaque;
  final Duration duracao;

  @override
  Widget build(BuildContext context) => Leaderboard(
        entries: [
          for (final e in entradas)
            LeaderboardEntry(
              id: e.id,
              name: e.nome,
              score: e.pontos,
              avatar: e.avatar,
              highlighted: e.destacada,
            ),
        ],
        rowHeight: alturaLinha,
        gap: espaco,
        radius: raio,
        color: cor,
        highlightColor: corDestaque,
        onHighlightColor: corTextoDestaque,
        duration: duracao,
      );
}

/// Barra de nivel do pacote, LevelBar.
class BarraNivelMotion extends StatelessWidget {
  const BarraNivelMotion({
    super.key,
    required this.pontos,
    this.pontosPorNivel = 100,
    this.altura = 26,
    this.tamanhoSelo = 60,
    this.cores = const [Color(0xFF8B5CFF), Color(0xFF45D6FF)],
    this.corTrilha,
    this.duracaoPorNivel = const Duration(milliseconds: 900),
    this.onSubirNivel,
    this.rotuloSemantico = 'Nível',
  });
  final int pontos;
  final int pontosPorNivel;
  final double altura;
  final double tamanhoSelo;
  final List<Color> cores;
  final Color? corTrilha;
  final Duration duracaoPorNivel;
  final ValueChanged<int>? onSubirNivel;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => LevelBar(
        points: pontos,
        pointsPerLevel: pontosPorNivel,
        height: altura,
        badgeSize: tamanhoSelo,
        colors: cores,
        trackColor: corTrilha,
        durationPerLevel: duracaoPorNivel,
        onLevelUp: onSubirNivel,
        semanticLabel: rotuloSemantico,
      );
}

/// Roleta de premio do pacote, PrizeWheel.
class RoletaPremioMotion extends StatelessWidget {
  const RoletaPremioMotion({
    super.key,
    required this.fatias,
    this.onParar,
    this.onTique,
    this.tamanho = 290,
    this.voltas = 5,
    this.duracao = const Duration(milliseconds: 4200),
    this.corBorda = const Color(0xFF2B2140),
    this.corPonteiro = const Color(0xFFFFD166),
    this.rotuloSemantico = 'Roleta de prêmio',
  });
  final List<FatiaRoletaEstudos> fatias;
  final ValueChanged<int>? onParar;
  final VoidCallback? onTique;
  final double tamanho;
  final int voltas;
  final Duration duracao;
  final Color corBorda;
  final Color corPonteiro;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => PrizeWheel(
        slices: [
          for (final f in fatias) PrizeSlice(f.rotulo, f.cor, f.corTexto),
        ],
        onStopped: onParar,
        onTick: onTique,
        size: tamanho,
        turns: voltas,
        duration: duracao,
        rimColor: corBorda,
        pointerColor: corPonteiro,
        semanticLabel: rotuloSemantico,
      );
}

/// Bau de tesouro do pacote, TreasureChest.
class BauTesouroMotion extends StatelessWidget {
  const BauTesouroMotion({
    super.key,
    required this.aberto,
    required this.recompensa,
    this.onTocar,
    this.onAbrir,
    this.largura = 210,
    this.corMadeira = const Color(0xFF9A5A2E),
    this.corMetal = const Color(0xFFF4C04E),
    this.corLuz = const Color(0xFFFFE9A3),
    this.duracao = const Duration(milliseconds: 1500),
    this.rotuloSemantico = 'Baú de tesouro',
  });
  final bool aberto;
  final Widget recompensa;
  final VoidCallback? onTocar;
  final VoidCallback? onAbrir;
  final double largura;
  final Color corMadeira;
  final Color corMetal;
  final Color corLuz;
  final Duration duracao;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => TreasureChest(
        open: aberto,
        reward: recompensa,
        onTap: onTocar,
        onOpened: onAbrir,
        width: largura,
        woodColor: corMadeira,
        metalColor: corMetal,
        lightColor: corLuz,
        duration: duracao,
        semanticLabel: rotuloSemantico,
      );
}

// ----------------------------------------------------------------
// Produtividade: FocusDial, FoldingCalendar, SpringReorder,
// StreakFlame.
// ----------------------------------------------------------------

/// Relogio de foco do pacote, FocusDial.
class RelogioFocoMotion extends StatelessWidget {
  const RelogioFocoMotion({
    super.key,
    required this.minutos,
    required this.onMudar,
    required this.rodando,
    this.onTerminar,
    this.maximo = 60,
    this.tamanho = 260,
    this.cor,
    this.corFundo,
    this.minuto = const Duration(minutes: 1),
    this.rotuloSemantico = 'Tempo de foco',
  });
  final int minutos;
  final ValueChanged<int> onMudar;
  final bool rodando;
  final VoidCallback? onTerminar;
  final int maximo;
  final double tamanho;
  final Color? cor;
  final Color? corFundo;
  final Duration minuto;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => FocusDial(
        minutes: minutos,
        onChanged: onMudar,
        running: rodando,
        onFinished: onTerminar,
        maximum: maximo,
        size: tamanho,
        color: cor,
        backgroundColor: corFundo,
        minute: minuto,
        semanticLabel: rotuloSemantico,
      );
}

/// Calendario que dobra do pacote, FoldingCalendar.
class CalendarioDobravelMotion extends StatelessWidget {
  const CalendarioDobravelMotion({
    super.key,
    required this.mes,
    required this.selecionado,
    required this.onSelecionar,
    required this.expandido,
    required this.onExpandir,
    this.marcados = const {},
    this.titulo,
    this.alturaLinha = 44,
    this.cor,
    this.corSobreCor,
    this.mola,
  });
  final DateTime mes;
  final DateTime selecionado;
  final ValueChanged<DateTime> onSelecionar;
  final bool expandido;
  final ValueChanged<bool> onExpandir;

  /// Dias do mes com marca, numeros de 1 a 31.
  final Set<int> marcados;
  final Widget? titulo;
  final double alturaLinha;
  final Color? cor;
  final Color? corSobreCor;
  final SpringDescription? mola;

  @override
  Widget build(BuildContext context) => FoldingCalendar(
        month: mes,
        selected: selecionado,
        onSelected: onSelecionar,
        expanded: expandido,
        onExpandedChanged: onExpandir,
        marked: marcados,
        title: titulo,
        rowHeight: alturaLinha,
        color: cor,
        onColor: corSobreCor,
        spring: mola,
      );
}

/// Reordenar com mola do pacote, SpringReorder.
class ReordenarMolaMotion extends StatelessWidget {
  const ReordenarMolaMotion({
    super.key,
    required this.ordem,
    required this.montarItem,
    required this.rotulos,
    required this.onReordenar,
    this.alturaItem = 60,
    this.espaco = 8,
    this.levantada = 1.04,
    this.inclinacao = 0.025,
    this.raio = 16,
    this.cor,
    this.mola,
  });
  final List<int> ordem;
  final Widget Function(BuildContext, int) montarItem;
  final Map<int, String> rotulos;
  final ValueChanged<List<int>> onReordenar;
  final double alturaItem;
  final double espaco;
  final double levantada;
  final double inclinacao;
  final double raio;
  final Color? cor;
  final SpringDescription? mola;

  @override
  Widget build(BuildContext context) => SpringReorder(
        order: ordem,
        itemBuilder: montarItem,
        labels: rotulos,
        onReorder: onReordenar,
        itemHeight: alturaItem,
        gap: espaco,
        lift: levantada,
        tilt: inclinacao,
        radius: raio,
        color: cor,
        spring: mola,
      );
}

/// Chama da sequencia do pacote, StreakFlame.
class ChamaSequenciaMotion extends StatelessWidget {
  const ChamaSequenciaMotion({
    super.key,
    required this.acesa,
    this.quantidade,
    this.tamanho = 170,
    this.cores = const [
      Color(0xFFF2542D),
      Color(0xFFFF9B2F),
      Color(0xFFFFE08A),
    ],
    this.corApagada,
    this.estiloQuantidade,
    this.viveza = 1,
    this.rotuloSemantico = 'Sequência',
  });
  final bool acesa;
  final int? quantidade;
  final double tamanho;
  final List<Color> cores;
  final Color? corApagada;
  final TextStyle? estiloQuantidade;
  final double viveza;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => StreakFlame(
        lit: acesa,
        count: quantidade,
        size: tamanho,
        colors: cores,
        unlitColor: corApagada,
        countStyle: estiloQuantidade,
        liveliness: viveza,
        semanticLabel: rotuloSemantico,
      );
}

// ----------------------------------------------------------------
// Colecoes: BookShelf, CoverFan, FolderDrop, RibbonBookmark.
// ----------------------------------------------------------------

/// Prateleira de livros do pacote, BookShelf.
class PrateleiraLivrosMotion extends StatefulWidget {
  const PrateleiraLivrosMotion({
    super.key,
    required this.livros,
    required this.selecionado,
    required this.onSelecionar,
    this.proporcaoCapa = 0.68,
    this.levantada = 10,
    this.corPrateleira,
    this.estiloTitulo,
    this.mola,
  });
  final List<LivroPrateleiraEstudos> livros;
  final int? selecionado;
  final ValueChanged<int?> onSelecionar;
  final double proporcaoCapa;
  final double levantada;
  final Color? corPrateleira;
  final TextStyle? estiloTitulo;
  final SpringDescription? mola;

  @override
  State<PrateleiraLivrosMotion> createState() =>
      _PrateleiraLivrosMotionState();
}

class _PrateleiraLivrosMotionState extends State<PrateleiraLivrosMotion> {
  int? _selecionado;

  @override
  void initState() {
    super.initState();
    _selecionado = widget.selecionado;
  }

  @override
  Widget build(BuildContext context) => BookShelf(
        books: [
          for (final l in widget.livros)
            ShelfBook(
              title: l.titulo,
              cover: l.capa,
              color: l.cor,
              textColor: l.corTexto,
              thickness: l.espessura,
              height: l.altura,
            ),
        ],
        selected: _selecionado,
        onSelected: (i) { setState(() => _selecionado = i); widget.onSelecionar(i); },
        coverRatio: widget.proporcaoCapa,
        lift: widget.levantada,
        boardColor: widget.corPrateleira,
        titleStyle: widget.estiloTitulo,
        spring: widget.mola,
      );
}

/// Leque de capas do pacote, CoverFan.
class LequeCapasMotion extends StatelessWidget {
  const LequeCapasMotion({
    super.key,
    required this.capas,
    required this.aberto,
    this.onTocar,
    this.onTocarCapa,
    this.tamanhoCapa = const Size(92, 134),
    this.abertura = 13,
    this.bagunca = 3.5,
    this.mola,
    this.rotuloSemantico = 'Coleção',
  });
  final List<Widget> capas;
  final bool aberto;
  final VoidCallback? onTocar;
  final ValueChanged<int>? onTocarCapa;
  final Size tamanhoCapa;
  final double abertura;
  final double bagunca;
  final SpringDescription? mola;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => CoverFan(
        covers: capas,
        open: aberto,
        onTap: onTocar,
        onCoverTap: onTocarCapa,
        coverSize: tamanhoCapa,
        spread: abertura,
        mess: bagunca,
        spring: mola,
        semanticLabel: rotuloSemantico,
      );
}

/// Pasta recebendo itens do pacote, FolderDrop.
class PastaRecebendoMotion extends StatelessWidget {
  const PastaRecebendoMotion({
    super.key,
    required this.itens,
    this.rotulo,
    this.largura = 190,
    this.cor = const Color(0xFFE0A54A),
    this.tamanhoItem = const Size(78, 108),
    this.quedaDe = 150,
    this.duracao = const Duration(milliseconds: 1050),
    this.onReceber,
    this.rotuloSemantico = 'Pasta',
  });
  final List<Widget> itens;
  final Widget? rotulo;
  final double largura;
  final Color cor;
  final Size tamanhoItem;
  final double quedaDe;
  final Duration duracao;
  final VoidCallback? onReceber;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => FolderDrop(
        items: itens,
        label: rotulo,
        width: largura,
        color: cor,
        itemSize: tamanhoItem,
        dropFrom: quedaDe,
        duration: duracao,
        onReceived: onReceber,
        semanticLabel: rotuloSemantico,
      );
}

/// Fita marcador do pacote, RibbonBookmark.
class FitaMarcadorMotion extends StatelessWidget {
  const FitaMarcadorMotion({
    super.key,
    required this.filho,
    required this.marcado,
    required this.onMudar,
    this.cor = const Color(0xFFC2362F),
    this.largura = 24,
    this.comprimento = 82,
    this.direita = 26,
    this.moleza = 1,
    this.rotuloSemantico = 'Marcar esta página',
  });
  final Widget filho;
  final bool marcado;
  final ValueChanged<bool> onMudar;
  final Color cor;
  final double largura;
  final double comprimento;
  final double direita;
  final double moleza;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => RibbonBookmark(
        child: filho,
        marked: marcado,
        onChanged: onMudar,
        color: cor,
        width: largura,
        length: comprimento,
        right: direita,
        softness: moleza,
        semanticLabel: rotuloSemantico,
      );
}

// ----------------------------------------------------------------
// Comunidade: MemberCircle, PollBars, ReplyThread, StarRating.
// ----------------------------------------------------------------

/// Circulo de membros do pacote, MemberCircle.
class CirculoMembrosMotion extends StatelessWidget {
  const CirculoMembrosMotion({
    super.key,
    required this.membros,
    this.centro,
    this.tamanho = 260,
    this.tamanhoAvatar = 52,
    this.corMesa,
    this.corAnel,
    this.mola,
  });
  final List<MembroCirculoEstudos> membros;
  final Widget? centro;
  final double tamanho;
  final double tamanhoAvatar;
  final Color? corMesa;
  final Color? corAnel;
  final SpringDescription? mola;

  @override
  Widget build(BuildContext context) => MemberCircle(
        members: [
          for (final m in membros)
            CircleMember(id: m.id, name: m.nome, avatar: m.avatar),
        ],
        center: centro,
        size: tamanho,
        avatarSize: tamanhoAvatar,
        tableColor: corMesa,
        ringColor: corAnel,
        spring: mola,
      );
}

/// Barras de enquete do pacote, PollBars.
class BarrasEnqueteMotion extends StatelessWidget {
  const BarrasEnqueteMotion({
    super.key,
    required this.opcoes,
    required this.votos,
    required this.escolhida,
    required this.onVotar,
    this.mostrarResultado,
    this.altura = 52,
    this.espaco = 10,
    this.raio = 14,
    this.cor,
    this.corFundo,
    this.duracao = const Duration(milliseconds: 760),
    this.curva = MotionCurves.enter,
  });
  final List<String> opcoes;
  final List<int> votos;
  final int? escolhida;
  final ValueChanged<int> onVotar;
  final bool? mostrarResultado;
  final double altura;
  final double espaco;
  final double raio;
  final Color? cor;
  final Color? corFundo;
  final Duration duracao;
  final Curve curva;

  @override
  Widget build(BuildContext context) => PollBars(
        options: opcoes,
        votes: votos,
        chosen: escolhida,
        onVote: onVotar,
        showResults: mostrarResultado,
        height: altura,
        gap: espaco,
        radius: raio,
        color: cor,
        backgroundColor: corFundo,
        duration: duracao,
        curve: curva,
      );
}

/// Fio de respostas do pacote, ReplyThread.
class FioRespostasMotion extends StatelessWidget {
  const FioRespostasMotion({
    super.key,
    required this.raiz,
    required this.respostas,
    required this.aberto,
    required this.onAbrir,
    this.recuo = 34,
    this.posicaoLinha = 18,
    this.cotovelo = 26,
    this.corLinha,
    this.espessuraLinha = 2,
    this.porResposta = const Duration(milliseconds: 170),
    this.rotuloMostrar,
    this.rotuloEsconder = 'Esconder respostas',
  });
  final Widget raiz;
  final List<Widget> respostas;
  final bool aberto;
  final ValueChanged<bool> onAbrir;
  final double recuo;
  final double posicaoLinha;
  final double cotovelo;
  final Color? corLinha;
  final double espessuraLinha;
  final Duration porResposta;
  final String? rotuloMostrar;
  final String rotuloEsconder;

  @override
  Widget build(BuildContext context) => ReplyThread(
        root: raiz,
        replies: respostas,
        open: aberto,
        onOpenChanged: onAbrir,
        indent: recuo,
        lineX: posicaoLinha,
        elbow: cotovelo,
        lineColor: corLinha,
        lineWidth: espessuraLinha,
        perReply: porResposta,
        showLabel: rotuloMostrar,
        hideLabel: rotuloEsconder,
      );
}

/// Avaliacao em estrelas do pacote, StarRating.
class AvaliacaoEstrelasMotion extends StatelessWidget {
  const AvaliacaoEstrelasMotion({
    super.key,
    required this.valor,
    this.onMudar,
    this.quantidade = 5,
    this.tamanho = 44,
    this.espaco = 6,
    this.meias = true,
    this.cor = const Color(0xFFE8A317),
    this.corVazia,
    this.rotuloSemantico = 'Avaliação',
  });
  final double valor;
  final ValueChanged<double>? onMudar;
  final int quantidade;
  final double tamanho;
  final double espaco;
  final bool meias;
  final Color cor;
  final Color? corVazia;
  final String rotuloSemantico;

  @override
  Widget build(BuildContext context) => StarRating(
        value: valor,
        onChanged: onMudar,
        count: quantidade,
        size: tamanho,
        gap: espaco,
        halves: meias,
        color: cor,
        emptyColor: corVazia,
        semanticLabel: rotuloSemantico,
      );
}

// ----------------------------------------------------------------
// Descoberta: FilterGrid, TopicBubbles.
// ----------------------------------------------------------------

/// Grade com filtro do pacote, FilterGrid.
class GradeFiltroMotion extends StatelessWidget {
  const GradeFiltroMotion({
    super.key,
    required this.quantidade,
    required this.mostrados,
    required this.montarItem,
    this.colunas = 3,
    this.proporcao = 0.68,
    this.espaco = 12,
    this.mola,
  });
  final int quantidade;

  /// Indices mostrados agora, na ordem da grade.
  final List<int> mostrados;
  final IndexedWidgetBuilder montarItem;
  final int colunas;
  final double proporcao;
  final double espaco;
  final SpringDescription? mola;

  @override
  Widget build(BuildContext context) => FilterGrid(
        itemCount: quantidade,
        shown: mostrados,
        itemBuilder: montarItem,
        columns: colunas,
        aspectRatio: proporcao,
        gap: espaco,
        spring: mola,
      );
}

/// Bolhas de temas do pacote, TopicBubbles.
class BolhasTemasMotion extends StatelessWidget {
  const BolhasTemasMotion({
    super.key,
    required this.temas,
    required this.selecionados,
    required this.onAlternar,
    this.altura = 320,
    this.raio = 40,
    this.crescimento = 1.28,
    this.espaco = 5,
    this.corParada,
    this.estiloTexto,
  });
  final List<TemaBolhaEstudos> temas;
  final Set<int> selecionados;
  final ValueChanged<int> onAlternar;
  final double altura;
  final double raio;
  final double crescimento;
  final double espaco;
  final Color? corParada;
  final TextStyle? estiloTexto;

  @override
  Widget build(BuildContext context) => TopicBubbles(
        topics: [
          for (final t in temas) Topic(t.rotulo, t.cor, weight: t.peso),
        ],
        selected: selecionados,
        onToggle: onAlternar,
        height: altura,
        radius: raio,
        growth: crescimento,
        gap: espaco,
        idleColor: corParada,
        textStyle: estiloTexto,
      );
}
