// Aviso de boletim novo em card flutuante compacto, pedido de
// Wesley em 2026-12-23 as 21:23 e redesenho urgente das 21:41
// pelo print da folha escura cortando nome, data e botao,
// emenda da regra 533.
//
// Origem conferida de verdade no Vacatio local: nao existe
// overlay de boletim novo, nem card com capa de video, play e
// Horus juntos, no repo. O mais proximo e o
// NovidadesRadarOverlay
// (vacatio/repo/src/components/NovidadesRadarOverlay.tsx):
// card flutuante central max-w-md sobre fundo escurecido,
// Horus caindo em 0,7 s no canto, balao branco de gibi com
// maquina de escrever a 28 ms por caractere, atraso de 650 ms
// e cursor, titulo e data sobre a faixa do topo, chips,
// botoes Ignorar e Ver agora lado a lado, X redondo, visto
// por id no aparelho com teto de 500. MentorOverlay e tela
// cheia de conversa e NovidadesLeiModal e tela cheia com
// rolagem, nenhum dos dois e o padrao. A capa como video
// 16:9 com play grande no meio nao vem de la: e o desenho
// que Wesley descreveu, com o aspect-video do BoletimPlayer
// do Vacatio como referencia de proporcao. Este arquivo
// adapta o card do NovidadesRadarOverlay aos 3 boletins do
// Estudos, Leis as 9h, Concursos as 20h e Noticias as 21h,
// horario de Brasilia, com o Horus do Estudos explicando no
// balao. Sem rolagem: o card cabe inteiro em celular
// estreito de 360 por 640 e com fonte ampliada. Arquivo leve
// de proposito: nao importa boletins.dart, que e deferred,
// para nao pesar a abertura. Nome, cor e horario repetem os
// de boletins.dart e precisam andar juntos com ele.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'notificacoes_conta.dart';
import 'r2_compartilhado.dart';
import 'registro_erros.dart';

const avisoBoletimFundo = Color(0xFF181819);
const avisoBoletimSuperficie = Color(0xFF2E3036);

/// Tempos iguais aos do NovidadesRadarOverlay do Vacatio.
const avisoBoletimMsPorCaractere = 28;
const avisoBoletimAtrasoInicialMs = 650;

/// Lancamento do deck ao tocar Ver boletim, regra 549:
/// 300 ms no card mais 420 ms pousando no player, total
/// 720 ms. Reduzir movimento abre seco.
const avisoBoletimLancamentoMs = 300;
const boletimEntradaPlayerMs = 420;

String normalizarTipoAvisoBoletim(String? tipo) => switch (tipo?.trim()) {
  'noticias' => 'noticias',
  'concursos' => 'concursos',
  _ => 'juridico',
};

String nomeAvisoBoletim(String tipo) =>
    switch (normalizarTipoAvisoBoletim(tipo)) {
      'noticias' => 'Boletim de Notícias',
      'concursos' => 'Boletim de Concursos',
      _ => 'Boletim de Leis',
    };

String horarioAvisoBoletim(String tipo) =>
    switch (normalizarTipoAvisoBoletim(tipo)) {
      'noticias' => '21h',
      'concursos' => '20h',
      _ => '9h',
    };

Color corAvisoBoletim(String tipo) =>
    switch (normalizarTipoAvisoBoletim(tipo)) {
      'noticias' => const Color(0xFFC2410C),
      'concursos' => const Color(0xFF2563EB),
      _ => const Color(0xFFB45309),
    };

class CapaDeckAvisoBoletim {
  const CapaDeckAvisoBoletim({
    required this.titulo,
    required this.url,
    required this.cena,
  });
  final String titulo;
  final String url;
  final int cena;
}

class BoletimNovoAviso {
  const BoletimNovoAviso({
    required this.id,
    required this.tipo,
    required this.dataRef,
    required this.titulo,
    required this.capaUrl,
    this.criadoEm,
    this.capas = const [],
  });

  final String id;
  final String tipo;
  final String dataRef;
  final String titulo;

  /// Capa da primeira cena de conteudo, regra 533: primeira
  /// noticia em Noticias e Concursos, primeira norma em Leis.
  final String capaUrl;
  final DateTime? criadoEm;
  final List<CapaDeckAvisoBoletim> capas;

