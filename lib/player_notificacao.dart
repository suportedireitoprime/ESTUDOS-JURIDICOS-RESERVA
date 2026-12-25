// Notificacao de midia do sistema, igual a do Spotify.
//
// Quem toca continua sendo o player global unico do aplicativo.
// Este arquivo so apresenta esse player para o sistema: barra de
// notificacao e tela de bloqueio no Android, central de controle
// no iOS e sessao de midia na web, com capa, titulo, subtitulo,
// progresso e botoes de anterior, play ou pause, proxima e parar.
// Sair do aplicativo nao para o audio: o servico em primeiro plano
// do Android segura a reproducao e a notificacao mostra o que
// esta tocando. Tocar na notificacao volta para o aplicativo.
//
// O pacote e o audio_service direto, e nao a ponte
// just_audio_background, porque aquela ponte so aceita um
// AudioPlayer no aplicativo inteiro e aqui existem players locais
// de tutorial, boletim, professor e efeitos. Ligado so no player
// global, o servico nao briga com nenhum deles.
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'capa_notificacao.dart';
import 'conta_servicos.dart' show LembreteService;
import 'plataforma.dart' show ehAndroid;
import 'player_global.dart';
import 'registro_erros.dart';

/// Capa reserva de faixa sem capa propria: a logo do aplicativo,
/// para a notificacao nunca nascer sem imagem.
const capaPadraoNotificacao = 'assets/images/logo-estudos-juridicos.webp';

Future<void>? _inicializacaoNotificacao;
bool _permissaoNotificacaoPedida = false;

/// Liga a notificacao de midia na abertura do aplicativo, antes
/// da primeira tela, como a documentacao do audio_service pede:
/// AudioService.init aguardado antes do runApp. Se o servico nao
/// subir, o aplicativo segue tocando dentro dele e o erro fica
/// registrado, sem segurar a abertura.
///
/// Correcao de 2026-12-23, print de Wesley no Galaxy: audio
/// tocando e nenhuma notificacao ao sair do aplicativo. Causa:
/// a inicializacao era disparada sem await na abertura e o play
/// tambem nao aguardava o servico, entao o anuncio de tocando
/// podia sair antes de o tratador existir no sistema e o
/// servico em primeiro plano nunca era ligado, sem erro visivel
/// porque a falha era registrada so em debug. Alem disso a
/// permissao de notificacao do Android 13 nunca era pedida no
/// caminho do audio. Agora a abertura aguarda a inicializacao,
/// todo play aguarda o servico pelo gancho garantirNotificacaoMidia
/// e o primeiro play pede a permissao uma vez, no gesto da
/// pessoa e com o aplicativo em primeiro plano. Negar nao trava
/// o audio: notificacao de sessao de midia e isenta da
/// permissao, o pedido e o cinto de seguranca para a gaveta do
/// Galaxy mostrar o controle.
Future<void> iniciarNotificacaoPlayerGlobal({bool aoTocar = false}) async {
  PlayerGlobalVacatio.garantirNotificacaoMidia =
      () => iniciarNotificacaoPlayerGlobal(aoTocar: true);
  // Uma inicializacao so, compartilhada por quem chamar. Se ela
  // falhar, o futuro e limpo para a proxima abertura ou o
  // proximo play tentar de novo: antes, a marca de iniciado era
  // gravada antes do servico subir e uma falha ou demora na
  // abertura deixava a sessao inteira sem notificacao.
  final inicializacao =
      _inicializacaoNotificacao ??= _iniciarNotificacaoAgora().catchError((
        Object erro,
        StackTrace stack,
      ) {
        _inicializacaoNotificacao = null;
        registrarErroEstudos(erro, stack, 'player-notificacao');
      });
  if (aoTocar && ehAndroid && !_permissaoNotificacaoPedida) {
    _permissaoNotificacaoPedida = true;
    // Pedido em paralelo, nunca aguardado no caminho do play:
    // aguardar o dialogo segurava o primeiro play ate o teto
    // de 5 segundos do player quando a pessoa demorava para
    // responder, engasgada de entrada achada na auditoria de
    // 2026-12-23. O pedido continua no gesto do primeiro
    // play e negar nao trava o audio, sessao de midia e
    // isenta da permissao.
    unawaited(
      LembreteService.pedirPermissao()
          .timeout(const Duration(seconds: 30))
          .catchError((Object erro, StackTrace stack) {
            registrarErroEstudos(
              erro,
              stack,
              'player-notificacao-permissao',
            );
            return false;
          }),
    );
  }
  return inicializacao;
}

