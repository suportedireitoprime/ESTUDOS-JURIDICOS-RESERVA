import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 558 desafio hoje sem continuar sem chips', () {
    final padrao = File('lib/praticar_padrao_estudos.dart').readAsStringSync();
    final flash = File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    // Biblioteca inteira com as partes, regra 598 e 624.
    final questoes = [
      'lib/questoes_prime_pagina.dart',
      'lib/questoes_prime_pagina_apoio.dart',
      'lib/questoes_prime_pagina_tela.dart',
      'lib/questoes_prime_pagina_filtro.dart',
    ].map((p) => File(p).readAsStringSync()).join('\n');
    expect(padrao, contains('DesafioHojePraticarEstudos'));
    expect(padrao, contains('Desafio de hoje'));
    expect(padrao, contains('Fazer desafio'));
    expect(padrao, contains('Continuar desafio'));
    expect(padrao, contains('Pendente'));
    expect(padrao, contains('pts'));
    expect(flash, isNot(contains("Key('flashcards-desafio-hoje')"))); // regra 681
    expect(questoes, isNot(contains("Key('questoes-desafio-hoje')"))); // regra 681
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
