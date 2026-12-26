// Icones esquerdos dos cards do Inicio maiores, ordem de
// Wesley em 2026-12-23 pelo print de Licoes, Questoes e
// Flashcards: 22 no celular e 26 em tela larga ou card
// grande, mesma regua no Pratique e fixe, em Ferramentas
// e no Aprenda em audio, sem cortar no respiro do card.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('icone esquerdo 22 e 26 nos cards semelhantes do Inicio', () {
    final explorar = File('lib/secoes_inicio.dart').readAsStringSync();
    final ferramentas =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    final inicio = File('lib/inicio.dart').readAsStringSync();

    // Regra 644: card so com titulo, icone esquerdo 26 no
    // Explorar e 22 no Continuar do Inicio.
    expect(explorar, contains('Icon(icone, color: Colors.white, size: 26)'));
    expect(explorar, isNot(contains('size: deitado ? 16 : 20')));
    expect(inicio, contains('Icon(icone, color: _principal, size: 22)'));
    expect(inicio, isNot(contains('Icon(icone, size: 16, color: Colors.white)')));

    // Ferramentas regra 644: icone decorativo grande no fundo
    // do card so com titulo, 80 em tela larga e 64 no celular.
    expect(ferramentas, contains('larguraTela >= 640'));
    expect(ferramentas, contains('? 80'));
    expect(ferramentas, contains(': 64,'));
  });
}