Future<void> _iniciarNotificacaoAgora() async {
  // Sessao de fala, nao de musica: audioaula, audiobook e lei
  // seca pausam para ligacao e outro aplicativo em vez de
  // abaixar o volume, e no iOS a categoria playback mantem o
  // audio com a tela bloqueada. Configurada aqui, depois dos
  // outros plugins de audio, como a documentacao pede.
  final sessao = await AudioSession.instance;
  await sessao.configure(const AudioSessionConfiguration.speech());
  await AudioService.init(
    builder: () =>
        TratadorNotificacaoPlayerGlobal(PlayerGlobalVacatio.instancia),
    config: const AudioServiceConfig(
        androidNotificationChannelId: 'br.com.estudosjuridicos.channel.audio',
        androidNotificationChannelName: 'Áudio do Estudos Jurídicos',
        androidNotificationChannelDescription:
            'Mostra o que está tocando e os controles do áudio.',
        // A notificacao fica enquanto houver faixa, tocando ou
        // pausada, igual a do Spotify. Parar no botao de parar ou
        // no X do miniplayer encerra e some com ela. Com o
        // servico em primeiro plano ativo, o Android forca a
        // notificacao a ser continua: ongoing true junto de
        // stopForeground false e proibido pelo audio_service e
        // nem compilava como const, derrubando o preview.
        androidNotificationOngoing: false,
        // Pausar mantem servico e notificacao vivos: no
        // Android 12 ou maior, religar servico em primeiro
        // plano com o aplicativo em segundo plano e proibido
        // e o play da tela de bloqueio morreria. A
        // documentacao do audio_service manda desligar esta
        // opcao para nao precisar religar.
        androidStopForegroundOnPause: false,
        androidShowNotificationBadge: false,
        // Icone monocromatico proprio, regra 586: a documentacao
        // do audio_service pede icone branco sobre transparente,
        // o ic_launcher colorido pode nascer apagado na barra do
        // Galaxy. Clique na notificacao abre o aplicativo e os
        // saltos da tela de bloqueio sao os mesmos 15 segundos
        // dos botoes da folha.
        androidNotificationIcon: 'drawable/ic_notificacao_audio',
        androidNotificationClickStartsActivity: true,
        fastForwardInterval: Duration(seconds: 15),
        rewindInterval: Duration(seconds: 15),
      ),
  );
}

/// Item de midia que o sistema mostra para uma faixa do player.
/// Funcao pura para a trava conferir capa, titulo e subtitulo sem
/// plataforma. Capa remota manda; capa local entra pelo arquivo
/// ja copiado; sem nenhuma, fica a logo ja resolvida.
MediaItem itemMidiaDaFaixa(
  FaixaPlayerGlobal faixa, {
  Uri? capaLocal,
  Uri? capaPadrao,
  Duration? duracao,
}) {
  final capaBruta = faixa.capaUrl?.trim() ?? '';
  final capaRemota = capaBruta.startsWith('http') ? capaBruta : '';
  return MediaItem(
    id: faixa.id,
    title: faixa.titulo,
    artist: faixa.subtitulo,
    album: 'Estudos Jurídicos',
    duration: duracao,
    artUri: capaRemota.isNotEmpty
        ? Uri.tryParse(capaRemota)
        : (capaLocal ?? capaPadrao),
    playable: true,
    displayTitle: faixa.titulo,
    displaySubtitle: faixa.subtitulo,
  );
}

/// Ponte entre o player global e os controles do sistema. Os
/// botoes da notificacao chamam os mesmos metodos da tela, e cada
/// mudanca do player e anunciada de volta para a notificacao.
class TratadorNotificacaoPlayerGlobal extends BaseAudioHandler {
  TratadorNotificacaoPlayerGlobal(this._player) {
    _player.addListener(_aoMudarPlayer);
    _anunciar(force: true);
  }

  final PlayerGlobalVacatio _player;

