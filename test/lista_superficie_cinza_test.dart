import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Regra 353 de Mason, 2026-12-21: lista e funcao em cinza mais
// claro combinando, nunca na mesma cor do fundo #181819.
void main() {
  test('superficie de lista diferencia do fundo com contraste', () {
    final tema = File('lib/tema_estudos.dart').readAsStringSync();
    expect(tema, contains('const corFundo = Color(0xFF181819);'));
    expect(tema, contains('const corCard = Color(0xFF2E3036);'));
    expect(tema, contains('const corSuperficieLista = corCard;'));
    expect(tema, contains('const corBordaLista = Color(0xFF444852);'));
    expect(tema, contains('const corFundoPraticar = corSuperficieLista;'));
    expect(tema, contains('const corBordaPraticar = corBordaLista;'));
  });

  test('nenhum token de card nasce quase na cor do fundo', () {
    final token = RegExp(
      r'const (_card\w*|corCard\w*|corSuperficie\w*) = '
      r'Color\(0xFF([0-9A-Fa-f]{6})\);',
    );
    final errados = <String>[];
    var total = 0;
    for (final entidade in Directory('lib').listSync()) {
      if (entidade is! File || !entidade.path.endsWith('.dart')) continue;
      for (final achado in token.allMatches(entidade.readAsStringSync())) {
        total++;
        if (achado.group(2)!.toUpperCase() != '2E3036') {
          errados.add('${entidade.path}: ${achado.group(0)}');
        }
      }
    }
    expect(total, greaterThanOrEqualTo(25));
    expect(errados, isEmpty, reason: 'Card fora do cinza padrao: $errados');
  });

  test('Praticar Flashcards e Simulados usam superficie clara', () {
    // Regra 598: questoes_prime_pagina quebrado em partes da
    // mesma biblioteca, a superficie mora nas partes.
    final questoes = [
      'lib/questoes_prime_pagina.dart',
      'lib/questoes_prime_pagina_apoio.dart',
      'lib/questoes_prime_pagina_tela.dart',
      'lib/questoes_prime_pagina_filtro.dart',
    ].map((p) => File(p).readAsStringSync()).join('\n');
    final flashcards =
        File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    final simulados =
        File('lib/simulados_prime_pagina.dart').readAsStringSync();
    expect(questoes, contains('tileColor: corFundoPraticar'));
    // corFundoPraticar e o alias de corSuperficieLista (conferido
    // no primeiro teste), flashcards usa o alias.
    expect(flashcards, contains('color: corFundoPraticar'));
    expect(simulados, contains('color: corSuperficieLista'));
    expect(simulados, isNot(contains('corCard.withValues(alpha: .65)')));
  });
}
