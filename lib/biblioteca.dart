// Biblioteca convertida elemento por elemento do Vacatio real:
// BibliotecaHero, BibliotecaSearchSpotlight, BibliotecaEmAltaCarousel,
// BibliotecaAtalhosBar, BibliotecaExplorarAreas, RecomendacoesCarousel,
// BibliotecaAreasList, LivroCard e LivroDetailSheet.
// Mesmos textos, cores, tamanhos, capas 2/3 e tabelas do codigo React.
import 'registro_erros.dart';
import 'motion_estudo_estudos.dart';
import 'tema_estudos.dart' show leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos;
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'audiobook_imersivo.dart';
import 'conteudo_remoto.dart'
    show ImagemConteudoRemoto;
import 'audiobooks_secao_inicio.dart' show abrirAudiobookImersivoInicio;
import 'design_vacatio.dart';
import 'zoom_entrada_capa.dart';
import 'internas_normas.dart'
    show TelaApresentacaoLivro, buscarApresentacaoDoLivro;
import 'livro_audio_resumo.dart';
import 'offline_downloads.dart';
import 'player_global.dart';
import 'rolagem_fluida.dart';
import 'transicoes_pagina.dart';

import 'biblioteca_modelo.dart';
export 'biblioteca_modelo.dart';

const _principal = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _mutedTexto = Color(0xFF9E9E9E);

/// Dos Delitos e das Penas tem tela imersiva propria com imagem
/// de fundo por capitulo e catalogo dos 48 audios, a mesma do
/// Inicio em abrirAudiobookImersivoInicio. Na Biblioteca, o card
/// de Audiobooks e o botao Audiobook do detalhe abrem essa tela,
/// nunca a faixa generica do player, igual ao desvio que
/// Exploradores ja tinha. Outros audiobooks seguem como estavam.
const slugAudiobookDelitosPenas = 'dos-delitos-e-das-penas';

/// Fator da fonte ampliada da pessoa, nunca abaixo de 1: altura
/// fixa de card e carrossel da Biblioteca acompanha a fonte, erro
/// BOTTOM OVERFLOWED BY 62 PIXELS no mobile relatado por Mason em
/// 2026-12-20. Com fonte normal o fator e 1 e nada muda de tamanho.
double _fatorFonteBiblioteca(BuildContext context) =>
    (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 1.6);

/// Altura do carrossel de capa 132: capa 198, respiro, titulo de
/// 2 linhas e autor ou contagem. Os 58 fixos so cabiam com fonte
/// normal e folga de 3 no Concursos, estourando embaixo com fonte
/// ampliada. A parte de texto cresce com o fator, a capa nao.
double _alturaCarrosselCapaBiblioteca(BuildContext context) =>
    132 * 3 / 2 + 58 + ((_fatorFonteBiblioteca(context) - 1) * 47);
const _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const totalReservaBiblioteca = 544;
const totalClassicosReservaBiblioteca = 41;
const totalLiderancaReservaBiblioteca = 28;
const totalOratoriaReservaBiblioteca = 1;

/// Subtitulo do Explorar Catalogo: quantidade real quando existe,
/// texto descritivo quando ainda nao ha numero. Nunca 0 livros.
String subtituloColecaoExplorarBiblioteca(int total, String descritivo) =>
    total <= 0 ? descritivo : (total == 1 ? '1 livro' : '$total livros');

/// Livros em alta da Biblioteca, ordem de Mason em 2026-12-19:
/// exatamente estes 10, nesta ordem, nunca os primeiros da
/// colecao em ordem alfabetica. O casamento com o acervo e por
/// titulo normalizado, sem acento e sem caixa, para valer igual
/// na reserva embutida, que nasce sem acento do slug, e na linha
/// do banco, que traz o titulo acentuado.
final _colecoesEmAndamento =
    <String, (DateTime, Future<List<LivroBiblioteca>>)> {};

Future<List<LivroBiblioteca>> _livrosDaColecao(ColecaoBiblioteca c,
    {int? limite}) {
  // Future guardado fora do build: reconstrucao da tela da
  // colecao nao dispara consulta repetida nem atualizacao de
  // rede em segundo plano a cada quadro.
  final chave = '${c.id}:${limite ?? 'tudo'}';
  final guardada = _colecoesEmAndamento[chave];
  if (guardada != null &&
      DateTime.now().difference(guardada.$1) <
          const Duration(seconds: 30)) {
    return guardada.$2;
  }
  final futuro = _livrosDaColecaoSemTrava(c, limite: limite);
  _colecoesEmAndamento[chave] = (DateTime.now(), futuro);
  return futuro;
}

Future<List<LivroBiblioteca>> _livrosDaColecaoSemTrava(ColecaoBiblioteca c,
    {int? limite}) async {
  final memoria = BibliotecaCache.colecoes[c.id];
  if (memoria != null && memoria.isNotEmpty) {
    // Revalida em segundo plano so com o prazo vencido.
    if (!BibliotecaCache.colecaoFresca(c.id)) {
      unawaited(livrosDaColecaoRedeBiblioteca(c)
          .catchError((_) => <LivroBiblioteca>[]));
    }
    return limite == null ? memoria : memoria.take(limite).toList();
  }
  final persistida = await BibliotecaCache.colecaoPersistida(c.id);
  if (persistida != null) {
    if (!BibliotecaCache.colecaoFresca(c.id)) {
      unawaited(livrosDaColecaoRedeBiblioteca(c)
          .catchError((_) => <LivroBiblioteca>[]));
    }
    return limite == null ? persistida : persistida.take(limite).toList();
  }
  try {
    final rede = await livrosDaColecaoRedeBiblioteca(c, limite: limite);
    if (rede.isNotEmpty) return rede;
  } catch (_) {
    // Sem chave, sem tabela ou sem rede cai na reserva embutida.
  }
  final reserva = await livrosReservaEmbutidaBiblioteca(c);
  if (reserva.isNotEmpty) {
    BibliotecaCache.guardarColecao(c.id, reserva);
    return limite == null ? reserva : reserva.take(limite).toList();
  }
  return const [];
}

class _CabecalhoSecao extends StatelessWidget {
  const _CabecalhoSecao(this.titulo, {this.subtitulo});
  final String titulo;
  final String? subtitulo;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            MediaQuery.sizeOf(context).width >= 1024 ? 56 : 24,
            16,
            MediaQuery.sizeOf(context).width >= 1024 ? 56 : 24,
            12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
                width: 3,
                height: 20,
                decoration: BoxDecoration(
                    color: _principal,
                    borderRadius: BorderRadius.circular(999))),
            const SizedBox(width: 10),
            Expanded(
              child: Text(titulo.toUpperCase(),
                  style: const TextStyle(
                      fontFamily: 'BebasNeue',
                      fontSize: 20,
                      letterSpacing: 0.6,
                      color: Colors.white,
                      height: 1)),
            ),
          ]),
          if (subtitulo != null)
            Padding(
              padding: const EdgeInsets.only(left: 13, top: 4),
              child: Text(subtitulo!,
                  style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.55))),
            ),
        ]),
      );
}

/// Sombra das capas em destaque, pedido de Mason em 2026-12-19.
/// Fica por fora do Hero para o voo da capa nao mudar de tamanho
/// nem brigar com a sombra propria do detalhe. A conta evita
/// corte: blur 16, offset 10 e spread -6 dao extensao 0 acima,
/// 10 nas laterais e 20 abaixo, cabendo no separador de 12 do
/// Em Alta e no respiro visual de 23 do Selecionados. A variante
/// compacta cabe no padding de 10 do cartao de Audiobooks.
class _SombraCapaDestaque extends StatelessWidget {
  const _SombraCapaDestaque(
      {required this.child, this.raio = 16, this.compacta = false});
  final Widget child;
  final double raio;
  final bool compacta;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(raio),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: compacta ? 0.38 : 0.45),
              blurRadius: compacta ? 8 : 16,
              spreadRadius: compacta ? -3 : -6,
              offset: Offset(0, compacta ? 5 : 10),
            ),
          ],
        ),
        child: child,
      );
}

/// Cartao de capa do carrossel, igual ao Em Alta real: 132 de largura,
/// capa 2/3 raio 16, titulo 12.5 negrito 2 linhas, autor 11 apagado.
class _CartaoCapa extends StatelessWidget {
  const _CartaoCapa(this.livro,
      {required this.onTap, required this.heroTag, this.posicao});
  final LivroBiblioteca livro;
  final VoidCallback onTap;
  final Object heroTag;
  final int? posicao;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 132,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                    child: _SombraCapaDestaque(
                        child: CapaHeroBiblioteca(livro,
                            tag: heroTag, raio: 16))),
                if (posicao != null)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.15))),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.local_fire_department,
                            size: 12, color: Color(0xFFFBBF24)),
                        const SizedBox(width: 4),
                        Text('#$posicao',
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFFFBBF24))),
                      ]),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 6),
            Flexible(
              child: Text(livro.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: Colors.white,
                      height: 1.25)),
            ),
            if (livro.autor.isNotEmpty)
              Text(livro.autor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.5))),
          ]),
        ),
      );
}

class _CarrosselLivros extends StatelessWidget {
  const _CarrosselLivros(this.livros,
      {required this.onAbrir,
      this.comPosicao = false,
      this.origem = 'carrossel'});
  final List<LivroBiblioteca> livros;
  final AbrirLivroBiblioteca onAbrir;
  final bool comPosicao;

  /// Nome da secao na tag do Hero, para o mesmo livro em duas
  /// secoes nao repetir tag na mesma rota.
  final String origem;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: _alturaCarrosselCapaBiblioteca(context),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          cacheExtent: 180,
          padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.sizeOf(context).width >= 1024 ? 56 : 24),
          itemCount: livros.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (context, i) {
            final tag = tagHeroCapaBiblioteca('$origem-$i', livros[i]);
            return _CartaoCapa(livros[i],
                heroTag: tag,
                posicao: comPosicao ? i + 1 : null,
                onTap: () => onAbrir(livros[i], heroTagCapa: tag));
          },
        ),
      );
}

/// Onda animada da base do painel, HeroAnimatedWave vermelho do real.
class _OndaPainel extends StatefulWidget {
  const _OndaPainel();
  @override
  State<_OndaPainel> createState() => _OndaPainelState();
}

class _OndaPainelState extends State<_OndaPainel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 6));
  // Nasce parado: so liga com o aviso do SomenteVisivel,
  // nunca repetindo abaixo da dobra antes da conferencia.
  bool _naTela = false;
  bool _tickerAtivo = true;
  bool _reduzirMovimento = false;

  void _sincronizar([bool? visivel]) {
    if (visivel != null) _naTela = visivel;
    if (!_naTela || !(_tickerAtivo && !_reduzirMovimento)) {
      _c.stop();
      if (_c.value == 0) _c.value = .08;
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
  Widget build(BuildContext context) => SomenteVisivelEstudos(
        aoMudar: _sincronizar,
        // Onda isolada: repintar a cada quadro nao repinta o
        // painel em volta, regra 613.
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
                size: const Size(double.infinity, 46),
                painter: _PintorOnda(_c.value)),
          ),
        ),
      );
}

class _PintorOnda extends CustomPainter {
  _PintorOnda(this.t);
  final double t;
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
                ? _principal.withValues(alpha: 0.55)
                : const Color(0xFFFF4D6D).withValues(alpha: 0.35));
    }
  }

  @override
  bool shouldRepaint(_PintorOnda old) => old.t != t;
}

class TelaBiblioteca extends StatefulWidget {
  const TelaBiblioteca(
      {super.key,
      required this.onVoltar,
      required this.abrirPdf,
      this.abrirPdfLivro});
  final VoidCallback onVoltar;
  final AbrirPdf abrirPdf;
  final AbrirPdfLivro? abrirPdfLivro;
  @override
  State<TelaBiblioteca> createState() => _TelaBibliotecaState();
}

class _TelaBibliotecaState extends State<TelaBiblioteca> {
  DadosBiblioteca? _dados = BibliotecaCache.home;
  bool _erro = false;

  @override
  void initState() {
    super.initState();
    unawaited(CapasEmbutidas.carregar());
    _abrirInstantaneo();
  }

  /// Abre na hora: primeiro o cache do aparelho, depois atualiza da
  /// base sem spinner e sem apagar o que ja esta na tela.
  Future<void> _abrirInstantaneo() async {
    try {
      final guardado = await BibliotecaCache.homePersistida();
      if (guardado != null && mounted && _dados == null) {
        setState(() => _dados = guardado);
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'biblioteca'); }
    // Cache fresco abre e fica, sem baixar colecoes e contagens
    // de novo a cada entrada na aba.
    if (_dados != null && BibliotecaCache.homeFresca) return;
    try {
      final dados = await _carregar();
      BibliotecaCache.guardarHome(dados);
      if (mounted) {
        setState(() {
          _dados = dados;
          _erro = false;
        });
      }
    } catch (_) {
      if (mounted && _dados == null) setState(() => _erro = true);
    }
  }

