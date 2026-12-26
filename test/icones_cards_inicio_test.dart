// Regra 619: sem icone branco pequeno no canto dos cards do
// Inicio, ordem de Wesley em 2026-12-25. O que fica e a marca
// dagua grande apagada no canto inferior direito, mesma regua
// no Pratique e fixe, em Ferramentas e no Aprenda em audio.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sem icone branco pequeno, marca dagua grande nos cards', () {
    final explorar = File('lib/secoes_inicio.dart').readAsStringSync();
    final ferramentas =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    final inicio = File('lib/inicio.dart').readAsStringSync();

    // Pratique e fixe: marca dagua 64 no card deitado de
    // Ferramentas e 80 no card grande, alpha .15.
    expect(explorar, contains('size: deitado ? 64 : 80'));
    expect(explorar, isNot(contains('size: deitado ? 22 : 26')));
    expect(explorar, contains('Sem icone branco no canto superior esquerdo'));

    // Ferramentas, mesmo card do Pratique: marca dagua 64 no
    // celular e 80 em tela larga, sem icone branco no canto.
    expect(ferramentas, contains('? 80'));
    expect(ferramentas, contains(': 64,'));
    expect(ferramentas,
        contains('Sem icone branco no canto superior esquerdo'));

    // Aprenda em audio: marca dagua 56, sem icone branco solto.
    expect(inicio, contains('size: 56,'));
    expect(inicio, contains('sem icone'));
    expect(inicio, isNot(contains('Icon(icone, size: 16, color: Colors.white)')));
    expect(inicio, isNot(contains('size: box.maxWidth >= 172 ? 26 : 22')));
  });
}
