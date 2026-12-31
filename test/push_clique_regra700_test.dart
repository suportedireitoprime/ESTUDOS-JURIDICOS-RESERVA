import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 700 clique no push abre a tela exata', () {
    final manifesto =
        File('android/app/src/main/AndroidManifest.xml')
            .readAsStringSync();
    expect(manifesto.contains('FLUTTER_NOTIFICATION_CLICK'), isTrue);

    for (final funcao in [
      'push-boletins',
      'push-cronograma',
      'send-push',
      'trial-avisos',
    ]) {
      final arquivo = File('supabase/functions/$funcao/index.ts');
      if (!arquivo.existsSync()) continue;
      final texto = arquivo.readAsStringSync();
      expect(texto.contains('click_action: "FLUTTER_NOTIFICATION_CLICK"'),
          isTrue,
          reason: funcao);
      expect(texto.contains('deep_link:'), isTrue, reason: funcao);
    }

    final conta = File('lib/conta_servicos.dart').readAsStringSync();
    expect(conta.contains('getNotificationAppLaunchDetails'), isTrue);
    expect(conta.contains('didNotificationLaunchApp'), isTrue);
    expect(conta.contains('registrarAoTocarCaminho'), isTrue);
    expect(conta.contains('_caminhoPendente'), isTrue);

    final deep = File('lib/deep_links.dart').readAsStringSync();
    expect(deep.contains('onMessageOpenedApp'), isTrue);
    expect(deep.contains('getInitialMessage'), isTrue);
    expect(deep.contains('await InicializacaoEstudos.pronta;'), isTrue);
  });
}
