import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Questoes decks de leis antes das materias regra 553', () {
    // Regra 598: pagina quebrada em partes da mesma biblioteca.
    final pagina = Directory('lib')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.contains('questoes_prime_pagina'))
        .map((f) => f.readAsStringSync())
        .join('\n');
    expect(pagina, contains("Key('questoes-carrossel-decks')"));
    expect(pagina, contains("'DECKS POR CATEGORIA'"));
    expect(pagina, contains("'Códigos'"));
    expect(pagina, contains("'Estatutos'"));
    expect(pagina, contains("'Súmulas'"));
    expect(pagina, isNot(contains("_deckQuestoes('Jurisprudência'")));
    expect(pagina, contains("'Constituição'"));
    expect(pagina, contains("'Leis Penais Especiais'"));
    expect(pagina, contains("'Leis Especiais'"));
    expect(pagina, contains("'OAB'"));
    expect(pagina, contains('DeckCategoriaPraticarEstudos'));
    expect(pagina, isNot(contains("Key('questoes-desafio-hoje')"))); // regra 681
    expect(pagina, isNot(contains("Key('questoes-continuar')")));
    expect(pagina, isNot(contains("Key('questoes-revisao-erros')")));
    expect(pagina, contains("'MATÉRIAS ("));
    // Sem alternancia abaixo da busca, busca e lista direto.
    expect(pagina, isNot(contains('questoes-grupo-')));
    expect(pagina, isNot(contains('_grupoAreas')));
    // Carrossel antes da lista de materias.
    expect(
      pagina.indexOf('questoes-carrossel-decks'),
      lessThan(pagina.indexOf("'MATÉRIAS (")),
    );
    // Botao da materia pratica direto, card abre trilhas ou filtro.
    expect(pagina, contains('Botao da lista pratica direto em 1 toque'));
  });
}
