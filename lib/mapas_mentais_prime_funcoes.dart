// Parte de mapas_mentais_prime.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar mapas_mentais_prime.dart.

part of 'mapas_mentais_prime.dart';

/// Funcoes dos atalhos com tabela propria no Supabase Estudos,
/// migration 011: mapas_favoritos e mapas_recentes do dono,
/// mapas_sugeridos e mapas_sobre de catalogo. Cada tabela e lida
/// separada: se uma ainda nao foi aplicada na VPS, as outras e a
/// reserva local continuam valendo, sem fingir que subiu.
class ItemSobreMapaPrime {
  const ItemSobreMapaPrime({
    required this.titulo,
    required this.descricao,
    required this.quandoUsar,
    required this.cor,
    required this.icone,
  });

  final String titulo;
  final String descricao;
  final String quandoUsar;
  final String cor;
  final String icone;
}

class FuncoesMapasPrime {
  const FuncoesMapasPrime({
    this.favoritos = const [],
    this.recentes = const [],
    this.metadados = const {},
    this.sugeridos = const [],
    this.sobre = const [],
  });

  final List<String> favoritos;
  final List<String> recentes;
  final Map<String, Map<String, dynamic>> metadados;
  final List<String> sugeridos;
  final List<ItemSobreMapaPrime> sobre;
}

Map<String, dynamic> _metaMapaPrime(Object? valor) => valor is Map
    ? valor.map((chave, v) => MapEntry(chave.toString(), v))
    : <String, dynamic>{};

Future<FuncoesMapasPrime> carregarFuncoesMapasPrime() async {
  final db = _dbMapas;
  if (db == null) return const FuncoesMapasPrime();
  final user = db.auth.currentUser;
  var favoritos = <String>[];
  var recentes = <String>[];
  var sugeridos = <String>[];
  var sobre = <ItemSobreMapaPrime>[];
  final metadados = <String, Map<String, dynamic>>{};

  Future<void> lerDoDono(String tabela, String ordem, bool ehFavorito) async {
    if (user == null) return;
    try {
      final linhas = await db
          .from(tabela)
          .select('chave, metadados')
          .eq('user_id', user.id)
          .order(ordem, ascending: false)
          .limit(500)
          .timeout(const Duration(seconds: 8));
      final chaves = <String>[];
      for (final linha in linhas.cast<Map<String, dynamic>>()) {
        final chave = _txt(linha['chave']);
        if (chave.isEmpty) continue;
        chaves.add(chave);
        final meta = _metaMapaPrime(linha['metadados']);
        if (meta.isNotEmpty) metadados[chave] = meta;
      }
      if (ehFavorito) {
        favoritos = chaves;
      } else {
        recentes = chaves;
      }
    } catch (_) {
      // Tabela ainda nao aplicada ou sem rede: vale a reserva local.
    }
  }

  await Future.wait([
    lerDoDono('mapas_favoritos', 'updated_at', true),
    lerDoDono('mapas_recentes', 'aberto_em', false),
    () async {
      try {
        final linhas = await db
            .from('mapas_sugeridos')
            .select('chave, titulo, subtitulo, categoria, metadados')
            .eq('ativo', true)
            .order('ordem', ascending: true)
            .limit(60)
            .timeout(const Duration(seconds: 8));
        for (final linha in linhas.cast<Map<String, dynamic>>()) {
          final chave = _txt(linha['chave']);
          if (chave.isEmpty) continue;
          sugeridos.add(chave);
          metadados[chave] = {
            'label': _txt(linha['titulo']),
            'categoria': _txt(linha['categoria']),
            ..._metaMapaPrime(linha['metadados']),
          };
        }
      } catch (_) {}
    }(),
    () async {
      try {
        final linhas = await db
            .from('mapas_sobre')
            .select('titulo, descricao, quando_usar, cor, icone')
            .eq('ativo', true)
            .order('ordem', ascending: true)
            .limit(20)
            .timeout(const Duration(seconds: 8));
        sobre = linhas
            .cast<Map<String, dynamic>>()
            .map(
              (linha) => ItemSobreMapaPrime(
                titulo: _txt(linha['titulo']),
                descricao: _txt(linha['descricao']),
                quandoUsar: _txt(linha['quando_usar']),
                cor: _txt(linha['cor']),
                icone: _txt(linha['icone']),
              ),
            )
            .where((item) => item.titulo.isNotEmpty)
            .toList();
      } catch (_) {}
    }(),
  ]);
  return FuncoesMapasPrime(
    favoritos: favoritos,
    recentes: recentes,
    metadados: metadados,
    sugeridos: sugeridos,
    sobre: sobre,
  );
}