  String get chaveVisto => 'boletim-aviso:$id';
  String get nome => nomeAvisoBoletim(tipo);
  String get tag => '${nome.replaceFirst('Boletim de ', '')} às ${horarioAvisoBoletim(tipo)}';
  List<CapaDeckAvisoBoletim> get deck => capas.isNotEmpty
      ? capas
      : [CapaDeckAvisoBoletim(titulo: titulo, url: capaUrl, cena: 0)];
}

String _txt(Object? v) => v?.toString().trim() ?? '';

/// Capa a partir do roteiro_json bruto, mesmo principio de
/// capaCartaoBoletim em boletins.dart.
String capaAvisoBoletimDeRoteiro(Object? roteiro, String thumbnail) {
  if (roteiro is List) {
    for (final cena in roteiro.whereType<Map>()) {
      final imagem = _txt(cena['imagem_url']);
      if (_txt(cena['kind']) == 'norma' && imagem.startsWith('http')) {
        return normalizarUrlR2Compartilhado(imagem);
      }
    }
  }
  final thumb = thumbnail.trim();
  return thumb.startsWith('http') ? normalizarUrlR2Compartilhado(thumb) : '';
}

List<CapaDeckAvisoBoletim> capasDeckAvisoBoletimDeRoteiro(Object? roteiro) {
  if (roteiro is! List) return const [];
  final capas = <CapaDeckAvisoBoletim>[];
  for (var i = 0; i < roteiro.length; i++) {
    final cena = roteiro[i];
    if (cena is! Map || _txt(cena['kind']) != 'norma') continue;
    final imagem = _txt(cena['imagem_url']);
    capas.add(CapaDeckAvisoBoletim(
      titulo: _txt(cena['titulo']).isEmpty ? 'Notícia ${capas.length + 1}' : _txt(cena['titulo']),
      url: imagem.startsWith('http') ? normalizarUrlR2Compartilhado(imagem) : '',
      cena: i,
    ));
  }
  return capas;
}

BoletimNovoAviso? boletimNovoAvisoDeLinha(Map linha) {
  final id = _txt(linha['id']);
  if (id.isEmpty) return null;
  return BoletimNovoAviso(
    id: id,
    tipo: normalizarTipoAvisoBoletim(_txt(linha['tipo'])),
    dataRef: _txt(linha['data_ref']),
    titulo: _txt(linha['titulo']),
    capaUrl: capaAvisoBoletimDeRoteiro(
      linha['roteiro_json'],
      _txt(linha['thumbnail_url']),
    ),
    criadoEm: DateTime.tryParse(_txt(linha['created_at']))?.toUtc(),
    capas: capasDeckAvisoBoletimDeRoteiro(linha['roteiro_json']),
  );
}

String _dataBrtIso(DateTime agoraUtc) {
  final brt = agoraUtc.toUtc().subtract(const Duration(hours: 3));
  final m = brt.month.toString().padLeft(2, '0');
  final d = brt.day.toString().padLeft(2, '0');
  return '${brt.year}-$m-$d';
}

/// Novo de verdade, nao historico: criado nas ultimas 36 horas
/// ou com data de hoje ou ontem em Brasilia. Assim a primeira
/// abertura depois de instalar nao avisa boletim velho, e o de
/// Noticias das 21h ainda avisa na manha seguinte.
bool boletimNovoEhRecente(BoletimNovoAviso b, DateTime agoraUtc) {
  final criado = b.criadoEm;
  if (criado != null) {
    final idade = agoraUtc.toUtc().difference(criado);
    if (!idade.isNegative && idade <= const Duration(hours: 36)) return true;
    if (idade > const Duration(hours: 36)) return false;
  }
  final hoje = _dataBrtIso(agoraUtc);
  final ontem = _dataBrtIso(agoraUtc.subtract(const Duration(days: 1)));
  return b.dataRef == hoje || b.dataRef == ontem;
}

/// Um aviso por vez, o mais novo nao visto. Visto nunca repete.
BoletimNovoAviso? escolherBoletimNovoNaoVisto(
  List<BoletimNovoAviso> candidatos,
  Set<String> vistos,
  DateTime agoraUtc,
) {
  final elegiveis =
      candidatos
          .where(
            (b) =>
                !vistos.contains(b.chaveVisto) &&
                boletimNovoEhRecente(b, agoraUtc),
          )
          .toList()
        ..sort((a, b) {
          final ca = a.criadoEm, cb = b.criadoEm;
          if (ca != null && cb != null) return cb.compareTo(ca);
          return b.dataRef.compareTo(a.dataRef);
        });
  return elegiveis.firstOrNull;
}

