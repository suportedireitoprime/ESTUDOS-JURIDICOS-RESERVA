// Trava da regra 642, ordem de Wesley em 2026-12-25 as
// 21:54: lista de artigos da lei instantanea ao entrar e
// card de metas por etapas com Ver todas e descricao curta.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('previa, cache de memoria e pre-carregamento', () {
    final tela = File('lib/pilulas_tela.dart').readAsStringSync();
    expect(tela, contains('_cacheArtigosLei'));
    expect(tela, contains('_previaArtigosLei'));
    // Regra 673: pre-carregar todas as leis travava o toque.
    expect(tela, isNot(contains('_preCarregarArtigosPilulas')));
    expect(tela, contains('_carregandoArtigos = area != null && previa.isEmpty'));
  });

  test('card de metas por etapas sem descricao longa', () {
    final tela = File('lib/pilulas_tela.dart').readAsStringSync();
    expect(tela, contains('_CardMetasEtapasPilulas'));
    expect(tela, contains("'Suas metas'"));
    expect(tela, contains("'Ver todas'"));
    expect(tela, contains("'Meta \$atual de \${metas.length}"));
    expect(tela, isNot(contains("rotuloMetas: 'Ver metas'")));
  });
}