Future<void> gravarFavoritoMapaPrime(
  String chave,
  Map<String, dynamic> metadados,
  bool favorito,
) async {
  final db = _dbMapas;
  final user = db?.auth.currentUser;
  if (db == null || user == null || chave.isEmpty) return;
  try {
    if (favorito) {
      await db
          .from('mapas_favoritos')
          .upsert({
            'user_id': user.id,
            'chave': chave,
            'metadados': metadados,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }, onConflict: 'user_id,chave')
          .timeout(const Duration(seconds: 8));
    } else {
      await db
          .from('mapas_favoritos')
          .delete()
          .eq('user_id', user.id)
          .eq('chave', chave)
          .timeout(const Duration(seconds: 8));
    }
  } catch (_) {
    // Sem tabela ou sem rede, o espelho local e a fila generica seguram.
  }
}

Future<void> registrarRecenteMapaPrime(
  String chave,
  Map<String, dynamic> metadados,
) async {
  final db = _dbMapas;
  final user = db?.auth.currentUser;
  if (db == null || user == null || chave.isEmpty) return;
  try {
    await db
        .from('mapas_recentes')
        .upsert({
          'user_id': user.id,
          'chave': chave,
          'metadados': metadados,
          'aberto_em': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'user_id,chave')
        .timeout(const Duration(seconds: 8));
  } catch (_) {}
}

/// Mapas mentais prontos fora da build, regra de Mason em
/// 2026-12-21: texto e coordenadas em mapas_conteudo no
/// Supabase, imagem e audio no R2 com cache local, build so
/// com o que a pessoa ve na hora e toda hora. Os pilotos
/// JSON e NDJSON de assets/mapas sairam do pacote, originais
/// guardados no disco para a subida. Entram antes dos prontos
/// de visuais_juridicos, que vencem na mesma chave. Sem
/// tabela aplicada, sem rede ou sem linha, volta vazio e a
/// tela mostra Gerar ou aviso honesto, nunca mapa inventado
/// nem pronto fingido.
Future<List<VisualMapaPrime>>? _prontosRemotosMapaEmCache;
DateTime? _carimboProntosRemotosMapa;
const _ttlProntosRemotosMapa = Duration(minutes: 30);

Future<List<VisualMapaPrime>> carregarProntosRemotosMapaPrime() {
  final emCache = _prontosRemotosMapaEmCache;
  if (emCache != null) {
    final carimbo = _carimboProntosRemotosMapa;
    final vencido =
        carimbo == null ||
        DateTime.now().difference(carimbo) > _ttlProntosRemotosMapa;
    if (vencido) {
      // Cache vencido volta na hora e revalida em segundo
      // plano, mapa novo entra na proxima abertura.
      _prontosRemotosMapaEmCache = null;
      unawaited(
        carregarProntosRemotosMapaPrime()
            .then((novos) {
              if (novos.isEmpty) _prontosRemotosMapaEmCache = emCache;
            })
            .catchError((_) {
              _prontosRemotosMapaEmCache = emCache;
            }),
      );
    }
    return emCache;
  }
  return _prontosRemotosMapaEmCache ??= () async {
    try {
      // Indice leve paginado, sem conteudo: abrir Mapas nao
      // baixa mais o texto dos mais de 11 mil visuais nem
      // aprofunda milhares de mapas na entrada. O conteudo
      // vem so do item aberto.
      final prontos = indiceDeLinhasMapaConteudo(
        await _indiceLeveMapasConteudo(),
      );
      if (prontos.isEmpty) {
        _prontosRemotosMapaEmCache = null;
      } else {
        _carimboProntosRemotosMapa = DateTime.now();
      }
      return prontos;
    } catch (_) {
      // Falha nao fica presa no cache: a proxima abertura
      // tenta de novo.
      _prontosRemotosMapaEmCache = null;
      rethrow;
    }
  }();
}

/// Linhas leves de mapas_conteudo, tentando os desenhos
/// conhecidos da tabela do mais completo ao minimo. Falha de
/// coluna cai para o desenho seguinte; sem nenhum, vazio e a
/// tela mostra Gerar, nunca pronto fingido.
Future<List<Map<String, dynamic>>> _indiceLeveMapasConteudo() async {
  final db = _dbMapas;
  if (db == null) return const [];
  const desenhos = [
    'id,tipo,categoria,item_key,item_label,titulo,fonte,views',
    'id,tipo,item_key,titulo',
    'id,formato,item_key,titulo',
    'id,tipo,chave,titulo',
    'id,tipo,lei_slug,artigo_numero,titulo',
    'id,formato,lei_slug,artigo_numero,titulo',
  ];
  for (final colunas in desenhos) {
    try {
      final todas = <Map<String, dynamic>>[];
      while (true) {
        final linhas = await db
            .from('mapas_conteudo')
            .select(colunas)
            .range(todas.length, todas.length + 999)
            .timeout(const Duration(seconds: 20));
        final lote = linhas.cast<Map<String, dynamic>>();
        if (lote.isEmpty) break;
        todas.addAll(lote);
        if (lote.length < 1000) break;
      }
      if (todas.isNotEmpty) return todas;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'mapas_conteudo_indice');
    }
  }
  return const [];
}

