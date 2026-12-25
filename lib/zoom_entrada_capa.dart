// Zoom elegante de entrada das capas com imagem, ordem de Mason em
// 2026-12-19: ao entrar numa funcao, a imagem da capa nasce um pouco
// maior e vai diminuindo ate o tamanho correto, assentando sem
// tranco. Vale para qualquer capa de funcao com imagem, nunca so
// para uma tela. Titulo, degrade, onda e botoes ficam fora do zoom,
// para so a imagem se mexer e o texto nao balancar junto.
//
// Correcao de Mason ainda em 2026-12-19: nao e so uma vez. Toda vez
// que a pessoa alterna para uma pagina com capa em cima, a imagem
// volta a nascer grande e assenta no tamanho correto. Isso vale na
// troca de aba do rodape, ao voltar de uma pagina empurrada por
// cima e na primeira montagem da pagina.
//
// Correcao de Mason em 2026-12-21, piscada do zoom ao alternar pelo
// rodape, vista no Inicio e em Aulas, a aba do meio: a aba escolhida
// desliza 420 ms com o ticker segurado e so depois o zoom disparava,
// entao a capa entrava no tamanho final e de repente pulava para a
// escala inicial com opacidade 0,55. Era uma piscada no meio da tela
// ja assentada. Agora o zoom e pre-armado no primeiro quadro da
// entrada pelo sinal [CapaNaFrenteEstudos], a imagem ja desliza
// grande e solida, sem opacidade caindo, e assenta quando o ticker
// liga. Vale para as 14 capas que usam este componente, nao so para
// as duas do print.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Fotos dos paineis das funcoes, pre-carregadas na abertura.
///
/// Correcao de Mason em 2026-12-21, clicar numa funcao: a foto do
/// painel dava uma piscada e so depois fazia a animacao de zoom.
/// A causa era a imagem decodificar depois do primeiro quadro da
/// pagina nova: o painel deslizava vazio ou escuro, a foto
/// aparecia de repente e o zoom ja estava andando. Pre-carregar
/// todas as fotos de painel, em fila e sem segurar a primeira
/// tela, faz a foto ja estar decodificada no clique: ela nasce
/// grande e solida no primeiro quadro e so assenta, sem piscada
/// antes do zoom. As imagens de painel nao usam cacheWidth, para
/// o provedor pre-carregado ser exatamente o mesmo que a tela
/// usa, sem decodificar de novo em outro tamanho.
const List<String> assetsPaineisEstudos = [
  'assets/images/hero-themis-v4.webp',
  'assets/images/hero-pillars-desktop.webp',
  'assets/images/biblioteca-hero-philosopher.webp',
  'assets/images/biblioteca-greece-desktop.webp',
  'assets/images/vade-comentado-hero.webp',
  'assets/images/tutoriais-hero.webp',
  'assets/images/audioaulas-hero.webp',
  'assets/images/aulas-interativas-hero.webp',
  'assets/images/audiobooks-hero.webp',
  'assets/videoaulas/videoaulas-hero-cover.webp',
  'assets/images/praticar/mapas-mentais-hero.webp',
  'assets/images/praticar/resumos-hero.webp',
  'assets/images/praticar/praticar-questoes.webp',
  'assets/images/praticar/praticar-flashcards.webp',
  'assets/images/praticar/praticar-simulados.webp',
  'assets/images/blog/blog-filosofo-roxo.webp',
  'assets/images/boletins/boletim-juridico-hero.jpg',
  'assets/images/boletins/fundo-noticiario.webp',
  'assets/images/professor/hero-justice.webp',
  // Capas mini das leis do Dia a Dia, regra 486: aquecidas
  // na abertura para Vade Mecum e Lei Seca abrirem sem
  // decodificar no clique. Mesmo provedor da tela, sem
  // cacheWidth nos dois lados.
  'assets/capas-leis-mini/lei-cover-cf88.webp',
  'assets/capas-leis-mini/lei-cover-cp.webp',
  'assets/capas-leis-mini/lei-cover-cc.webp',
  'assets/capas-leis-mini/lei-cover-cpc.webp',
  'assets/capas-leis-mini/lei-cover-cpp.webp',
  'assets/capas-leis-mini/lei-cover-clt.webp',
  'assets/capas-leis-mini/lei-cover-ctn.webp',
  'assets/capas-leis-mini/lei-cover-cdc.webp',
];

