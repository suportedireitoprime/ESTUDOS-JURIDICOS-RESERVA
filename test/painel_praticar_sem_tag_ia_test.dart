import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 559 painel praticar sem tag hora e sem citar IA', () {
    final questoes = File('lib/questoes_prime_pagina.dart').readAsStringSync();
    final flash = File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    final simulados = File('lib/simulados_prime_pagina.dart').readAsStringSync();
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    for (final fonte in [questoes, flash, simulados]) {
      expect(fonte, isNot(contains('HORA DE PRATICAR')));
      expect(fonte, isNot(contains('fixe com a IA')));
    }
    expect(questoes, contains('Resolva, entenda o erro e fixe o conteúdo.'));
    expect(flash, contains('Revise, compreenda e fixe no seu ritmo.'));
    expect(simulados, contains('Resolva no tempo real da prova e revise cada erro.'));
    expect(licoes, contains('Todas as leis e súmulas em lições'));
  });
}