/// Conteudo so do item aberto: busca os formatos irmaos da
/// mesma chave nas duas fontes e aprofunda so este item.
/// Visual que ja tem conteudo volta direto, sem rede.
Future<List<VisualMapaPrime>> carregarConteudoVisualMapaPrime(
  VisualMapaPrime visual,
) async {
  if (visual.conteudo.isNotEmpty) return [visual];
  var doItem = visuaisDeLinhasMapaConteudo(
    await buscarMapasConteudo(itemKey: visual.itemKey, limite: 50),
  );
  if (doItem.isEmpty) {
    final db = _dbMapas;
    if (db != null) {
      try {
        final linhas = await db
            .from('visuais_juridicos')
            .select(
              'id, tipo, categoria, item_key, item_label, titulo, conteudo, fonte, views, created_at',
            )
            .eq('item_key', visual.itemKey)
            .order('created_at', ascending: false)
            .timeout(const Duration(seconds: 12));
        doItem = linhas
            .cast<Map<String, dynamic>>()
            .map(VisualMapaPrime.deJson)
            .where((v) => v.conteudo.isNotEmpty)
            .toList();
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'visuais_juridicos_mapas');
      }
    }
  }
  return aprofundarVisuaisMapaPrime(doItem);
}

/// Nome antigo mantido para quem ja chamava, agora a fonte e
/// mapas_conteudo e nao piloto empacotado.
Future<List<VisualMapaPrime>> carregarProntosPilotoMapaPrime() =>
    carregarProntosRemotosMapaPrime();

/// Quantidade de mapas mentais disponiveis para a capa, ordem
/// de Mason em 2026-12-19: conta um mapa principal por item,
/// pela chave distinta, sem multiplicar pelos outros formatos
/// e sem repetir o mesmo mapa vindo do piloto e do banco.
int contarMapasMentaisDisponiveisMapaPrime(Iterable<VisualMapaPrime> visuais) =>
    visuais
        .where(
          (visual) =>
              visual.tipo == 'mapa_mental' &&
              visual.itemKey.isNotEmpty &&
              (visual.conteudo.isNotEmpty || visual.prontoSemConteudo),
        )
        .map((visual) => visual.itemKey)
        .toSet()
        .length;

/// Reaproveitamento no Vade Mecum, ordem de Mason em
/// 2026-12-19: o mapa ja gerado do artigo aparece em Funcoes
/// do artigo no Vade Mecum e abre direto so o Mapa Mental
/// principal, sem folha de escolha de formato e sem gerar de
/// novo. A chave e a mesma da lista de artigos dos Mapas,
/// lei:<id>#art-<numero>, entao o que foi feito nos Mapas e o
/// mesmo que abre no Vade Mecum.
String chaveMapaArtigoLeiPrime({
  required String leiId,
  required String numeroArtigo,
}) => chaveMapaPrime(
  ItemMapaPrime(key: 'lei:${leiId.trim()}', label: '', categoria: ''),
  numeroArtigo,
  'artigo',
);

