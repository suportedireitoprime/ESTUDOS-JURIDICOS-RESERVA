import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/artigo_estudo_conteudo.dart';
import 'package:estudos_juridicos_flutter/conteudo_remoto.dart';
import 'package:estudos_juridicos_flutter/pilulas.dart';
import 'package:estudos_juridicos_flutter/resumos_contagem_estudos.dart';
import 'package:estudos_juridicos_flutter/sumulas_audio.dart';

void main() {
  test('audioaulas_resumo_leis le total, audioaula e narracao', () {
    final mapa = resumoAudioLeisDeLinhas([
      {
        'lei_slug': 'cp',
        'total_numerados': 429,
        'com_audioaula': 429,
        'com_narracao': 429,
      },
      {
        'lei_slug': 'lei-lep',
        'total': 204,
        'com_audioaula': 0,
        'com_narracao': 120,
      },
      {'lei_slug': '', 'total': 10},
    ]);
    expect(mapa.length, 2);
    // Soma nunca passa do total numerado.
    expect(mapa['cp']!.comAudio, 429);
    expect(mapa['lei-lep']!.comAudio, 120);
    expect(totalAudioaulasReservaEstudos, 14038);
    expect(totalArtigosComAudioReservaEstudos, 20676);
  });

  test('sumulas_resumo_tribunais soma vinculantes e denominador', () {
    final resumo = resumoSumulasDeLinhas([
      {'tribunal': 'STF', 'tipo': 'vinculante', 'total': 58, 'com_audio': 58},
      {
        'tribunal': 'STF',
        'tipo': 'proposta_vinculante',
        'total': 6,
        'com_audio': 2,
      },
      {'tribunal': 'STJ', 'tipo': 'sumula', 'total': 676, 'com_audio': 300},
    ]);
    final soma = somarResumoSumulas(
      resumo,
      tribunal: 'STF',
      tipos: const ['vinculante', 'proposta_vinculante'],
    )!;
    expect(soma.total, 64);
    expect(soma.comAudio, 60);
    expect(
      somarResumoSumulas(resumo, tribunal: 'STM', tipos: const ['sumula']),
      isNull,
    );
    final categorias = categoriasSumulasComResumo(resumo);
    final stj = categorias.firstWhere((c) => c.id == 'stj');
    expect(stj.quantidade, 676);
    expect(stj.comAudio, 300);
    // Progresso conclui sobre quem tem audio, nao sobre o total.
    expect(stj.denominadorProgresso, 300);
    // Sem linha na RPC, reserva datada fica.
    expect(categorias.firstWhere((c) => c.id == 'stm').quantidade, 18);
  });

  test('pilulas_lei_area_resumo liga lei fora da reserva', () {
    final resumo = resumoPilulasLeiAreaDeLinhas([
      {'lei_id': 'lei-lgpd', 'area_id': 'protecao-dados', 'total': 152},
      {'lei_id': 'cp', 'area_id': 'penal', 'total': 434},
      {'lei_id': 'cp', 'area_id': 'penal-militar', 'total': 10},
      {'lei_id': 'x', 'area_id': 'y', 'total': 0},
    ]);
    expect(resumo.areaPorLei['lei-lgpd'], 'protecao-dados');
    expect(resumo.areaPorLei['cp'], 'penal');
    expect(resumo.totalPorLei['cp'], 444);
    expect(resumo.areaPorLei.containsKey('x'), isFalse);

    // Area so do banco abre com titulo unico, sem Em breve.
    final antes = leiAreaPilulas;
    leiAreaPilulas = {...leiAreaPilulasReserva, ...resumo.areaPorLei};
    addTearDown(() => leiAreaPilulas = antes);
    final area = areaDaLeiPilulas('lei-lgpd');
    expect(area, isNotNull);
    expect(area!.titulos.single.fim, greaterThan(1000));
  });

  test('em alta das pilulas deriva disponibilidade, sem Em breve fixo', () {
    for (final item in emAltaPilulas) {
      expect(item.detalhe, isNot(contains('Em breve')), reason: item.leiId);
    }
    // Areas cheias na reserva datada: CC, CF, CDC e CLT prontas.
    for (final leiId in ['cc', 'cf88', 'cdc', 'clt']) {
      final item = emAltaPilulas.firstWhere((i) => i.leiId == leiId);
      expect(item.disponivel, isTrue, reason: leiId);
      expect(item.numero, isNotNull, reason: leiId);
    }
  });

  test('pilula do catalogo guarda lei dona e slug do banco', () {
    final pilula = pilulaDisponivelDeLinhaCatalogo({
      'lei_id': 'lei-lgpd',
      'area_id': 'protecao-dados',
      'slug_r2': 'lgpd',
      'artigo': '5',
      'numero': 5,
      'titulo': 'Dados pessoais',
      'audio_url': 'https://exemplo.invalid/lgpd/artigo-5.mp3',
    });
    expect(pilula.leiId, 'lei-lgpd');
    expect(urlAudioPilula('lei-lgpd', 5), contains('/lgpd/artigo-5.mp3'));
    // Reserva datada das 10 leis segue valendo sem catalogo.
    expect(urlAudioPilula('cp', 5), contains('/codigo-penal/artigo-5.mp3'));
  });

  test('cache central tem TTL e nao apaga offline', () async {
    await CacheConteudoRemoto.gravarJsonCache('teste-ttl', [
      {'a': 1},
    ]);
    expect(await CacheConteudoRemoto.jsonCacheVencido('teste-ttl'), isFalse);
    expect(
      await CacheConteudoRemoto.jsonCacheVencido(
        'teste-ttl',
        ttl: const Duration(microseconds: 1),
      ),
      isTrue,
    );
    // Sem carimbo, vencido para revalidar uma vez.
    expect(
      await CacheConteudoRemoto.cacheVencido('chave-nunca-gravada-teste'),
      isTrue,
    );
    final fonte = File('lib/conteudo_remoto.dart').readAsStringSync();
    expect(fonte, contains('_revalidarBytes'));
    expect(fonte, isNot(contains('20000')));
  });

  test('imagem do artigo vem da linha do banco em qualquer lei', () {
    expect(
      assetImagemArtigoEstudo(
        'ctn',
        '3',
        imagemUrlBanco: 'mapas/ctn/personagem-ctn-art-3.jpg',
      ),
      contains('mapas/ctn/personagem-ctn-art-3.jpg'),
    );
    // Sem linha, convencao reserva das 5 leis, resto vazio honesto.
    expect(assetImagemArtigoEstudo('cc', '2'), isNotEmpty);
    expect(assetImagemArtigoEstudo('ctn', '3'), isEmpty);
    final conteudo = ConteudoEstudoArtigo.deMapa({
      'titulo': 'T',
      'ideia_central': 'I',
      'imagem_url': 'mapas/lei-x/art-1.jpg',
    });
    expect(conteudo.imagemUrl, contains('mapas/lei-x/art-1.jpg'));
  });

  test('reservas coerentes e sem zero como fato nas fontes', () {
    final flashcards = File(
      'lib/flashcards_prime_pagina.dart',
    ).readAsStringSync();
    expect(flashcards, contains("_Area('Outras áreas', 107501, 0, 0)"));
    expect(flashcards, isNot(contains("_Area('Filosofia do Direito', 0")));
    expect(flashcards, contains('_slugsCategoriaFlashcards'));
    final questoes = File(
      'lib/questoes_prime_pagina_apoio.dart',
    ).readAsStringSync();
    expect(questoes, isNot(contains("'total': 0")));
    expect(questoes, contains('_totalBancoReservaDatada'));
    final mapas = File('lib/mapas_mentais_prime_dados.dart').readAsStringSync();
    expect(mapas, isNot(contains('20000')));
    expect(mapas, contains('_ttlArtigosMapaPrime'));
    final comentadas = File(
      'lib/questoes_comentadas_audio.dart',
    ).readAsStringSync();
    expect(comentadas, contains('audio_url'));
    expect(comentadas, contains('Falta no banco hoje: questoes.audio_url'));
  });
}
