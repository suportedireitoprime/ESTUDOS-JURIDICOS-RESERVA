import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'player_global.dart';
import 'player_modelos.dart';
import 'transicoes_pagina.dart' show estiloFolhaResponsivaEstudos;
import 'rotas_deferred.dart'
    show
        SecaoTranscricaoPlayerEstudos,
        buscarTranscricaoMateriasDeferred,
        precarregarTranscricaoPlayerEstudos;
import 'transcricao_modelos.dart'
    show FraseTranscricaoEstudos, TabelaTranscricaoEstudos;

/// Faixa de audio do Vacatio, pilula, audioaula, audio lei ou artigo.
class FaixaAudioVacatio {
  const FaixaAudioVacatio({
    this.id,
    required this.titulo,
    required this.subtitulo,
    required this.url,
    this.cor = const Color(0xFFE61942),
    this.icone = Icons.medication_outlined,
    this.pergunta,
    this.resposta,
    this.capaUrl,
    this.transcricao = const [],
    this.tabelasTranscricao = const {},
    this.transcricaoTexto,
    this.fonteTitulo,
    this.fonteTexto,
    this.fonteDescricao,
    this.estudo,
    this.transcricaoLigadaInicial = false,
  });

  /// Identidade estavel da faixa no player global. Sem ela, a
  /// propria URL identifica a faixa.
  final String? id;
  final String titulo;
  final String subtitulo;
  final String url;
  final Color cor;
  final IconData icone;
  final String? pergunta;
  final String? resposta;

  /// Capa da faixa para a notificacao de midia do sistema.
  final String? capaUrl;

  /// Transcricao da faixa para a opcao Transcrição da folha.
  final List<FraseTranscricaoEstudos> transcricao;
  final Map<int, TabelaTranscricaoEstudos> tabelasTranscricao;
  final String? transcricaoTexto;
  final String? fonteTitulo;
  final String? fonteTexto;
  final String? fonteDescricao;
  final EstudoAudioPlayerEstudos? estudo;

  /// Chavinha nascendo ligada, regra 702: so audioaulas de
  /// Materias passam true nesta folha.
  final bool transcricaoLigadaInicial;

  FaixaPlayerGlobal get faixaGlobal => FaixaPlayerGlobal(
    id: id ?? url,
    titulo: titulo,
    subtitulo: subtitulo,
    url: url,
    cor: cor,
    icone: icone,
    capaUrl: capaUrl,
    transcricao: transcricao,
    tabelasTranscricao: tabelasTranscricao,
    transcricaoTexto: transcricaoTexto,
    fonteTitulo: fonteTitulo,
    fonteTexto: fonteTexto,
    fonteDescricao: fonteDescricao,
    estudo: estudo,
    transcricaoLigadaInicial: transcricaoLigadaInicial,
    cornell: pergunta == null
        ? const []
        : [ParCornellVacatio(pergunta!, resposta ?? '')],
  );
}

/// Etapa 8: player igual ao Vacatio real. No React a pilula abre folha
/// fixa embaixo com 96dvh, cantos superiores 2rem, fundo #141416,
/// subindo de baixo para cima e ja reproduzindo. Audioaulas e Audio
/// Leis usam o mesmo gesto, modal que sobe com play tocando.
Future<void> abrirPlayerAudioVacatio(
  BuildContext context,
  FaixaAudioVacatio faixa,
) async {
  final tocador = PlayerGlobalVacatio.instancia;
  // Mesma regra da folha global, 484: miniplayer some antes de
  // a folha subir e so volta ao fechar, folha nao empilha e
  // sobe com elastico com bounce, regra 483.
  if (tocador.folhaPlayerAberta) return;
  tocador.registrarFolhaPlayerAberta();
  precarregarTranscricaoPlayerEstudos();
  // Transcricao das Materias, regra 702: buscar as frases
  // por aula_id em paralelo com o play e atualizar a faixa
  // aberta sem parar o audio, igual a Lei Seca. Tabela sem
  // a aula ou erro vira sem transcricao ainda, play segue.
  final idFaixa = faixa.id ?? '';
  if (idFaixa.startsWith('audioaula-') && faixa.transcricao.isEmpty) {
    final aulaId = int.tryParse(idFaixa.substring('audioaula-'.length));
    if (aulaId != null) {
      unawaited(() async {
        final pronta = await buscarTranscricaoMateriasDeferred(aulaId);
        if (pronta == null) return;
        final atual = tocador.faixaAtual;
        if (atual == null || atual.id != idFaixa) return;
        tocador.atualizarFaixa(
          atual.comTranscricao(frases: pronta.frases, texto: pronta.texto),
        );
      }());
    }
  }
  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .7),
      sheetAnimationStyle: estiloFolhaResponsivaEstudos(context),
      builder: (_) => PlayerAudioVacatio(faixa: faixa),
    );
  } finally {
    tocador.registrarFolhaPlayerFechada();
  }
}