  String? _assinaturaFaixa;
  int? _assinaturaFila;
  String? _assinaturaEstado;
  String? _faixaAnunciada;
  bool? _ultimoTocandoAnunciado;
  final _capasLocais = <String, Uri>{};
  // Capa que falhou nao tenta de novo a cada aviso de posicao:
  // uma tentativa por asset nesta sessao, senao arquivo
  // faltando virava leitura de asset repetida sem parar.
  final _capasTentadas = <String>{};
  bool _capaPadraoTentada = false;
  Uri? _capaPadraoResolvida;

  void _aoMudarPlayer() {
    // Virada para tocando ou pausado sempre anuncia, sem passar
    // pela assinatura: e esse anuncio que liga o servico em
    // primeiro plano e faz a notificacao nascer no Android.
    final virada = _ultimoTocandoAnunciado != _player.tocando;
    _anunciar(force: virada);
  }

  /// Anuncia faixa, fila e estado. A posicao muda a cada instante
  /// e nao entra na assinatura: o sistema projeta o progresso a
  /// partir da posicao anunciada, da velocidade e do tocando, e
  /// so precisa de anuncio novo quando algo de verdade muda, como
  /// pausar, buscar, trocar de faixa ou mudar a velocidade.
  void _anunciar({bool force = false}) {
    final faixa = _player.faixaAtual;
    if (faixa == null) {
      if (!force && _faixaAnunciada == null) return;
      _faixaAnunciada = null;
      _assinaturaFaixa = null;
      _assinaturaFila = null;
      _assinaturaEstado = null;
      _ultimoTocandoAnunciado = null;
      mediaItem.add(null);
      queue.add(const []);
      playbackState.add(
        PlaybackState(
          controls: const [],
          systemActions: const {},
          processingState: AudioProcessingState.idle,
          playing: false,
          updatePosition: Duration.zero,
          speed: _player.velocidade,
        ),
      );
      return;
    }

    // Capa embutida pode vir no capaAsset ou no capaUrl, quando a
    // capa do livro e asset do pacote em vez de endereco remoto.
    final assetCapa =
        faixa.capaAsset ??
        ((faixa.capaUrl ?? '').startsWith('assets/') ? faixa.capaUrl : null);
    final capaLocal = assetCapa == null ? null : _capasLocais[assetCapa];
    if (assetCapa != null &&
        capaLocal == null &&
        _capasTentadas.add(assetCapa)) {
      unawaited(_resolverCapa(assetCapa));
    }
    if (_capaPadraoResolvida == null && !kIsWeb && !_capaPadraoTentada) {
      _capaPadraoTentada = true;
      unawaited(_resolverCapaPadrao());
    }

    // Faixa e fila so sao reanunciadas quando mudam de verdade,
    // para a capa nao recarregar a cada anuncio de progresso.
    // A virada tocando ou pausado forca so o estado: antes o
    // force remontava e reenviava a fila inteira, centenas de
    // itens, a cada play e pausa, pesando a notificacao.
    final assinaturaFaixa = [
      faixa.id,
      faixa.titulo,
      faixa.subtitulo,
      faixa.capaUrl ?? '',
      faixa.capaAsset ?? '',
      _player.duracao?.inMilliseconds ?? -1,
      capaLocal?.toString() ?? '',
      _capaPadraoResolvida?.toString() ?? '',
    ].join('|');
    final fila = _player.fila;
    final assinaturaFila = Object.hashAll([
      _player.duracao?.inMilliseconds ?? -1,
      _capaPadraoResolvida?.toString() ?? '',
      for (final indice in _player.ordemReproducao) ...[
        fila[indice].id,
        fila[indice].titulo,
        fila[indice].subtitulo,
        fila[indice].capaUrl ?? '',
        fila[indice].capaAsset ?? '',
        fila[indice].capaAsset == null
            ? ''
            : (_capasLocais[fila[indice].capaAsset]?.toString() ?? ''),
      ],
    ]);
    final assinaturaEstado = [
      faixa.id,
      _player.tocando,
      _player.carregando,
      _player.erro ?? '',
      _player.velocidade,
      _player.posicaoNaOrdem,
      _player.temProxima,
      _player.temAnterior,
      // Buscar na tela muda a posicao sem mudar o resto: o salto
      // entra arredondado de 5 em 5 segundos para a notificacao
      // acompanhar a busca sem anunciar a cada instante.
      (_player.posicao.inSeconds ~/ 5),
    ].join('|');
    final faixaMudou = assinaturaFaixa != _assinaturaFaixa;
    final filaMudou = assinaturaFila != _assinaturaFila;
    final estadoMudou = force || assinaturaEstado != _assinaturaEstado;
    if (!faixaMudou && !filaMudou && !estadoMudou) return;
    _assinaturaFaixa = assinaturaFaixa;
    _assinaturaFila = assinaturaFila;
    _assinaturaEstado = assinaturaEstado;
    _faixaAnunciada = faixa.id;

    if (faixaMudou) {
      mediaItem.add(
        itemMidiaDaFaixa(
          faixa,
          capaLocal: capaLocal,
          capaPadrao: _capaPadraoResolvida,
          duracao: _player.duracao,
        ),
      );
    }
    if (filaMudou) {
      queue.add([
        for (final indice in _player.ordemReproducao)
          itemMidiaDaFaixa(
            _player.fila[indice],
            capaLocal: _player.fila[indice].capaAsset == null
                ? null
                : _capasLocais[_player.fila[indice].capaAsset],
            capaPadrao: _capaPadraoResolvida,
            duracao: indice == _player.indiceAtual ? _player.duracao : null,
          ),
      ]);
    }
    if (!estadoMudou) return;
    _ultimoTocandoAnunciado = _player.tocando;
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (_player.tocando) MediaControl.pause else MediaControl.play,
          MediaControl.stop,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.play,
          MediaAction.pause,
          MediaAction.playPause,
          MediaAction.stop,
          MediaAction.skipToPrevious,
          MediaAction.skipToNext,
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.fastForward,
          MediaAction.rewind,
          MediaAction.skipToQueueItem,
          // Velocidade na notificacao e na tela de bloqueio,
          // regra 586: sem setSpeed o sistema mostra a
          // velocidade mas nao deixa trocar fora do aplicativo.
          MediaAction.setSpeed,
        },
        // No compacto aparecem anterior, play ou pause e proxima,
        // igual ao Spotify. Parar fica na notificacao expandida.
        androidCompactActionIndices: const [0, 1, 3],
        processingState: _player.erro != null
            ? AudioProcessingState.error
            : _player.carregando
            ? AudioProcessingState.buffering
            : AudioProcessingState.ready,
        playing: _player.tocando,
        updatePosition: _player.posicao,
        bufferedPosition: _player.posicao,
        speed: _player.velocidade,
        queueIndex: _player.posicaoNaOrdem,
      ),
    );
  }

  Future<void> _resolverCapa(String asset) async {
    final arquivo = await arquivoDeCapaNotificacao(asset);
    if (arquivo == null || _capasLocais.containsKey(asset)) return;
    _capasLocais[asset] = arquivo;
    _assinaturaFaixa = null;
    _assinaturaFila = null;
    _anunciar();
  }

  Future<void> _resolverCapaPadrao() async {
    final arquivo = await arquivoDeCapaNotificacao(capaPadraoNotificacao);
    if (arquivo == null || _capaPadraoResolvida != null) return;
    _capaPadraoResolvida = arquivo;
    _assinaturaFaixa = null;
    _assinaturaFila = null;
    _anunciar();
  }

  @override
  Future<void> play() async {
    if (!_player.temFaixa || _player.tocando) return;
    await _player.alternarPlayPause();
  }

  @override
  Future<void> pause() async {
    if (!_player.tocando && !_player.carregando) return;
    await _player.alternarPlayPause();
  }

  @override
  Future<void> stop() async {
    await _player.fechar();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.buscarPara(position);

  @override
  Future<void> fastForward() => _player.pularSegundos(15);

  @override
  Future<void> rewind() => _player.pularSegundos(-15);

  @override
  Future<void> skipToNext() => _player.proxima();

  @override
  Future<void> skipToPrevious() => _player.anterior();

  @override
  Future<void> skipToQueueItem(int index) async {
    final ordem = _player.ordemReproducao;
    if (index < 0 || index >= ordem.length) return;
    await _player.irParaIndice(ordem[index]);
  }

  @override
  Future<void> setSpeed(double speed) => _player.definirVelocidade(speed);

  /// Fechar o aplicativo na lista de recentes com o audio pausado
  /// encerra o servico e some com a notificacao. Tocando, o audio
  /// continua e a notificacao fica, igual ao Spotify.
  @override
  Future<void> onTaskRemoved() async {
    if (!_player.tocando) {
      await stop();
    }
  }

  @override
  Future<void> onNotificationDeleted() => stop();
}
