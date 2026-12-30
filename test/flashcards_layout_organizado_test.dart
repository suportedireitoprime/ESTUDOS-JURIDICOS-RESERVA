import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 552 flashcards poucos cliques sem alternancia', () {
    final fonte = File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    expect(fonte, isNot(contains("Key('flashcards-desafio-hoje')"))); // regra 681
    expect(fonte, isNot(contains("Key('flashcards-continuar')")));
    expect(fonte, isNot(contains("Key('flashcards-revisao-dia')")));
    expect(fonte, contains("Key('flashcards-carrossel-decks')"));
    expect(fonte, contains('DECKS POR CATEGORIA'));
    expect(fonte, contains('Código Penal'));
    expect(fonte, contains('Súmulas'));
    expect(fonte, contains('Estatutos'));
    expect(fonte, isNot(contains("titulo: 'Jurisprudência'")));
    expect(fonte, contains("titulo: 'Constituição'"));
    expect(fonte, contains("titulo: 'Leis Penais Especiais'"));
    expect(fonte, contains("titulo: 'Leis Especiais'"));
    expect(fonte, contains("titulo: 'OAB'"));
    expect(fonte, contains('Escolher código'));
    expect(fonte, contains('Buscar matéria ou lei'));
    expect(fonte, isNot(contains('_tabArea')));
    expect(fonte, isNot(contains("rotulo: 'Recentes")));
    expect(fonte, contains('_favoritosPagina'));
    expect(fonte, contains('Estudar direto em 1 toque'));
    // Maximo 2 cliques: abrir Flashcards e tocar Estudar, Continuar
    // ou Revisao do dia. Botao da materia nunca abre modal.
    expect(fonte, isNot(contains('onTap: () => _modalArea(area, aoAtualizar: aoAtualizar),\n      ),\n    );')));
  });
}
