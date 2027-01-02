import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('categorias Materias Lei Seca Sumulas, regra 645 na 707', () {
    final tela = File('lib/resumos_tela.dart').readAsStringSync();
    // Regra 707: a alternancia do piloto Feynman virou a pilula
    // de categoria das migalhas, igual nos 6 metodos.
    expect(tela, contains('resumos-migalha-categoria'));
    expect(tela, contains("('materias', 'Matérias')"));
    expect(tela, contains("('lei-seca', 'Lei Seca')"));
    expect(tela, contains("('sumulas', 'Súmulas')"));
    expect(tela, contains('_listaLeiSecaMetodo'));
    expect(tela, contains('_listaSumulasMetodo'));
    expect(tela, isNot(contains('_alternanciaFeynman')));
    expect(tela, isNot(contains('_categoriaFeynman')));
    // Explorar Catalogo depois da lista, para todos os metodos.
    final bloco = tela.substring(
        tela.indexOf('_atalhosMetodo(),'),
        tela.indexOf('_secaoConceituaisCodigoPenal()'));
    expect(bloco, contains('ExplorarCatalogoVacatio('));
    // Card so com titulo, sem subtitulo na linha da categoria.
    final trecho = tela.substring(
        tela.indexOf('Widget _linhaTituloResumo'),
        tela.indexOf('Widget _listaLeiSecaMetodo'));
    expect(trecho, isNot(contains('subtitulo')));
  });
}