final _cacheMapaPrincipalArtigoPrime = <String, Future<VisualMapaPrime?>>{};
final _carimboMapaPrincipalArtigoPrime = <String, DateTime>{};
const _ttlMapaPrincipalArtigoPrime = Duration(minutes: 30);

/// Mapa so do artigo pedido, direto de mapas_conteudo pela
/// chave, com cache local no aparelho. Abrir o Mapa Mental
/// de um artigo nao baixa o acervo inteiro. Sem linha em
/// mapas_conteudo cai para visuais_juridicos na mesma chave.
/// Sem rede e sem cache devolve vazio e quem chamou avisa,
/// nunca mapa de outro artigo.
Future<List<VisualMapaPrime>> _mapasDoArtigoRemoto({
  required String leiId,
  required String chave,
}) async {
  final doAparelho = await CacheConteudoRemoto.lerJsonCache(
    'mapas_conteudo/$chave',
  );
  if (doAparelho is List && doAparelho.isNotEmpty) {
    if (await CacheConteudoRemoto.jsonCacheVencido('mapas_conteudo/$chave')) {
      // Cache vencido volta na hora e revalida em segundo
      // plano, mapa corrigido entra na proxima abertura.
      unawaited(
        buscarMapasConteudo(itemKey: chave, limite: 50)
            .then((linhas) async {
              if (linhas.isNotEmpty) {
                await CacheConteudoRemoto.gravarJsonCache(
                  'mapas_conteudo/$chave',
                  linhas,
                );
              }
            })
            .catchError((_) {}),
      );
    }
    return visuaisDeLinhasMapaConteudo(
      doAparelho.whereType<Map>().map((l) => Map<String, dynamic>.from(l)),
    );
  }
  var linhas = await buscarMapasConteudo(itemKey: chave, limite: 50);
  if (linhas.isEmpty && leiId.trim().isNotEmpty) {
    linhas =
        (await buscarMapasConteudo(
              leiSlug: leiId.trim().toLowerCase(),
              limite: 5000,
            ))
            .where((l) => normalizarLinhaMapaConteudo(l)?['item_key'] == chave)
            .toList();
  }
  if (linhas.isNotEmpty) {
    await CacheConteudoRemoto.gravarJsonCache('mapas_conteudo/$chave', linhas);
  }
  return visuaisDeLinhasMapaConteudo(linhas);
}

Future<VisualMapaPrime?> _carregarMapaPrincipalArtigoPrimeSemCache({
  required String leiId,
  required String numeroArtigo,
  required String chave,
}) async {
  var doArtigo = await _mapasDoArtigoRemoto(leiId: leiId, chave: chave);
  if (doArtigo.isEmpty) {
    final db = _dbMapas;
    if (db != null) {
      try {
        final linhas = await db
            .from('visuais_juridicos')
            .select(
              'id, tipo, categoria, item_key, item_label, titulo, conteudo, fonte, views, created_at',
            )
            .eq('item_key', chave)
            .order('created_at', ascending: false)
            .timeout(const Duration(seconds: 8));
        doArtigo = linhas
            .cast<Map<String, dynamic>>()
            .map(VisualMapaPrime.deJson)
            .where((v) => v.conteudo.isNotEmpty)
            .toList();
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'mapas_mentais_prime');
      }
    }
  }
  for (final visual in aprofundarVisuaisMapaPrime(doArtigo)) {
    if (visual.tipo == 'mapa_mental') return visual;
  }
  return null;
}