String dataLongaAvisoBoletim(String dataRef) {
  final dt = DateTime.tryParse('${dataRef}T12:00:00');
  if (dt == null) return dataRef;
  const meses = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];
  return '${dt.day.toString().padLeft(2, '0')} de ${meses[dt.month - 1]} de ${dt.year}';
}

/// Texto que a maquina de escrever digita, no espirito da fala
/// do overlay do Vacatio, convidando para o boletim que saiu.
String textoConviteAvisoBoletim(BoletimNovoAviso b) =>
    'Ei! Saiu o ${b.nome} de hoje. Bora conferir?';

Future<BoletimNovoAviso?> buscarBoletimNovoNaoVisto() async {
  if (supabaseAnonKeyVacatio.isEmpty) return null;
  try {
    final cliente = Supabase.instance.client;
    if (cliente.auth.currentUser == null) return null;
    final candidatos = <BoletimNovoAviso>[];
    for (final tipo in const ['juridico', 'noticias', 'concursos']) {
      final data = await cliente
          .from('boletins_juridicos')
          .select(
            'id,tipo,data_ref,titulo,status,roteiro_json,'
            'thumbnail_url,created_at',
          )
          .eq('status', 'pronto')
          .eq('tipo', tipo)
          .order('data_ref', ascending: false)
          .order('created_at', ascending: false)
          .limit(1)
          .timeout(const Duration(seconds: 10));
      for (final linha in (data as List).whereType<Map>()) {
        final b = boletimNovoAvisoDeLinha(linha);
        if (b != null) candidatos.add(b);
      }
    }
    // Visto no aparelho e na conta, mesmo padrao da central de
    // notificacoes. A chave boletim-aviso nao mistura com a
    // chave boletim da central.
    final estado = await estadoNotificacoesEstudos();
    // Visto completo tambem cala o aviso flutuante, regra 533
    // emenda 21:43, mesmo que o aviso nunca tenha aparecido.
    final vistosCompletos = estado.lidas
        .where((id) => id.startsWith('boletim-visto:'))
        .map((id) => 'boletim-aviso:${id.substring('boletim-visto:'.length)}')
        .toSet();
    return escolherBoletimNovoNaoVisto(candidatos, {
      ...estado.lidas,
      ...estado.apagadas,
      ...vistosCompletos,
    }, DateTime.now().toUtc());
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'aviso_boletim_novo_buscar');
    return null;
  }
}

Future<void> marcarAvisoBoletimVisto(BoletimNovoAviso b) =>
    gravarEstadoNotificacoesEstudos(lidas: {b.chaveVisto});

bool _verificandoAvisoBoletim = false;

/// Mostra o aviso uma vez por boletim, so quando podeMostrar
/// disser que a pessoa esta no Inicio, fora de prova, simulado,
/// sessao de flashcards e sem player tocando. Quem chama de
/// novo ao voltar ao Inicio ou reabrir o app cumpre a espera,
/// sem interromper estudo. Ver boletim abre o player certo
/// pelo abrir; Agora nao e toque fora fecham e nao repetem,
/// sem botao X, regra 555.
Future<void> mostrarAvisoBoletimNovoSeHouver(
  BuildContext context, {
  required bool Function() podeMostrar,
  required void Function(BoletimNovoAviso boletim, int cena) abrir,
}) async {
  if (_verificandoAvisoBoletim || !podeMostrar()) return;
  _verificandoAvisoBoletim = true;
  try {
    final boletim = await buscarBoletimNovoNaoVisto();
    if (boletim == null || !context.mounted || !podeMostrar()) return;
    final cena = await showDialog<int>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .72),
      builder: (_) => TelaAvisoBoletimNovo(boletim: boletim),
    );
    await marcarAvisoBoletimVisto(boletim);
    if (cena != null && context.mounted) abrir(boletim, cena);
  } finally {
    _verificandoAvisoBoletim = false;
  }
}

/// Card flutuante compacto do aviso, redesenho de Wesley em
/// 2026-12-23 as 21:41: capa do boletim como video 16:9 com
/// play grande no meio, nome e data sobre a capa sem cortar,
/// Horus do Estudos ao lado do balao com maquina de escrever,
/// sem tag de horario e sem X, regra 555: Ver boletim bem
/// chamativo largura toda com reflexo varrendo o botao e
/// Agora nao embaixo texto simples sem destaque. Play e
/// Ver boletim devolvem a cena e
/// abrem o player certo. Sem rolagem nenhuma: cabe inteiro
/// em 360 por 640 e com fonte ampliada. Reduzir movimento
/// mostra o texto completo na hora e sem queda do Horus,
/// tocar no balao completa a digitacao.
class TelaAvisoBoletimNovo extends StatefulWidget {
  const TelaAvisoBoletimNovo({super.key, required this.boletim});

