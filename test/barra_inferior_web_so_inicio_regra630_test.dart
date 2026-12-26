import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 630 barra inferior web desktop so no Inicio', () {
    final main = File('lib/main.dart').readAsStringSync();
    final desktop = File('lib/desktop_vacatio.dart').readAsStringSync();
    // Pagina empurrada por cima do Inicio nao e Inicio.
    expect(main, contains('_ObservadorRotaDesktopEstudos'));
    expect(main, contains('observers: [_observadorRotaDesktop]'));
    expect(main, contains("_itemDesktop == 'inicio'"));
    expect(main, contains('!(_rotaEmpurradaDesktop ?? false)'));
    // Menu lateral continua fora do Inicio e o celular
    // mantem o rodape normal de cinco abas.
    expect(main, contains('MenuLateralDesktopVacatio('));
    expect(main, contains('bottomNavigationBar: SafeArea('));
    expect(desktop, contains('regra 630'));
  });
}