  Future<DadosBiblioteca> _carregar() async {
    final classicos = colecoesBiblioteca[1];
    final areas = colecoesBiblioteca[0];
    final resultados = await Future.wait([
      // Colecao inteira, sem corte: com limite de 60 em ordem
      // alfabetica, Vigiar e Punir e os ultimos classicos
      // ficavam fora e o Em Alta curado nascia incompleto.
      _livrosDaColecao(classicos),
      _livrosDaColecao(areas),
      _totalLivros(),
    ]);
    final classicosCarregados = resultados[0] as List<LivroBiblioteca>;
    var emAlta = selecionarEmAltaBiblioteca(classicosCarregados);
    if (emAlta.isEmpty) {
      // Colecao sem nenhum dos pedidos, banco trocado ou vazio:
      // a secao nao some da tela, cai nos primeiros com capa.
      emAlta = classicosCarregados
          .where((l) => l.capa.isNotEmpty)
          .take(12)
          .toList();
    }
    final livrosAreas = resultados[1] as List<LivroBiblioteca>;
    final porArea = <String, List<LivroBiblioteca>>{};
    for (final l in livrosAreas) {
      if (l.area.isEmpty) continue;
      porArea.putIfAbsent(l.area, () => []).add(l);
    }
    final materias = porArea.entries
        .map((e) => AreaResumoBiblioteca(
            e.key,
            e.value.length,
            e.value
                .firstWhere((l) => l.capa.isNotEmpty,
                    orElse: () => e.value.first)
                .capa))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    final selecionados = [...livrosAreas]..removeWhere((l) => l.capa.isEmpty);
    selecionados.shuffle(math.Random(17));
    final totalEContagens = resultados[2] as (int, Map<String, int>);
    final contagens = {...totalEContagens.$2};
    // Quantidade real no Explorar Catalogo, pedido de Mason em
    // 2026-12-19: contagem exata do banco quando responde, senao
    // o que a colecao realmente abre pela reserva embutida.
    // Classicos mostrava so Obras essenciais e jogava fora a
    // colecao inteira ja carregada para o Em Alta.
    if ((contagens['classicos'] ?? 0) <= 0) {
      contagens['classicos'] = classicosCarregados.length;
    }
    if ((contagens['areas'] ?? 0) <= 0) {
      contagens['areas'] = livrosAreas.length;
    }
    if ((contagens['lideranca'] ?? 0) <= 0) {
      contagens['lideranca'] = totalLiderancaReservaBiblioteca;
    }
    if ((contagens['oratoria'] ?? 0) <= 0) {
      contagens['oratoria'] = totalOratoriaReservaBiblioteca;
    }
    return DadosBiblioteca(
      emAlta: emAlta,
      selecionados: selecionados.take(12).toList(),
      materias: materias,
      total: totalEContagens.$1,
      contagensColecoes: contagens,
    );
  }

  Future<(int, Map<String, int>)> _totalLivros() async {
    if (_anonKey.isEmpty) return (totalReservaBiblioteca, const <String, int>{});
    var falhas = 0;
    final pares = await Future.wait(colecoesBiblioteca.map((c) async {
      try {
        final total = await Supabase.instance.client
            .from(c.tabela)
            .count(CountOption.exact)
            .timeout(const Duration(seconds: 12));
        return (c.id, total);
      } catch (_) {
        falhas++;
        return (c.id, 0);
      }
    }));
    final contagens = <String, int>{for (final par in pares) par.$1: par.$2};
    final total = contagens.values.fold<int>(0, (a, b) => a + b);
    return (
      falhas > 0 || total == 0 ? totalReservaBiblioteca : total,
      contagens
    );
  }

  void _abrirLivro(LivroBiblioteca livro,
      {Object? heroTagCapa, BuildContext? contexto}) {
    BibliotecaLocal.registrarRecente(livro);
    mostrarDetalheLivro(contexto ?? context, livro,
        abrirPdf: widget.abrirPdf,
        abrirPdfLivro: widget.abrirPdfLivro,
        heroTagCapa: heroTagCapa);
  }

  /// Atalho abaixo da busca abre tela nova dedicada, ordem de
  /// Wesley em 2026-12-23 as 22:15: nunca painel na mesma tela.
  /// Titulo proprio, voltar padrao regra 511, deslize regra 540,
  /// conteudo so da funcao e busca propria onde faz sentido.
  void _abrirAtalho(String id) {
    final dados = _dados;
    Navigator.push(
        context,
        RotaPaginaEstudos(
            builder: (contextoTela) => _TelaAtalhoBiblioteca(id,
                onAbrir: (livro, {heroTagCapa}) => _abrirLivro(livro,
                    heroTagCapa: heroTagCapa, contexto: contextoTela),
                abrirPdf: widget.abrirPdf,
                totalLivros: dados?.total ?? totalReservaBiblioteca,
                totalAreas: dados?.materias.length ?? 0)));
  }

  void _abrirColecao(ColecaoBiblioteca c, {String? area}) {
    Navigator.push(
        context,
        RotaPaginaEstudos(
            builder: (_) => _TelaColecaoBiblioteca(
                colecao: c,
                area: area,
                abrirPdf: widget.abrirPdf,
                abrirPdfLivro: widget.abrirPdfLivro)));
  }

  @override
  Widget build(BuildContext context) {
    final dados = _dados;
    return ListView(
      padding: const EdgeInsets.only(bottom: 110),
      children: [
        SizedBox(
          // 376 com fonte normal: hero de 250 e busca encaixada
          // terminando exata na base. Com fonte ampliada o titulo
          // da busca cresce e a caixa ganha a folga junto, para a
          // busca nao vazar por cima das funcoes.
          height: MediaQuery.sizeOf(context).width >= 1024
              ? 325
              : 376 +
                  MediaQuery.paddingOf(context).top +
                  ((_fatorFonteBiblioteca(context) - 1) * 56)
                      .clamp(0.0, 40.0),
          // Busca encaixada ATRAS do painel: o bloco cinza sobe 32px
          // por baixo do hero e o hero, com os cantos de baixo
          // arredondados, fica por cima. Na ordem inversa o bloco
          // cinza cortava o painel ao meio, como
          // no print do Galaxy de 2026-12-17.
          child: Stack(children: [
            Positioned(
              top: topoBuscaEncaixadaPainelEstudos(context),
              left: 0,
              right: 0,
              child: BuscaVacatio(
                    titulo: 'Encontre seu próximo livro',
                    placeholder: 'Digite título, autor ou área jurídica…',
                    subtitulo:
                        'Busque por título, autor ou área jurídica',
                    corDestaque: _principal,
                    onTap: () => _abrirBusca(context),
                  ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _HeroBiblioteca(
                total: dados?.total,
                onVoltar: widget.onVoltar,
              ),
            ),
          ]),
        ),
        // Mesmas funcoes das Aulas e do Vade, ordem de Mason em
        // 2026-12-19: fileira rotulada abaixo da busca, so icone e
        // texto sem caixa atras e sem negrito. Favoritos, a leitura
        // em andamento, o PDF personalizado da pessoa e Estatistica.
        _AcoesBiblioteca(onAtalho: _abrirAtalho),
        if (dados == null && !_erro)
          const _EsqueletoBiblioteca()
        else if (_erro && dados == null)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const Text('Não carregou da base agora.',
                  style: TextStyle(color: Colors.white)),
              const SizedBox(height: 12),
              OutlinedButton(
                  onPressed: () {
                    setState(() => _erro = false);
                    _abrirInstantaneo();
                  },
                  child: const Text('Tentar de novo')),
            ]),
          )
        else if (dados != null) ...[
          if (dados.emAlta.isNotEmpty) ...[
            const _CabecalhoSecao('Em Alta',
                subtitulo: 'Obras mais lidas e procuradas na biblioteca'),
            _CarrosselLivros(dados.emAlta,
                comPosicao: true, origem: 'em-alta', onAbrir: _abrirLivro),
            // Motion studio: leque com as capas reais em alta,
            // toque abre o mesmo livro do carrossel.
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LequeCapasMotion(
                aberto: true,
                capas: [
                  for (var i = 0; i < dados.emAlta.take(5).length; i++)
                    CapaHeroBiblioteca(dados.emAlta[i],
                        tag: 'leque-$i', raio: 10),
                ],
                onTocarCapa: (i) => _abrirLivro(dados.emAlta[i]),
                rotuloSemantico: 'Capas em alta',
              ),
            ),
          ],
          const _DivisorBiblioteca(),
          const _CabecalhoSecao('Explorar Catálogo'),
          _ExplorarCatalogo(
              totalAreas: dados.materias.length,
              totalLivrosAreas: dados.contagensColecoes['areas'] ??
                  dados.materias.fold<int>(0, (acc, m) => acc + m.count),
              totalClassicos: dados.contagensColecoes['classicos'] ?? 0,
              totalOratoria: dados.contagensColecoes['oratoria'] ?? 0,
              totalLideranca: dados.contagensColecoes['lideranca'] ?? 0,
              onAbrir: (id) {
            if (id == 'areas') {
              Navigator.push(
                  context,
                  RotaPaginaEstudos(
                      builder: (_) => _TelaAreasBiblioteca(
                          materias: dados.materias,
                          abrirPdf: widget.abrirPdf,
                          abrirPdfLivro: widget.abrirPdfLivro)));
            } else {
              _abrirColecao(
                  colecoesBiblioteca.firstWhere((c) => c.id == id));
            }
          }),
          const _DivisorBiblioteca(),
          if (dados.selecionados.isNotEmpty) ...[
            const _CabecalhoSecao('Selecionados para você'),
            _CarrosselSelecionados(dados.selecionados, onAbrir: _abrirLivro),
            // Motion studio: prateleira com os selecionados reais,
            // tocar puxa o livro e abre o mesmo detalhe.
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: PrateleiraLivrosMotion(
                livros: [
                  for (var i = 0;
                      i < dados.selecionados.take(6).length;
                      i++)
                    LivroPrateleiraEstudos(
                      titulo: dados.selecionados[i].titulo,
                      capa: CapaHeroBiblioteca(dados.selecionados[i],
                          tag: 'prateleira-$i', raio: 6),
                      cor: _principal,
                      altura: 150,
                    ),
                ],
                selecionado: null,
                onSelecionar: (i) {
                  if (i != null) _abrirLivro(dados.selecionados[i]);
                },
              ),
            ),
            const _DivisorBiblioteca(),
          ],
          Padding(
            padding: EdgeInsets.fromLTRB(
                MediaQuery.sizeOf(context).width >= 1024 ? 56 : 24,
                16,
                MediaQuery.sizeOf(context).width >= 1024 ? 56 : 24,
                12),
            child: TituloSecaoAudioEstudos(
              titulo: 'Audiobooks',
              subtitulo:
                  '${audiobooksLivrosClassicos.length} completos · ${resumosLivrosClassicos.length} resumos',
              icone: Icons.headphones_outlined,
              cor: _principal,
            ),
          ),
          _SecaoAudiobooksBiblioteca(
            livros: [...dados.emAlta, ...dados.selecionados],
            onAbrirLivro: _abrirLivro,
          ),
          const _DivisorBiblioteca(),
          const _CabecalhoSecao('Concursos', subtitulo: 'livros de cada prova'),
          _CarrosselConcursos(dados.materias,
              onAbrir: (c) => Navigator.push(
                  context,
                  RotaPaginaEstudos(
                      builder: (_) => _TelaColecaoBiblioteca(
                          colecao: colecoesBiblioteca[0],
                          titulo: c.nome,
                          areas: c.areas,
                          abrirPdf: widget.abrirPdf,
                          abrirPdfLivro: widget.abrirPdfLivro)))),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 10, 24, 0),
            child: Row(children: [
              Icon(Icons.my_location, size: 14, color: _principal),
              SizedBox(width: 6),
              Expanded(
                child: Text('Toque em um concurso para ver as áreas da prova.',
                    style: TextStyle(fontSize: 12, color: _mutedTexto)),
              ),
            ]),
          ),
          const _DivisorBiblioteca(),
          _CabecalhoSecao('Áreas do Direito',
              subtitulo: '${dados.materias.length} áreas'),
          _GradeAreas(dados.materias,
              onAbrir: (area) =>
                  _abrirColecao(colecoesBiblioteca[0], area: area)),
        ],
      ],
    );
  }

  void _abrirBusca(BuildContext context) {
    // Busca em rota de pagina com o mesmo visual de folha de
    // 90%: Hero so voa entre rotas de pagina, e na folha modal
    // a capa da busca nao voaria para o detalhe. Voltar do
    // detalhe cai de novo na busca, com a capa voando de volta.
    Navigator.push(
      context,
      RotaPaginaEstudos(
        builder: (_) => Scaffold(
          backgroundColor: _fundo,
          body: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 672),
              child: Material(
                color: const Color(0xFF2E3036),
                clipBehavior: Clip.antiAlias,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                child: _TelaBuscaBiblioteca(
                  onAbrir: (livro, {heroTagCapa}) =>
                      _abrirLivro(livro, heroTagCapa: heroTagCapa),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Concurso {
  const _Concurso(this.nome, this.capa, this.cor, this.areas);
  final String nome;
  final String capa;
  final Color cor;
  final List<String> areas;
}

const _concursos = <_Concurso>[
  _Concurso(
      'Caixa Econômica Federal',
      'assets/images/biblioteca/concursos/capa-concurso-caixa.webp',
      Color(0xFF38BDF8), [
    'Direito Bancário',
    'Direito Financeiro',
    'Contabilidade',
    'Matemática',
    'Informática',
    'Português'
  ]),
  _Concurso(
      'INSS',
      'assets/images/biblioteca/concursos/capa-concurso-inss.webp',
      Color(0xFF34D399),
      ['Direito Previdenciario']),
  _Concurso(
      'Delegado de Polícia',
      'assets/images/biblioteca/concursos/capa-concurso-delegado.webp',
      Color(0xFFFBBF24), [
    'Direito Penal',
    'Direito Processual Penal',
    'Lei Penal Especial',
    'Criminalística',
    'Criminologia',
    'Medicina Legal'
  ]),
  _Concurso(
      'TJSP',
      'assets/images/biblioteca/concursos/capa-concurso-tjsp.webp',
      Color(0xFFA5B4FC), [
    'Legislação Interna do Tjsp',
    'Português',
    'Direito Constitucional',
    'Direito Administrativo',
    'Direito Processual Civil',
    'Direito Processual Penal'
  ]),
  _Concurso(
      'Área Fiscal',
      'assets/images/biblioteca/concursos/capa-concurso-fiscal.webp',
      Color(0xFFBEF264), [
    'Direito Tributario',
    'Direito Financeiro',
    'Contabilidade',
    'Auditoria',
    'Direito Administrativo'
  ]),
  _Concurso(
      'Magistratura',
      'assets/images/biblioteca/concursos/capa-concurso-magistratura.webp',
      Color(0xFFFDA4AF), [
    'Direito Constitucional',
    'Direito Civil',
    'Direito Penal',
    'Direito Processual Civil',
    'Direito Processual Penal',
    'Direito Administrativo',
    'Direito Tributario',
    'Direito Empresarial',
    'Direitos Humanos'
  ]),
];

/// Esqueleto instantaneo da Biblioteca, sem spinner: a tela abre ja
/// com hero, busca e silhuetas das secoes, igual ao skeleton do real.
class _EsqueletoBiblioteca extends StatelessWidget {
  const _EsqueletoBiblioteca();
  @override
  Widget build(BuildContext context) {
    Widget caixa(double w, double h) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(16)));
    // O esqueleto soma cerca de 472 de altura fixa. Dentro da
    // lista principal ele rola junto, mas na busca e na colecao
    // ele mora numa area limitada e estourava embaixo quando a
    // area era menor que ele, o BOTTOM OVERFLOWED do mobile.
    // Com altura limitada, encolhe inteiro para caber, sem corte
    // nem faixa amarela, e com altura livre nasce no tamanho real.
    return LayoutBuilder(builder: (context, constraints) {
      final conteudo = Padding(
        key: const Key('skeleton-biblioteca'),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _CabecalhoSecao('Em Alta',
            subtitulo: 'Obras mais lidas e procuradas na biblioteca'),
        caixa(120, 22),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (var i = 0; i < 3; i++) ...[
              caixa(132, 198),
              const SizedBox(width: 12)
            ]
          ]),
        ),
        const SizedBox(height: 28),
        const _CabecalhoSecao('Explorar Catálogo'),
        caixa(190, 22),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: caixa(double.infinity, 58)),
          const SizedBox(width: 10),
          Expanded(child: caixa(double.infinity, 58)),
        ]),
        ]),
      );
      if (!constraints.maxHeight.isFinite) return conteudo;
      return SizedBox(
        height: constraints.maxHeight,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topCenter,
          child: SizedBox(width: constraints.maxWidth, child: conteudo),
        ),
      );
    });
  }
}

