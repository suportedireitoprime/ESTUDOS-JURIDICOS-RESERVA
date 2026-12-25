// Trava regra 566: decks por categoria sem Jurisprudencia nas
// tres telas, Sumulas ja sao a jurisprudencia. Constituicao so
// a de 1988, Leis Penais Especiais, Leis Especiais e OAB entram
// com contagem real do banco conferida em 2026-12-23.
import 'dart:io';

import 'package:estudos_juridicos_flutter/licoes_estrutura.dart';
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
  test('categoria das trilhas de Licoes regra 566', () {
    TrilhaLicoes t(String slug, String nome, [String tipo = 'lei']) =>
        TrilhaLicoes(slug: slug, nome: nome, tipo: tipo, total: 10);
    expect(categoriaTrilhaLicoes(t('lei:cf', 'Constituição Federal')),
        'constituicao');
    expect(
        categoriaTrilhaLicoes(
            t('lei:constituicao-1824', 'CF 1824')),
        'leis');
    expect(categoriaTrilhaLicoes(t('lei:cp', 'Código Penal')), 'codigos');
    expect(categoriaTrilhaLicoes(t('lei:lei-drogas', 'Drogas')),
        'penais-especiais');
    expect(
        categoriaTrilhaLicoes(
            t('lei:estatuto-desarmamento', 'Desarmamento')),
        'penais-especiais');
    expect(categoriaTrilhaLicoes(t('lei:estatuto-eca', 'ECA')),
        'estatutos');
    expect(categoriaTrilhaLicoes(t('lei:lei-lgpd', 'LGPD')),
        'leis-especiais');
    expect(categoriaTrilhaLicoes(t('lei:estatuto-oab', 'EOAB')), 'oab');
    expect(
        categoriaTrilhaLicoes(t('sumula:STF', 'Súmulas STF', 'sumula')),
        'sumulas');
  });

  test('tres telas sem deck Jurisprudencia e com categorias novas', () {
    const titulos = [
      'Constituição',
      'Códigos',
      'Estatutos',
      'Súmulas',
      'Leis Penais Especiais',
      'Leis Especiais',
      'OAB',
    ];
    for (final arquivo in [
      'lib/flashcards_prime_pagina.dart',
      'lib/questoes_prime_pagina.dart',
      'lib/licoes_estrutura.dart',
    ]) {
      final fonte = _lerBiblioteca(arquivo);
      for (final titulo in titulos) {
        expect(fonte, contains(titulo), reason: '$arquivo sem $titulo');
      }
      expect(fonte, isNot(contains("titulo: 'Jurisprudência'")),
          reason: arquivo);
      expect(fonte, isNot(contains("_deckQuestoes('Jurisprudência'")),
          reason: arquivo);
      expect(fonte, isNot(contains('deck-jurisprudencia')),
          reason: arquivo);
    }
  });
}