/// So o Mapa Mental principal do artigo, ja aprofundado com
/// os formatos irmaos do mesmo item, de mapas_conteudo ou
/// visuais_juridicos com cache local. Null quando ainda nao
/// existe mapa pronto para o artigo.
Future<VisualMapaPrime?> carregarMapaPrincipalArtigoPrime({
  required String leiId,
  required String numeroArtigo,
}) {
  final chave = chaveMapaArtigoLeiPrime(
    leiId: leiId,
    numeroArtigo: numeroArtigo,
  );
  final emCache = _cacheMapaPrincipalArtigoPrime[chave];
  if (emCache != null) {
    final carimbo = _carimboMapaPrincipalArtigoPrime[chave];
    final vencido =
        carimbo == null ||
        DateTime.now().difference(carimbo) > _ttlMapaPrincipalArtigoPrime;
    if (vencido) {
      // Vencido volta na hora e revalida em segundo plano,
      // substituindo o cache para a proxima abertura.
      _cacheMapaPrincipalArtigoPrime.remove(chave);
      unawaited(
        carregarMapaPrincipalArtigoPrime(
          leiId: leiId,
          numeroArtigo: numeroArtigo,
        ).catchError((_) => null),
      );
    }
    return emCache;
  }
  return _cacheMapaPrincipalArtigoPrime.putIfAbsent(chave, () async {
    try {
      final visual = await _carregarMapaPrincipalArtigoPrimeSemCache(
        leiId: leiId,
        numeroArtigo: numeroArtigo,
        chave: chave,
      );
      if (visual != null) {
        _carimboMapaPrincipalArtigoPrime[chave] = DateTime.now();
      } else {
        // Sem mapa ainda nao fica preso no cache da sessao:
        // mapa gerado depois aparece na proxima abertura.
        _cacheMapaPrincipalArtigoPrime.remove(chave);
      }
      return visual;
    } catch (_) {
      _cacheMapaPrincipalArtigoPrime.remove(chave);
      rethrow;
    }
  });
}

/// Abre direto o Mapa Mental principal do artigo, sem escolha
/// de formato. False quando nao ha mapa pronto, para quem
/// chamou avisar sem fingir que abriu.
Future<bool> abrirMapaMentalArtigoPrime(
  BuildContext context, {
  required String leiId,
  required String numeroArtigo,
}) async {
  final visual = await carregarMapaPrincipalArtigoPrime(
    leiId: leiId,
    numeroArtigo: numeroArtigo,
  );
  if (visual == null || !context.mounted) return false;
  await Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => VisualizadorMapaPrime(visual: visual)),
  );
  return true;
}

class GeracaoMapaPrimeException implements Exception {
  const GeracaoMapaPrimeException(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

Future<VisualMapaPrime> gerarVisualMapaPrime({
  required String tipo,
  required String categoria,
  required String itemKey,
  required String itemLabel,
  required String contexto,
}) async {
  final db = _dbMapas;
  if (db == null) {
    throw const GeracaoMapaPrimeException(
      'A geração precisa da chave pública e da conta conectada.',
    );
  }
  final sessao = db.auth.currentSession;
  if (sessao == null) {
    throw const GeracaoMapaPrimeException(
      'Entre na sua conta para gerar este mapa.',
    );
  }
  try {
    final resposta = await db.functions
        .invoke(
          'visual-juridico-gerar',
          headers: {'Authorization': 'Bearer ${sessao.accessToken}'},
          body: {
            'tipo': tipo,
            'categoria': categoria,
            'item_key': itemKey,
            'item_label': itemLabel,
            'contexto': contexto,
          },
        )
        .timeout(const Duration(seconds: 120));
    var dados = resposta.data;
    if (dados is String) dados = jsonDecode(dados);
    if (dados is Map && dados['error'] != null) {
      throw GeracaoMapaPrimeException(_txt(dados['error']));
    }
    final visual = dados is Map ? (dados['visual'] ?? dados) : null;
    if (visual is! Map) {
      throw const GeracaoMapaPrimeException('A função respondeu sem o mapa.');
    }
    final registro = VisualMapaPrime.deJson(visual.cast<String, dynamic>());
    if (registro.conteudo.isEmpty) {
      throw const GeracaoMapaPrimeException('A função respondeu sem conteúdo.');
    }
    return aprofundarVisuaisMapaPrime([registro]).first;
  } on GeracaoMapaPrimeException {
    rethrow;
  } catch (erro) {
    throw GeracaoMapaPrimeException(
      'Não foi possível gerar agora. A função visual-juridico-gerar pode ainda não estar publicada no banco novo. Detalhe: $erro',
    );
  }
}

typedef CarregadorCatalogoMapa = Future<List<AreaCatalogoPrime>> Function();
typedef CarregadorLeisMapa = Future<List<ItemMapaPrime>> Function();
typedef CarregadorArtigosMapa = Future<List<ArtigoMapaPrime>> Function(
  ItemMapaPrime item,
);
typedef CarregadorProntosMapa = Future<List<VisualMapaPrime>> Function();
typedef GeradorVisualMapa = Future<VisualMapaPrime> Function({
  required String tipo,
  required String categoria,
  required String itemKey,
  required String itemLabel,
  required String contexto,
});
