import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 583 assuntos limitados sem travar a tela', () {
    final pagina = File('lib/questoes_prime_pagina.dart').readAsStringSync();
    final sql = File(
      'docs/sql/questoes_filtro_assuntos_2026_12_24.sql',
    ).readAsStringSync();

    expect(sql, contains("split_part(assunto, ' > ', 1)"));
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

  test('regra 583 leis do Vade seguem no banco com cache', () {
    final remoto = File('lib/conteudo_remoto.dart').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(remoto, contains('vade_mecum_artigos_v2'));
    expect(remoto, contains('.range(inicio, inicio + tamanhoPagina - 1)'));
    expect(pubspec, isNot(contains('- assets/leis/')));
  });
}