/// Selecionados para voce igual ao RecomendacoesCarousel real: capa
/// central ampliada, vizinhas menores e avanco automatico de 3,2s.
class _SecaoAudiobooksBiblioteca extends StatefulWidget {
  const _SecaoAudiobooksBiblioteca({
    this.livros = const [],
    this.onAbrirLivro,
  });
  final List<LivroBiblioteca> livros;
  final AbrirLivroBiblioteca? onAbrirLivro;

  @override
  State<_SecaoAudiobooksBiblioteca> createState() =>
      _SecaoAudiobooksBibliotecaState();
}

class _SecaoAudiobooksBibliotecaState
    extends State<_SecaoAudiobooksBiblioteca> {
  bool _mostrarResumos = false;
  // Regra 705: mesmo indice da regra 704, montado uma vez
  // por lista de livros. Antes cada card desta secao varria
  // o catalogo inteiro recalculando slug por livro.
  List<LivroBiblioteca>? _livrosIndiceFonte;
  Map<String, (int, LivroBiblioteca)> _indiceLivros = const {};

  void _montarIndiceLivros() {
    if (identical(_livrosIndiceFonte, widget.livros)) return;
    _livrosIndiceFonte = widget.livros;
    final indice = <String, (int, LivroBiblioteca)>{};
    for (var i = 0; i < widget.livros.length; i++) {
      final livro = widget.livros[i];
      indice.putIfAbsent(
        slugDoLivroBiblioteca(titulo: livro.titulo, pdf: livro.pdf),
        () => (i, livro),
      );
      indice.putIfAbsent(
        'titulo:${livro.titulo.toLowerCase().trim()}',
        () => (i, livro),
      );
    }
    _indiceLivros = indice;
  }

  @override
  void initState() {
    super.initState();
    _montarIndiceLivros();
  }

  @override
  void didUpdateWidget(_SecaoAudiobooksBiblioteca oldWidget) {
    super.didUpdateWidget(oldWidget);
    _montarIndiceLivros();
  }

  LivroBiblioteca? _livroPorSlug(String slug, String titulo) {
    _montarIndiceLivros();
    // Mesmo resultado da varredura antiga: vale o primeiro
    // livro da lista que casa por slug ou por titulo.
    final porSlug = _indiceLivros[slug];
    final porTitulo =
        _indiceLivros['titulo:${titulo.toLowerCase().trim()}'];
    if (porSlug == null) return porTitulo?.$2;
    if (porTitulo == null) return porSlug.$2;
    return porSlug.$1 <= porTitulo.$1 ? porSlug.$2 : porTitulo.$2;
  }

  @override
  Widget build(BuildContext context) {
    final total = _mostrarResumos
        ? resumosLivrosClassicos.length
        : audiobooksLivrosClassicos.length;
    return Column(
      key: const Key('biblioteca-audiobooks-secao'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: FiltrosListaAudioEstudos(
            selecionado: _mostrarResumos ? 'resumos' : 'completos',
            cor: _principal,
            chavePrefixo: 'biblioteca-audiobooks-aba',
            rotulos: [
              ('completos', 'Completos (${audiobooksLivrosClassicos.length})'),
              ('resumos', 'Resumos (${resumosLivrosClassicos.length})'),
            ],
            onSelecionar: (aba) {
              HapticFeedback.selectionClick();
              setState(() => _mostrarResumos = aba == 'resumos');
            },
          ),
        ),
        RepaintBoundary(
          child: SizedBox(
            height: 152,
            child: ListView.separated(
              key: const Key('biblioteca-audiobooks-carrossel'),
              scrollDirection: Axis.horizontal,
              physics: fisicaCarrosselEstudos,
              scrollCacheExtent: const ScrollCacheExtent.pixels(180),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: total,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                if (_mostrarResumos) {
                  final r = resumosLivrosClassicos[index];
                  final livro = _livroPorSlug(r.slug, r.titulo);
                  final tag = livro == null
                      ? null
                      : tagHeroCapaBiblioteca(
                          'audiobooks-resumos-$index', livro);
                  return _cartaoAudio(
                    titulo: r.titulo,
                    meta: 'Resumo · ${r.duracao}',
                    cor: const Color(0xFF34D399),
                    livro: livro,
                    heroTag: tag,
                    animarAudio: true,
                    onTap: () {
                      if (livro != null && widget.onAbrirLivro != null) {
                        widget.onAbrirLivro!(livro, heroTagCapa: tag);
                      } else {
                        mostrarResumoLivroBiblioteca(context,
                            resumo: r, livro: livro);
                      }
                    },
                  );
                }
                final a = audiobooksLivrosClassicos[index];
                final livro = _livroPorSlug(a.slug, a.titulo);
                final tag = livro == null
                    ? null
                    : tagHeroCapaBiblioteca(
                        'audiobooks-completos-$index', livro);
                return _cartaoAudio(
                  titulo: a.titulo,
                  meta: '${a.capitulos} cap. · ${a.duracao}',
                  cor: _principal,
                  livro: livro,
                  capaUrl: a.capaUrl,
                  capaMiniAsset: capaMiniAssetAudiobook(a.slug),
                  heroTag: tag,
                  animarAudio: true,
                  onTap: () {
                    if (a.slug == slugAudiobookDelitosPenas) {
                      // Card de Audiobooks de Dos Delitos abre
                      // direto a tela imersiva do Inicio, com
                      // imagem de capitulo e catalogo, mesmo com
                      // livro no acervo. O livro vai junto para
                      // o Ver o livro de dentro da tela.
                      abrirAudiobookImersivoInicio(
                        context,
                        audiobook: a,
                        livro: livro,
                        player: PlayerGlobalVacatio.instancia,
                        abrirLivro: livro == null ||
                                widget.onAbrirLivro == null
                            ? null
                            : (l) => widget.onAbrirLivro!(l,
                                heroTagCapa: tag),
                      );
                    } else if (livro != null &&
                        widget.onAbrirLivro != null) {
                      widget.onAbrirLivro!(livro, heroTagCapa: tag);
                    } else if (a.slug ==
                        slugAudiobookExploradoresCavernas) {
                      // Sem livro no acervo, Exploradores abre a
                      // tela imersiva propria, nunca faixa vazia.
                      abrirAudiobookExploradoresCavernas(context);
                    } else {
                      PlayerGlobalVacatio.instancia.tocarFaixa(
                        FaixaPlayerGlobal(
                          id: 'audiobook:${a.slug}',
                          titulo: a.titulo,
                          subtitulo:
                              'Audiobook · ${a.capituloInicial} · ${a.duracao}',
                          url: a.audioUrl,
                          cor: _principal,
                          icone: Icons.headphones_outlined,
                          capaUrl: (livro?.capa.isNotEmpty ?? false)
                              ? livro!.capa
                              : a.capaUrl.isEmpty
                              ? null
                              : a.capaUrl,
                        ),
                      );
                    }
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _cartaoAudio({
    required String titulo,
    required String meta,
    required Color cor,
    required VoidCallback onTap,
    LivroBiblioteca? livro,
    Object? heroTag,
    bool animarAudio = false,
    String capaUrl = '',
    String capaMiniAsset = '',
  }) {
    return Tooltip(
      message: titulo,
      child: SizedBox(
        width: 248,
        child: Material(
          color: Colors.white.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 82,
                    height: double.infinity,
                    child: _SombraCapaDestaque(
                      raio: 10,
                      compacta: true,
                      child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (livro != null)
                            heroTag == null
                                ? CapaLivroInternaBiblioteca(livro, raio: 10)
                                : CapaHeroBiblioteca(livro,
                                    tag: heroTag, raio: 10)
                          else if (capaMiniAsset.isNotEmpty)
                            Image.asset(
                              capaMiniAsset,
                              fit: BoxFit.cover,
                              cacheWidth: 300,
                              gaplessPlayback: true,
                              errorBuilder: (_, __, ___) => Container(
                                color: cor.withValues(alpha: 0.16),
                                child: Icon(Icons.headphones_outlined,
                                    color: cor, size: 28),
                              ),
                            )
                          else if (capaUrl.isNotEmpty)
                            Image.network(
                              capaUrl,
                              fit: BoxFit.cover,
                              // Capa de 82 pontos decodifica em
                              // 246 pixels, regra 613.
                              cacheWidth: 246,
                              errorBuilder: (_, __, ___) => Container(
                                color: cor.withValues(alpha: 0.16),
                                child: Icon(Icons.headphones_outlined,
                                    color: cor, size: 28),
                              ),
                            )
                          else
                            Container(
                              color: cor.withValues(alpha: 0.16),
                              child: Icon(Icons.headphones_outlined,
                                  color: cor, size: 28),
                            ),
                          if (animarAudio)
                            Positioned.fill(
                              child: _NotasMusicaisSubindo(cor: cor),
                            ),
                        ],
                      ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(children: [
                          Icon(Icons.headphones_outlined, color: cor, size: 16),
                          const Spacer(),
                          Icon(Icons.play_circle_fill_rounded,
                              color: cor, size: 22),
                        ]),
                        Flexible(
                          child: Text(
                            titulo,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                              height: 1.25,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.white.withValues(alpha: 0.62),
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
      ),
    );
  }
}

class _NotasMusicaisSubindo extends StatefulWidget {
  const _NotasMusicaisSubindo({required this.cor});
  final Color cor;

  @override
  State<_NotasMusicaisSubindo> createState() => _NotasMusicaisSubindoState();
}

class _NotasMusicaisSubindoState extends State<_NotasMusicaisSubindo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool _naTela = false;
  bool _tickerAtivo = true;
  bool _reduzirMovimento = false;

  // Notas so animam visiveis e com a pagina parada, regra 419:
  // antes repetiam sem parar ate fora da tela e rolando.
  // Callback de visibilidade so usa campo: ler TickerMode e
  // MediaQuery nele, fora de build e didChangeDependencies,
  // estourava _dependents.isEmpty no Galaxy em 2026-12-23.
  void _sincronizar([bool? visivel]) {
    if (visivel != null) _naTela = visivel;
    final ligado = _naTela && _tickerAtivo && !_reduzirMovimento;
    if (ligado && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!ligado && _ctrl.isAnimating) {
      _ctrl.stop();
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
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SomenteVisivelEstudos(
      aoMudar: _sincronizar,
      child: IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          Widget nota(double fase, double xFrac, IconData icone, double tam) {
            final t = (_ctrl.value + fase) % 1.0;
            final opacidade = math.sin(t * math.pi).clamp(0.0, 0.9);
            return Align(
              alignment: Alignment(xFrac, 1.0 - t * 1.9),
              child: Opacity(
                opacity: opacidade,
                child: Icon(icone, size: tam, color: widget.cor),
              ),
            );
          }

          return Stack(
            children: [
              nota(0.00, -0.55, Icons.music_note_rounded, 13),
              nota(0.35, 0.15, Icons.graphic_eq_rounded, 12),
              nota(0.70, 0.55, Icons.music_note_rounded, 11),
            ],
          );
        },
      ),
      ),
    );
  }
}

class _CarrosselSelecionados extends StatefulWidget {
  const _CarrosselSelecionados(this.livros, {required this.onAbrir});
  final List<LivroBiblioteca> livros;
  final AbrirLivroBiblioteca onAbrir;
  @override
  State<_CarrosselSelecionados> createState() => _CarrosselSelecionadosState();
}

class _CarrosselSelecionadosState extends State<_CarrosselSelecionados> {
  // Erro do print desktop de 2026-12-18: viewportFraction fixa de
  // 0.36 fazia cada item ter 36% da largura da tela. No desktop
  // isso passava de 380px, a capa 2/3 pedia mais de 560px de
  // altura dentro de uma caixa de 252 e o titulo sumia cortado,
  // com capa gigante travando a rolagem. Agora o item tem largura
  // travada, 156 no celular e 172 no desktop, e a fracao nasce
  // dessa largura. Altura da caixa e calculada da capa. A capa
  // continua 134 no celular e 150 no desktop: os 8 a mais do
  // item sao respiro estrutural, 11 de cada lado, para o card
  // ja nascer separado parado, na mesma forma de quando esta
  // se movimentando, nunca grudado esperando a rolagem separar.
  static const _paginaInicial = 1000;
  static const _respiroLateral = 11.0;
  PageController? _ctrl;
  double _fracao = 0;
  double _larguraItem = 156;
  int _paginaAtual = _paginaInicial;
  Timer? _timer;
  bool _pausado = false;

  /// Igual ao carrossel de Ferramentas: fora da tela, em aba
  /// vizinha ou em segundo plano, o avanco automatico para.
  /// Antes o timer virava pagina escondido a cada 3,2 segundos,
  /// decodificando capa e repintando sem ninguem ver.
  bool _tickerAtivo = true;
  Size _tamanhoTela = Size.zero;

  bool get _visivel {
    if (!_tickerAtivo || !mounted) return false;
    if (WidgetsBinding.instance.lifecycleState !=
        AppLifecycleState.resumed) {
      return false;
    }
    final objeto = context.findRenderObject();
    if (objeto is! RenderBox || !objeto.hasSize || !objeto.attached) {
      return false;
    }
    final retangulo = retanguloGlobalSeguroEstudos(objeto);
    if (retangulo == null) return false;
    final tela = Offset.zero & _tamanhoTela;
    return retangulo.overlaps(tela.inflate(24));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerAtivo = TickerMode.valuesOf(context).enabled;
    _tamanhoTela = MediaQuery.sizeOf(context);
    final larguraTela = _tamanhoTela.width;
    _larguraItem = larguraTela >= 1024 ? 172 : 156;
    final fracao = (_larguraItem / larguraTela).clamp(0.10, 0.42);
    if (_ctrl == null || (fracao - _fracao).abs() > 0.02) {
      final pagina = (_ctrl?.hasClients ?? false)
          ? (_ctrl!.page?.round() ?? _paginaAtual)
          : _paginaAtual;
      _paginaAtual = pagina;
      final antigo = _ctrl;
      _fracao = fracao;
      _ctrl = PageController(viewportFraction: fracao, initialPage: pagina);
      if (antigo != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => antigo.dispose());
      }
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(const Duration(milliseconds: 3200), (_) {
        final ctrl = _ctrl;
        if (_pausado ||
            !_visivel ||
            ctrl == null ||
            !ctrl.hasClients ||
            widget.livros.isEmpty) {
          return;
        }
        ctrl.nextPage(
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeOutCubic);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _ctrl!;
    final larguraCapa = _larguraItem - _respiroLateral * 2;
    // 18 do topo, capa 2/3, 10, titulo de 2 linhas e respiro da
    // escala central, sem cortar capa nem titulo.
    final altura = 18 +
        larguraCapa * 3 / 2 +
        10 +
        30 * _fatorFonteBiblioteca(context) +
        14;
    return SizedBox(
        key: const Key('biblioteca-selecionados-carrossel'),
        height: altura,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n is ScrollStartNotification) _pausado = true;
            if (n is ScrollEndNotification) {
              Future.delayed(
                  const Duration(milliseconds: 1500), () => _pausado = false);
            }
            return false;
          },
          child: PageView.builder(
            controller: ctrl,
            // Sem setState: a pagina guardada e so a referencia da
            // forma parada, quem anima e o AnimatedBuilder abaixo.
            onPageChanged: (p) => _paginaAtual = p,
            itemBuilder: (context, i) {
              final livro = widget.livros[i % widget.livros.length];
              // Tag pela pagina absoluta, nao pelo resto da
              // divisao: o carrossel repete o mesmo livro em
              // paginas diferentes e tag repetida quebra o Hero.
              final tag = tagHeroCapaBiblioteca('selecionados-$i', livro);
              return AnimatedBuilder(
                animation: ctrl,
                builder: (context, child) {
                  // Erro do print de Mason em 2026-12-19: parado,
                  // antes de o controller ter cliente e dimensao,
                  // o delta caia em 0 para todos os cards, todos
                  // nasciam em escala 1.10 e grudavam um no outro;
                  // so ao movimentar a distancia real aparecia e
                  // separava. A referencia parada e a pagina atual
                  // conhecida, entao a forma parada ja e a mesma
                  // da movimentacao: centro maior, vizinhos menores
                  // e respiro visual de cerca de 23 entre as capas
                  // parado, no meio do caminho e ao assentar.
                  final pagina =
                      (ctrl.hasClients && ctrl.position.haveDimensions)
                          ? (ctrl.page ?? _paginaAtual.toDouble())
                          : _paginaAtual.toDouble();
                  final delta = (pagina - i).abs();
                  final escala = (1.10 - delta * 0.22).clamp(0.88, 1.10);
                  return Transform.scale(
                      scale: escala,
                      child: Opacity(
                          opacity: (1 - delta * 0.45).clamp(0.55, 1.0),
                          child: child));
                },
                child: GestureDetector(
                  onTap: () => widget.onAbrir(livro, heroTagCapa: tag),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: _respiroLateral),
                    child: Column(children: [
                      const SizedBox(height: 18),
                      AspectRatio(
                          aspectRatio: 2 / 3,
                          child: _SombraCapaDestaque(
                              child: CapaHeroBiblioteca(livro,
                                  tag: tag, raio: 16))),
                      const SizedBox(height: 10),
                      Text(livro.titulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                              height: 1.25)),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      );
  }
}

/// Concursos em carrossel horizontal, capa do mesmo tamanho do
/// Em Alta, 132 de largura e 2/3, sem grade de linhas esticando
/// a capa no desktop. Pedido de Mason em 2026-12-18.
class _CarrosselConcursos extends StatelessWidget {
  const _CarrosselConcursos(this.materias, {required this.onAbrir});
  final List<AreaResumoBiblioteca> materias;
  final void Function(_Concurso) onAbrir;
  @override
  Widget build(BuildContext context) {
    final itens = _concursos
        .map((c) => (
              c,
              materias
                  .where((m) => c.areas.contains(m.nome))
                  .fold<int>(0, (t, m) => t + m.count)
            ))
        .where((e) => e.$2 > 0)
        .toList();
    if (itens.isEmpty) return const SizedBox.shrink();
    // Mesmo tamanho do Em Alta: cartao de 132, capa 2/3, altura
    // total 256, rolando de lado no celular e no desktop.
    return SizedBox(
      key: const Key('biblioteca-concursos-carrossel'),
      height: _alturaCarrosselCapaBiblioteca(context),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        cacheExtent: 180,
        padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.sizeOf(context).width >= 1024 ? 56 : 24),
        itemCount: itens.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final (c, count) = itens[i];
          return GestureDetector(
            onTap: () => onAbrir(c),
            child: SizedBox(
              width: 132,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                      aspectRatio: 2 / 3,
                      child: _SombraCapaDestaque(
                        child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(fit: StackFit.expand, children: [
                          Image.asset(c.capa,
                              fit: BoxFit.cover, cacheWidth: 420),
                          Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(height: 4, color: c.cor)),
                        ]),
                        ),
                      ),
                    ),
              const SizedBox(height: 8),
              // Regra 701: nome do concurso em uma linha.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(c.nome,
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                        height: 1.25)),
              ),
                    Text('$count livros',
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.5))),
                  ]),
            ),
          );
        },
      ),
    );
  }
}