class PlayerAudioVacatio extends StatefulWidget {
  const PlayerAudioVacatio({super.key, required this.faixa});
  final FaixaAudioVacatio faixa;
  @override
  State<PlayerAudioVacatio> createState() => _PlayerAudioVacatioState();
}

class _PlayerAudioVacatioState extends State<PlayerAudioVacatio> {
  // A folha nao tem mais player proprio: quem toca e o player
  // global unico, o mesmo da narracao, da pilula e do audiobook.
  // Recolher a folha ou sair do aplicativo nao para a audioaula,
  // o miniplayer continua na tela e a notificacao de midia do
  // sistema mostra capa, titulo e controles, igual ao Spotify.
  // Antes o player morria no dispose da folha e a audioaula era
  // o unico audio longo sem notificacao nem continuacao.
  final _player = PlayerGlobalVacatio.instancia;
  final _segundos = ValueNotifier<double>(0);

  // Chavinha da transcricao ao lado da velocidade, ordem de
  // Mason em 2026-12-23. Preguicoso, regra 432.
  bool? _transcricaoLigadaCache;
  bool get _transcricaoLigada =>
      _transcricaoLigadaCache ?? widget.faixa.transcricaoLigadaInicial;
  set _transcricaoLigada(bool v) => _transcricaoLigadaCache = v;

  void _aoMoverPlayer() {
    _segundos.value = _player.posicao.inMilliseconds / 1000;
  }

  @override
  void dispose() {
    _player.removeListener(_aoMoverPlayer);
    _segundos.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Registro unico da folha em abrirPlayerAudioVacatio,
    // regra 586, sem contagem duplicada no init e no dispose.
    _aoMoverPlayer();
    _player.addListener(_aoMoverPlayer);
    final faixa = widget.faixa.faixaGlobal;
    if (_player.faixaAtual?.id != faixa.id) {
      unawaited(_player.tocarFaixa(faixa));
    } else if (!_player.tocando) {
      unawaited(_player.alternarPlayPause());
    }
  }

