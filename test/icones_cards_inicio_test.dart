// Cards do Inicio sem icone branco no canto, ordem de
// Wesley em 2026-12-25, regra 619, revogando o icone
// esquerdo de 22 e 26 de 2026-12-23: Pratique e fixe,
// Aprenda em audio e Ferramentas sem o icone branco
// pequeno no canto superior esquerdo, para nao poluir.
// Ilustracao principal, marca dagua transparente, titulo,
// subtitulo, seta, cor e animacao continuam.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sem icone branco no canto nos cards do Inicio regra 619', () {
    final explorar = File('lib/explorar.dart').readAsStringSync();
    final ferramentas =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    final inicio = File('lib/inicio.dart').readAsStringSync();

    for (final fonte in [explorar, ferramentas, inicio]) {
      expect(fonte, contains('Sem icone branco no canto superior esquerdo'));
      expect(fonte, isNot(contains('Icone esquerdo maior')));
    }

    // Pratique e fixe e card grande do Explorar sem o icone
    // esquerdo de 22 e 26 da regra revogada. A marca dagua
    // transparente continua, ela nao e o icone do canto.
    expect(explorar, isNot(contains('size: deitado ? 22 : 26')));

    // Ferramentas, mesmo card do Pratique, sem o icone
    // pequeno animado no canto.
    expect(ferramentas, isNot(contains('Icone pequeno tambem se')));
    expect(ferramentas, isNot(contains('tamanho: larguraTela')));

    // Aprenda em audio sem o icone branco responsivo do canto.
    expect(inicio, isNot(contains('size: box.maxWidth >= 172 ? 26 : 22')));
    expect(
        inicio, isNot(contains('Icon(icone, size: 16, color: Colors.white)')));
  });
}
