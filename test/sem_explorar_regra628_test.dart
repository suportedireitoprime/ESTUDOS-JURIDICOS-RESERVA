import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 628 sem rota Explorar, secoes vivem no Inicio', () {
    expect(File('lib/explorar.dart').existsSync(), isFalse);
    expect(File('lib/secoes_inicio.dart').existsSync(), isTrue);
    final desktop = File('lib/desktop_vacatio.dart').readAsStringSync();
    final main = File('lib/main.dart').readAsStringSync();
    final todas = File('lib/tela_todas_funcoes.dart').readAsStringSync();
    final inicio = File('lib/inicio.dart').readAsStringSync();
    for (final fonte in [desktop, main, todas, inicio]) {
      expect(fonte, isNot(contains("'/explorar'")));
      expect(fonte, isNot(contains("'explorar', 'Explorar'")));
    }
    expect(main, contains('SecoesInicioVacatio('));
    expect(File('lib/secoes_inicio.dart').readAsStringSync(),
        contains('Pratique e fixe'));
  });
}
