import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 583 assuntos limitados sem travar a tela', () {
    // Regra 598: pagina quebrada em partes da mesma biblioteca.
    final pagina = Directory('lib')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.contains('questoes_prime_pagina'))
        .map((f) => f.readAsStringSync())
        .join('\n');
    final sql = File(
      'docs/sql/questoes_filtro_assuntos_2026_12_24.sql',
    ).readAsStringSync();

    // Auditoria 2026-12-24: assunto principal vem de tema_central,
    // nao mais de split_part no subtema detalhado.
    expect(sql, contains('as assunto_principal'));
    expect(sql, contains('q.tema_central'));
    expect(sql, contains('limit 1000'));
    expect(sql, contains('questoes_filtro_disciplina_idx'));

    expect(pagina, contains("_mapaCounts('materias')"));
    expect(pagina, contains('opcoesBuscadas.take(200)'));
    expect(pagina, contains('filtro-questoes-assuntos-retry'));
    expect(pagina, contains('Carregando assuntos desta matéria'));
    expect(pagina, contains('questoes_filtro_contagens_cache_v3'));
    // Regra 675: so o provavel proximo passo aquece, o geral e
    // as 3 materias da frente. Aquecer 12 disparava varredura
    // disputando rede e banco com o filtro da pessoa.
    expect(pagina, contains('_areas.take(3)'));
    expect(pagina, isNot(contains('_areas.take(12)')));
    expect(pagina, contains("inFilter('disciplina', disciplinas)"));
    expect(pagina, contains('const teto = 6000'));
    expect(pagina, isNot(contains('const teto = 40000')));
  });

  test('regra 611 leis do Vade na build e banco com cache', () {
    final remoto = File('lib/conteudo_remoto.dart').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(remoto, contains('vade_mecum_artigos_v2'));
    expect(remoto, contains('.range(inicio, inicio + tamanhoPagina - 1)'));
    // Regra 611 substituiu a 583 neste ponto: textos das leis
    // voltaram para a build para abertura instantanea, banco
    // segue atualizando o cache em segundo plano.
    expect(pubspec, contains('- assets/leis/'));
  });
}
