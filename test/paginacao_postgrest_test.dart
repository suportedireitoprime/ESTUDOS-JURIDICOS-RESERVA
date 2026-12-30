import 'dart:io';

import 'package:estudos_juridicos_flutter/paginacao_postgrest.dart';
import 'package:flutter_test/flutter_test.dart';

String ler(String caminho) => File(caminho).readAsStringSync();

void main() {
  group('regra 664, paginacao completa do PostgREST', () {
    test('range em loop passa do teto de 1000 sem repetir nem sumir',
        () async {
      final fonte = List.generate(2500, (i) => {'id': i});
      final pedidos = <(int, int)>[];
      final linhas = await paginarPostgrest((inicio, fim) async {
        pedidos.add((inicio, fim));
        return fonte.sublist(inicio, fim + 1 > fonte.length ? fonte.length : fim + 1);
      });
      expect(linhas.length, 2500);
      expect(linhas.first['id'], 0);
      expect(linhas.last['id'], 2499);
      expect(pedidos, [(0, 999), (1000, 1999), (2000, 2999)]);
    });

    test('limite assumido para no teto da tela', () async {
      final fonte = List.generate(500, (i) => {'id': i});
      final linhas = await paginarPostgrest(
        (inicio, fim) async => fonte.sublist(
            inicio, fim + 1 > fonte.length ? fonte.length : fim + 1),
        limiteTotal: 150,
      );
      expect(linhas.length, 150);
    });

    test('nenhum ponto provado volta a limit cortado em 1000', () {
      const arquivos = [
        'lib/videoaulas.dart',
        'lib/biblioteca.dart',
        'lib/biblioteca_modelo.dart',
        'lib/lei_seca_conta.dart',
        'lib/praticar.dart',
        'lib/estudos_dados.dart',
        'lib/artigo_grifo_pronto_cp.dart',
        'lib/resumos_dados.dart',
        'lib/flashcards_prime_pagina.dart',
        'lib/questoes_flashcards_prime_gateway.dart',
        'lib/estatisticas_pessoa.dart',
        'lib/metricas_supabase.dart',
        'lib/simulados_prime_pagina.dart',
        'lib/meu_espaco.dart',
        'lib/pessoal.dart',
        'lib/radar_dados.dart',
        'lib/blog.dart',
        'lib/filmes_juridicos.dart',
        'lib/boletins.dart',
      ];
      for (final arquivo in arquivos) {
        final fonte = ler(arquivo);
        for (final teto in [1000, 2000, 3000, 5000, 10000]) {
          expect(fonte, isNot(contains('.limit($teto)')),
              reason: '$arquivo voltou a limit($teto)');
        }
        // Biblioteca pagina pelo modelo, sem consulta direta.
        // Estatisticas, regra 675: nao baixa o historico inteiro
        // para contar no aparelho. Anda pelas chaves distintas
        // com limit(1) e count exato por chave, sem corte em
        // 1000 e sem lista cortada em silencio.
        if (arquivo == 'lib/estatisticas_pessoa.dart') {
          expect(fonte, contains(".gt('feature_key', ultima)"),
              reason: 'estatisticas anda pelas chaves distintas');
          expect(fonte, contains('.limit(1)'));
          expect(fonte, contains('.count(CountOption.exact)'),
              reason: 'total por funcao vem de count exato');
        } else if (arquivo != 'lib/biblioteca.dart') {
          expect(fonte, contains('paginarPostgrest'),
              reason: '$arquivo sem paginacao completa');
        }
      }
    });

    test('total de simulados por count exact e cache de obras alinhado', () {
      expect(ler('lib/simulados_prime_pagina.dart'),
          contains('.count(CountOption.exact)'));
      expect(ler('lib/pessoal.dart'), contains('tematica_obras_cache_v3'));
      expect(ler('lib/pessoal.dart'),
          isNot(contains('tematica_obras_cache_v1')));
      expect(ler('lib/biblioteca_modelo.dart'),
          contains('biblioteca_colecao_cache_v4_'));
    });
  });
}
