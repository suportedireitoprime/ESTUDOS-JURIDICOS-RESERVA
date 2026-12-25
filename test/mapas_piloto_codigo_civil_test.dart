import 'dart:convert';
import 'dart:io';

import 'package:estudos_juridicos_flutter/mapa_pdf_export.dart';
import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'apoio_mapas_piloto.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Codigo Civil inteiro: 2083 artigos, 8332 visuais, sem narracao',
      () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.startsWith('lei:cc#'))
        .toList();
    expect(prontos, hasLength(8332));
    final chaves = prontos.map((v) => v.itemKey).toSet();
    expect(chaves, hasLength(2083));
    for (final tipo in const [
      'mapa_mental',
      'infografico',
      'fluxograma',
      'diagrama',
    ]) {
      expect(prontos.where((v) => v.tipo == tipo), hasLength(2083),
          reason: tipo);
    }
    for (final chave in const [
      'lei:cc#art-1',
      'lei:cc#art-186',
      'lei:cc#art-421',
      'lei:cc#art-819-a',
      'lei:cc#art-927',
      'lei:cc#art-1240-a',
      'lei:cc#art-1829',
      'lei:cc#art-2046',
    ]) {
      expect(chaves, contains(chave), reason: chave);
    }
    for (final visual in prontos) {
      expect(visual.conteudo.toString(), isNot(contains('narracao')),
          reason: visual.itemKey);
      expect(visual.categoria, 'codigos', reason: visual.itemKey);
    }
  });

  test('cada artigo do Codigo Civil tem imagem propria, regra 62',
      () async {
    final bruto = await File('assets/mapas/codigo_civil_todos_artigos_piloto.ndjson').readAsString();
    final visuais = bruto
        .split('\n')
        .where((linha) => linha.trim().isNotEmpty)
        .map((linha) => jsonDecode(linha))
        .toList();
    final personagens = visuais
        .whereType<Map>()
        .map((v) => v['conteudo']['personagem'].toString())
        .toSet();
    expect(personagens, hasLength(2083));
    final arquivos = <String>{};
    for (final personagem in personagens) {
      final asset = assetImagemPersonagemMapa(personagem);
      expect(asset, isNotNull, reason: personagem);
      expect(asset, startsWith('https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/cc/'), reason: personagem);
      arquivos.add(asset!);
    }
    expect(arquivos, hasLength(2083));
    // Amostra de imagens reais carregadas do bundle, hashes distintos
    // do lote inteiro sao conferidos na geracao e no manifesto.
    final assinaturas = <String>{};
    for (final personagem in const [
      'cc_art_1',
      'cc_art_186',
      'cc_art_421',
      'cc_art_927',
      'cc_art_1240_a',
      'cc_art_1829',
      'cc_art_2046',
    ]) {
      final asset = assetImagemPersonagemMapa(personagem)!;
      final bytes = await File(caminhoDiscoDeUrlR2(asset)).readAsBytes();
      expect(bytes.length, greaterThan(8000), reason: asset);
      assinaturas.add(base64Encode(bytes));
    }
    expect(assinaturas, hasLength(7));
  });

  test('ramo compacto palavra-chave resumo e sem cartao zero, regras 66 e 74',
      () async {
    final bruto = await File('assets/mapas/codigo_civil_todos_artigos_piloto.ndjson').readAsString();
    final visuais = bruto
        .split('\n')
        .where((linha) => linha.trim().isNotEmpty)
        .map((linha) => jsonDecode(linha))
        .toList();
    var ramosTotal = 0;
    var curados = 0;
    for (final visual in visuais.whereType<Map>()) {
      if (visual['tipo'] == 'infografico') {
        for (final card
            in (visual['conteudo']['cards'] as List).whereType<Map>()) {
          expect(card['destaque'].toString().trim(), isNot('0'),
              reason: visual['item_key'].toString());
        }
        continue;
      }
      if (visual['tipo'] != 'mapa_mental') continue;
      final ramos =
          (visual['conteudo']['ramos'] as List).whereType<Map>().toList();
      expect(ramos.length, greaterThanOrEqualTo(4),
          reason: visual['item_key'].toString());
      final titulos = ramos.map((r) => r['titulo'].toString()).toSet();
      if (titulos.contains('Exemplo prático') &&
          titulos.contains('Pegadinha da banca') &&
          titulos.contains('Ligação com outro artigo')) {
        curados++;
      }
      for (final ramo in ramos) {
        ramosTotal++;
        final palavra = ramo['palavra_chave'].toString().trim();
        expect(palavra, isNotEmpty, reason: visual['item_key'].toString());
        expect(palavra.toLowerCase(),
            isNot(ramo['titulo'].toString().trim().toLowerCase()),
            reason: '${visual['item_key']} ${ramo['titulo']}');
        final resumo = ramo['resumo'].toString().trim();
        expect(resumo, isNotEmpty, reason: visual['item_key'].toString());
        expect(resumo.length, lessThanOrEqualTo(140),
            reason: '${visual['item_key']} ${ramo['titulo']}');
      }
    }
    expect(ramosTotal, greaterThanOrEqualTo(2083 * 4));
    expect(curados, greaterThanOrEqualTo(50));
  });

  test('seed 019 com 8332 linhas ligada no instalador', () {
    final seed = File(
      '../estudos-juridicos-supabase/migrations/'
      '019_mapas_codigo_civil_todos_artigos.sql',
    );
    if (!seed.existsSync()) return;
    final texto = seed.readAsStringSync();
    expect("'lei:cc#art-".allMatches(texto).length, 8332);
    final instalador = File(
      '../estudos-juridicos-supabase/aplicar-migrations-estudos.sh',
    ).readAsStringSync();
    expect(instalador, contains('019_mapas_codigo_civil_todos_artigos.sql'));
  });
}
