import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('auditoria 2 sair desregistra o token deste aparelho', () {
    final conta = File('lib/conta_servicos.dart').readAsStringSync();
    expect(conta.contains('desregistrarAoSair'), isTrue);
    expect(conta.contains("from('device_tokens')"), isTrue);
    expect(conta.contains('.delete()'), isTrue);
    expect(conta.contains('push_token_atual'), isTrue);
    for (final caminho in ['lib/login.dart', 'lib/tela_menu_lateral.dart']) {
      final texto = File(caminho).readAsStringSync();
      final desregistra = texto.indexOf('PushService.desregistrarAoSair()');
      final sai = texto.indexOf('auth.signOut()');
      expect(desregistra, greaterThanOrEqualTo(0), reason: caminho);
      expect(sai, greaterThan(desregistra), reason: caminho);
    }
  });
}