  final BoletimNovoAviso boletim;

  @override
  State<TelaAvisoBoletimNovo> createState() => _TelaAvisoBoletimNovoState();
}

class _TelaAvisoBoletimNovoState extends State<TelaAvisoBoletimNovo>
    with SingleTickerProviderStateMixin {
  Timer? _temporizador;
  int _digitados = 0;
  bool _completo = false;
  int _capaAtual = 0;
  double _arrasto = 0;
  bool _lancando = false;
  late final AnimationController _reflexo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  String get _texto => textoConviteAvisoBoletim(widget.boletim);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reflexo do Ver boletim regra 555: varre devagar e
    // para com reduzir movimento, sem piscar forte.
    if (MediaQuery.disableAnimationsOf(context)) {
      _reflexo.stop();
      _reflexo.value = 0;
    } else if (!_reflexo.isAnimating) {
      _reflexo.repeat();
    }
    if (_completo || _temporizador != null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _completar();
      return;
    }
    _temporizador = Timer(
      const Duration(milliseconds: avisoBoletimAtrasoInicialMs),
      () {
        _temporizador = Timer.periodic(
          const Duration(milliseconds: avisoBoletimMsPorCaractere),
          (_) {
            if (!mounted) return;
            setState(() {
              _digitados++;
              if (_digitados >= _texto.length) _completar();
            });
          },
        );
      },
    );
  }

  void _completar() {
    _temporizador?.cancel();
    _temporizador = null;
    _digitados = _texto.length;
    _completo = true;
  }

  void _passarCapa(int passo) {
    final total = widget.boletim.deck.length;
    if (total < 2 || _lancando) return;
    setState(() {
      _capaAtual = (_capaAtual + passo) % total;
      if (_capaAtual < 0) _capaAtual += total;
      _arrasto = 0;
    });
  }

  Future<void> _abrirDeck() async {
    if (_lancando) return;
    final cena = widget.boletim.deck[_capaAtual].cena;
    if (MediaQuery.disableAnimationsOf(context)) {
      Navigator.of(context).pop(cena);
      return;
    }
    setState(() => _lancando = true);
    await Future<void>.delayed(
      const Duration(milliseconds: avisoBoletimLancamentoMs),
    );
    if (mounted) Navigator.of(context).pop(cena);
  }

  @override
  void dispose() {
    _reflexo.dispose();
    _temporizador?.cancel();
    super.dispose();
  }

  Widget _imagemDeck(CapaDeckAvisoBoletim capa, Color cor) {
    if (capa.url.isEmpty) {
      return ColoredBox(key: const Key('aviso-boletim-capa'), color: cor);
    }
    return Image.network(
      capa.url,
      key: const Key('aviso-boletim-capa'),
      fit: BoxFit.cover,
      cacheWidth: 720,
      errorBuilder: (_, _, _) => ColoredBox(color: cor),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.boletim;
    final cor = corAvisoBoletim(b.tipo);
    final semMovimento = MediaQuery.disableAnimationsOf(context);
    // Teto de escala da fonte dentro do card compacto: com
    // fonte muito ampliada o texto cresce ate 1,35 e o card
    // continua cabendo inteiro sem rolar nem cortar, em vez
    // de estourar a tela estreita.
    final escalaFonte = MediaQuery.textScalerOf(context)
        .scale(1)
        .clamp(0.85, 1.35);
    final digitado = _texto.substring(0, _digitados.clamp(0, _texto.length));
    return Dialog(
      key: const Key('aviso-boletim-novo'),
      backgroundColor: avisoBoletimFundo,
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      elevation: 18,
      shadowColor: cor.withValues(alpha: .55),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: cor.withValues(alpha: .75), width: 1.6),
      ),
      child: MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(escalaFonte)),
        child: ConstrainedBox(
          key: const Key('aviso-boletim-card'),
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Deck de capas regra 549: pilha em leque igual
              // flashcard, arrastar ou tocar nas laterais passa
              // capa, contador e manchete curta, play abre na
              // cena da capa. Ver boletim lanca o deck como
              // espaçonave, luz suave e pouso no player.
              SizedBox(
                key: const Key('aviso-boletim-deck'),
                height: 218,
                child: AnimatedContainer(
                  duration: semMovimento
                      ? Duration.zero
                      : const Duration(milliseconds: avisoBoletimLancamentoMs),
                  curve: Curves.easeOutCubic,
                  transform: Matrix4.identity()
                    ..translateByDouble(0, _lancando ? -34 : 0, 0, 1)
                    ..scaleByDouble(_lancando ? 1.07 : 1, _lancando ? 1.07 : 1, 1, 1),
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: cor.withValues(alpha: _lancando ? .65 : .18),
                        blurRadius: _lancando ? 42 : 14,
                        spreadRadius: _lancando ? 8 : 0,
                      ),
                    ],
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (var atras = 2; atras >= 1; atras--)
                        if (b.deck.length > atras)
                          Positioned.fill(
                            left: atras * 10,
                            right: atras * 10,
                            top: atras * 7,
                            bottom: 0,
                            child: Transform.rotate(
                              angle: (atras.isOdd ? -1 : 1) * .025 * atras,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: _imagemDeck(
                                  b.deck[(_capaAtual + atras) % b.deck.length],
                                  cor,
                                ),
                              ),
                            ),
                          ),
                      Positioned.fill(
                        left: 18,
                        right: 18,
                        top: 14,
                        bottom: 0,
                        child: GestureDetector(
                          key: const Key('aviso-boletim-deck-arrastar'),
                          onHorizontalDragUpdate: (d) =>
                              setState(() => _arrasto += d.delta.dx),
                          onHorizontalDragEnd: (_) {
                            if (_arrasto < -42) {
                              _passarCapa(1);
                            } else if (_arrasto > 42) {
                              _passarCapa(-1);
                            } else {
                              setState(() => _arrasto = 0);
                            }
                          },
                          onTapUp: (d) {
                            final largura = context.size?.width ?? 360;
                            if (d.localPosition.dx < largura * .28) {
                              _passarCapa(-1);
                            } else if (d.localPosition.dx > largura * .72) {
                              _passarCapa(1);
                            }
                          },
                          child: AnimatedContainer(
                            duration: semMovimento
                                ? Duration.zero
                                : const Duration(milliseconds: 320),
                            curve: Curves.elasticOut,
                            transform: Matrix4.identity()
                              ..translateByDouble(_arrasto.clamp(-70, 70), 0, 0, 1)
                              ..rotateZ(_arrasto.clamp(-70, 70) / 900),
                            child: ClipRRect(
                              key: const Key('aviso-boletim-capa-video'),
                              borderRadius: BorderRadius.circular(20),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  AnimatedSwitcher(
                                    duration: semMovimento
                                        ? Duration.zero
                                        : const Duration(milliseconds: 280),
                                    child: SizedBox.expand(
                                      key: ValueKey(_capaAtual),
                                      // Zoom lento e discreto da capa
                                      // da frente do deck, regra 556:
                                      // aproxima devagar em 9 s e
                                      // recomeca ao passar a capa.
                                      // Reduzir movimento fica parado.
                                      child: TweenAnimationBuilder<double>(
                                        key: ValueKey(
                                          'aviso-boletim-deck-zoom-$_capaAtual',
                                        ),
                                        tween: Tween(
                                          begin: semMovimento ? 1 : 1.03,
                                          end: semMovimento ? 1 : 1.1,
                                        ),
                                        duration: semMovimento
                                            ? Duration.zero
                                            : const Duration(milliseconds: 9000),
                                        curve: Curves.easeInOut,
                                        builder: (context, escala, filho) =>
                                            Transform.scale(
                                              key: const Key(
                                                'aviso-boletim-deck-zoom',
                                              ),
                                              scale: escala,
                                              alignment: Alignment(
                                                _capaAtual.isEven ? -0.25 : 0.25,
                                                -0.15,
                                              ),
                                              child: filho,
                                            ),
                                        child: _imagemDeck(
                                          b.deck[_capaAtual],
                                          cor,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Colors.transparent,
                                          Color(0xE6000000),
                                        ],
                                        stops: [0, .42, 1],
                                      ),
                                    ),
                                  ),
                                  AnimatedOpacity(
                                    opacity: _lancando ? .55 : 0,
                                    duration: const Duration(
                                      milliseconds: avisoBoletimLancamentoMs,
                                    ),
                                    child: DecoratedBox(
                                      key: const Key('aviso-boletim-luz-lancamento'),
                                      decoration: BoxDecoration(
                                        gradient: RadialGradient(
                                          colors: [
                                            Colors.white.withValues(alpha: .9),
                                            cor.withValues(alpha: .15),
                                            Colors.transparent,
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Center(
                                    child: Material(
                                      color: Colors.white.withValues(alpha: .94),
                                      shape: const CircleBorder(),
                                      elevation: 6,
                                      child: IconButton(
                                        key: const Key('aviso-boletim-play'),
                                        tooltip: 'Assistir ao boletim',
                                        iconSize: 34,
                                        padding: const EdgeInsets.all(13),
                                        onPressed: _lancando ? null : _abrirDeck,
                                        icon: Icon(Icons.play_arrow, color: cor),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    left: 10,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: cor,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'NOVO',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: .8,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 10,
                                    child: Container(
                                      key: const Key('aviso-boletim-deck-contador'),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: .55),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        '${_capaAtual + 1} de ${b.deck.length}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 14,
                                    right: 14,
                                    bottom: 10,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          b.nome.toUpperCase(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                            height: 1.1,
                                          ),
                                        ),
                                        Text(
                                          b.deck[_capaAtual].titulo,
                                          key: const Key('aviso-boletim-deck-manchete'),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w400,
                                            height: 1.2,
                                          ),
                                        ),
                                        Text(
                                          dataLongaAvisoBoletim(b.dataRef),
                                          maxLines: 1,
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12,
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
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Horus do Estudos explicando, caindo de
                        // leve como no card do Vacatio.
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: semMovimento ? 1 : 0, end: 1),
                          duration: semMovimento
                              ? Duration.zero
                              : const Duration(milliseconds: 700),
                          curve: Curves.bounceOut,
                          builder: (_, t, filho) => Transform.translate(
                            offset: Offset(0, -28 * (1 - t)),
                            child: filho,
                          ),
                          child: Image.asset(
                            'assets/images/horus-owl.webp',
                            key: const Key('aviso-boletim-horus'),
                            width: 58,
                            height: 58,
                            cacheWidth: 174,
                            fit: BoxFit.contain,
                            semanticLabel: 'Horus',
                            errorBuilder: (_, _, _) => const SizedBox(
                              width: 58,
                              height: 58,
                              child: Icon(
                                Icons.pets,
                                color: Colors.white70,
                                size: 40,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            key: const Key('aviso-boletim-balao'),
                            onTap: () => setState(_completar),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 72),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: avisoBoletimSuperficie,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: cor.withValues(alpha: .55),
                                ),
                              ),
                              child: Semantics(
                                label: _texto,
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(text: digitado),
                                      if (!_completo)
                                        const TextSpan(
                                          text: '▌',
                                          style: TextStyle(
                                            color: Colors.white70,
                                          ),
                                        ),
                                    ],
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    height: 1.3,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Ver boletim chamativo regra 555: largura
                    // toda, cor do tipo, sombra e reflexo
                    // varrendo o botao. Sem tag de horario.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: cor.withValues(alpha: .55),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Material(
                        color: cor,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: const Key('aviso-boletim-ver'),
                          onTap: _lancando ? null : _abrirDeck,
                          child: SizedBox(
                            height: 56,
                            child: LayoutBuilder(
                              builder: (context, caixa) => AnimatedBuilder(
                                animation: _reflexo,
                                builder: (context, _) => Stack(
                                  children: [
                                    Positioned(
                                      key: const Key(
                                        'aviso-boletim-ver-reflexo',
                                      ),
                                      left:
                                          -90 +
                                          _reflexo.value *
                                              (caixa.maxWidth + 180),
                                      top: -10,
                                      bottom: -10,
                                      width: 74,
                                      child: Transform.rotate(
                                        angle: .42,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Colors.transparent,
                                                Colors.white.withValues(
                                                  alpha: semMovimento
                                                      ? 0
                                                      : .38,
                                                ),
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const Center(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.play_arrow,
                                            color: Colors.white,
                                            size: 24,
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'Ver boletim',
                                            maxLines: 1,
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 17,
                                              fontWeight: FontWeight.w700,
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
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Agora nao embaixo, texto simples sem
                    // destaque, regra 555. Fecha e nao repete
                    // o mesmo boletim, acessivel sem o X.
                    Center(
                      child: TextButton(
                        key: const Key('aviso-boletim-agora-nao'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white60,
                          minimumSize: const Size(120, 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                        onPressed: _lancando
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text(
                          'Agora não',
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
