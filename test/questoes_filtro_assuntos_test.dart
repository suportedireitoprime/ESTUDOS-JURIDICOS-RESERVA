import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 583 assuntos limitados sem travar a tela', () {
    // Regra 598: biblioteca quebrada em parts, ler todas.
    final pagina = [
      'lib/questoes_prime_pagina.dart',
      'lib/questoes_prime_pagina_apoio.dart',
      'lib/questoes_prime_pagina_tela.dart',
      'lib/questoes_prime_pagina_filtro.dart',
    ].map((f) => File(f).readAsStringSync()).join('\n');
    final sql = File(
      'docs/sql/questoes_filtro_assuntos_2026_12_24.sql',
    ).readAsStringSync();

    // Auditoria 2026-12-24: assunto principal e tema_central,
    // nao mais split_part do subtema detalhado.
    expect(sql, contains('assunto_principal'));
    expect(sql, contains('q.tema_central'));
    expect(sql, contains('limit 1000'));
    expect(sql, contains('questoes_filtro_disciplina_idx'));

    expect(pagina, contains("_mapaCounts('materias')"));
    expect(pagina, contains('opcoesBuscadas.take(200)'));
    expect(pagina, contains('filtro-questoes-assuntos-retry'));
    expect(pagina, contains('Carregando assuntos desta matéria'));
    expect(pagina, contains('questoes_filtro_contagens_cache_v3'));
    expect(pagina, contains('_areas.take(12)'));
    expect(pagina, contains("inFilter('disciplina', disciplinas)"));
    expect(pagina, contains('const teto = 6000'));
    expect(pagina, isNot(contains('const teto = 40000')));
  });

  test('regra 583 leis do Vade no banco com cache e texto na build 611', () {
    final remoto = File('lib/conteudo_remoto.dart').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(remoto, contains('vade_mecum_artigos_v2'));
    expect(remoto, contains('.range(inicio, inicio + tamanhoPagina - 1)'));
    // Regra 611, ordem de Wesley em 2026-12-24: textos das
    // 138 leis dentro da build para abrir na hora.
    expect(pubspec, contains('- assets/leis/'));
  });
}
