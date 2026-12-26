// Trava regra 651: erro do preview de Wesley em 2026-12-25
// as 23h35, _abrirLicaoPorChave nao definido nas linhas 1763,
// 1779 e 1795 de lib/licoes_estrutura.dart. A folha de etapas
// excluida na regra 650 levou o metodo junto e deixou 4
// chamadas, Continuar desafio, Favoritos, Recentes e Em Alta,
// e o irmao _abrirArtigoAtlas do Atlas regra 588 tambem sem
// definicao. Os dois voltam abrindo pela chave real do
// catalogo, itemPorChave, mesmo _abrirLicao da lista.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 651 metodos restaurados e chamadas ligadas', () {
    final fonte = File('lib/licoes_estrutura.dart').readAsStringSync();
    // Definicoes de verdade, nao so chamadas.
    expect(fonte, contains('Future<void> _abrirLicaoPorChave(String chave)'));
    expect(fonte, contains('Future<void> _abrirArtigoAtlas()'));
    // As 4 chamadas que quebravam o preview.
    expect(fonte, contains('_abrirLicaoPorChave(pendente.chave)'));
    expect(fonte, contains('_abrirLicaoPorChave(p.chave)'));
    expect(fonte, contains('_abrirLicaoPorChave(item.chave)'));
    expect(fonte, contains('unawaited(_abrirArtigoAtlas())'));
    // Abre pela chave real do catalogo, sem toque morto.
    expect(fonte, contains('_servico.itemPorChave(chave)'));
    expect(fonte, contains('await _abrirLicao(licao)'));
    expect(fonte, contains("Key('licoes-chave-sem-licao')"));
    expect(fonte, contains('_avisoAtlas ='));
    expect(fonte, contains("'lei:\$slug:\$artigo'"));
    expect(fonte, contains("'lei:cf:\$artigo'"));
  });
}
