import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String ler(String caminho) => File(caminho).readAsStringSync();

void main() {
  group('regra 705 frente C, catalogo global sem varredura por card', () {
    test('resumos contam progresso uma vez por identidade', () {
      final fonte = ler('lib/resumos_tela.dart');
      expect(fonte, contains('_garantirContagensProgresso'));
      expect(fonte, contains('identical(_fonteContagensProgresso, fonte)'));
      expect(fonte, contains('_concluidosPorAreaCache'));
      expect(fonte, contains('_concluidosPorTemaCache'));
      expect(fonte, contains('_favoritosPorTemaCache'));
      expect(fonte, contains('_idsConcluidosCache.contains(resultado.id)'));
      expect(fonte, isNot(contains('_concluidosOnde')));
      expect(fonte, isNot(contains('_favoritosOnde')));
      expect(fonte, isNot(contains('_progressoMetodo.entries.any')));
      // Temas preguiçosos e resultados com teto inicial de 30.
      expect(fonte, contains('itemCount: filtrados.length'));
      expect(fonte, contains('resumos-busca-mostrar-mais'));
      expect(fonte, contains('_resultadosBusca.take(_limiteResultadosBusca)'));
    });

    test('atalhos de resumos buscam com espera curta', () {
      final fonte = ler('lib/resumos_atalhos.dart');
      expect(fonte, contains('Timer(const Duration(milliseconds: 200)'));
      expect(fonte, contains('onChanged: _aoBuscar'));
    });

    test('flashcards calculam a lista uma vez no build', () {
      final fonte = ler('lib/flashcards_prime_pagina.dart');
      expect(fonte, contains('final lista = _lista;'));
      expect(fonte, contains('itemCount: lista.length'));
      expect(fonte, contains('final opcao = lista[indice];'));
      expect(fonte, isNot(contains('itemCount: _lista.length')));
      expect(fonte, isNot(contains('final opcao = _lista[indice];')));
      expect(fonte, contains('_termoListaCache'));
      expect(fonte, contains('Timer(const Duration(milliseconds: 180)'));
    });

    test('mapas usam indice normalizado, espera e conjuntos', () {
      final fonte = ler('lib/mapas_mentais_prime_tela.dart');
      expect(fonte, contains('_indiceBuscaGlobal'));
      expect(fonte, contains('identical(_catalogoIndiceCache, _catalogo)'));
      expect(fonte, contains('Timer(const Duration(milliseconds: 300)'));
      expect(fonte, contains('onChanged: _aoBuscarGlobal'));
      expect(fonte, contains('_concluidosPorItem[item.key]'));
      expect(fonte, isNot(contains('_favoritos.contains(')));
      expect(fonte, contains('_favoritosSet.contains('));
      // A busca global nao normaliza item por tecla.
      final inicio = fonte.indexOf('_resultadosBuscaGlobal()');
      final trecho = fonte.substring(inicio, inicio + 700);
      expect(trecho, isNot(contains("normalizarCatalogoPrime('\${item")));
    });

    test('busca universal tem teto local e totais em uma passagem', () {
      final fonte = ler('lib/busca_universal.dart');
      expect(fonte, contains('_tetoLocaisPorCategoria = 60'));
      expect(fonte, contains('guardados >= _tetoLocaisPorCategoria'));
      expect(fonte, contains('Map<CategoriaBuscaUniversal, int> _totaisCategorias()'));
      expect(fonte, contains('final totais = _totaisCategorias();'));
      expect(fonte, isNot(contains('_totalCategoria(')));
      expect(fonte, contains('_buscaFuncoesExatasCache'));
    });

    test('dicionario busca com espera curta preservando a voz', () {
      final fonte = ler('lib/dicionario.dart');
      expect(fonte, contains('Timer(const Duration(milliseconds: 200)'));
      expect(fonte, contains('onChanged: _aoBuscar'));
      expect(fonte, contains('_timerBusca?.cancel();'));
    });

    test('questoes aquecem a imagem no mesmo tamanho da exibicao', () {
      final fonte = ler('lib/questoes_flashcards_prime_tela_questoes.dart');
      expect(fonte, contains('ResizeImage(NetworkImage(url), width: 1080)'));
      expect(fonte, contains('cacheWidth: 1080'));
      expect(
        fonte,
        isNot(contains('precacheImage(\n        NetworkImage(url),')),
      );
    });
  });
}