bool _paineisPreCarregando = false;

/// Pre-carrega as fotos dos paineis uma a uma, sem disputar o
/// quadro da abertura. Chamar de novo nao refaz o trabalho.
void precachePaineisEstudos(BuildContext context) {
  if (_paineisPreCarregando) return;
  _paineisPreCarregando = true;
  unawaited(() async {
    for (final asset in assetsPaineisEstudos) {
      if (!context.mounted) return;
      try {
        await precacheImage(AssetImage(asset), context);
      } catch (_) {
        // Asset fora do pacote do preview nao pode quebrar a
        // abertura: a tela da funcao tem a propria reserva.
      }
    }
  }());
}

/// Sinal de que a pagina esta na frente desde o primeiro quadro da
/// entrada, antes de o ticker decorativo ligar.
///
/// A transicao das abas do rodape e a das paginas empurradas seguram
/// o ticker ate o deslize assentar, para brilho, onda e carrossel nao
/// disputarem o quadro. Sem este sinal, o zoom da capa so sabia da
/// entrada depois do deslize e pulava de escala e opacidade com a
/// tela ja parada, a piscada que Mason viu em 2026-12-21. Com o
/// sinal, a capa nasce grande ja no deslize e so assenta depois.
class CapaNaFrenteEstudos extends InheritedWidget {
  const CapaNaFrenteEstudos({
    super.key,
    required this.naFrente,
    required super.child,
  });

  final bool naFrente;

  /// Nulo quando nenhuma transicao marcou a pagina, como em teste
  /// solto e no desktop: ai vale o TickerMode, como antes.
  static bool? talvez(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<CapaNaFrenteEstudos>()
      ?.naFrente;

  @override
  bool updateShouldNotify(CapaNaFrenteEstudos oldWidget) =>
      oldWidget.naFrente != naFrente;
}

/// Envolve a imagem de uma capa e anima a entrada dela: escala de
/// [escalaInicial] ate 1 em [duracao], com curva suave de saida e
/// imagem sempre solida, sem opacidade. No fim a imagem fica
/// exatamente no tamanho e no enquadramento originais, sem mudar
/// layout, altura do painel nem area de toque.
class ZoomEntradaCapa extends StatefulWidget {
  const ZoomEntradaCapa({
    super.key,
    required this.child,
    this.alinhamento = Alignment.center,
    this.animar = true,
  });

  final Widget child;

  /// Ponto da imagem que fica parado durante o zoom. Deve acompanhar
  /// o alinhamento da propria imagem, para o assunto principal nao
  /// andar de lado enquanto a escala diminui.
  final Alignment alinhamento;
  final bool animar;

  /// Um pouco maior no comeco, o bastante para o olho perceber o
  /// assentamento sem cortar rosto, livro ou titulo da imagem.
  static const double escalaInicial = 1.10;

  static const Duration duracao = Duration(milliseconds: 1400);

  @override
  State<ZoomEntradaCapa> createState() => _ZoomEntradaCapaState();
}

class _ZoomEntradaCapaState extends State<ZoomEntradaCapa>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrada = AnimationController(
    vsync: this,
    duration: ZoomEntradaCapa.duracao,
  );

  // Se a capa estava visivel na ultima leitura das dependencias.
  // Anulavel de proposito: campo novo em State ja montado entra nulo
  // no hot reload do preview, e nulo vale escondido, entao a capa
  // visivel refaz o zoom uma vez ao recarregar, sem quebrar nada.
  bool? _visivelGuardado;

  bool get _estavaVisivel => _visivelGuardado ?? false;

