import 'dart:convert';
import 'dart:io';

import 'package:estudos_juridicos_flutter/mapa_pdf_export.dart';
import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'apoio_mapas_piloto.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Estatuto da Pessoa Idosa inteiro: 118 artigos, 472 visuais, '
      'sem narracao', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.startsWith('lei:ei#'))
        .toList();
    expect(prontos, hasLength(472));
    final chaves = prontos.map((v) => v.itemKey).toSet();
    expect(chaves, hasLength(118));
    for (final tipo in const [
      'mapa_mental',
      'infografico',
      'fluxograma',
      'diagrama',
    ]) {
      expect(prontos.where((v) => v.tipo == tipo), hasLength(118),
          reason: tipo);
    }
    for (final chave in const [
      'lei:ei#art-1',
      'lei:ei#art-3',
      'lei:ei#art-34',
      'lei:ei#art-39',
      'lei:ei#art-71',
      'lei:ei#art-72',
      'lei:ei#art-118',
    ]) {
      expect(chaves, contains(chave), reason: chave);
    }
    // Sem narracao nesta rodada, ordem de Mason.
    for (final visual in prontos) {
      expect(visual.conteudo.toString(), isNot(contains('narracao')),
          reason: visual.itemKey);
      expect(visual.categoria, 'estatutos', reason: visual.itemKey);
    }
  });

  test('cada artigo do Estatuto da Pessoa Idosa tem imagem propria, '
      'regra 62', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.startsWith('lei:ei#'))
        .toList();
    final personagens = prontos
        .map((v) => v.conteudo['personagem'].toString())
        .toSet();
    expect(personagens, hasLength(118));
    final arquivos = <String>{};
    final assinaturas = <String>{};
    for (final personagem in personagens) {
      final asset = assetImagemPersonagemMapa(personagem);
      expect(asset, isNotNull, reason: personagem);
      expect(asset, startsWith('https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/ei/'), reason: personagem);
      arquivos.add(asset!);
      final bytes = await File(caminhoDiscoDeUrlR2(asset)).readAsBytes();
      expect(bytes.length, greaterThan(8000), reason: asset);
      assinaturas.add(base64Encode(bytes));
    }
    expect(arquivos, hasLength(118));
    expect(assinaturas, hasLength(118));
  });

  test('ramo compacto com palavra-chave e resumo em todos os artigos, '
      'regra 74', () async {
    final bruto = await File('assets/mapas/estatuto_idoso_todos_artigos_piloto.ndjson').readAsString();
    final visuais = bruto
        .split('\n')
        .where((linha) => linha.trim().isNotEmpty)
        .map((linha) => jsonDecode(linha))
        .toList();
    var ramosTotal = 0;
    for (final visual in visuais.whereType<Map>()) {
      if (visual['tipo'] != 'mapa_mental') continue;
      final ramos =
          (visual['conteudo']['ramos'] as List).whereType<Map>().toList();
      expect(ramos.length, greaterThanOrEqualTo(4),
          reason: visual['item_key'].toString());
      for (final ramo in ramos) {
        ramosTotal++;
        expect(ramo['palavra_chave'].toString().trim(), isNotEmpty,
            reason: visual['item_key'].toString());
        final resumo = ramo['resumo'].toString().trim();
        expect(resumo, isNotEmpty, reason: visual['item_key'].toString());
        expect(resumo.length, lessThanOrEqualTo(140),
            reason: '${visual['item_key']} ${ramo['titulo']}');
      }
    }
    expect(ramosTotal, greaterThanOrEqualTo(118 * 4));
  });

  test('artigos principais curados com exemplo, pegadinha e ligacao',
      () async {
    final bruto = await File('assets/mapas/estatuto_idoso_todos_artigos_piloto.ndjson').readAsString();
    final visuais = bruto
        .split('\n')
        .where((linha) => linha.trim().isNotEmpty)
        .map((linha) => jsonDecode(linha))
        .toList();
    const curados = [
      1, 3, 4, 10, 12, 15, 16, 17, 19, 23, 27, 34, 37, 38, 39, 40, 43, 45,
      50, 52, 71, 74, 95, 96, 98, 99, 102, 104, 107,
    ];
    for (final numero in curados) {
      final visual = visuais.whereType<Map>().firstWhere(
            (v) =>
                v['item_key'] == 'lei:ei#art-$numero' &&
                v['tipo'] == 'mapa_mental',
          );
      final titulos = (visual['conteudo']['ramos'] as List)
          .whereType<Map>()
          .map((r) => r['titulo'].toString())
          .toList();
      expect(titulos, contains('Exemplo prático'), reason: 'art. $numero');
      expect(titulos, contains('Pegadinha da banca'),
          reason: 'art. $numero');
      expect(titulos, contains('Ligação com outro artigo'),
          reason: 'art. $numero');
      expect(titulos, isNot(contains('Como ler este artigo')),
          reason: 'art. $numero');
    }
  });

  test('infografico sem cartao zero e mapa principal completo', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.startsWith('lei:ei#'))
        .toList();
    for (final visual in prontos.where((v) => v.tipo == 'infografico')) {
      final cards = (visual.conteudo['cards'] as List).whereType<Map>();
      expect(cards.length, greaterThanOrEqualTo(4), reason: visual.itemKey);
      for (final card in cards) {
        expect(card['destaque'].toString().trim(), isNot(startsWith('0')),
            reason: visual.itemKey);
      }
    }
    for (final visual in prontos.where((v) => v.tipo == 'mapa_mental')) {
      final ramos = (visual.conteudo['ramos'] as List).whereType<Map>();
      expect(ramos.length, greaterThanOrEqualTo(7), reason: visual.itemKey);
    }
  });

  test('seed 018 com 472 linhas e ligada no instalador', () {
    final seed = File(
      '../estudos-juridicos-supabase/migrations/'
      '018_mapas_estatuto_idoso_todos_artigos.sql',
    );
    if (!seed.existsSync()) return;
    final texto = seed.readAsStringSync();
    expect("'lei:ei#art-".allMatches(texto).length, 472);
    expect(texto, contains('on conflict (item_key, tipo)'));
    final instalador = File(
      '../estudos-juridicos-supabase/aplicar-migrations-estudos.sh',
    ).readAsStringSync();
    expect(instalador, contains('018_mapas_estatuto_idoso_todos_artigos.sql'));
  });
}
