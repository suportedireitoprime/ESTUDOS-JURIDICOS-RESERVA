import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 647, pilulas importa a busca da lista sem painel', () {
    final pilulas = File('lib/pilulas.dart').readAsStringSync();
    final tela = File('lib/pilulas_tela.dart').readAsStringSync();
    // A tela usa o componente, a biblioteca importa o simbolo.
    expect(tela, contains('BuscaListaAudioEstudos('));
    expect(pilulas, contains('BuscaListaAudioEstudos,'));
  });

  test('regra 647, resumos temas com foco proprio', () {
    final tela = File('lib/resumos_tela.dart').readAsStringSync();
    expect(tela, contains('_focoBuscaTemas'));
    expect(tela, contains('focusNode: _focoBuscaTemas'));
    expect(tela, contains('_focoBuscaTemasCache?.dispose()'));
  });
}
