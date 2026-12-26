import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

// Regra 560: titulo do card Pratique e fixe um pouco maior e
// responsivo, subindo um pouco. Cores pela regra 606, mais
// nova: paleta escura com contraste para o titulo branco,
// Questoes vermelho escuro e Flashcards azul escuro, no
// lugar do vermelho e do azul vivos da regra 560.
void main() {
  test('pratique titulo responsivo e cores', () {
    final explorar = File('lib/secoes_inicio.dart').readAsStringSync();
    final ferr = File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(explorar, contains('Color(0xFF9F1239)'));
    expect(explorar, contains('Color(0xFF1E40AF)'));
    expect(explorar, isNot(contains('Color(0xFFFF3D9A)')));
    expect(explorar, contains('.clamp(16.0, 18.0)'));
    expect(explorar, contains('deitado ? 14 : 10'));
    expect(ferr, contains('.clamp(16.0,'));
  });
}
