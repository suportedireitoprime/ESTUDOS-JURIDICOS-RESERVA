import 'dart:convert';
import 'dart:io';

import 'package:estudos_juridicos_flutter/mapa_pdf_export.dart';
import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'apoio_mapas_piloto.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Codigo de Processo Civil inteiro: 1073 artigos, 4292 visuais, '
      'sem narracao', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.startsWith('lei:cpc#'))
        .toList();
    expect(prontos, hasLength(4292));
    final chaves = prontos.map((v) => v.itemKey).toSet();
    expect(chaves, hasLength(1073));
    for (final tipo in const [
      'mapa_mental',
      'infografico',
      'fluxograma',
      'diagrama',
    ]) {
      expect(prontos.where((v) => v.tipo == tipo), hasLength(1073),
          reason: tipo);
    }
    for (final chave in const [
      'lei:cpc#art-1',
      'lei:cpc#art-35',
      'lei:cpc#art-300',
      'lei:cpc#art-485',
      'lei:cpc#art-699-a',
      'lei:cpc#art-854',
      'lei:cpc#art-994',
      'lei:cpc#art-1035-a',
      'lei:cpc#art-1072',
    ]) {
      expect(chaves, contains(chave), reason: chave);
    }
    for (final visual in prontos) {
      expect(visual.conteudo.toString(), isNot(contains('narracao')),
          reason: visual.itemKey);
      expect(visual.categoria, 'codigos', reason: visual.itemKey);
    }
    // Capa dinamica sem inflar com os 4 formatos, regra 83:
    // 2757 anteriores mais 1073 do CPC igual 3830 principais.
    final todos = await carregarMapasPilotoDoDisco();
    expect(contarMapasMentaisDisponiveisMapaPrime(todos), 3830);
  });

  test('cada artigo do CPC tem imagem propria, regra 62', () async {
    final bruto = await File('assets/mapas/codigo_processo_civil_todos_artigos_piloto.ndjson').readAsString();
    final visuais = bruto
        .split('\n')
        .where((linha) => linha.trim().isNotEmpty)
        .map((linha) => jsonDecode(linha))
        .toList();
    final personagens = visuais
        .whereType<Map>()
        .map((v) => v['conteudo']['personagem'].toString())
        .toSet();
    expect(personagens, hasLength(1073));
    final arquivos = <String>{};
    for (final personagem in personagens) {
      final asset = assetImagemPersonagemMapa(personagem);
      expect(asset, isNotNull, reason: personagem);
      expect(asset, startsWith('https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/cpc/'), reason: personagem);
      arquivos.add(asset!);
    }
    expect(arquivos, hasLength(1073));
    final assinaturas = <String>{};
    for (final personagem in const [
      'cpc_art_1',
      'cpc_art_85',
      'cpc_art_300',
      'cpc_art_485',
      'cpc_art_699_a',
      'cpc_art_854',
      'cpc_art_1072',
    ]) {
      final asset = assetImagemPersonagemMapa(personagem)!;
      final bytes = await File(caminhoDiscoDeUrlR2(asset)).readAsBytes();
      expect(bytes.length, greaterThan(8000), reason: asset);
      assinaturas.add(base64Encode(bytes));
    }
    expect(assinaturas, hasLength(7));
  });

  test('ramo compacto palavra-chave resumo, curadoria e sem cartao zero',
      () async {
    final bruto = await File('assets/mapas/codigo_processo_civil_todos_artigos_piloto.ndjson').readAsString();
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
    expect(ramosTotal, greaterThanOrEqualTo(1073 * 4));
    expect(curados, greaterThanOrEqualTo(100));
  });

  test('seed 047 com 4292 linhas preparada, sem declarar aplicada', () {
    final seed = File(
      '../estudos-juridicos-supabase/migrations/'
      '047_mapas_codigo_processo_civil_todos_artigos.sql',
    );
    if (!seed.existsSync()) return;
    final texto = seed.readAsStringSync();
    expect("'lei:cpc#art-".allMatches(texto).length, 4292);
  });
}
