import 'dart:io';

import 'package:flutter_test/flutter_test.dart';


// Regra 598: gigante quebrado em arquivos parte da mesma
// biblioteca. O teste le a biblioteca inteira, arquivo
// principal mais as partes declaradas nele, na ordem.
String _lerBiblioteca(String caminho) {
  final principal = File(caminho).readAsStringSync();
  final pasta = caminho.substring(0, caminho.lastIndexOf('/'));
  final partes = RegExp(r"^part '([^']+)';", multiLine: true)
      .allMatches(principal)
      .map((m) => File('$pasta/${m.group(1)}').readAsStringSync());
  return [principal, ...partes].join('\n');
}

void main() {
  test('Questoes decks de leis antes das materias regra 553', () {
    final pagina = _lerBiblioteca('lib/questoes_prime_pagina.dart');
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
    expect(pagina, contains("Key('questoes-desafio-hoje')"));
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
