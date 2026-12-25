import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Regra 460: identidade visual unica por audiobook. Manifesto do guia
  // em docs/audiobooks-identidade-visual.json, copia do guia de producao.
  final guia = jsonDecode(
    File('docs/audiobooks-identidade-visual.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final obras = (guia['obras'] as List).cast<Map<String, dynamic>>();

  test('regra 460: 25 obras com identidade completa', () {
    expect(guia['regra'], 460);
    expect(guia['total_obras'], 25);
    expect(obras, hasLength(25));
    for (final obra in obras) {
      for (final campo in [
        'slug',
        'titulo',
        'autor',
        'paleta',
        'moldura',
        'estilo',
        'personagem',
        'epoca',
      ]) {
        expect(
          (obra[campo] as String).trim(),
          isNotEmpty,
          reason: '${obra['slug']} sem $campo',
        );
      }
      expect(obra['momentos_por_trecho'], 3, reason: '${obra['slug']}');
      expect(
        obra['regra_momentos'],
        contains('mesma cena propria'),
        reason: '${obra['slug']}',
      );
      final proibicoes = (obra['proibicoes'] as List).join(' ');
      expect(proibicoes, contains('sem misturar'), reason: '${obra['slug']}');
      expect(
        proibicoes,
        contains('sem paleta girando'),
        reason: '${obra['slug']}',
      );
      expect(
        proibicoes,
        contains('pictograma flat'),
        reason: '${obra['slug']}',
      );
    }
  });

  test('regra 460: paleta, moldura e slug unicos, sem misturar estilos', () {
    for (final campo in ['slug', 'paleta', 'moldura']) {
      final valores = obras.map((o) => o[campo] as String).toList();
      expect(
        valores.toSet(),
        hasLength(25),
        reason: '$campo repetido entre obras',
      );
    }
  });

  test('regra 460: auditoria soma 378, 44 conforme e 334 fora do padrao', () {
    var conforme = 0;
    var fora = 0;
    for (final obra in obras) {
      final auditoria = obra['auditoria'] as Map<String, dynamic>;
      conforme += auditoria['conforme_provisorio'] as int;
      fora += auditoria['fora_padrao_provisoria_refazer'] as int;
    }
    expect(conforme, 44);
    expect(fora, 334);
    expect(conforme + fora, 378);
  });

  test('regra 460 registrada no AGENTS.md', () {
    final agents = File('AGENTS.md').readAsStringSync();
    expect(agents, contains('460. Identidade visual unica por audiobook'));
    expect(agents, contains('docs/audiobooks-identidade-visual.json'));
  });
}
