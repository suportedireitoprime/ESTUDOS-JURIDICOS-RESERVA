import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 685 praticar artigo sem esqueleto eterno', () {
    final gateway =
        File('lib/questoes_flashcards_prime_gateway.dart').readAsStringSync();
    final praticar = File('lib/praticar_artigo.dart').readAsStringSync();
    // lei_nome nao existe em questoes nem flashcards_cards no banco real:
    // select com ela derrubava a consulta exata e caia na varredura ampla.
    expect(gateway.contains('lei_nome'), isFalse);
    expect(gateway.contains('limiteTotal: 1000'), isTrue);
    expect(gateway.contains('timeout(const Duration(seconds: 20))'), isTrue);
    expect(praticar.contains('timeout(const Duration(seconds: 25))'), isTrue);
    expect(praticar.contains('Tentar de novo'), isTrue);
  });
}
