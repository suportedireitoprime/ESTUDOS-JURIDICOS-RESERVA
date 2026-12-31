import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 693 busca universal candidato estreito por categoria', () {
    final fonte = File('lib/busca_universal.dart').readAsStringSync();
    final sql =
        File('supabase/busca-universal-regra693.sql').readAsStringSync();
    // Tela continua com minimo de 3 letras e espera de 300ms.
    expect(fonte, contains('termo.length >= 3'));
    expect(fonte, contains('Duration(milliseconds: 300)'));
    // Timeout honesto: cliente 7s, antes dos 8s do servidor.
    expect(fonte, contains('Duration(seconds: 7)'));
    expect(fonte, isNot(contains('Duration(seconds: 8)')));
    // Servidor: limite por categoria antes de montar a pagina,
    // trecho so no join de volta, sem fonte de todas as linhas.
    expect(sql, contains('with pagina(categoria, chave_num'));
    expect(sql, contains('limit v_limite offset v_deslocamento'));
    expect(sql, isNot(contains('fonte_trecho')));
    expect(sql, isNot(contains('ts_rank_cd(')));
    // Minimo de 3 no servidor com sigla exata de lei passando.
    expect(sql, contains("length(regexp_replace(v_termo, '[^a-z0-9]'"));
    expect(sql, contains('v_lei_slugs is null'));
    // Indices concorrentes, sem travar tabela.
    expect(sql, contains('CREATE INDEX CONCURRENTLY IF NOT EXISTS'));
    expect(sql, contains('busca_mapas_casa_titulo_gin_idx'));
    expect(sql, contains('busca_dicionario_palavra_categoria_gin_idx'));
  });
}
