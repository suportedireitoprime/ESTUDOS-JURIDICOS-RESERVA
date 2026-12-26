// Regra 619, ordem de Wesley em 2026-12-25 pelo print do
// Inicio: sem icone branco no canto superior esquerdo dos
// cards, para nao poluir, e Resumos na mesma linha no
// desktop largo, celular continua 2 por linha.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cards do Inicio sem icone branco no canto regra 619', () {
    for (final arquivo in [
      'lib/secoes_inicio.dart',
      'lib/inicio.dart',
      'lib/ferramentas_carrossel.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      expect(fonte, contains('Sem icone branco no canto superior esquerdo'),
          reason: arquivo);
      expect(fonte, isNot(contains('Icone esquerdo maior')),
          reason: arquivo);
    }
  });

  test('Resumos mesma linha no desktop regra 619', () {
    final inicio = File('lib/inicio.dart').readAsStringSync();
    expect(inicio, contains('os 6 Resumos na mesma linha'));
    expect(inicio, contains('MediaQuery.sizeOf(context).width >= 1024'));
    expect(inicio, contains('final porLinha = desktop ? metodos.length : 2;'));
  });
}
