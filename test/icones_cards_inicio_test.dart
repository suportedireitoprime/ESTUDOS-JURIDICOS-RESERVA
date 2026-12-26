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

    // Pratique e fixe compacto 22, card grande do Explorar 26.
    expect(explorar, contains('size: deitado ? 22 : 26'));
    expect(explorar, isNot(contains('size: deitado ? 16 : 20')));

    // Ferramentas, mesmo card do Pratique.
    expect(ferramentas, contains('? 26'));
    expect(ferramentas, contains(': 22)'));
    expect(ferramentas, isNot(contains('? 20\n                                                            : 16')));

    // Aprenda em audio, responsivo pela largura do card.
    expect(inicio, contains('size: box.maxWidth >= 172 ? 26 : 22'));
    expect(inicio, isNot(contains('Icon(icone, size: 16, color: Colors.white)')));
  });
}
