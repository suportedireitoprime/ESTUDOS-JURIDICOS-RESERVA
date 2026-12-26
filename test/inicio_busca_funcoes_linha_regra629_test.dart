import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 629 busca esquerda e funcoes na mesma linha desktop', () {
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    final main = File('lib/main.dart').readAsStringSync();
    expect(design, contains('acoesLinhaDesktop'));
    expect(design, contains('compactoLinhaBusca'));
    expect(design, contains('inicio-atalho-circulo-'));
    expect(main, contains('acoesInicio(compacto: true)'));
    expect(main, contains('if (ehInicio && !desktop)'));
  });
}
