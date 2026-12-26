import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Feynman piloto regra 645, alternancia materias lei seca sumulas', () {
    final tela = File('lib/resumos_tela.dart').readAsStringSync();
    expect(tela, contains('resumos-feynman-categoria'));
    expect(tela, contains("('materias', 'Matérias')"));
    expect(tela, contains("('lei-seca', 'Lei Seca')"));
    expect(tela, contains("('sumulas', 'Súmulas')"));
    expect(tela, contains('_listaLeiSecaFeynman'));
    expect(tela, contains('_listaSumulasFeynman'));
    // So o Feynman muda, piloto ate Wesley aprovar.
    expect(tela, contains("metodoCanonicoResumo(widget.metodoInicial) == 'feynman'"));
    // Regra 646: Explorar Catalogo so fora do Feynman, com o
    // respiro junto no mesmo bloco, nunca solto na tela dele.
    final bloco = tela.substring(
        tela.indexOf('_secaoAreasCarrosselResumos(),'),
        tela.indexOf('_secaoConceituaisCodigoPenal()'));
    expect(bloco, contains('if (!_ehFeynman) ...['));
    expect(bloco.indexOf('if (!_ehFeynman)'),
        lessThan(bloco.indexOf('ExplorarCatalogoVacatio(')));
    // Card so com titulo, sem subtitulo na linha do piloto.
    final trecho = tela.substring(
        tela.indexOf('Widget _linhaTituloResumo'),
        tela.indexOf('Widget _listaLeiSecaFeynman'));
    expect(trecho, isNot(contains('subtitulo')));
  });
}
