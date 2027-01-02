import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 690 busca universal sem travar e com espacos', () {
    final fonte = File('lib/busca_universal.dart').readAsStringSync();
    final sql =
        File('supabase/busca-universal-regra690.sql').readAsStringSync();
    // Destaque preserva espacos entre palavras.
    expect(fonte, contains(r"RegExp(r'\S+|\s+')"));
    expect(fonte, isNot(contains(r"split(RegExp(r'(\s+)'))")));
    // Digitar nao dispara busca a cada tecla.
    expect(fonte, contains('Duration(milliseconds: 300)'));
    expect(fonte, contains('termo.length >= 3'));
    // Totais calculados uma vez por build.
    expect(fonte, contains('_totaisCategorias()')); // regra 705, totais em uma passagem
    // Servidor: trecho so na pagina final, sem ranking caro.
    expect(sql, contains('fonte_trecho'));
    expect(sql, isNot(contains('ts_rank_cd(')));
    expect(sql, contains("if v_categoria = 'artigos' then"));
  });
}
