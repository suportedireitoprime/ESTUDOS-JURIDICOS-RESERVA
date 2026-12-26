import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 643 foco proprio e enum no fim', () {
    final pilulas = File('lib/pilulas_tela.dart').readAsStringSync();
    expect(pilulas, contains('_buscaFocoSemPainel'));
    expect(pilulas, contains('focusNode: _buscaFocoSemPainel'));
    final audioaulas = File('lib/audioaulas.dart').readAsStringSync();
    expect(audioaulas, contains('focusNode: _buscaFocoPesquisar'));
    final onboarding = File('lib/onboarding.dart').readAsStringSync();
    final enumPortao = onboarding.substring(
      onboarding.indexOf('enum _EstadoPortao'),
      onboarding.indexOf('}', onboarding.indexOf('enum _EstadoPortao')),
    );
    expect(enumPortao.trimRight().endsWith('testeAcabou'), isTrue);
  });
}
