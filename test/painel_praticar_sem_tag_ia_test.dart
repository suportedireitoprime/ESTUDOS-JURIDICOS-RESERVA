import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
// Regra 598: arquivo gigante quebrado em partes da mesma
// biblioteca. A trava le a biblioteca inteira, cabecalho mais
// partes, nunca so o arquivo principal.
String _lerComPartes(String caminho) {
  final fonte = File(caminho).readAsStringSync();
  final buffer = StringBuffer(fonte);
  for (final parte
      in RegExp(r"^part '([^']+)';", multiLine: true).allMatches(fonte)) {
    buffer.writeln(
      File('${File(caminho).parent.path}/${parte.group(1)}')
          .readAsStringSync(),
    );
  }
  return buffer.toString();
}

  test('regra 559 painel praticar sem tag hora e sem citar IA', () {
    final questoes = _lerComPartes('lib/questoes_prime_pagina.dart');
    final flash = _lerComPartes('lib/flashcards_prime_pagina.dart');
    final simulados = _lerComPartes('lib/simulados_prime_pagina.dart');
    final licoes = _lerComPartes('lib/licoes_estrutura.dart');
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
