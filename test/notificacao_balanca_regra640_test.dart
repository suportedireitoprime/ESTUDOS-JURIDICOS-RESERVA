import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 640 notificacao vermelha com balanca branca', () {
    final drawable = File(
      'android/app/src/main/res/drawable/ic_notificacao_balanca.xml',
    ).readAsStringSync();
    expect(drawable, contains('#FFFFFF'));
    final manifesto = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifesto, contains('@drawable/ic_notificacao_balanca'));
    final cores = File(
      'android/app/src/main/res/values/colors.xml',
    ).readAsStringSync();
    expect(cores, contains('#DC2626'));
    for (final caminho in [
      'lib/conta_servicos.dart',
      'lib/google_servicos_base.dart',
      'supabase/functions/push-boletins/index.ts',
      'supabase/functions/send-push/index.ts',
      'supabase/functions/trial-avisos/index.ts',
    ]) {
      expect(File(caminho).readAsStringSync(),
          contains('ic_notificacao_balanca'), reason: caminho);
    }
  });
}
