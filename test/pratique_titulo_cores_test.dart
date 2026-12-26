import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

// Regra 560: titulo do card Pratique e fixe um pouco maior e
// responsivo, subindo um pouco, Flashcards azul e Questoes
// vermelho igual ao painel.
void main() {
  test('pratique titulo responsivo e cores', () {
    final explorar = File('lib/secoes_inicio.dart').readAsStringSync();
    final ferr = File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(explorar, contains('Color(0xFFE11D48)'));
    expect(explorar, contains('Color(0xFF0EA5E9)'));
    expect(explorar, isNot(contains('Color(0xFFFF3D9A)')));
    expect(explorar, contains('.clamp(16.0, 18.0)'));
    expect(explorar, contains('deitado ? 14 : 10'));
    expect(ferr, contains('.clamp(16.0,'));
  });
}
