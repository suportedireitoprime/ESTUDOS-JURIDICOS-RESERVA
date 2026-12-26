import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('atalhos nativos Android apontam para rotas existentes', () {
    final manifesto = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final atalhos = File('android/app/src/main/res/xml/shortcuts.xml')
        .readAsStringSync();

    expect(manifesto, contains('android.app.shortcuts'));
    expect(manifesto, contains('@xml/shortcuts'));
    for (final rota in const [
      'vacatio://continuar',
      'vacatio://buscar',
      'vacatio://chat',
      'vacatio://lembretes',
    ]) {
      expect(atalhos, contains(rota));
    }
    expect('android:shortcutId='.allMatches(atalhos), hasLength(4));
  });

  test('permissoes Android regra 481 so as necessarias', () {
    final manifesto = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final declaradas = RegExp(r'uses-permission android:name="([^"]+)"')
        .allMatches(manifesto)
        .map((m) => m.group(1)!)
        .toSet();

    expect(declaradas, {
      'android.permission.INTERNET',
      'android.permission.ACCESS_NETWORK_STATE',
      'android.permission.POST_NOTIFICATIONS',
      'android.permission.VIBRATE',
      'android.permission.WAKE_LOCK',
      'android.permission.FOREGROUND_SERVICE',
      'android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK',
      'android.permission.RECEIVE_BOOT_COMPLETED',
      'android.permission.CAMERA',
      'android.permission.RECORD_AUDIO',
      'android.permission.MODIFY_AUDIO_SETTINGS',
      'android.permission.ACCESS_COARSE_LOCATION',
      'android.permission.ACCESS_FINE_LOCATION',
      // Remocao da leitura ampla implicada pelo plugin da camera.
      'android.permission.READ_EXTERNAL_STORAGE',
      // Remocoes da auditoria de 2026-12-25: escrita externa
      // antiga e biometria sem uso no codigo, trazidas pelo
      // manifesto mesclado de plugin.
      'android.permission.WRITE_EXTERNAL_STORAGE',
      'android.permission.USE_BIOMETRIC',
      'android.permission.USE_FINGERPRINT',
    });
    for (final removida in const [
      'READ_EXTERNAL_STORAGE',
      'WRITE_EXTERNAL_STORAGE',
    ]) {
      expect(
        manifesto,
        contains(
          'android.permission.$removida"\n'
          '        tools:node="remove"',
        ),
        reason: removida,
      );
    }
    expect(
      manifesto,
      contains(
        'android.permission.READ_EXTERNAL_STORAGE"\n'
        '        tools:node="remove"',
      ),
    );
    expect(
      manifesto,
      contains('android:foregroundServiceType="mediaPlayback"'),
    );

    // Sem uso no aplicativo, nao declara: fotos e arquivos pelo
    // seletor do sistema, lembrete inexato, localizacao so com a
    // tela aberta, sem Bluetooth, biometria nem tela cheia.
    for (final proibida in const [
      'READ_MEDIA_IMAGES',
      'READ_MEDIA_VIDEO',
      'READ_MEDIA_AUDIO',
      'MANAGE_EXTERNAL_STORAGE',
      'ACCESS_BACKGROUND_LOCATION',
      'FOREGROUND_SERVICE_CAMERA',
      'FOREGROUND_SERVICE_MICROPHONE',
      'FOREGROUND_SERVICE_LOCATION',
      'SCHEDULE_EXACT_ALARM',
      'USE_EXACT_ALARM',
      'USE_FULL_SCREEN_INTENT',
      'BLUETOOTH_CONNECT',
      'BLUETOOTH_SCAN',
      'QUERY_ALL_PACKAGES',
      'REQUEST_INSTALL_PACKAGES',
      'SYSTEM_ALERT_WINDOW',
    ]) {
      expect(manifesto, isNot(contains(proibida)), reason: proibida);
    }

    // Manifesto mesclado conferido, nao so o principal: o
    // plugin de localizacao traz servico em primeiro plano de
    // localizacao e o da camera traz camera.any obrigatoria.
    // Os dois saem ou viram nao obrigatorios aqui, senao a
    // Play pede declaracao de servico de localizacao e
    // esconde o aplicativo de aparelho sem camera.
    expect(manifesto, contains('GeolocatorLocationService'));
    expect(
      manifesto,
      contains('com.baseflow.geolocator.GeolocatorLocationService"\n'
          '            tools:node="remove"'),
    );
    expect(
      manifesto,
      contains('android.hardware.camera.any" android:required="false"'),
    );
    expect(manifesto, isNot(contains('foregroundServiceType="location"')));

    // iOS nao pede permissao de notificacao ao inicializar o
    // plugin: padrao do DarwinInitializationSettings pede
    // alerta, selo e som na abertura, fora de contexto.
    for (final arquivo in const [
      'lib/conta_servicos.dart',
      'lib/google_servicos_base.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      expect(fonte, contains('requestAlertPermission: false'),
          reason: arquivo);
      expect(fonte, contains('requestBadgePermission: false'),
          reason: arquivo);
      expect(fonte, contains('requestSoundPermission: false'),
          reason: arquivo);
      expect(fonte, isNot(contains('DarwinInitializationSettings()')),
          reason: arquivo);
    }

    final voz = File('lib/voz_vacatio.dart').readAsStringSync();
    expect(voz, contains('SpeechToText.androidNoBluetooth'));

    final lembretes = File('lib/conta_servicos.dart').readAsStringSync();
    expect(
      'AndroidScheduleMode.inexactAllowWhileIdle'.allMatches(lembretes),
      hasLength(3),
    );
    expect(lembretes, isNot(contains('AndroidScheduleMode.exact')));

    final lugares = File('lib/google_lugares.dart').readAsStringSync();
    expect(lugares, contains('Geolocator.requestPermission()'));
  });

  test('mecanismos Android regra 486 predictive back R8 Impeller', () {
    final manifesto = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    // Predictive back oficial do Flutter: manifesto ligado,
    // PopScope no codigo e nenhum WillPopScope.
    expect(manifesto, contains('android:enableOnBackInvokedCallback="true"'));
    // Impeller e o padrao e nunca desligado; HCPP ligado para
    // platform view em aparelho compativel.
    expect(manifesto, isNot(contains('EnableImpeller')));
    expect(manifesto, contains('io.flutter.embedding.android.EnableHcpp'));
    // Sem opt-out de edge-to-edge, proibido no Android 16.
    expect(manifesto, isNot(contains('windowOptOutEdgeToEdgeEnforcement')));

    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('isMinifyEnabled = true'));
    expect(gradle, contains('isShrinkResources = true'));
    expect(gradle, contains('proguard-android-optimize.txt'));

    var willPop = 0;
    var deferred = 0;
    for (final arquivo in Directory('lib').listSync().whereType<File>()) {
      if (!arquivo.path.endsWith('.dart')) continue;
      final texto = arquivo.readAsStringSync();
      willPop += 'WillPopScope'.allMatches(texto).length;
      deferred += 'deferred as'.allMatches(texto).length;
    }
    expect(willPop, 0);
    // Deferred so cresce, nunca volta para a abertura.
    expect(deferred, greaterThanOrEqualTo(74));
  });

  test('notificacoes Android regra 539 canais progresso e FCM', () {
    final manifesto = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    // Canal padrao, icone e cor do push com o aplicativo fechado.
    expect(manifesto,
        contains('com.google.firebase.messaging.default_notification_channel_id'));
    expect(manifesto, contains('android:value="estudos_juridicos_push"'));
    expect(manifesto,
        contains('com.google.firebase.messaging.default_notification_icon'));
    expect(manifesto,
        contains('com.google.firebase.messaging.default_notification_color'));
    final cores =
        File('android/app/src/main/res/values/colors.xml').readAsStringSync();
    expect(cores, contains('name="notificacao_estudos"'));

    final servicos = File('lib/conta_servicos.dart').readAsStringSync();
    // Canais criados na abertura, sem pedir permissao.
    for (final canal in const [
      'estudos_juridicos_push',
      'boletins_estudos',
      'noticias_estudos',
      'suporte_estudos',
      'lembrete_estudo',
      'downloads_offline',
    ]) {
      expect(servicos, contains("'$canal'"), reason: canal);
    }
    expect(servicos, contains('createNotificationChannel'));
    // Barra de progresso real, fixa, sem som a cada pedaco,
    // com botao Cancelar.
    expect(servicos, contains('showProgress: true'));
    expect(servicos, contains('onlyAlertOnce: true'));
    expect(servicos, contains('ongoing: true'));
    expect(servicos, contains("'cancelar_download'"));

    final offline = File('lib/offline_downloads.dart').readAsStringSync();
    expect(offline, contains('mostrarProgressoDownload'));
    expect(offline, contains('concluirDownload'));
    expect(offline, contains('void cancelarDownload(String id)'));
    expect(offline, contains('Download cancelado.'));

    final google = File('lib/google_servicos_base.dart').readAsStringSync();
    expect(google, contains("'boletins_estudos'"));
    expect(google, contains('tratarRespostaNotificacao'));
    // Toque no push fechado e aberto continua no deep link.
    final deep = File('lib/deep_links.dart').readAsStringSync();
    expect(deep, contains('onMessageOpenedApp'));
    expect(deep, contains('getInitialMessage'));
  });
}