  String _tempo(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final faixa = widget.faixa;
    final altura = MediaQuery.sizeOf(context).height * .96;
    return ListenableBuilder(
      listenable: _player,
      builder: (context, _) {
        final tocando = _player.tocando;
        final carregando = _player.carregando;
        final erro = _player.erro;
        final pos = _player.posicao;
        final total = _player.duracao ?? Duration.zero;
        return Container(
          key: const Key('player-audio-folha'),
          height: altura,
          decoration: const BoxDecoration(
            color: Color(0xFF2E3036),
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .28),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Recolher player',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.keyboard_arrow_down, size: 30),
                  ),
                  const Spacer(),
                  Text(
                    tocando || (carregando && erro == null)
                        ? 'Reproduzindo agora'
                        : 'Pausado',
                    style: TextStyle(
                      color: faixa.cor,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .4,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                height: 250,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [faixa.cor, const Color(0xFF141416)],
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (faixa.capaUrl != null && faixa.capaUrl!.isNotEmpty)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Image.network(
                            faixa.capaUrl!,
                            fit: BoxFit.cover,
                            cacheWidth: 720,
                            errorBuilder: (_, _, _) => Icon(
                              faixa.icone,
                              size: 110,
                              color: Colors.white.withValues(alpha: .92),
                            ),
                          ),
                        ),
                      )
                    else
                      Icon(
                        faixa.icone,
                        size: 110,
                        color: Colors.white.withValues(alpha: .92),
                      ),
                    Positioned(
                      bottom: 18,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < 5; i++)
                            Container(
                              width: 4,
                              height: tocando ? 10.0 + i * 4 : 8,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                faixa.titulo,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 26,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                faixa.subtitulo,
                style: const TextStyle(color: Color(0xFF9E9E9E), height: 1.4),
              ),
              if (erro != null) ...[
                const SizedBox(height: 14),
                Text(erro, style: const TextStyle(color: Color(0xFFFF8FA3))),
              ],
              const SizedBox(height: 18),
              Slider(
                value: total.inMilliseconds == 0
                    ? 0
                    : (pos.inMilliseconds / total.inMilliseconds).clamp(0, 1),
                onChanged: total.inMilliseconds == 0
                    ? null
                    : (v) => _player.buscarPara(total * v),
                activeColor: faixa.cor,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _tempo(pos),
                    style: const TextStyle(color: Color(0xFF9E9E9E)),
                  ),
                  Text(
                    _tempo(total),
                    style: const TextStyle(color: Color(0xFF9E9E9E)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Voltar 10 segundos',
                    onPressed: () => _player.pularSegundos(-10),
                    icon: const Icon(Icons.replay_10, size: 34),
                  ),
                  const SizedBox(width: 18),
                  FilledButton(
                    key: const Key('player-audio-play'),
                    style: FilledButton.styleFrom(
                      backgroundColor: faixa.cor,
                      foregroundColor: Colors.white,
                      shape: const CircleBorder(),
                      fixedSize: const Size(78, 78),
                      minimumSize: const Size(78, 78),
                      maximumSize: const Size(78, 78),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () => _player.alternarPlayPause(),
                    child: carregando && !tocando
                        ? const SizedBox(
                            width: 34,
                            height: 34,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 3,
                            ),
                          )
                        : Icon(
                            tocando ? Icons.pause : Icons.play_arrow,
                            size: 38,
                          ),
                  ),
                  const SizedBox(width: 18),
                  IconButton(
                    tooltip: 'Avançar 10 segundos',
                    onPressed: () => _player.pularSegundos(10),
                    icon: const Icon(Icons.forward_10, size: 34),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _player.alternarVelocidade,
                    child: Text(
                      '${_player.velocidade}x',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  ChavinhaTranscricaoPlayerEstudos(
                    ligada: _transcricaoLigada,
                    cor: faixa.cor,
                    aoMudar: (v) =>
                        setState(() => _transcricaoLigada = v),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SecaoTranscricaoPlayerEstudos(
                key: ValueKey(
                  'transcricao-${faixa.id ?? faixa.url}-'
                  '${_player.faixaAtual?.id == faixa.id ? _player.faixaAtual!.transcricao.length : faixa.transcricao.length}',
                ),
                segundos: _segundos,
                cor: faixa.cor,
                // Frases vivas do player global: a transcricao
                // que chega depois do play entra na folha
                // aberta sem reabrir nem parar o audio.
                frases: _player.faixaAtual?.id == faixa.id &&
                        _player.faixaAtual!.transcricao.isNotEmpty
                    ? _player.faixaAtual!.transcricao
                    : faixa.transcricao,
                tabelas: faixa.tabelasTranscricao,
                texto: _player.faixaAtual?.id == faixa.id
                    ? _player.faixaAtual!.transcricaoTexto ??
                          faixa.transcricaoTexto
                    : faixa.transcricaoTexto,
                fonteTitulo: faixa.fonteTitulo,
                fonteTexto: faixa.fonteTexto,
                fonteDescricao: faixa.fonteDescricao,
                estudo: faixa.estudo,
                aoBuscarSegundos: (segundos) => _player.buscarPara(
                  Duration(milliseconds: (segundos * 1000).round()),
                ),
                transcricaoLigada: _transcricaoLigada,
                aoMudarTranscricao: (v) =>
                    setState(() => _transcricaoLigada = v),
              ),
              if (faixa.pergunta != null) ...[
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E3036),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF333333)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tabela Cornell',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        faixa.pergunta!,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        faixa.resposta ?? '',
                        style: const TextStyle(height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
