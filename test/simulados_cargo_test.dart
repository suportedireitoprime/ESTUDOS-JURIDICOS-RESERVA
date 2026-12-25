import 'dart:io';

import 'package:estudos_juridicos_flutter/simulados_prime_pagina.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('simulado mostra cargo na frente com titulo real do banco', () {
    final oab = {
      'titulo': '46º Exame OAB (2026)',
      'year': 2026,
      'exam': {'name': 'OAB (Exame de Ordem)'},
    };
    expect(cargoSimulado(oab), 'OAB');
    expect(tituloProvaSimulado(oab), 'OAB • 46º Exame (2026)');

    final conceitual = {
      'titulo': '01. Crimes Contra a Família',
      'year': 2026,
      'exam': {'name': 'Conceituais (Direito Penal)'},
    };
    expect(cargoSimulado(conceitual), '');
    expect(ehSimuladoReal(conceitual), isFalse);
    expect(ehSimuladoReal(oab), isTrue);
    final tjsp = {
      'titulo': 'VUNESP - 2024 - TJSP - Escrevente Técnico Judiciário',
      'year': 2024,
      'exam': {'name': 'Escrevente TJSP'},
      'fonte_tipo': 'questoes',
    };
    expect(cargoSimulado(tjsp), 'Escrevente TJSP');
    expect(ehSimuladoReal(tjsp), isTrue);
    expect(agruparSimuladosPorCargo([oab, conceitual, tjsp]).keys,
        containsAll(['OAB', 'Escrevente TJSP']));
    expect(agruparSimuladosPorCargo([oab, conceitual, tjsp]).length, 2);
    expect(buscaProvaSimulado(oab), contains('oab'));

    // Sem titulo e sem exame nao inventa cargo.
    expect(cargoSimulado({'year': 2026}), '');
    expect(tituloProvaSimulado({'year': 2026}), 'Simulado Oficial (2026)');
  });

  test('simulados sem juncao embutida que falhava no banco', () {
    final fonte = File('lib/simulados_prime_pagina.dart').readAsStringSync();
    // Regra 502: catalogo numa RPC so, sem juncao embutida.
    expect(fonte, contains("db.rpc('simulados_catalogo')"));
    expect(fonte, isNot(contains('exam:simulado_exams')));
    expect(fonte, isNot(contains('simulado_questions(count)')));
    // Regra 503: lista agrupada por cargo, busca dentro do cargo.
    expect(fonte, contains('agruparSimuladosPorCargo(_provas)'));
    expect(fonte, contains("Key('simulado-cargo-card-"));
    expect(fonte, contains("Key('simulado-cargo-busca')"));
  });
}
