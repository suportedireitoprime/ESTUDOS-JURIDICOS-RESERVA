// Apoio de teste dos mapas mentais, arquitetura de Mason em
// 2026-12-21: o aplicativo le mapas_conteudo e
// visuais_juridicos no Supabase, com imagem e audio no R2, e
// os pilotos JSON e NDJSON sairam da build. Os originais
// continuam no disco em assets/mapas para a subida, e os
// testes de conteudo leem esses arquivos direto do disco,
// sem depender de rede nem de asset empacotado.
import 'dart:convert';
import 'dart:io';

import 'package:estudos_juridicos_flutter/json_lotes.dart';
import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:estudos_juridicos_flutter/conteudo_remoto.dart';

const arquivosMapasPilotoDoDisco = <String>[
  'assets/mapas/concurso_crimes_piloto.json',
  'assets/mapas/crimes_contra_vida_piloto.json',
  'assets/mapas/crimes_fe_publica_piloto.json',
  'assets/mapas/crimes_honra_piloto.json',
  'assets/mapas/codigo_penal_todos_artigos_piloto.ndjson',
  'assets/mapas/estatuto_oab_todos_artigos_piloto.ndjson',
  'assets/mapas/estatuto_idoso_todos_artigos_piloto.ndjson',
  'assets/mapas/codigo_civil_todos_artigos_piloto.ndjson',
  'assets/mapas/codigo_processo_civil_todos_artigos_piloto.ndjson',
];

Future<List<VisualMapaPrime>>? _emCache;

/// Mesmos visuais prontos que o aplicativo agora busca em
/// mapas_conteudo, lidos dos originais no disco e aprofundados
/// do mesmo jeito, para o teste conferir conteudo e nao rede.
Future<List<VisualMapaPrime>> carregarMapasPilotoDoDisco() {
  return _emCache ??= () async {
    final prontos = <VisualMapaPrime>[];
    for (final arquivo in arquivosMapasPilotoDoDisco) {
      final bruto = await File(arquivo).readAsString();
      final List<Map<String, dynamic>> lista;
      if (arquivo.endsWith('.ndjson')) {
        lista = await decodificarObjetosEmLotes(bruto);
      } else {
        final dec = jsonDecode(bruto);
        final visuais = dec is Map ? dec['visuais'] : dec;
        lista = visuais is List
            ? visuais
                  .whereType<Map>()
                  .map((item) => item.cast<String, dynamic>())
                  .toList()
            : const [];
      }
      prontos.addAll(
        lista
            .map(VisualMapaPrime.deJson)
            .where((v) => v.itemKey.isNotEmpty && v.conteudo.isNotEmpty),
      );
      await respiroEntreLotes();
    }
    return aprofundarVisuaisMapaPrimeEmLotes(prontos);
  }();
}

/// Caminho do original no disco a partir da URL do R2, para
/// o teste conferir o arquivo que vai subir sem rede.
String caminhoDiscoDeUrlR2(String url) {
  const base = 'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/';
  return url.startsWith(base) ? 'assets/${url.substring(base.length)}' : url;
}

/// Semeia o cache local de mapas_conteudo com os pilotos do
/// disco, para o teste do mapa principal do artigo nao
/// depender de rede nem de asset na build.
Future<void> semearCacheMapasDoDisco({Set<String>? chaves}) async {
  final prontos = await carregarMapasPilotoDoDisco();
  final porChave = <String, List<Map<String, dynamic>>>{};
  for (final visual in prontos) {
    if (chaves != null && !chaves.contains(visual.itemKey)) continue;
    porChave.putIfAbsent(visual.itemKey, () => []).add({
      'item_key': visual.itemKey,
      'tipo': visual.tipo,
      'categoria': visual.categoria,
      'item_label': visual.label,
      'titulo': visual.titulo,
      'conteudo': visual.conteudo,
    });
  }
  for (final entrada in porChave.entries) {
    await CacheConteudoRemoto.gravarJsonCache(
      'mapas_conteudo/${entrada.key}',
      entrada.value,
    );
  }
}

/// Semeia o cache do catalogo de leis dos mapas com o
/// original do disco, que vai para o R2 em
/// mapas/leis_catalogo_reserva.json.
Future<void> semearCacheCatalogoMapasDoDisco() async {
  final arquivo = File('assets/mapas/leis_catalogo_reserva.json');
  if (!arquivo.existsSync()) return;
  await CacheConteudoRemoto.gravarBytesCache(
    urlR2Conteudo('mapas/leis_catalogo_reserva.json'),
    await arquivo.readAsBytes(),
  );
}
