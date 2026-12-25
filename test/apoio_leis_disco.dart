// Apoio de teste das leis, arquitetura de Mason em
// 2026-12-21: o aplicativo le vade_mecum_artigos no Supabase
// com cache local, e assets/leis saiu da build. Os originais
// continuam no disco para a subida, e o teste semeia o cache
// local com eles, sem depender de rede. A chave semeada e a
// mesma que a leitura atual procura, vade_mecum_artigos_v2
// com o slug do banco, senao a tela nao acha artigo nenhum.
import 'dart:convert';
import 'dart:io';

import 'package:estudos_juridicos_flutter/conteudo_remoto.dart';

Future<void> semearCacheLeisDoDisco(Iterable<String> ids) async {
  for (final id in ids) {
    final arquivo = File('assets/leis/$id.json');
    if (!arquivo.existsSync()) continue;
    final dados = jsonDecode(await arquivo.readAsString()) as Map;
    final registros = dados['artigos'] as List? ?? const [];
    final artigos = [
      for (var i = 0; i < registros.length; i++)
        if (registros[i] is List && (registros[i] as List).length >= 3)
          <String, dynamic>{
            'id': '$id-$i',
            'numero': '${(registros[i] as List)[0]}',
            'epigrafe': '${(registros[i] as List)[1]}',
            'texto': '${(registros[i] as List)[2]}',
            'ordem': i,
            'capitulo': '',
          },
    ];
    // Leitura atual: vade_mecum_artigos_v2/<slugBanco>, com o
    // codigo do catalogo resolvido, como cf88 virando cf. O id
    // puro tambem entra, para lei sem mapeamento nenhum.
    for (final chave in {
      'vade_mecum_artigos_v2/$id',
      'vade_mecum_artigos_v2/${slugBancoLeiEstudos(id)}',
    }) {
      await CacheConteudoRemoto.gravarJsonCache(chave, artigos);
    }
  }
}

/// Semeia o cache de grifo pronto com o original do disco,
/// que vai para artigo_estudo_conteudo.grifo_pronto.
Future<void> semearCacheGrifoDoDisco(Iterable<String> slugs) async {
  for (final slug in slugs) {
    final arquivo = File('assets/estudo/$slug-grifo.json');
    if (!arquivo.existsSync()) continue;
    final dados = jsonDecode(await arquivo.readAsString());
    await CacheConteudoRemoto.gravarJsonCache(
      'artigo_estudo_conteudo/grifo/$slug',
      dados,
    );
  }
}