class _DivisorBiblioteca extends StatelessWidget {
  const _DivisorBiblioteca();
  @override
  Widget build(BuildContext context) => Container(
        height: 1,
        margin: const EdgeInsets.fromLTRB(24, 20, 24, 4),
        color: Colors.white.withValues(alpha: 0.10),
      );
}

/// Zoom rapido da Biblioteca, ordem de Mason em 2026-12-19:
/// icone e titulo crescem um pouco e voltam fluidos ao tamanho
/// normal, sem ficar ampliados e sem empurrar o layout. A volta
/// passa um fio abaixo de 1 e assenta em 1, gesto curto de
/// 460ms. Reducao de movimento nasce ja no tamanho final.
/// Correcao de fluidez em 2026-12-21, mesma piscada do zoom das
/// capas: o pulso nascia em 0,92 de repente ao selecionar a aba,
/// encolhendo icone e rotulo do rodape num quadro so. Agora nasce
/// em 1, cresce ate 1,08 e volta, sem salto no primeiro quadro.
class _HeroBiblioteca extends StatelessWidget {
  const _HeroBiblioteca({required this.total, required this.onVoltar});
  final int? total;
  final VoidCallback onVoltar;
  @override
  Widget build(BuildContext context) {
    // BibliotecaHero real: desktop imagem panoramica propria
    // biblioteca-greece-desktop, altura 215 a 235, sem voltar;
    // mobile filosofo, 250. Nunca a do mobile no desktop.
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    return Container(
      height: alturaPainelImagemEstudos(context),
      decoration: const BoxDecoration(
          color: Color(0xFF050505),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32))),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned.fill(
            child: ZoomEntradaCapa(
          alinhamento: Alignment.topCenter,
          child: Image.asset(
              desktop
                  ? 'assets/images/biblioteca-greece-desktop.webp'
                  : 'assets/images/biblioteca-hero-philosopher.webp',
              fit: BoxFit.cover,
              // Regra 705: painel decodifica perto da
              // largura exibida, com teto para desktop.
              cacheWidth: (MediaQuery.sizeOf(context).width *
                      MediaQuery.devicePixelRatioOf(context))
                  .round()
                  .clamp(720, 1600),
              gaplessPlayback: true,
              alignment: Alignment.topCenter),
        )),
        // Animacao igual ao painel do inicio, ordem de Mason em
        // 2026-12-17: mesmo BrilhoAmbiente carmesim do PainelHero,
        // brilho vindo por baixo, icones juridicos subindo, balanca
        // da justica, martelo, livro e brasas, mesmos tempos,
        // opacidades e tamanhos, mais o brilho discreto de entrada
        // do inicio. Antes a Biblioteca so tinha a onda da base.
        const Positioned.fill(
            child: BrilhoAmbiente(protegerTituloEsquerda: true)),
        const Positioned.fill(
            child: BrilhoDiscretoVacatio(
                duracao: Duration(milliseconds: 3200),
                alfa: .10,
                repetir: false)),
        const Positioned(left: 0, right: 0, bottom: 0, child: _OndaPainel()),
        Positioned(
          left: desktop ? 56 : 24,
          bottom: desktop ? 34 : 24,
          width: desktop ? 380 : 240,
          child: ZoomRapidoBiblioteca(
            key: const Key('biblioteca-titulo-zoom'),
            chaveEscala: const Key('biblioteca-titulo-zoom-escala'),
            alinhamento: Alignment.bottomLeft,
            child: Semantics(
              label: 'Biblioteca Jurídica',
              header: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Mesmo tamanho das Aulas Interativas: primeira
                  // linha branca em peso medio, segunda em italico
                  // na cor principal e descricao embaixo. FittedBox
                  // so encolhe com fonte ampliada, sem estourar a
                  // largura nem empurrar a descricao para a onda.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Biblioteca',
                      key: const Key('biblioteca-titulo-primeira-linha'),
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
                      'Jurídica',
                      key: const Key('biblioteca-titulo-segunda-linha'),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontFamily: 'PlayfairDisplay',
                        fontStyle: FontStyle.italic,
                        fontSize: desktop ? 34 : 30,
                        fontWeight: FontWeight.w400,
                        height: 1.02,
                        color: _principal,
                        shadows: const [
                          Shadow(
                            color: Color(0xB34C0519),
                            blurRadius: 14,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'Acervo permanente com '),
                        TextSpan(
                          text: '${total == null ? '...' : total} livros',
                          style: const TextStyle(
                            color: Color(0xFFFBBF24),
                            fontWeight: FontWeight.w400,
                            fontStyle: FontStyle.normal,
                          ),
                        ),
                        const TextSpan(text: ' ao seu dispor.'),
                      ],
                    ),
                    key: const Key('biblioteca-titulo-descricao'),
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
        ),
        // Sem circulos de atalho no painel: Favoritos, Leitura e
        // PDF Personalizado viraram a fileira rotulada abaixo da
        // busca, com Estatistica, sem duplicar o caminho.
      ]),
    );
  }
}

/// Explorar Catalogo real: 4 colunas na mesma linha no desktop
/// largo, 2 no celular, Clássicos, Áreas, Oratória,
/// Liderança, card #161618 raio 16 altura minima 58 com chevron.
class _ExplorarCatalogo extends StatelessWidget {
  const _ExplorarCatalogo({
    required this.onAbrir,
    this.totalAreas = 0,
    this.totalLivrosAreas = 0,
    this.totalClassicos = 0,
    this.totalOratoria = 0,
    this.totalLideranca = 0,
  });
  final void Function(String) onAbrir;
  final int totalAreas;
  final int totalLivrosAreas;
  final int totalClassicos;
  final int totalOratoria;
  final int totalLideranca;
  @override
  Widget build(BuildContext context) {
    final itens = <(String, String, String, IconData)>[
      (
        'classicos',
        'Clássicos',
        subtituloColecaoExplorarBiblioteca(
            totalClassicos, 'Obras essenciais'),
        Icons.auto_stories_outlined,
      ),
      (
        'areas',
        'Áreas',
        totalLivrosAreas > 0
            ? '$totalLivrosAreas livros · $totalAreas áreas'
            : '$totalAreas áreas',
        Icons.grid_view_outlined,
      ),
      (
        'oratoria',
        'Oratória',
        subtituloColecaoExplorarBiblioteca(
            totalOratoria, 'Fala e persuasão'),
        Icons.record_voice_over_outlined,
      ),
      (
        'lideranca',
        'Liderança',
        subtituloColecaoExplorarBiblioteca(
            totalLideranca, 'Gestão e estratégia'),
        Icons.workspace_premium_outlined,
      ),
    ];
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.sizeOf(context).width >= 1024 ? 56 : 24),
      child: GridView.count(
        key: const Key('biblioteca-explorar-catalogo-grade'),
        crossAxisCount: MediaQuery.sizeOf(context).width >= 1024 ? 4 : 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        // 68 com fonte normal, crescendo com a fonte ampliada:
        // titulo, subtitulo e respiro somam 62 e o card fixo
        // estourava embaixo no mobile.
        mainAxisExtent:
            (24 + 40 * _fatorFonteBiblioteca(context)).clamp(68.0, 96.0),
        children: [
          for (final a in itens)
            GestureDetector(
              onTap: () => onAbrir(a.$1),
              child: Container(
                constraints: const BoxConstraints(minHeight: 68),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                    color: const Color(0xFF2E3036),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10))),
                child: Row(children: [
                  Icon(a.$4,
                      size: 20, color: Colors.white.withValues(alpha: 0.85)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: Colors.white)),
                        const SizedBox(height: 2),
                        Text(a.$3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.55))),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right,
                      size: 16, color: Colors.white.withValues(alpha: 0.40)),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

/// Areas em lista com capas coloridas (cada area com sua cor, igual Resumos).
class _GradeAreas extends StatelessWidget {
  const _GradeAreas(this.materias, {required this.onAbrir});
  final List<AreaResumoBiblioteca> materias;
  final void Function(String) onAbrir;

  static const _paleta = <Color>[
    Color(0xFF0EA5E9),
    Color(0xFFE11D48),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
    Color(0xFFF97316),
    Color(0xFF6366F1),
    Color(0xFF14B8A6),
    Color(0xFF84CC16),
    Color(0xFFA855F7),
  ];

