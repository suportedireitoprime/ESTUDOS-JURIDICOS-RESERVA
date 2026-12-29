import 'dart:io';

import 'package:estudos_juridicos_flutter/pilulas.dart';
import 'package:flutter_test/flutter_test.dart';

String ler(String caminho) => File(caminho).readAsStringSync();

void main() {
  group('regra 663, flashcards por lei contados no servidor', () {
    final pagina = ler('lib/flashcards_prime_pagina.dart');
    final gateway = ler('lib/questoes_flashcards_prime_gateway.dart');
    final pilulas = ler('lib/pilulas_dados.dart');
    final sql = ler('supabase/flashcards-resumo-leis-regra663.sql');

    test('nenhum codigo nasce zero fixo nem total cortado em 1000', () {
      expect(pagina, contains("rpc('flashcards_resumo_leis')"));
      expect(pagina, isNot(contains('_totalCardsLei')));
      expect(pagina, isNot(contains(', 0, null)')));
      expect(pagina, isNot(contains('.limit(5000)')));
      expect(pagina, isNot(contains("sub: 'Sem flashcards ainda'")));
      expect(pagina, contains('CountOption.exact'));
    });

    test('codigos e leis linkados pelo slug real do banco', () {
      for (final slug in [
        'cp', 'cc', 'cpc', 'cpp', 'clt', 'ctn', 'cdc', 'ctb', 'cf',
        'adct', 'estatuto-eca', 'sumula-stf', 'estatuto-oab',
      ]) {
        expect(pagina, contains("'$slug'"), reason: slug);
      }
      expect(pagina, contains('_fracaoLei(lei.\$1)'));
      expect(pagina, contains('_verTrilhaLei'));
      expect(pagina, contains("'Direito Processual Civil'"));
      expect(pagina, isNot(contains("'Processual Civil', 0")));
    });

    test('trilhas da lei filtram lei_slug no gateway com paginacao', () {
      expect(gateway, contains('temasFlashcardsLei'));
      expect(gateway, contains("rpc('flashcards_temas_lei'"));
      expect(gateway, contains(".eq('lei_slug', leiSlug)"));
      expect(gateway, contains(".eq('lei_slug', f.leiSlug!)"));
      expect(gateway, contains('.range(inicio, inicio + 999)'));
      expect(gateway, isNot(contains('.limit(10000)')));
    });

    test('RPC segura e resumo de areas contando o banco real', () {
      expect(sql, contains('flashcards_resumo_leis'));
      expect(sql, contains('security definer'));
      expect(sql, contains("set search_path to ''"));
      expect(sql, contains('revoke all on function'));
      expect(sql, contains('pilulas_resumo_areas'));
      expect(sql, contains('flashcards_temas_lei'));
    });

    test('pilulas contam no banco e cache revalida', () {
      expect(pilulas, contains("rpc('pilulas_resumo_areas')"));
      expect(pilulas, contains('_catalogoPilulasRevalidando'));
      expect(pilulas, contains('_buscarCatalogoPilulasAreaRede'));
      expect(totalPilulasReservaCatalogo, 20451);
      expect(totalPilulasReservaPorArea.length, 43);
      expect(
        totalPilulasReservaPorArea.values.fold<int>(0, (a, b) => a + b),
        20451,
      );
    });
  });
}
