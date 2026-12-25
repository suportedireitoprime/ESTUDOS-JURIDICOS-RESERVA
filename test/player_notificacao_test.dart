import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/player_global.dart';
import 'package:estudos_juridicos_flutter/player_notificacao.dart';

class _MotorFalso extends MotorAudioVacatio {
  final _posicao = StreamController<Duration>.broadcast();
  final _duracao = StreamController<Duration?>.broadcast();
  final _tocando = StreamController<bool>.broadcast();
  final _carregando = StreamController<bool>.broadcast();
  final _terminou = StreamController<void>.broadcast();
  final carregadas = <String>[];
  var tocarSemEvento = false;
  var pausas = 0;
  var paradas = 0;
  Duration? busca;

  @override
  Stream<Duration> get posicao => _posicao.stream;
  @override
  Stream<Duration?> get duracao => _duracao.stream;
  @override
  Stream<bool> get tocando => _tocando.stream;
  @override
  Stream<bool> get carregando => _carregando.stream;
  @override
  Stream<void> get terminou => _terminou.stream;

  void fontePronta() => _carregando.add(false);

  @override
  Future<void> carregar(
    String url, {
    Duration posicaoInicial = Duration.zero,
  }) async {
    carregadas.add(url);
    _duracao.add(const Duration(minutes: 4, seconds: 38));
  }

  @override
  Future<void> tocar() async {
    if (!tocarSemEvento) _tocando.add(true);
  }

  @override
  Future<void> pausar() async {
    pausas++;
    _tocando.add(false);
  }

  @override
  Future<void> buscar(Duration destino) async {
    busca = destino;
    _posicao.add(destino);
  }

  @override
  Future<void> definirVelocidade(double velocidade) async {}
  @override
  Future<void> parar() async {
    paradas++;
    _tocando.add(false);
  }

  @override
  Future<void> dispose() async {}
}