  static Color _corDaArea(String nome) {
    final hash = nome.codeUnits.fold<int>(0, (acc, c) => acc * 31 + c);
    return _paleta[hash.abs() % _paleta.length];
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: desktop ? 56 : 24),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: materias.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final m = materias[i];
          final cor = _corDaArea(m.nome);
          return Material(
            color: const Color(0xFF2E3036),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onAbrir(m.nome),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            cor,
                            cor.withValues(alpha: 0.65),
                          ],
                        ),
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.nome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${m.count} livros',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white.withValues(alpha: 0.4),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Fileira de funcoes da Biblioteca abaixo da busca, ordem de
/// Mason em 2026-12-19: mesmo desenho das Aulas e do Vade, so
/// icone e texto sem caixa atras e titulo sem negrito, peso
/// medio. Favoritos, Leitura em andamento, PDF Personalizado da
/// pessoa e Estatistica, no vermelho da capa.
class _AcoesBiblioteca extends StatelessWidget {
  const _AcoesBiblioteca({required this.onAtalho});
  final void Function(String) onAtalho;

  Widget _atalho(String id, IconData icone, String rotulo) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: Key('biblioteca-atalho-$id'),
          onTap: () => onAtalho(id),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icone, size: 28, color: _principal),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  rotulo,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xE6FFFFFF),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.sizeOf(context).width >= 1024 ? 32 : 16),
        child: Row(children: [
          _atalho('favoritos', Icons.bookmark_border, 'Favoritos'),
          _atalho('leitura', Icons.menu_book_outlined, 'Leitura'),
          _atalho('personalizado', Icons.picture_as_pdf_outlined,
              'PDF Personalizado'),
          _atalho('estatistica', Icons.bar_chart_outlined, 'Estatística'),
        ]),
      );
}

/// Tela dedicada de cada atalho abaixo da busca da Biblioteca,
/// ordem de Wesley em 2026-12-23 as 22:15: Favoritos, Leitura,
/// PDF Personalizado e Estatistica abrem tela nova com titulo
/// proprio e voltar padrao, nunca painel na mesma tela.
/// Favoritos, Leitura e PDF Personalizado reais sobre o estado
/// local do aparelho, Estatistica com as contagens reais da
/// pessoa e do acervo. Busca propria filtra so o conteudo desta
/// funcao. PDF Personalizado: montar escolhendo conteudo e gerar
/// o arquivo ainda nao existe no aplicativo, a tela nomeia isso
/// e mantem o que existe, adicionar o PDF da pessoa pelo
/// endereco, abrir o livro e baixar para offline no detalhe.
class _TelaAtalhoBiblioteca extends StatefulWidget {
  const _TelaAtalhoBiblioteca(this.atalho,
      {required this.onAbrir,
      required this.abrirPdf,
      this.totalLivros = totalReservaBiblioteca,
      this.totalAreas = 0});
  final String atalho;
  final AbrirLivroBiblioteca onAbrir;
  final AbrirPdf abrirPdf;
  final int totalLivros;
  final int totalAreas;
  @override
  State<_TelaAtalhoBiblioteca> createState() => _TelaAtalhoBibliotecaState();
}

class _TelaAtalhoBibliotecaState extends State<_TelaAtalhoBiblioteca> {
  late Future<List<LivroBiblioteca>> _futuro;
  late Future<(int, int, int)> _estatisticas;
  final _buscaCtrl = TextEditingController();
  final _tituloPdfCtrl = TextEditingController();
  final _urlPdfCtrl = TextEditingController();
  String _busca = '';
  String _erroPdf = '';

  @override
  void initState() {
    super.initState();
    _futuro = _carregar();
    _estatisticas = _carregarEstatisticas();
  }

  @override
  void dispose() {
    _buscaCtrl.dispose();
    _tituloPdfCtrl.dispose();
    _urlPdfCtrl.dispose();
    super.dispose();
  }

  Future<(int, int, int)> _carregarEstatisticas() async {
    final listas = await Future.wait([
      BibliotecaLocal.favoritos(),
      BibliotecaLocal.recentes(),
      BibliotecaLocal.meusPdfs(),
    ]);
    return (listas[0].length, listas[1].length, listas[2].length);
  }

  Future<List<LivroBiblioteca>> _carregar() => switch (widget.atalho) {
        'favoritos' => BibliotecaLocal.favoritos(),
        'personalizado' => BibliotecaLocal.meusPdfs(),
        _ => BibliotecaLocal.recentes(),
      };

  String get _titulo => switch (widget.atalho) {
        'favoritos' => 'Favoritos',
        'personalizado' => 'PDF Personalizado',
        'estatistica' => 'Estatística',
        _ => 'Leitura',
      };

  String get _descricao => switch (widget.atalho) {
        'favoritos' => 'Livros que você guardou na Biblioteca.',
        'personalizado' => 'Os PDFs que você adicionou para você.',
        'estatistica' => 'Suas contagens e o tamanho do acervo.',
        _ => 'Livros que você abriu e pode continuar lendo.',
      };

  String get _vazio => switch (widget.atalho) {
        'favoritos' => 'Nenhum favorito ainda. Toque no coração de um livro.',
        'personalizado' => 'Nenhum PDF seu ainda. Adicione pelo formulário abaixo.',
        _ => 'Nenhuma leitura em andamento',
      };

  String _normalizar(String texto) {
    var saida = texto.toLowerCase();
    const trocas = {
      'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e',
      'í': 'i', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ç': 'c',
    };
    trocas.forEach((de, para) => saida = saida.replaceAll(de, para));
    return saida.trim();
  }

  bool _casaBusca(LivroBiblioteca livro) {
    final termo = _normalizar(_busca);
    if (termo.isEmpty) return true;
    return _normalizar('${livro.titulo} ${livro.autor} ${livro.area}')
        .contains(termo);
  }

  Future<void> _adicionarPdf() async {
    final titulo = _tituloPdfCtrl.text.trim();
    final url = _urlPdfCtrl.text.trim();
    if (titulo.isEmpty || !url.startsWith('http')) {
      setState(() => _erroPdf =
          'Preencha o título e um endereço de PDF começando com http.');
      return;
    }
    await BibliotecaLocal.adicionarMeuPdf(titulo, url);
    if (!mounted) return;
    _tituloPdfCtrl.clear();
    _urlPdfCtrl.clear();
    setState(() {
      _erroPdf = '';
      _futuro = _carregar();
      _estatisticas = _carregarEstatisticas();
    });
  }

  Widget _campoBusca() => BuscaListaAudioEstudos(
        controller: _buscaCtrl,
        dica: 'Buscar em $_titulo',
        cor: _principal,
        chaveCampo: Key('biblioteca-atalho-busca-${widget.atalho}'),
        onChanged: (v) => setState(() => _busca = v),
      );

  Widget _linhaLivro(LivroBiblioteca livro, int indice) {
    final tag = tagHeroCapaBiblioteca(
        'atalho-${widget.atalho}-$indice', livro);
    // Item padrao das Pilulas, sem contorno, mas de leitura:
    // icone de livro, Ler no fim e a capa com Hero preservada,
    // para o voo da capa ate o detalhe continuar igual.
    return ItemListaAudioEstudos(
      chaveItem: Key('biblioteca-atalho-item-${widget.atalho}-$indice'),
      titulo: livro.titulo,
      subtitulo: [
        if (livro.autor.isNotEmpty) livro.autor,
        if (livro.area.isNotEmpty) livro.area,
      ].join(' · '),
      cor: _principal,
      icone: Icons.menu_book_outlined,
      rotuloAcao: 'Ler',
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: 36,
          height: 52,
          child: CapaHeroBiblioteca(livro, tag: tag, raio: 8),
        ),
        const SizedBox(width: 8),
        const Text('Ler',
            style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w400)),
        const Icon(Icons.chevron_right, size: 16, color: Colors.white),
      ]),
      onTap: () => widget.onAbrir(livro, heroTagCapa: tag),
    );
  }

  Widget _cartaoEstatistica(String chave, IconData icone, String rotulo,
          int valor) =>
      Container(
        key: Key('biblioteca-estatistica-$chave'),
        width: 150,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF303239),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icone, size: 24, color: _principal),
          const SizedBox(height: 10),
          Text('$valor',
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 2),
          Text(rotulo,
              maxLines: 2,
              style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.65))),
        ]),
      );

  void _tentarDeNovoBiblioteca() {
    setState(() {
      _futuro = _carregar();
      _estatisticas = _carregarEstatisticas();
    });
  }

  Widget _erroBiblioteca(String chave) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Não carregou agora. Confira a conexão e tente de novo.',
              style: TextStyle(fontSize: 14, color: _mutedTexto)),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: Key(chave),
            onPressed: _tentarDeNovoBiblioteca,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Tentar de novo'),
          ),
        ],
      );

  Widget _conteudoEstatistica() => FutureBuilder<(int, int, int)>(
        future: _estatisticas,
        builder: (context, snap) {
          if (snap.hasError) {
            return _erroBiblioteca('biblioteca-estatistica-tentar-de-novo');
          }
          final dados = snap.data;
          if (dados == null) {
            return const Text('Contando sua biblioteca...',
                style: TextStyle(fontSize: 14, color: _mutedTexto));
          }
          return Wrap(spacing: 10, runSpacing: 10, children: [
            _cartaoEstatistica('favoritos', Icons.bookmark_border,
                'Livros favoritos', dados.$1),
            _cartaoEstatistica('leitura', Icons.menu_book_outlined,
                'Em leitura', dados.$2),
            _cartaoEstatistica('personalizado',
                Icons.picture_as_pdf_outlined, 'PDFs personalizados',
                dados.$3),
            _cartaoEstatistica('acervo', Icons.auto_stories_outlined,
                'Livros no acervo', widget.totalLivros),
            if (widget.totalAreas > 0)
              _cartaoEstatistica('areas', Icons.grid_view_outlined,
                  'Áreas do Direito', widget.totalAreas),
          ]);
        },
      );

  Widget _formularioPdf() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF2E3036),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(
            'Montar um PDF escolhendo o conteúdo e gerar o arquivo ainda não existe no aplicativo. O que existe aqui é adicionar o seu PDF pelo endereço, abrir para ler e baixar para offline no detalhe do livro.',
            style: TextStyle(fontSize: 13, color: _mutedTexto, height: 1.45),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('biblioteca-pdf-titulo'),
            controller: _tituloPdfCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Título do PDF',
              labelStyle: TextStyle(color: _mutedTexto),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('biblioteca-pdf-endereco'),
            controller: _urlPdfCtrl,
            keyboardType: TextInputType.url,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Endereço do PDF',
              labelStyle: TextStyle(color: _mutedTexto),
            ),
          ),
          if (_erroPdf.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(_erroPdf,
                style: const TextStyle(fontSize: 12.5, color: Color(0xFFFF8FA3))),
          ],
          const SizedBox(height: 14),
          OutlinedButton.icon(
            key: const Key('biblioteca-adicionar-pdf'),
            onPressed: _adicionarPdf,
            icon: const Icon(Icons.drive_folder_upload_outlined),
            label: const Text('Adicionar meu PDF'),
          ),
        ]),
      );

  Widget _conteudoLivros() => FutureBuilder<List<LivroBiblioteca>>(
        future: _futuro,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const EsqueletoListaAudioEstudos(linhas: 5);
          }
          if (snap.hasError) {
            return _erroBiblioteca('biblioteca-livros-tentar-de-novo');
          }
          final livros = snap.data ?? [];
          final visiveis = livros.where(_casaBusca).toList();
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (livros.isEmpty)
                  Text(_vazio,
                      style:
                          const TextStyle(fontSize: 14, color: _mutedTexto))
                else if (visiveis.isEmpty)
                  Text('Nenhum livro de $_titulo com esse nome.',
                      style:
                          const TextStyle(fontSize: 14, color: _mutedTexto))
                else
                  for (var i = 0; i < visiveis.length; i++) ...[
                    _linhaLivro(visiveis[i], i),
                    const SizedBox(height: 10),
                  ],
                if (widget.atalho == 'personalizado') ...[
                  const SizedBox(height: 8),
                  _formularioPdf(),
                ],
              ]);
        },
      );

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 56.0 : 16.0;
    return Scaffold(
      key: Key('tela-atalho-biblioteca-${widget.atalho}'),
      backgroundColor: _fundo,
      appBar: AppBar(
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(
            key: Key('biblioteca-atalho-voltar-${widget.atalho}'),
            onPressed: () => Navigator.maybePop(context)),
        backgroundColor: _fundo,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_titulo,
              style: const TextStyle(color: Colors.white, fontSize: 18)),
          Text(_descricao,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _mutedTexto, fontSize: 12)),
        ]),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(margem, 12, margem, 110),
        children: [
          if (widget.atalho != 'estatistica') ...[
            _campoBusca(),
            const SizedBox(height: 16),
          ],
          if (widget.atalho == 'estatistica')
            _conteudoEstatistica()
          else
            _conteudoLivros(),
        ],
      ),
    );
  }
}


