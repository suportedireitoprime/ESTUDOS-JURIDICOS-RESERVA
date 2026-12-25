import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 551 chat sem pedir audioaula, prontos preservados', () {
    final chat = File('lib/chat_juridico.dart').readAsStringSync();
    expect(chat, isNot(contains('BarraPedirAudioaulaChat')));
    expect(chat, isNot(contains('abrirPedirAudioaulaChat')));
    expect(chat, isNot(contains('audioaula_pedido_chat')));
    expect(File('lib/audioaula_pedido_chat.dart').existsSync(), isFalse);
    expect(File('lib/audioaulas.dart').existsSync(), isTrue);
  });
}
