import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('simulados abre com 1 consulta, cache e cargos agrupados', () {
    final s = File('lib/simulados_prime_pagina.dart').readAsStringSync();
    expect(s, contains("db.rpc('simulados_catalogo')"));
    expect(s, contains('simulados_catalogo_cache_v2_reais'));
    expect(s, contains('agruparSimuladosPorCargo(_provas)'));
    expect(s, contains('TelaSimuladosCargo'));
    expect(s, contains('SIMULADOS POR CARGO'));
    expect(s, contains('.range(pg * 500, pg * 500 + 499)'));
    expect(s, contains('CountOption.exact')); // regra 664, contagem exata separada
    expect(s, isNot(contains(".from('simulado_exams')")));
    // Regra 505: so provas reais, sem Conceituais.
    expect(s, contains('ehSimuladoReal'));
    expect(s, contains("inFilter('origem_conteudo', ['concursos', 'policiais'])"));
    expect(s, contains("'fonte_tipo'"));
  });
}