FaixaPlayerGlobal _faixa(String id, {String? capaUrl, String? capaAsset}) =>
    FaixaPlayerGlobal(
      id: id,
      titulo: 'Dos Delitos e das Penas',
      subtitulo: 'Audiobook · Apresentação da Obra',
      url: 'https://exemplo.invalid/$id.mp3',
      capaUrl: capaUrl,
      capaAsset: capaAsset,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('item de midia leva capa remota, titulo e subtitulo', () {
    final item = itemMidiaDaFaixa(
      _faixa('audiobook:delitos', capaUrl: 'https://exemplo.invalid/capa.jpg'),
      duracao: const Duration(hours: 4, minutes: 38),
    );
    expect(item.title, 'Dos Delitos e das Penas');
    expect(item.artist, 'Audiobook · Apresentação da Obra');
    expect(item.artUri.toString(), 'https://exemplo.invalid/capa.jpg');
    expect(item.duration, const Duration(hours: 4, minutes: 38));
  });

  test('capa embutida nao vira endereco remoto e cai na logo', () {
    final logo = Uri.file('/tmp/logo.webp');
    final item = itemMidiaDaFaixa(
      _faixa('livro:1', capaUrl: 'assets/capas/livro.webp'),
      capaPadrao: logo,
    );
    expect(item.artUri, logo);
    final comArquivo = itemMidiaDaFaixa(
      _faixa('livro:1', capaAsset: 'assets/capas/livro.webp'),
      capaLocal: Uri.file('/tmp/livro.webp'),
      capaPadrao: logo,
    );
    expect(comArquivo.artUri, Uri.file('/tmp/livro.webp'));
  });

  test('controles da notificacao mandam no player global', () async {
    final motor = _MotorFalso();
    final player = PlayerGlobalVacatio(motor: motor);
    final tratador = TratadorNotificacaoPlayerGlobal(player);
    await player.tocarFila([_faixa('a'), _faixa('b')]);
    await Future<void>.delayed(Duration.zero);

    expect(tratador.mediaItem.value?.id, 'a');
    expect(tratador.queue.value.map((i) => i.id), ['a', 'b']);
    expect(tratador.playbackState.value.playing, isTrue);
    expect(tratador.playbackState.value.controls, contains(MediaControl.pause));
    expect(tratador.playbackState.value.androidCompactActionIndices, [0, 1, 3]);

    await tratador.pause();
    expect(motor.pausas, 1);
    await tratador.play();
    await tratador.seek(const Duration(seconds: 42));
    expect(motor.busca, const Duration(seconds: 42));
    await tratador.skipToNext();
    expect(player.faixaAtual?.id, 'b');
    expect(tratador.mediaItem.value?.id, 'b');
    await tratador.skipToPrevious();
    expect(player.faixaAtual?.id, 'a');
    await tratador.stop();
    expect(motor.paradas, 1);
    expect(player.temFaixa, isFalse);
    expect(tratador.mediaItem.value, isNull);
    player.dispose();
  });

  test('play e pausa nao remontam a fila da notificacao', () async {
    final motor = _MotorFalso();
    final player = PlayerGlobalVacatio(motor: motor);
    final tratador = TratadorNotificacaoPlayerGlobal(player);
    var anunciosFila = 0;
    final escuta = tratador.queue.listen((_) => anunciosFila++);
    await player.tocarFila([_faixa('a'), _faixa('b'), _faixa('c')]);
    await Future<void>.delayed(Duration.zero);
    final depoisDeTocar = anunciosFila;
    expect(depoisDeTocar, greaterThan(0));
    await tratador.pause();
    await tratador.play();
    await Future<void>.delayed(Duration.zero);
    // Virada tocando ou pausado anuncia so o estado, que e o
    // que liga o servico em primeiro plano. Fila igual nao
    // remonta nem reenvia centenas de itens ao sistema.
    expect(anunciosFila, depoisDeTocar);
    expect(tratador.playbackState.value.playing, isTrue);
    await escuta.cancel();
    player.dispose();
  });

  test('trocar de capitulo apaga spinner sem novo evento tocando', () async {
    final motor = _MotorFalso();
    final player = PlayerGlobalVacatio(motor: motor);
    await player.tocarFila([_faixa('capitulo-1'), _faixa('capitulo-2')]);
    await Future<void>.delayed(Duration.zero);
    expect(player.carregando, isFalse);

    // Reproduz o Galaxy: capitulo novo andando, mas o motor nao
    // emite tocando true de novo porque ja estava tocando.
    motor.tocarSemEvento = true;
    await player.proxima();
    await Future<void>.delayed(Duration.zero);
    expect(player.faixaAtual?.id, 'capitulo-2');
    expect(player.carregando, isTrue);
    motor.fontePronta();
    await Future<void>.delayed(Duration.zero);
    expect(player.carregando, isFalse);
    player.dispose();
  });

  test('configuracao do servico de midia esta completa', () {
    final manifesto = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifesto, contains('FOREGROUND_SERVICE_MEDIA_PLAYBACK'));
    expect(manifesto, contains('android.permission.WAKE_LOCK'));
    expect(manifesto, contains('com.ryanheise.audioservice.AudioService'));
    expect(
      manifesto,
      contains('android:foregroundServiceType="mediaPlayback"'),
    );
    expect(
      manifesto,
      contains('com.ryanheise.audioservice.MediaButtonReceiver'),
    );

    final atividade = Directory('android/app/src/main/kotlin')
        .listSync(recursive: true)
        .whereType<File>()
        .firstWhere((f) => f.path.endsWith('MainActivity.kt'))
        .readAsStringSync();
    expect(atividade, contains('AudioServiceActivity'));

    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('UIBackgroundModes'));
    expect(plist, contains('<string>audio</string>'));

    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('audio_service:'));

    final notificacao = File('lib/player_notificacao.dart')
        .readAsStringSync();
    // Servico continuo, ordem de Wesley em 2026-12-23: pausar
    // nao solta o servico nem some com a notificacao.
    expect(notificacao, contains('androidNotificationOngoing: false'));
    // Combinacao proibida pelo audio_service: ongoing true com
    // stopForegroundOnPause false nem compila como const.
    expect(notificacao, isNot(contains('androidNotificationOngoing: true')));
    expect(notificacao, contains('androidStopForegroundOnPause: false'));
    expect(notificacao, contains('AudioSessionConfiguration.speech()'));
    expect(notificacao, isNot(contains('_notificacaoIniciada = true')));

    final main = File('lib/main.dart').readAsStringSync();
    // Documentacao do audio_service: init aguardado antes do
    // runApp. Sem await nenhuma notificacao aparecia no Galaxy
    // ao sair do aplicativo, correcao de 2026-12-23.
    expect(main, contains('await iniciarNotificacaoPlayerGlobal()'));
    expect(main, isNot(contains('unawaited(iniciarNotificacaoPlayerGlobal')));
    expect(main, isNot(contains('main-audio')));
    expect(
      main.indexOf('iniciarNotificacaoPlayerGlobal()'),
      lessThan(main.indexOf('runApp(const VacatioApp())')),
    );

    // Todo play aguarda o servico subir e o primeiro play pede
    // a permissao de notificacao do Android 13 uma vez.
    final player = File('lib/player_global.dart').readAsStringSync();
    expect(player, contains('_garantirNotificacaoAntesDoPlay'));
    expect(player, isNot(contains('unawaited(garantir())')));
    expect(notificacao, contains('pedirPermissao'));
    expect(notificacao, contains('_permissaoNotificacaoPedida'));
    expect(notificacao, contains('_ultimoTocandoAnunciado'));
    // Permissao do primeiro play em paralelo: aguardar o
    // dialogo segurava o play ate o teto de 5 segundos.
    expect(notificacao, contains('unawaited(\n      LembreteService.pedirPermissao()'));
    expect(
      notificacao,
      isNot(contains('await LembreteService.pedirPermissao()')),
    );
    // Fila da notificacao so reanuncia quando muda, capa que
    // falhou tenta uma vez por sessao e nome da copia leva o
    // caminho resumido, sem colisao entre pastas.
    expect(notificacao, contains('_assinaturaFila'));
    expect(notificacao, contains('_capasTentadas'));
    final capa = File('lib/capa_notificacao_io.dart').readAsStringSync();
    expect(capa, contains('0x811c9dc5'));
    expect(capa, contains('_cacheCapasNotificacao.remove(asset)'));

    // Regra 586: icone monocromatico proprio protegido do corte
    // de recursos, clique abre o aplicativo, saltos de 15
    // segundos e velocidade trocavel na tela de bloqueio.
    expect(
      notificacao,
      contains("androidNotificationIcon: 'drawable/ic_notificacao_audio'"),
    );
    expect(notificacao, contains('androidNotificationClickStartsActivity: true'));
    expect(notificacao, contains('MediaAction.setSpeed'));
    expect(
      File(
        'android/app/src/main/res/drawable/ic_notificacao_audio.xml',
      ).existsSync(),
      isTrue,
    );
    final keep = File('android/app/src/main/res/raw/keep.xml')
        .readAsStringSync();
    expect(keep, contains('@drawable/ic_notificacao_audio'));
    expect(keep, contains('@drawable/audio_service_*'));
  });

  test('ocultacao do miniplayer por token libera so o dono', () {
    final player = PlayerGlobalVacatio(motor: _MotorFalso());
    final tokenAudiobook = player.ocultarMiniplayerGlobal();
    final tokenPilulas = player.ocultarMiniplayerGlobal();
    expect(player.miniplayerGlobalOculto, isTrue);
    // Liberar duas vezes o mesmo token nao libera o da outra
    // tela, e sair do audiobook mostra o flutuante de novo.
    player.mostrarMiniplayerGlobal(tokenAudiobook);
    player.mostrarMiniplayerGlobal(tokenAudiobook);
    expect(player.miniplayerGlobalOculto, isTrue);
    player.mostrarMiniplayerGlobal(tokenPilulas);
    expect(player.miniplayerGlobalOculto, isFalse);
    player.dispose();
  });

  test('folha do player registra uma vez so, regra 586', () {
    final global = File('lib/player_global.dart').readAsStringSync();
    final audio = File('lib/player_audio.dart').readAsStringSync();
    // Um registro na abertura e um fechamento no finally de
    // cada folha, sem duplicar no initState e no dispose.
    expect('tocador.registrarFolhaPlayerAberta()'.allMatches(global).length, 1);
    expect(
      'tocador.registrarFolhaPlayerFechada()'.allMatches(global).length,
      1,
    );
    expect('tocador.registrarFolhaPlayerAberta()'.allMatches(audio).length, 1);
    expect('tocador.registrarFolhaPlayerFechada()'.allMatches(audio).length, 1);
  });
}