/// Colecao aberta: grade de capas 2/3 igual a categoria real.
/// Areas em lista, pedido de Mason: clicar em Areas abre a lista das
/// areas, cada uma com a capa dela, ordem alfabetica igual ao real.
/// Clicar numa area abre a lista dos livros daquela area.
class _TelaAreasBiblioteca extends StatelessWidget {
  const _TelaAreasBiblioteca(
      {required this.materias, required this.abrirPdf, this.abrirPdfLivro});
  final List<AreaResumoBiblioteca> materias;
  final AbrirPdf abrirPdf;
  final AbrirPdfLivro? abrirPdfLivro;
  @override
  Widget build(BuildContext context) {
    final ordenadas = [...materias]
      ..sort((a, b) => a.nome.compareTo(b.nome));
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _fundo,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Áreas do Direito',
              style: TextStyle(color: Colors.white, fontSize: 18)),
          Text('${ordenadas.length} áreas',
              style: const TextStyle(color: _mutedTexto, fontSize: 12)),
        ]),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        itemCount: ordenadas.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final m = ordenadas[i];
          return Material(
            color: const Color(0xFF2E3036),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(
                  context,
                  RotaPaginaEstudos(
                      builder: (_) => _TelaColecaoBiblioteca(
                          colecao: colecoesBiblioteca[0],
                          area: m.nome,
                          abrirPdf: abrirPdf,
                          abrirPdfLivro: abrirPdfLivro))),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  SizedBox(
                    width: 56,
                    height: 80,
                    child: CapaLivroBiblioteca(
                        LivroBiblioteca(
                            id: m.nome,
                            titulo: m.nome,
                            colecaoId: 'areas',
                            capa: m.capa),
                        raio: 12),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.nome,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white,
                                  height: 1.25)),
                          const SizedBox(height: 4),
                          Text(
                              m.count == 1
                                  ? '1 livro no acervo'
                                  : '${m.count} livros no acervo',
                              style: const TextStyle(
                                  fontSize: 12.5, color: _mutedTexto)),
                        ]),
                  ),
                  Icon(Icons.chevron_right,
                      size: 20, color: Colors.white.withValues(alpha: .4)),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TelaColecaoBiblioteca extends StatelessWidget {
  const _TelaColecaoBiblioteca(
      {required this.colecao,
      this.area,
      this.titulo,
      this.areas,
      required this.abrirPdf,
      this.abrirPdfLivro});
  final ColecaoBiblioteca colecao;
  final String? area;
  final String? titulo;
  final List<String>? areas;
  final AbrirPdf abrirPdf;
  final AbrirPdfLivro? abrirPdfLivro;
  @override
  Widget build(BuildContext context) => RolagemPaginaEstudos(
        // Lista de livros: voltar do detalhe ou do leitor
        // preserva o meio da lista, regra de Mason.
        preservarAoVoltar: true,
        child: Scaffold(
        backgroundColor: _fundo,
        appBar: AppBar(
          leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
          leading: Navigator.canPop(context)
              ? leadingBotaoVoltarEstudos(
                  onPressed: () => Navigator.maybePop(context))
              : null,
          backgroundColor: _fundo,
          title: Text(titulo ?? area ?? colecao.nome,
              style: const TextStyle(color: Colors.white)),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: FutureBuilder<List<LivroBiblioteca>>(
          future: _livrosDaColecao(colecao),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const _EsqueletoBiblioteca();
            }
            if (snap.hasError) {
              return const Center(
                  child: Text('Não carregou da base agora.',
                      style: TextStyle(color: Colors.white)));
            }
            var livros = snap.data ?? [];
            if (areas != null) {
              livros = livros.where((l) => areas!.contains(l.area)).toList();
            } else if (area != null) {
              livros = livros.where((l) => l.area == area).toList();
            }
            if (livros.isEmpty) {
              return const Center(
                  child: Text('Nenhum livro nesta coleção agora.',
                      style: TextStyle(color: _mutedTexto)));
            }
            if (area != null) {
              // Livros da area em lista, pedido de Mason: capa a
              // esquerda, titulo, autor e chevron, um por linha.
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
                itemCount: livros.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final livro = livros[i];
                  return Material(
                    color: const Color(0xFF2E3036),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        BibliotecaLocal.registrarRecente(livro);
                        mostrarDetalheLivro(context, livro,
                            abrirPdf: abrirPdf,
                            abrirPdfLivro: abrirPdfLivro,
                            heroTagCapa: tagHeroCapaBiblioteca(
                                'colecao-area-$i', livro));
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(children: [
                          SizedBox(
                              width: 52,
                              height: 74,
                              child: CapaHeroBiblioteca(livro,
                                  tag: tagHeroCapaBiblioteca(
                                      'colecao-area-$i', livro),
                                  raio: 10)),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(livro.titulo,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w400,
                                          color: Colors.white,
                                          height: 1.25)),
                                  if (livro.autor.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(livro.autor,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 12.5,
                                            color: _mutedTexto)),
                                  ],
                                ]),
                          ),
                          Icon(Icons.chevron_right,
                              size: 20,
                              color: Colors.white.withValues(alpha: .4)),
                        ]),
                      ),
                    ),
                  );
                },
              );
            }
            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 110),
              itemCount: livros.length,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 180,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.58),
              itemBuilder: (context, i) {
                final livro = livros[i];
                return GestureDetector(
                  onTap: () {
                    BibliotecaLocal.registrarRecente(livro);
                    mostrarDetalheLivro(context, livro,
                        abrirPdf: abrirPdf,
                        abrirPdfLivro: abrirPdfLivro,
                        heroTagCapa: tagHeroCapaBiblioteca(
                            'colecao-grade-$i', livro));
                  },
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                            child: CapaHeroBiblioteca(livro,
                                tag: tagHeroCapaBiblioteca(
                                    'colecao-grade-$i', livro),
                                raio: 8)),
                        const SizedBox(height: 6),
                        Text(livro.titulo,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                color: Colors.white,
                                height: 1.2)),
                        if (livro.autor.isNotEmpty)
                          Text(livro.autor,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 10, color: _mutedTexto)),
                      ]),
                );
              },
            );
          },
        ),
        ),
      );
}

/// Busca da Biblioteca em todas as colecoes, titulo autor e area.
class _TelaBuscaBiblioteca extends StatefulWidget {
  const _TelaBuscaBiblioteca({required this.onAbrir});
  final AbrirLivroBiblioteca onAbrir;
  @override
  State<_TelaBuscaBiblioteca> createState() => _TelaBuscaBibliotecaState();
}

class _TelaBuscaBibliotecaState extends State<_TelaBuscaBiblioteca> {
  String _termo = '';
  String _modo = 'todos';
  Timer? _esperaBusca;
  List<LivroBiblioteca>? _indiceBase;
  List<(LivroBiblioteca, String)> _indice = const [];
  // Controller preguicoso da busca padrao, igual aos campos
  // novos de tela que pode ja estar aberta no preview.
  TextEditingController? _buscaCtrlCache;
  TextEditingController get _buscaCtrl =>
      _buscaCtrlCache ??= TextEditingController();

  @override
  void dispose() {
    _esperaBusca?.cancel();
    _buscaCtrlCache?.dispose();
    super.dispose();
  }
  late Future<List<LivroBiblioteca>> _futuro = _carregarBusca();

  Future<List<LivroBiblioteca>> _carregarBusca() async {
    final listas = await Future.wait(
        colecoesBiblioteca.map((c) => _livrosDaColecao(c)));
    return listas.expand((l) => l).toList();
  }

  String _semAcento(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[áàâãä]'), 'a')
      .replaceAll(RegExp(r'[éèêë]'), 'e')
      .replaceAll(RegExp(r'[íìîï]'), 'i')
      .replaceAll(RegExp(r'[óòôõö]'), 'o')
      .replaceAll(RegExp(r'[úùûü]'), 'u')
      .replaceAll('ç', 'c');

  @override
  Widget build(BuildContext context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.90,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: Color(0xFF26262A)),
                  child: const Icon(Icons.keyboard_arrow_down,
                      color: Colors.white, size: 24),
                ),
              ),
              const Expanded(
                child: Text('Pesquisar na biblioteca',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
              const SizedBox(width: 48),
            ]),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              for (final t in const [
                ('todos', 'Todos'),
                ('areas', 'Áreas'),
                ('classicos', 'Clássicos'),
                // Colecao OAB escondida: biblioteca_oab zerada na
                // auditoria de 2026-12-31, volta quando produzir.
                ('oratoria', 'Oratória'),
                ('lideranca', 'Liderança'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _modo = t.$1),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: _modo == t.$1
                              ? _principal
                              : const Color(0xFF26262A),
                          borderRadius: BorderRadius.circular(12)),
                      child: Text(t.$2,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color:
                                  _modo == t.$1 ? Colors.white : _mutedTexto)),
                    ),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: BuscaListaAudioEstudos(
              controller: _buscaCtrl,
              dica: 'Digite título, autor ou área jurídica…',
              cor: _principal,
              chaveCampo: const Key('biblioteca-busca-campo'),
              onChanged: (v) {
                _esperaBusca?.cancel();
                _esperaBusca = Timer(const Duration(milliseconds: 180), () {
                  if (mounted) setState(() => _termo = v);
                });
              },
            ),
          ),
          Expanded(
              child: FutureBuilder<List<LivroBiblioteca>>(
            future: _futuro,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: EsqueletoListaAudioEstudos(),
                );
              }
              if (snap.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                          'Não carregou agora. Confira a conexão e tente de novo.',
                          style: TextStyle(color: _mutedTexto)),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const Key('biblioteca-busca-tentar-de-novo'),
                        onPressed: () =>
                            setState(() => _futuro = _carregarBusca()),
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Tentar de novo'),
                      ),
                    ],
                  ),
                );
              }
              final termo = _semAcento(_termo.trim());
              // Alvo normalizado uma vez por catalogo carregado,
              // nao a cada tecla sobre todos os livros.
              final dados = snap.data ?? const <LivroBiblioteca>[];
              if (!identical(_indiceBase, dados)) {
                _indiceBase = dados;
                _indice = [
                  for (final l in dados)
                    (l, _semAcento('${l.titulo} ${l.autor} ${l.area}')),
                ];
              }
              final base = _indice
                  .where((item) =>
                      _modo == 'todos' || item.$1.colecaoId == _modo);
              final livros = (termo.length < 2
                      ? base.take(40).map((item) => item.$1)
                      : base
                          .where((item) => item.$2.contains(termo))
                          .take(80)
                          .map((item) => item.$1))
                  .toList();
              if (livros.isEmpty) {
                return const Center(
                    child: Text('Nenhum livro encontrado.',
                        style: TextStyle(color: _mutedTexto)));
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                itemCount: livros.length,
                separatorBuilder: (_, __) => const SizedBox(height: 9),
                itemBuilder: (context, i) {
                  final livro = livros[i];
                  final tag =
                      tagHeroCapaBiblioteca('busca-biblioteca-$i', livro);
                  // Item padrao, sem contorno, de leitura: capa
                  // com Hero e Ler no fim, destino igual.
                  return ItemListaAudioEstudos(
                    chaveItem: Key('biblioteca-busca-item-$i'),
                    titulo: livro.titulo,
                    subtitulo: [
                      if (livro.autor.isNotEmpty) livro.autor,
                      if (livro.area.isNotEmpty) livro.area,
                    ].join(' · '),
                    cor: _principal,
                    icone: Icons.menu_book_outlined,
                    rotuloAcao: 'Ler',
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(
                        width: 36,
                        height: 52,
                        child: CapaHeroBiblioteca(livro, tag: tag, raio: 8),
                      ),
                      const SizedBox(width: 8),
                      const Text('Ler',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w400)),
                      const Icon(Icons.chevron_right,
                          size: 16, color: Colors.white),
                    ]),
                    onTap: () =>
                        widget.onAbrir(livro, heroTagCapa: tag),
                  );
                },
              );
            },
          )),
        ]),
      );
}

/// Detalhe do livro com visual de folha, igual ao
/// LivroDetailSheet real: 90% da altura, largura maxima 672
/// centralizada no desktop, fechar flutuante no canto superior
/// esquerdo, sino e coracao a direita, capa horizontal de fundo com
/// capa vertical centralizada, titulo, autor, area, Ler agora,
/// ficha com ano e colecao e abas Sobre e Análise técnica com a
/// aba selecionada preenchida de vermelho por inteiro.

/// Painel do Resumo do livro subindo de baixo para cima, regra
/// 687, relato de Wesley em 2026-12-31 na build 187: apertar
/// Resumo fechava o detalhe e so tocava no miniplayer, sem tela
/// nenhuma mostrar o resumo. Agora o toque abre a folha com
/// capa, titulo, duracao, texto do resumo e o audio tocando,
/// com pausar e continuar na propria folha. Erro de carga
/// aparece honesto com tentar de novo, nunca botao morto.
/// Fechar a folha nao para o audio, que segue no player global.
void mostrarResumoLivroBiblioteca(
  BuildContext context, {
  required ResumoLivroClassico resumo,
  LivroBiblioteca? livro,
}) {
  final faixa = FaixaPlayerGlobal(
    id: 'resumo-livro:${resumo.slug}',
    titulo: 'Resumo \u00b7 ${resumo.titulo}',
    subtitulo: 'Resumo em \u00e1udio \u00b7 ${resumo.duracao}',
    url: resumo.audioUrl,
    cor: const Color(0xFFD97706),
    icone: Icons.summarize_outlined,
    capaUrl: livro?.capa,
    resumo: resumo.descricao,
  );
  PlayerGlobalVacatio.instancia.tocarFaixa(faixa);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: _fundo,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        key: const Key('biblioteca-painel-resumo-livro'),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            if (livro != null) ...[
              SizedBox(
                width: 52,
                height: 78,
                child: CapaLivroBiblioteca(livro, raio: 8),
              ),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Resumo \u00b7 ${resumo.titulo}',
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  const SizedBox(height: 4),
                  Text('Resumo em \u00e1udio \u00b7 ${resumo.duracao}',
                      style:
                          const TextStyle(fontSize: 13, color: _mutedTexto)),
                ],
              ),
            ),
            IconButton(
              key: const Key('biblioteca-fechar-painel-resumo'),
              tooltip: 'Fechar',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close, color: Colors.white),
            ),
          ]),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(resumo.descricao,
                style: const TextStyle(
                    fontSize: 15, height: 1.45, color: Colors.white)),
          ),
          const SizedBox(height: 18),
          ListenableBuilder(
            listenable: PlayerGlobalVacatio.instancia,
            builder: (context, _) {
              final player = PlayerGlobalVacatio.instancia;
              final destaFaixa = player.faixaAtual?.id == faixa.id;
              final erro = destaFaixa ? player.erro : null;
              if (erro != null && erro.isNotEmpty) {
                return Column(children: [
                  const Text(
                      'N\u00e3o consegui carregar o \u00e1udio do resumo agora.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: _mutedTexto)),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    key: const Key('biblioteca-resumo-tentar-de-novo'),
                    style: FilledButton.styleFrom(
                        backgroundColor: _principal,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    onPressed: () => player.tocarFaixa(faixa),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Tentar de novo'),
                  ),
                ]);
              }
              final tocando = destaFaixa && player.tocando;
              final carregando = destaFaixa && player.carregando;
              String tempo(Duration d) {
                final m = d.inMinutes;
                final seg = d.inSeconds.remainder(60);
                return '$m:${seg.toString().padLeft(2, '0')}';
              }

              return Column(children: [
                if (destaFaixa && player.duracao != null) ...[
                  LinearProgressIndicator(
                    value: player.duracao!.inMilliseconds == 0
                        ? 0
                        : (player.posicao.inMilliseconds /
                                player.duracao!.inMilliseconds)
                            .clamp(0.0, 1.0),
                    minHeight: 5,
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                    valueColor:
                        const AlwaysStoppedAnimation(Color(0xFFD97706)),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(tempo(player.posicao),
                          style: const TextStyle(
                              fontSize: 12, color: _mutedTexto)),
                      Text(tempo(player.duracao!),
                          style: const TextStyle(
                              fontSize: 12, color: _mutedTexto)),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                FilledButton.icon(
                  key: const Key('biblioteca-resumo-pausar-continuar'),
                  style: FilledButton.styleFrom(
                      backgroundColor: _principal,
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14))),
                  onPressed: carregando
                      ? null
                      : () => destaFaixa
                          ? player.alternarPlayPause()
                          : player.tocarFaixa(faixa),
                  icon: Icon(carregando
                      ? Icons.hourglass_top
                      : tocando
                          ? Icons.pause
                          : Icons.play_arrow),
                  label: Text(carregando
                      ? 'Carregando o \u00e1udio\u2026'
                      : tocando
                          ? 'Pausar o resumo'
                          : 'Ouvir o resumo'),
                ),
              ]);
            },
          ),
        ]),
      ),
    ),
  );
}