  // Foto do painel ja decodificada. Filho sem imagem, como em
  // teste, nasce pronto. Com imagem, o zoom so anda quando a
  // foto chega: antes disso a escala fica congelada na inicial,
  // entao a foto aparece uma vez so, ja grande, e assenta sem a
  // piscada que Mason viu ao clicar numa funcao em 2026-12-21,
  // foto surgindo no meio do zoom ja andando. Com o
  // pre-carregamento dos paineis a foto normalmente ja esta
  // pronta no primeiro quadro e nem esta espera aparece.
  bool? _imagemProntaGuardada;
  bool _zoomPendente = false;
  // Folha ou dialogo por cima congela e retoma do mesmo ponto,
  // sem refazer o zoom ao fechar, regra 421. So troca de aba e
  // volta de pagina empurrada refazem a entrada. Anulavel pelo
  // hot reload, nulo vale refazer como antes.
  bool? _retomarSemReiniciarGuardado;
  ImageStream? _fluxoImagem;
  ImageStreamListener? _ouvinteImagem;
  ImageProvider<Object>? _provedorOuvido;

  bool get _imagemPronta =>
      _imagemProntaGuardada ?? widget.child is! Image;

  void _iniciarZoomSeguro() {
    if (!mounted || !_estavaVisivel) return;
    _zoomPendente = false;
    _entrada.stop();
    _entrada.value = 0;
    _entrada.forward(from: 0);
  }

  void _ouvirImagem() {
    final filho = widget.child;
    if (filho is! Image) {
      _imagemProntaGuardada = true;
      return;
    }
    if (_provedorOuvido == filho.image && _fluxoImagem != null) return;
    _pararDeOuvirImagem();
    _provedorOuvido = filho.image;
    _imagemProntaGuardada = false;
    final fluxo = filho.image
        .resolve(createLocalImageConfiguration(context));
    _fluxoImagem = fluxo;
    final ouvinte = ImageStreamListener(
      (info, sincrono) {
        _imagemProntaGuardada = true;
        if (_zoomPendente && mounted && _estavaVisivel) {
          _iniciarZoomSeguro();
        }
      },
      onError: (erro, pilha) {
        // Foto que falhou nao segura o zoom para sempre: a
        // reserva da tela entra e o zoom assenta igual.
        _imagemProntaGuardada = true;
        if (_zoomPendente && mounted && _estavaVisivel) {
          _iniciarZoomSeguro();
        }
      },
    );
    _ouvinteImagem = ouvinte;
    fluxo.addListener(ouvinte);
  }

