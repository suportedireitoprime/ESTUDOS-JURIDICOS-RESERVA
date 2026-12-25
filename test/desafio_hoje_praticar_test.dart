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

  test('regra 558 desafio hoje sem continuar sem chips', () {
    final padrao = _lerComPartes('lib/praticar_padrao_estudos.dart');
    final flash = _lerComPartes('lib/flashcards_prime_pagina.dart');
    final questoes = _lerComPartes('lib/questoes_prime_pagina.dart');
    expect(padrao, contains('DesafioHojePraticarEstudos'));
    expect(padrao, contains('Desafio de hoje'));
    expect(padrao, contains('Fazer desafio'));
    expect(padrao, contains('Continuar desafio'));
    expect(padrao, contains('Pendente'));
    expect(padrao, contains('pts'));
    expect(flash, contains("Key('flashcards-desafio-hoje')"));
    expect(questoes, contains("Key('questoes-desafio-hoje')"));
    expect(flash, isNot(contains("titulo: 'Continuar'")));
    expect(questoes, isNot(contains("titulo: 'Continuar'")));
    expect(flash, isNot(contains('flashcards-modo-')));
    expect(questoes, isNot(contains('questoes-modo-')));
    expect(flash, contains("Key('flashcards-filtro-avancado')"));
    // Atalhos de revisao preservados abaixo do desafio.
    expect(flash, contains('_revisaoPagina'));
    expect(questoes, contains('_revisaoPagina'));
  });
}