void mostrarDetalheLivro(BuildContext context, LivroBiblioteca livro,
    {required AbrirPdf abrirPdf,
    AbrirPdfLivro? abrirPdfLivro,
    Object? heroTagCapa}) {
  // Detalhe em rota de pagina com o mesmo visual de folha de
  // 90% e largura maxima de 672 no desktop. Rota de pagina e
  // obrigatoria para a capa voar: o Hero padrao do Flutter so
  // anima entre rotas de pagina, na folha modal a capa nao
  // voava. A pagina entra solida da direita para a esquerda
  // igual ao resto do aplicativo e so a capa voa por cima.
  // Tocar na faixa solida acima da folha fecha, igual tocar
  // fora da folha modal fechava.
  Navigator.push(
    context,
    RotaPaginaEstudos(
      builder: (context) => Scaffold(
        backgroundColor: _fundo,
        body: Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.pop(context),
              child: const ColoredBox(color: _fundo),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 672),
              child: Material(
                key: const Key('detalhe-livro-folha'),
                color: _fundo,
                clipBehavior: Clip.antiAlias,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                child: _FolhaLivro(
                  child: _DetalheLivro(
                      livro: livro,
                      abrirPdf: abrirPdf,
                      abrirPdfLivro: abrirPdfLivro,
                      heroTagCapa: heroTagCapa),
                ),
              ),
            ),
          ),
        ]),
      ),
    ),
  );
}

/// Folha do livro com arrastar para fechar pela alcinha, igual a
/// folha modal de antes, sem bloquear os botoes flutuantes.
class _FolhaLivro extends StatefulWidget {
  const _FolhaLivro({required this.child});
  final Widget child;
  @override
  State<_FolhaLivro> createState() => _FolhaLivroState();
}

class _FolhaLivroState extends State<_FolhaLivro> {
  double _arrasto = 0;

  @override
  Widget build(BuildContext context) => Transform.translate(
        offset: Offset(0, _arrasto),
        child: Stack(children: [
          widget.child,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 36,
            child: Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragUpdate: (d) => setState(
                    () => _arrasto = (_arrasto + d.delta.dy).clamp(0, 240)),
                onVerticalDragEnd: (d) {
                  if (_arrasto > 90 || (d.primaryVelocity ?? 0) > 420) {
                    Navigator.pop(context);
                  } else {
                    setState(() => _arrasto = 0);
                  }
                },
                child: SizedBox(
                  width: 140,
                  height: 36,
                  child: Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .28),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      );
}

class _DetalheLivro extends StatefulWidget {
  const _DetalheLivro(
      {required this.livro,
      required this.abrirPdf,
      this.abrirPdfLivro,
      this.heroTagCapa});
  final LivroBiblioteca livro;
  final AbrirPdf abrirPdf;
  final AbrirPdfLivro? abrirPdfLivro;

  /// Tag da capa tocada na lista. Sem tag de origem, o detalhe
  /// usa a tag propria dele e a capa ainda voa para o leitor.
  final Object? heroTagCapa;

  Object get tagCapa =>
      heroTagCapa ?? tagHeroCapaBiblioteca('detalhe', livro);
  @override
  State<_DetalheLivro> createState() => _DetalheLivroState();
}

class _DetalheLivroState extends State<_DetalheLivro> {
  bool _fav = false;
  bool _pdfBaixado = false;
  int? _baixandoPdf;
  int _aba = 0;
  late String _sobre = widget.livro.sobre;
  String _analise = '';
  String? _apresentacaoId;
  List<String> _curiosidades = const [];
  bool _carregandoSobre = true;
  // Ano, editora e capa horizontal comecam do item da lista e sao
  // confirmados na linha real ao abrir: item vindo de cache antigo,
  // favorito ou recente pode nao ter esses campos, e a folha nao
  // pode esconder ano que existe no Supabase.
  late String _ano = widget.livro.ano;
  late String _editora = widget.livro.editora;
  late String _capaHorizontal = widget.livro.capaHorizontal;

  @override
  void initState() {
    super.initState();
    BibliotecaLocal.ehFavorito(widget.livro)
        .then((v) => mounted ? setState(() => _fav = v) : null);
    if (widget.livro.pdf.startsWith('http')) {
      ServicoDownloadsOfflineVacatio.instancia
          .pdfBaixado(widget.livro.pdf)
          .then((v) => mounted ? setState(() => _pdfBaixado = v) : null)
          .catchError((_) => null);
    }
    _carregarDetalhe();
    // Apresentacao narrada do livro, consulta adiada igual ao real
    // para nao competir com a capa na abertura do painel.
    Future<void>.delayed(const Duration(milliseconds: 1100), () async {
      final livro = widget.livro;
      if (livro.id == null) return;
      final id = await buscarApresentacaoDoLivro(
          livroId: livro.id!, colecaoId: livro.colecaoId);
      if (mounted && id != null) setState(() => _apresentacaoId = id);
    });
  }

  Future<void> _carregarDetalhe() async {
    final livro = widget.livro;
    final colecao =
        colecoesBiblioteca.where((c) => c.id == livro.colecaoId).firstOrNull;
    // Livro da reserva tem id de texto reserva-... e não existe
    // linha para consultar: ano e sobre ja vem criados no item.
    if (colecao == null || livro.id is! num) {
      if (mounted) setState(() => _carregandoSobre = false);
      return;
    }
    try {
      final rows = await buscarBiblioteca(colecao.tabela,
          select:
              'id, sobre, curiosidades, analise_detalhada, ano_lancamento, editora, capa_horizontal',
          filtros: {'id': livro.id!},
          limite: 1);
      if (mounted && rows.isNotEmpty) {
        final r = rows.first;
        setState(() {
          if (txtBiblioteca(r['sobre']).isNotEmpty) _sobre = txtBiblioteca(r['sobre']);
          _analise = txtBiblioteca(r['analise_detalhada']);
          _curiosidades = _listaTexto(r['curiosidades']);
          if (txtBiblioteca(r['ano_lancamento']).isNotEmpty) {
            _ano = txtBiblioteca(r['ano_lancamento']);
          }
          if (txtBiblioteca(r['editora']).isNotEmpty) _editora = txtBiblioteca(r['editora']);
          if (txtBiblioteca(r['capa_horizontal']).isNotEmpty) {
            _capaHorizontal = txtBiblioteca(r['capa_horizontal']);
          }
        });
      }
    } catch (_) {
      // Detalhe sob demanda, sem fingir conteudo que nao veio da base.
    } finally {
      if (mounted) setState(() => _carregandoSobre = false);
    }
  }

  List<String> _listaTexto(Object? v) {
    if (v is List) {
      return v.map(txtBiblioteca).where((t) => t.isNotEmpty).toList();
    }
    if (v is String && v.trim().startsWith('[')) {
      try {
        final dec = jsonDecode(v);
        if (dec is List) {
          return dec.map(txtBiblioteca).where((t) => t.isNotEmpty).toList();
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'biblioteca'); }
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final livro = widget.livro;
    final tela = MediaQuery.sizeOf(context);
    final alturaHero = (tela.height * 0.28).clamp(210.0, 252.0);
    final fundo =
        _capaHorizontal.isNotEmpty ? _capaHorizontal : livro.capa;
    final slugAudioResumo = slugDoLivroBiblioteca(
      titulo: livro.titulo,
      id: livro.id?.toString() ?? '',
      pdf: livro.pdf,
      capa: livro.capa,
    );
    final audiobook = audiobookDoLivroClassico(slugAudioResumo);
    final audiobookImersivo =
        slugAudioResumo == slugAudiobookExploradoresCavernas;
    final audiobookDelitosPenas =
        slugAudioResumo == slugAudiobookDelitosPenas;
    final resumo = resumoDoLivroClassico(slugAudioResumo);
    return SizedBox(
      height: tela.height * 0.90,
      child: Stack(children: [
        ListView(
          padding: EdgeInsets.zero,
          children: [
            // Fundo horizontal com a capa vertical centralizada,
            // igual ao backdrop do LivroDetailSheet real. Recorte
            // explicito com bordas arredondadas no topo, mesmo
            // raio da folha, para a imagem de fundo nao vazar
            // quadrada nos cantos.
            ClipRRect(
              key: const Key('detalhe-livro-fundo'),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              child: SizedBox(
                height: alturaHero,
                child: Stack(children: [
                if (fundo.isNotEmpty)
                  Positioned.fill(
                      child: Opacity(
                          opacity: 0.35,
                          child: _ImagemBiblioteca(fundo))),
                Positioned.fill(
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                      _fundo,
                      _fundo.withValues(alpha: 0.60),
                      _fundo.withValues(alpha: 0.10),
                    ])))),
                Positioned.fill(
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                  _principal.withValues(alpha: 0.30),
                  Colors.transparent,
                  _principal.withValues(alpha: 0.20),
                ])))),
                Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 96,
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [_fundo, Colors.transparent])))),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 12,
                  child: Center(
                    child: Container(
                      width: 112,
                      height: 160,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.10)),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0xB3000000),
                                blurRadius: 60,
                                offset: Offset(0, 20))
                          ]),
                      child: CapaHeroBiblioteca(livro,
                          tag: widget.tagCapa, raio: 8),
                    ),
                  ),
                ),
                ]),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                  20, 16, 20, 18 + MediaQuery.paddingOf(context).bottom),
              child: Column(children: [
                Text(livro.titulo,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: tela.width >= 640 ? 20 : 18,
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                        height: 1.25)),
                if (livro.autor.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(livro.autor,
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(fontSize: 14, color: _mutedTexto)),
                ],
                if (livro.area.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                        color: _principal.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(999)),
                    child: Text(livro.area.toUpperCase(),
                        style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: _principal)),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: _principal,
                      disabledBackgroundColor:
                          Colors.white.withValues(alpha: 0.08),
                      disabledForegroundColor: _mutedTexto,
                      minimumSize: const Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16))),
                  onPressed: livro.pdf.startsWith('http')
                      ? () async {
                          BibliotecaLocal.registrarRecente(livro);
                          // PDF baixado abre do arquivo local, sem rede,
                          // igual ao getLocalPdfUrl do real.
                          final local = await ServicoDownloadsOfflineVacatio
                              .instancia
                              .uriLocalPorUrl(livro.pdf);
                          if (!context.mounted) return;
                          // Leitor por cima do detalhe, sem fechar
                          // antes: fechar e abrir em seguida quebrava
                          // o voo da capa. A capa voa do detalhe para
                          // a miniatura do leitor e voltar do leitor
                          // cai no detalhe, com a capa voando de volta.
                          final abrirLivro = widget.abrirPdfLivro;
                          if (abrirLivro == null) {
                            widget.abrirPdf(
                                livro.titulo, local ?? livro.pdf);
                          } else {
                            abrirLivro(livro.titulo, local ?? livro.pdf,
                                livro,
                                heroTagCapa: widget.tagCapa);
                          }
                        }
                      : null,
                  icon: const Icon(Icons.menu_book_outlined, size: 20),
                  label: const Text('Ler agora',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                if (audiobook != null || audiobookImersivo || resumo != null) ...[
                  const SizedBox(height: 10),
                  Row(children: [
                    if (audiobook != null || audiobookImersivo)
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('biblioteca-audiobook'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                                color: _principal.withValues(alpha: 0.55)),
                            backgroundColor:
                                _principal.withValues(alpha: 0.12),
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: () {
                            final navegador = Navigator.of(context);
                            navegador.pop();
                            if (audiobookImersivo) {
                              abrirAudiobookExploradoresCavernas(
                                navegador.context,
                                aoLerPdf: () {
                                  final abrirLivro = widget.abrirPdfLivro;
                                  if (abrirLivro == null) {
                                    widget.abrirPdf(livro.titulo, livro.pdf);
                                  } else {
                                    abrirLivro(livro.titulo, livro.pdf, livro);
                                  }
                                },
                              );
                            } else if (audiobookDelitosPenas &&
                                audiobook != null) {
                              // Botao Audiobook de Dos Delitos abre
                              // a mesma tela imersiva do Inicio,
                              // com imagem de capitulo e catalogo,
                              // nunca a faixa generica. Ver o
                              // livro de dentro reabre este detalhe.
                              abrirAudiobookImersivoInicio(
                                navegador.context,
                                audiobook: audiobook,
                                livro: livro,
                                player: PlayerGlobalVacatio.instancia,
                                abrirLivro: (l) => mostrarDetalheLivro(
                                  navegador.context,
                                  l,
                                  abrirPdf: widget.abrirPdf,
                                  abrirPdfLivro: widget.abrirPdfLivro,
                                  heroTagCapa: widget.tagCapa,
                                ),
                              );
                            } else {
                              PlayerGlobalVacatio.instancia.tocarFaixa(
                                FaixaPlayerGlobal(
                                  id: 'audiobook:${audiobook!.slug}',
                                  titulo: audiobook.titulo,
                                  subtitulo:
                                      'Audiobook · ${audiobook.capituloInicial} · ${audiobook.duracao}',
                                  url: audiobook.audioUrl,
                                  cor: _principal,
                                  icone: Icons.headphones_outlined,
                                  capaUrl: livro.capa,
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.headphones_outlined,
                              size: 20),
                          label: const Text('Audiobook',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w400)),
                        ),
                      ),
                    if ((audiobook != null || audiobookImersivo) &&
                        resumo != null)
                      const SizedBox(width: 10),
                    if (resumo != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('biblioteca-resumo-livro'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.18)),
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.06),
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: () => mostrarResumoLivroBiblioteca(
                            context,
                            resumo: resumo,
                            livro: livro,
                          ),
                          icon: const Icon(Icons.summarize_outlined, size: 20),
                          label: const Text('Resumo',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w400)),
                        ),
                      ),
                  ]),
                ],
                if (_apresentacaoId != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('biblioteca-ver-apresentacao'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _principal,
                      side: BorderSide(
                          color: _principal.withValues(alpha: 0.4)),
                      backgroundColor: _principal.withValues(alpha: 0.10),
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () {
                      final id = _apresentacaoId!;
                      // Apresentacao por cima do detalhe: fechar
                      // antes fazia a capa voar de volta para a
                      // lista no meio do caminho.
                      Navigator.push(
                        context,
                        RotaPaginaEstudos(
                            builder: (_) =>
                                TelaApresentacaoLivro(apresentacaoId: id)),
                      );
                    },
                    icon: const Icon(Icons.slideshow_outlined, size: 20),
                    label: const Text('Ver apresentação',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w400)),
                  ),
                ],
                if (livro.pdf.startsWith('http')) ...[
                  const SizedBox(height: 10),
                  // Extra do LerAgoraDialog real: baixar para ler offline,
                  // com progresso, e disponivel offline quando ja baixou.
                  if (_baixandoPdf != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: _principal),
                          ),
                          const SizedBox(width: 10),
                          Text('Baixando para offline, $_baixandoPdf%',
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w400)),
                        ]),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: (_baixandoPdf ?? 0) / 100,
                            minHeight: 6,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.10),
                            valueColor:
                                const AlwaysStoppedAnimation(_principal),
                          ),
                        ),
                      ],
                    )
                  else
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: _pdfBaixado
                          ? null
                          : () async {
                              setState(() => _baixandoPdf = 0);
                              try {
                                await ServicoDownloadsOfflineVacatio.instancia
                                    .baixarPdf(
                                  titulo: livro.titulo,
                                  url: livro.pdf,
                                  onProgresso: (carregados, total) {
                                    if (!mounted) return;
                                    setState(() => _baixandoPdf = total > 0
                                        ? (carregados / total * 100).round()
                                        : 0);
                                  },
                                );
                                if (!context.mounted) return;
                                setState(() {
                                  _baixandoPdf = null;
                                  _pdfBaixado = true;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content:
                                            Text('PDF disponível offline')));
                              } catch (e) {
                                if (!context.mounted) return;
                                setState(() => _baixandoPdf = null);
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content:
                                            Text('Falha ao baixar PDF: $e')));
                              }
                            },
                      icon: Icon(
                          _pdfBaixado ? Icons.check : Icons.download_outlined,
                          size: 18),
                      label: Text(_pdfBaixado
                          ? 'Disponível offline'
                          : 'Baixar para ler offline'),
                    ),
                ],
                const SizedBox(height: 16),
                // Ficha rapida: ano e colecao sempre visiveis, com o
                // valor real da linha; traco so quando a base nao tem.
                Row(children: [
                  _FichaItem(Icons.calendar_month_outlined, 'Publicado',
                      anoExibicaoLivro(livro, _ano)),
                  const SizedBox(width: 8),
                  _FichaItem(Icons.layers_outlined, 'Coleção',
                      livro.colecaoNome),
                  if (_editora.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    _FichaItem(
                        Icons.domain_outlined, 'Editora', _editora),
                  ],
                ]),
                const SizedBox(height: 16),
                // Motion studio: livro abrindo com a capa real e
                // fita marcador ligada ao favorito real.
                Center(
                  child: LivroAbrindoMotion(
                    aberto: true,
                    capa: CapaLivroBiblioteca(livro, raio: 8),
                    // Pagina aberta com conteudo de verdade, regra
                    // 687: antes so o nome numa pagina em branco,
                    // em todo livro. Agora titulo, autor e o texto
                    // do resumo ou do sobre, o mesmo que a aba
                    // Sobre mostra, sem inventar conteudo.
                    pagina: Padding(
                      key: const Key('biblioteca-pagina-livro'),
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(livro.titulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Color(0xFF402B12),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                          if (livro.autor.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(livro.autor,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Color(0xFF7A5C33), fontSize: 10)),
                          ],
                          const SizedBox(height: 6),
                          const Divider(
                              color: Color(0xFFD8C39A), height: 1),
                          const SizedBox(height: 6),
                          Expanded(
                            child: Text(
                              resumo?.descricao ??
                                  (_sobre.isNotEmpty
                                      ? _sobre
                                      : sobreReservaLivro(livro)),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Color(0xFF402B12),
                                  fontSize: 10,
                                  height: 1.35),
                            ),
                          ),
                        ],
                      ),
                    ),
                    largura: 130,
                    altura: 190,
                    rotuloSemantico: livro.titulo,
                  ),
                ),
                const SizedBox(height: 16),
                _AbasFolhaLivro(
                    aba: _aba, onMudar: (i) => setState(() => _aba = i)),
                const SizedBox(height: 16),
                if (_aba == 0)
                  _carregandoSobre && _sobre.isEmpty
                      ? const _TextoAba('Carregando…', centralizado: true)
                      : FitaMarcadorMotion(
                          marcado: _fav,
                          onMudar: (_) async {
                            final novo =
                                await BibliotecaLocal.alternarFavorito(livro);
                            if (mounted) setState(() => _fav = novo);
                          },
                          filho: _TextoAba(_sobre.isEmpty
                              ? sobreReservaLivro(livro)
                              : _sobre),
                        )
                else
                  _AbaAnalise(
                      ano: _ano,
                      editora: _editora,
                      curiosidades: _curiosidades,
                      analise: _analise),
              ]),
            ),
          ],
        ),
        // Fechar flutuante igual ao real: circulo escuro translucido
        // com chevron para baixo no canto superior esquerdo.
        Positioned(
          top: 12,
          left: 16,
          child: _BotaoFlutuanteFolha(
            chave: const ValueKey('fechar-folha-livro'),
            rotulo: 'Fechar',
            icone: Icons.keyboard_arrow_down,
            onTap: () => Navigator.pop(context),
          ),
        ),
        Positioned(
          top: 12,
          right: 16,
          child: Row(children: [
            _BotaoFlutuanteFolha(
              rotulo: 'Criar lembrete de leitura',
              icone: Icons.notifications_none,
              onTap: () =>
                  Navigator.of(context).pushNamed('/ajustes/lembretes'),
            ),
            const SizedBox(width: 8),
            _BotaoFlutuanteFolha(
              rotulo: _fav ? 'Remover dos favoritos' : 'Adicionar aos favoritos',
              icone: _fav ? Icons.favorite : Icons.favorite_border,
              corIcone: _fav ? const Color(0xFFF43F5E) : Colors.white,
              onTap: () async {
                final novo = await BibliotecaLocal.alternarFavorito(livro);
                if (mounted) setState(() => _fav = novo);
              },
            ),
          ]),
        ),
      ]),
    );
  }
}