  void _pararDeOuvirImagem() {
    final fluxo = _fluxoImagem;
    final ouvinte = _ouvinteImagem;
    if (fluxo != null && ouvinte != null) fluxo.removeListener(ouvinte);
    _fluxoImagem = null;
    _ouvinteImagem = null;
    _provedorOuvido = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Primeira capa montada aquece as fotos dos outros paineis,
    // em fila, para o clique numa funcao nao piscar.
    precachePaineisEstudos(context);
    _ouvirImagem();
    final reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    // Visivel de verdade e a combinacao de dois sinais. O sinal
    // CapaNaFrenteEstudos diz que esta pagina foi escolhida ja no
    // primeiro quadro do deslize, mesmo com o ticker decorativo
    // ainda segurado: e ele que pre-arma o zoom sem piscada. Sem
    // sinal, como em teste solto e no desktop, vale o TickerMode,
    // porque as cinco abas continuam montadas e so a escolhida
    // recebe ticker. A rota atual diz se nenhuma pagina empurrada
    // esta cobrindo esta, porque a pagina de baixo tambem continua
    // montada ao abrir uma funcao e ao voltar dela.
    final naFrente = CapaNaFrenteEstudos.talvez(context) ??
        TickerMode.valuesOf(context).enabled;
    final rota = ModalRoute.of(context);
    // Pagina empurrada anima a secundaria desta rota, folha e
    // dialogo nao: e assim que se separa coberta por pagina de
    // coberta por folha, sem adivinhar pelo nome da rota.
    final cobertaPorPagina = rota?.secondaryAnimation != null &&
        rota!.secondaryAnimation!.status != AnimationStatus.dismissed;
    final visivel = naFrente && (rota?.isCurrent ?? true);
    final estavaVisivel = _estavaVisivel;
    _visivelGuardado = visivel;
    if (reduzirMovimento || !widget.animar) {
      _zoomPendente = false;
      _retomarSemReiniciarGuardado = false;
      // Reducao de movimento: capa sempre no tamanho correto,
      // entrando, saindo e voltando, sem zoom nenhuma vez.
      _entrada.stop();
      _entrada.value = 1;
      return;
    }
    if (!visivel) {
      // Saiu da frente, trocando de aba ou sendo coberta por outra
      // pagina: congela onde esta, sem pular para o tamanho final
      // nem para o tamanho grande no meio do deslize de saida.
      // A proxima entrada recomeca do zero, aqui embaixo. Folha
      // ou dialogo por cima e o contrario: congela e retoma do
      // mesmo ponto ao fechar, sem salto nem zoom refeito.
      if (estavaVisivel && naFrente && !cobertaPorPagina) {
        _retomarSemReiniciarGuardado = true;
      } else if (!naFrente || cobertaPorPagina) {
        _retomarSemReiniciarGuardado = false;
      }
      _entrada.stop();
      return;
    }
    if (!estavaVisivel && (_retomarSemReiniciarGuardado ?? false)) {
      _retomarSemReiniciarGuardado = false;
      if (_entrada.value < 1) _entrada.forward();
      return;
    }
    if (!estavaVisivel) {
      // Entrou na frente agora: primeira montagem, troca de aba do
      // rodape ou volta de pagina empurrada. Toda vez a imagem
      // nasce grande de novo e assenta no tamanho correto, ordem
      // de Mason em 2026-12-19, nunca so na primeira visita.
      // O erro antigo era so disparar com o controlador em zero e
      // ainda marcar valor 1 ao esconder, entao aba ja visitada e
      // pagina ja aberta voltavam sempre no tamanho final, sem
      // transicao nenhuma.
      if (_imagemPronta) {
        _iniciarZoomSeguro();
      } else {
        // Foto ainda decodificando: escala congelada na inicial
        // ate ela chegar, sem zoom andando em painel vazio.
        _entrada.stop();
        _entrada.value = 0;
        _zoomPendente = true;
      }
    }
    // Ja estava visivel e continua: rebuild, rotacao, fonte ou
    // tamanho de tela mudando nao reiniciam o zoom no meio da
    // pagina. So sair e entrar de novo faz a transicao outra vez.
  }

  @override
  void didUpdateWidget(ZoomEntradaCapa oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Painel que troca a foto, como Filmes rodando a obra em
    // destaque: ouve a foto nova sem reiniciar o zoom ja
    // assentado. O gaplessPlayback da imagem segura a foto
    // anterior ate a nova decodificar, sem piscada na troca.
    if (oldWidget.child != widget.child) _ouvirImagem();
  }

  @override
  void dispose() {
    _pararDeOuvirImagem();
    _entrada.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _entrada,
            child: widget.child,
            builder: (context, filho) {
              final f = Curves.easeOutCubic.transform(_entrada.value);
              // Sem Opacity: a imagem entra solida, igual a pagina
              // que desliza. A opacidade de 0,55 subindo era metade
              // da piscada que Mason viu em 2026-12-21, a capa
              // clareando de repente depois do deslize. So a escala
              // se mexe, e ja nasce grande no primeiro quadro.
              return Transform.scale(
                key: const Key('zoom-entrada-capa-escala'),
                scale: ZoomEntradaCapa.escalaInicial -
                    (ZoomEntradaCapa.escalaInicial - 1) * f,
                alignment: widget.alinhamento,
                child: filho,
              );
            },
          ),
        ),
      );
}