class _BotaoFlutuanteFolha extends StatelessWidget {
  const _BotaoFlutuanteFolha(
      {this.chave,
      required this.rotulo,
      required this.icone,
      required this.onTap,
      this.corIcone = Colors.white});
  final Key? chave;
  final String rotulo;
  final IconData icone;
  final VoidCallback onTap;
  final Color corIcone;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: rotulo,
        child: Material(
          color: Colors.black.withValues(alpha: 0.35),
          shape: CircleBorder(
              side:
                  BorderSide(color: Colors.white.withValues(alpha: 0.25))),
          elevation: 4,
          child: InkWell(
            key: chave,
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(icone, size: 20, color: corIcone)),
          ),
        ),
      );
}

/// Abas Sobre e Análise técnica: trilho arredondado e a parte
/// selecionada preenchida de vermelho por inteiro, nao so um
/// circulo atras do texto.
class _AbasFolhaLivro extends StatelessWidget {
  const _AbasFolhaLivro({required this.aba, required this.onMudar});
  final int aba;
  final void Function(int) onMudar;
  @override
  Widget build(BuildContext context) => Container(
        height: 44,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
            color: const Color(0xFF2E2E2E).withValues(alpha: 0.60),
            borderRadius: BorderRadius.circular(999)),
        child: Row(children: [
          _abaFolha(0, Icons.info_outline, 'Sobre',
              const ValueKey('aba-sobre-folha-livro')),
          _abaFolha(1, Icons.description_outlined, 'Análise técnica',
              const ValueKey('aba-analise-folha-livro')),
        ]),
      );

  Widget _abaFolha(int indice, IconData icone, String texto, Key chave) {
    final selecionada = aba == indice;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selecionada,
        label: texto,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onMudar(indice),
          child: AnimatedContainer(
            key: chave,
            duration: const Duration(milliseconds: 200),
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: selecionada ? _principal : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                boxShadow: selecionada
                    ? const [
                        BoxShadow(
                            color: Color(0x40000000),
                            blurRadius: 4,
                            offset: Offset(0, 1))
                      ]
                    : null),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icone,
                  size: 16,
                  color: selecionada ? Colors.white : _mutedTexto),
              const SizedBox(width: 6),
              Flexible(
                child: Text(texto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: selecionada ? Colors.white : _mutedTexto)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _AbaAnalise extends StatelessWidget {
  const _AbaAnalise(
      {required this.ano,
      required this.editora,
      required this.curiosidades,
      required this.analise});
  final String ano;
  final String editora;
  final List<String> curiosidades;
  final String analise;
  @override
  Widget build(BuildContext context) {
    if (ano.isEmpty && editora.isEmpty && curiosidades.isEmpty && analise.isEmpty) {
      return const _TextoAba(
          'Análise técnica ainda não disponível para este livro.',
          centralizado: true);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (ano.isNotEmpty || editora.isNotEmpty)
        Row(children: [
          if (ano.isNotEmpty) _BlocoInfo('Ano', ano),
          if (ano.isNotEmpty && editora.isNotEmpty) const SizedBox(width: 12),
          if (editora.isNotEmpty) _BlocoInfo('Editora', editora),
        ]),
      if (curiosidades.isNotEmpty) ...[
        const SizedBox(height: 16),
        const _TituloAnalise('Curiosidades'),
        const SizedBox(height: 8),
        for (final c in curiosidades)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('• ',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: _principal)),
              Expanded(child: _TextoAba(c)),
            ]),
          ),
      ],
      if (analise.isNotEmpty) ...[
        const SizedBox(height: 16),
        const Divider(color: Color(0xFF26262A), height: 1),
        const SizedBox(height: 16),
        const _TituloAnalise('Análise detalhada'),
        const SizedBox(height: 8),
        _TextoAba(analise),
      ],
    ]);
  }
}

class _TituloAnalise extends StatelessWidget {
  const _TituloAnalise(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) => Text(texto.toUpperCase(),
          style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: _principal.withValues(alpha: 0.80)));
}

class _BlocoInfo extends StatelessWidget {
  const _BlocoInfo(this.rotulo, this.valor);
  final String rotulo;
  final String valor;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: const Color(0xFF2E2E2E).withValues(alpha: 0.40),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08))),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(rotulo.toUpperCase(),
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                    color: _mutedTexto)),
            const SizedBox(height: 2),
            Text(valor,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ]),
        ),
      );
}

/// Imagem da Biblioteca resolvendo capa do R2 pelo indice e
/// endereco da base, a mesma resolucao da capa do cartao.
class _ImagemBiblioteca extends StatelessWidget {
  const _ImagemBiblioteca(this.url);
  final String url;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, limites) {
          // Capa de grade decodifica perto do tamanho que aparece,
          // nao no arquivo inteiro para cada livro da lista.
          final larguraCache = limites.maxWidth.isFinite
              ? (limites.maxWidth * MediaQuery.devicePixelRatioOf(context))
                  .round()
                  .clamp(240, 900)
              : 720;
          return FutureBuilder<Map<String, String>>(
            future: CapasEmbutidas.carregar(),
            builder: (context, snap) {
              final arquivo = snap.data?[url];
              if (arquivo != null) {
                // Mini embutida na hora, regra 489, capa cheia
                // do R2 por cima quando baixa.
                final mini = Image.asset(
                    assetCapaMiniLivro(arquivo),
                    fit: BoxFit.cover,
                    cacheWidth: 300,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) =>
                        const SizedBox.expand());
                return ImagemConteudoRemoto(
                    url: 'capas/$arquivo',
                    fit: BoxFit.cover,
                    cacheWidth: larguraCache,
                    carregando: mini,
                    erro: mini);
              }
              final endereco =
                  url.startsWith('http') ? url : 'https://vacatio.com.br$url';
              return ImagemConteudoRemoto(
                  url: endereco,
                  fit: BoxFit.cover,
                  cacheWidth: larguraCache,
                  carregando: const SizedBox.expand(),
                  erro: const SizedBox.expand());
            },
          );
        },
      );
}

class _FichaItem extends StatelessWidget {
  const _FichaItem(this.icone, this.rotulo, this.valor);
  final IconData icone;
  final String rotulo;
  final String valor;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: const Color(0xFF2E2E2E).withValues(alpha: 0.40),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08))),
          child: Column(children: [
            Icon(icone, size: 16, color: _principal.withValues(alpha: 0.80)),
            const SizedBox(height: 4),
            Text(rotulo.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                    color: _mutedTexto,
                    height: 1.2)),
            const SizedBox(height: 2),
            Text(valor,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                    height: 1.2)),
          ]),
        ),
      );
}

class _TextoAba extends StatelessWidget {
  const _TextoAba(this.texto, {this.centralizado = false});
  final String texto;
  final bool centralizado;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(vertical: centralizado ? 24 : 0),
        child: SelectableText(texto,
            textAlign: centralizado ? TextAlign.center : TextAlign.start,
            style: TextStyle(
                fontSize: 15,
                height: 1.625,
                color: centralizado
                    ? _mutedTexto
                    : Colors.white.withValues(alpha: 0.85))),
      );
}
