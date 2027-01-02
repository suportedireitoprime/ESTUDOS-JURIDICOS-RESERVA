// Parte de pilulas.dart, regra 598: arquivo gigante quebrado por

part of 'pilulas.dart';

const _fundo = Color(0xFF181819);
const _faixa = Color(0xFF141416);
const _vermelho = Color(0xFFE61942);
const _ambar = Color(0xFFFDE68A);

const baseR2Pilulas = r2PilulasCompartilhado;

const slugsR2PilulasReserva = <String, String>{
  'cp': 'codigo-penal',
  'cc': 'codigo-civil',
  'cf88': 'constituicao-federal',
  'l8112': 'lei-8112',
  'cpc': 'codigo-processo-civil',
  'cpp': 'codigo-processo-penal',
  'clt': 'clt',
  'ctn': 'codigo-tributario-nacional',
  'cdc': 'codigo-defesa-consumidor',
  'eca': 'eca',
};

final slugsR2PilulasDoBanco = <String, String>{};

String? urlAudioPilula(String leiId, int numero) {
  final slug = slugsR2PilulasDoBanco[leiId] ?? slugsR2PilulasReserva[leiId];
  if (slug == null) return null;
  return '$baseR2Pilulas/$slug/artigo-$numero.mp3';
}

class LeiPilulas {
  const LeiPilulas({
    required this.id,
    required this.nome,
    required this.sigla,
    required this.descricao,
    required this.tipo,
    required this.cor,
    this.tags = const [],
  });
  final String id;
  final String nome;
  final String sigla;
  final String descricao;
  final String tipo;
  final Color cor;
  final List<String> tags;
}

class TituloPilulas {
  const TituloPilulas({
    required this.id,
    required this.rotulo,
    required this.nome,
    required this.faixa,
    required this.inicio,
    required this.fim,
  });
  final String id;
  final String rotulo;
  final String nome;
  final String faixa;
  final int inicio;
  final int fim;
}

class AreaPilulas {
  const AreaPilulas({
    required this.id,
    required this.nome,
    required this.lei,
    required this.cor,
    required this.titulos,
  });
  final String id;
  final String nome;
  final String lei;
  final Color cor;
  final List<TituloPilulas> titulos;
}

class PilulaDisponivel {
  const PilulaDisponivel({
    required this.areaId,
    required this.numero,
    required this.titulo,
    required this.duracao,
    required this.audioUrl,
    required this.cornell,
    required this.resumo,
    this.artigoId = '',
    this.leiId = '',
  });
  final String areaId;
  final int numero;
  final String titulo;
  final String duracao;
  final String audioUrl;
  final List<ParCornellVacatio> cornell;
  final String resumo;
  final String artigoId;

  final String leiId;

  String get idArtigo => artigoId.isEmpty ? '$numero' : artigoId;

  String get artigo => idArtigo.contains('-')
      ? 'Art. $idArtigo'
      : (numero <= 9 ? 'Art. $numeroº' : 'Art. $numero');
}

/// Regra 663, 2026-12-29: total de pilulas contado no banco
const totalPilulasReservaCatalogo = 20451;
const totalPilulasReservaPorArea = <String, int>{
  'civil': 2592,
  'empresarial': 1338,
  'tributario': 1237,
  'penal': 1200,
  'trabalho': 1146,
  'penal-militar': 1126,
  'processo-civil': 1074,
  'administrativo': 998,
  'previdenciario': 909,
  'processo-penal': 853,
  'ambiental': 768,
  'eleitoral': 659,
  'crianca-adolescente': 550,
  'migracao': 538,
  'internacional': 464,
  'oab': 417,
  'constitucional': 413,
  'transito': 391,
  'ministerio-publico': 379,
  'aeronautico': 326,
  'registros-publicos': 316,
  'execucao-penal': 219,
  'consumidor': 165,
  'esporte': 163,
  'defensoria': 161,
  'militar': 155,
  'protecao-dados': 152,
  'urbanismo': 152,
  'magistratura': 145,
  'inclusao': 131,
  'concorrencia': 130,
  'agrario': 128,
  'autoral': 122,
  'educacao': 119,
  'idoso': 118,
  'tribunal-contas': 113,
  'saude': 105,
  'telecomunicacoes': 105,
  'minerario': 102,
  'cultura': 70,
  'assistencia-social': 69,
  'indigena': 68,
  'igualdade-racial': 65,
};
int totalPilulasProntasCatalogo = totalPilulasReservaCatalogo;
Map<String, int> totalPilulasCatalogoPorArea = {...totalPilulasReservaPorArea};

Future<void> atualizarTotaisPilulasCatalogo() async {
  try {
    final cliente = Supabase.instance.client;
    try {
      final linhas = await cliente.rpc('pilulas_resumo_areas');
      if (linhas is List && linhas.isNotEmpty) {
        final mapa = <String, int>{};
        for (final linha in linhas) {
          if (linha is Map) {
            final area = '${linha['area_id'] ?? ''}';
            final total = (linha['total_pilulas'] as num?)?.toInt() ?? 0;
            if (area.isNotEmpty && total > 0) mapa[area] = total;
          }
        }
        if (mapa.isNotEmpty) {
          totalPilulasCatalogoPorArea = mapa;
          totalPilulasProntasCatalogo = mapa.values.fold(
            0,
            (soma, total) => soma + total,
          );
          return;
        }
      }
    } catch (_) {}
    final total = await cliente
        .from('pilulas_catalogo')
        .count(CountOption.exact);
    if (total > 0) totalPilulasProntasCatalogo = total;
  } catch (_) {
  }
}

const leiAreaPilulasReserva = <String, String>{
  'cp': 'penal',
  'cc': 'civil',
  'cf88': 'constitucional',
  'l8112': 'administrativo',
  'cpc': 'processo-civil',
  'cpp': 'processo-penal',
  'clt': 'trabalho',
  'ctn': 'tributario',
  'cdc': 'consumidor',
  'eca': 'crianca-adolescente',
  'lbps': 'previdenciario',
  'lei-meio-ambiente': 'ambiental',
};

Map<String, String> leiAreaPilulas = {...leiAreaPilulasReserva};

Map<String, int> totalPilulasPorLei = {};

Future<void> atualizarLigacaoLeiAreaPilulas() async {
  final resumo = await carregarResumoPilulasLeiArea();
  if (resumo.areaPorLei.isEmpty) return;
  leiAreaPilulas = {...leiAreaPilulasReserva, ...resumo.areaPorLei};
  totalPilulasPorLei = resumo.totalPorLei;
}

AreaPilulas? areaDaLeiPilulas(String leiId) {
  final areaId = leiAreaPilulas[leiId];
  if (areaId == null) return null;
  for (final area in areasPilulas) {
    if (area.id == areaId) return area;
  }
  LeiPilulas? lei;
  for (final candidata in catalogoLeisPilulas) {
    if (candidata.id == leiId) lei = candidata;
  }
  final nomeArea = areaId
      .split('-')
      .map(
        (parte) => parte.isEmpty
            ? parte
            : '${parte[0].toUpperCase()}${parte.substring(1)}',
      )
      .join(' ');
  return AreaPilulas(
    id: areaId,
    nome: nomeArea,
    lei: lei?.nome ?? nomeArea,
    cor: lei?.cor ?? const Color(0xFF5B3DF0),
    titulos: const [
      TituloPilulas(
        id: 'todos',
        rotulo: 'Todos',
        nome: 'Todas as pílulas da lei',
        faixa: 'Artigos com pílula',
        inicio: 1,
        fim: 999999,
      ),
    ],
  );
}

/// carregar, vale a prévia local das 100 pílulas, regra 642,
final _catalogoPilulasCarregado = <String, List<PilulaDisponivel>>{};
final _catalogoPilulasCarregando = <String, Future<List<PilulaDisponivel>>>{};
final _indicePilulasLei = <String, Map<String, PilulaDisponivel>>{};
final _indicePilulasArea = <String, Map<String, PilulaDisponivel>>{};
final _listaPilulasLei = <String, List<PilulaDisponivel>>{};
final _catalogoPilulasCarregadoEm = <String, DateTime>{};

const validadeCatalogoPilulasArea = Duration(minutes: 10);

void registrarCatalogoPilulasCarregado(
  String areaId,
  List<PilulaDisponivel> pilulas,
) {
  if (pilulas.isEmpty) return;
  _catalogoPilulasCarregado[areaId] = [...pilulas]
    ..sort((a, b) {
      final porNumero = a.numero.compareTo(b.numero);
      return porNumero != 0 ? porNumero : a.idArtigo.compareTo(b.idArtigo);
    });
  // Regra 673: catalogo novo invalida indice da lei, busca
  _indicePilulasLei.clear();
  _indicePilulasArea.remove(areaId);
  _listaPilulasLei.clear();
  _catalogoPilulasCarregadoEm[areaId] = DateTime.now();
}

bool catalogoPilulasCarregado(String areaId) =>
    _catalogoPilulasCarregado.containsKey(areaId);

List<PilulaDisponivel> pilulasDaArea(String areaId) {
  final carregadas = _catalogoPilulasCarregado[areaId];
  if (carregadas != null) return carregadas;
  return pilulasDisponiveis.where((p) => p.areaId == areaId).toList()
    ..sort((a, b) => a.numero.compareTo(b.numero));
}

String normalizarArtigoPilulas(String bruto) {
  final limpo = bruto.trim().toUpperCase().replaceAll('º', '');
  final casamento = RegExp(r'^(\d[\d.]*)\s*-?\s*([A-Z]+)?$').firstMatch(limpo);
  if (casamento == null) return limpo.replaceAll(' ', '');
  final numero = int.parse(casamento.group(1)!.replaceAll('.', ''));
  final letra = casamento.group(2) ?? '';
  return letra.isEmpty ? '$numero' : '$numero-$letra';
}

List<PilulaDisponivel> pilulasDaLei(String leiId) {
  final pronta = _listaPilulasLei[leiId];
  if (pronta != null) return pronta;
  final areaId = leiAreaPilulas[leiId];
  if (areaId == null) return const [];
  final carregadas = _catalogoPilulasCarregado[areaId];
  final List<PilulaDisponivel> daLei;
  if (carregadas != null) {
    final filtradas = carregadas.where((p) => p.leiId == leiId).toList();
    if (filtradas.isNotEmpty) {
      daLei = filtradas;
    } else if (carregadas.every((p) => p.leiId.isEmpty)) {
      daLei = carregadas;
    } else {
      daLei = const [];
    }
  } else {
    daLei = pilulasDaArea(areaId);
  }
  if (carregadas != null) _listaPilulasLei[leiId] = daLei;
  return daLei;
}

PilulaDisponivel? pilulaDisponivelArtigoDaLei(String leiId, String artigo) {
  final alvo = normalizarArtigoPilulas(artigo);
  final indice = _indicePilulasLei.putIfAbsent(
    leiId,
    () => {for (final p in pilulasDaLei(leiId)) p.idArtigo: p},
  );
  final achada = indice[alvo];
  if (achada != null) return achada;
  final atual = pilulasDaLei(leiId);
  if (atual.length != indice.length) {
    _indicePilulasLei[leiId] = {for (final p in atual) p.idArtigo: p};
    return _indicePilulasLei[leiId]![alvo];
  }
  return null;
}

PilulaDisponivel? pilulaDisponivelArtigoDe(String areaId, String artigo) {
  final alvo = normalizarArtigoPilulas(artigo);
  final indice = _indicePilulasArea.putIfAbsent(
    areaId,
    () => {for (final p in pilulasDaArea(areaId)) p.idArtigo: p},
  );
  final achada = indice[alvo];
  if (achada != null) return achada;
  final atual = pilulasDaArea(areaId);
  if (atual.length != indice.length) {
    _indicePilulasArea[areaId] = {for (final p in atual) p.idArtigo: p};
    return _indicePilulasArea[areaId]![alvo];
  }
  return null;
}

PilulaDisponivel? pilulaDisponivelDe(String areaId, int numero) =>
    pilulaDisponivelArtigoDe(areaId, '$numero');

String _duracaoTextoPilulas(num? segundos) {
  if (segundos == null || segundos <= 0) return '2 min';
  final total = segundos.round();
  return '${total ~/ 60} min ${'${total % 60}'.padLeft(2, '0')} s';
}

final _previasPilulasPorAreaArtigo = <String, PilulaDisponivel>{
  for (final p in pilulasDisponiveis) '${p.areaId}|${p.idArtigo}': p,
};

PilulaDisponivel pilulaDisponivelDeLinhaCatalogo(Map<String, dynamic> linha) {
  final areaId = '${linha['area_id'] ?? ''}';
  final leiId = '${linha['lei_id'] ?? ''}'.trim().toLowerCase();
  final slugR2 = '${linha['slug_r2'] ?? ''}'.trim();
  if (leiId.isNotEmpty && slugR2.isNotEmpty) {
    slugsR2PilulasDoBanco[leiId] = slugR2;
  }
  if (leiId.isNotEmpty && areaId.isNotEmpty) {
    leiAreaPilulas.putIfAbsent(leiId, () => areaId);
  }
  final artigoId = normalizarArtigoPilulas('${linha['artigo'] ?? ''}');
  final local = _previasPilulasPorAreaArtigo['$areaId|$artigoId'];
  if (local != null) {
    return PilulaDisponivel(
      areaId: local.areaId,
      numero: local.numero,
      titulo: local.titulo,
      duracao: local.duracao,
      audioUrl: local.audioUrl,
      cornell: local.cornell,
      resumo: local.resumo,
      artigoId: local.artigoId,
      leiId: leiId,
    );
  }
  final cornellBruto = linha['cornell'];
  return PilulaDisponivel(
    areaId: areaId,
    numero:
        (linha['numero'] as num?)?.toInt() ??
        int.parse(artigoId.split('-').first),
    artigoId: artigoId,
    leiId: leiId,
    titulo: '${linha['titulo'] ?? 'Artigo $artigoId'}',
    duracao: _duracaoTextoPilulas(linha['duracao_segundos'] as num?),
    audioUrl: normalizarUrlR2Compartilhado('${linha['audio_url'] ?? ''}'),
    resumo: '${linha['resumo'] ?? ''}',
    cornell: [
      if (cornellBruto is List)
        for (final par in cornellBruto)
          if (par is Map)
            ParCornellVacatio(
              '${par['pergunta'] ?? ''}',
              '${par['resposta'] ?? ''}',
            ),
    ],
  );
}

/// e grava o cache. Regra 663.
Future<void> _buscarCatalogoPilulasAreaRede(
  String areaId,
  String chaveCache,
) async {
  final cliente = Supabase.instance.client;
  final linhas = <Map<String, dynamic>>[];
  for (var inicio = 0; ; inicio += 1000) {
    final pagina = await cliente
        .from('pilulas_catalogo')
        .select(
          'lei_id, area_id, slug_r2, artigo, numero, titulo, '
          'duracao_segundos, audio_url, ordem',
        )
        .eq('area_id', areaId)
        .order('ordem', ascending: true)
        .range(inicio, inicio + 999);
    final lista = (pagina as List).cast<Map<String, dynamic>>();
    linhas.addAll(lista);
    if (lista.length < 1000) break;
  }
  if (linhas.isNotEmpty) {
    await CacheConteudoRemoto.gravarBytesCache(
      chaveCache,
      utf8.encode(jsonEncode(linhas)),
    );
    registrarCatalogoPilulasCarregado(
      areaId,
      linhas.map(pilulaDisponivelDeLinhaCatalogo).toList(),
    );
    totalPilulasCatalogoPorArea[areaId] = linhas.length;
  }
}

final _catalogoPilulasRevalidando = <String>{};

/// pilulas_catalogo, com cache no aparelho. Regra 663: cache
Future<List<PilulaDisponivel>> carregarCatalogoPilulasArea(String areaId) {
  final carregadas = _catalogoPilulasCarregado[areaId];
  if (carregadas != null) {
    final em = _catalogoPilulasCarregadoEm[areaId];
    if (em == null ||
        DateTime.now().difference(em) >= validadeCatalogoPilulasArea) {
      if (_catalogoPilulasRevalidando.add(areaId)) {
        unawaited(
          _buscarCatalogoPilulasAreaRede(
            areaId,
            'pilulas-catalogo-lei-v3-leve-$areaId.json',
          ).catchError((_) {}).whenComplete(
            () => _catalogoPilulasRevalidando.remove(areaId),
          ),
        );
      }
    }
    return Future.value(carregadas);
  }
  return _catalogoPilulasCarregando.putIfAbsent(areaId, () async {
    try {
      final chaveCache = 'pilulas-catalogo-lei-v3-leve-$areaId.json';
      final emCache = await CacheConteudoRemoto.lerBytesCache(chaveCache);
      if (emCache != null && emCache.isNotEmpty) {
        final linhas = jsonDecode(utf8.decode(emCache));
        if (linhas is List && linhas.isNotEmpty) {
          registrarCatalogoPilulasCarregado(areaId, [
            for (final linha in linhas)
              if (linha is Map)
                pilulaDisponivelDeLinhaCatalogo(linha.cast<String, dynamic>()),
          ]);
          if (_catalogoPilulasRevalidando.add(areaId)) {
            unawaited(
              _buscarCatalogoPilulasAreaRede(areaId, chaveCache)
                  .catchError((_) {})
                  .whenComplete(
                    () => _catalogoPilulasRevalidando.remove(areaId),
                  ),
            );
          }
          return pilulasDaArea(areaId);
        }
      }
      await _buscarCatalogoPilulasAreaRede(areaId, chaveCache);
    } catch (_) {
    } finally {
      _catalogoPilulasCarregando.remove(areaId);
    }
    return pilulasDaArea(areaId);
  });
}

final _detalhePilulasCache =
    <String, ({String resumo, List<ParCornellVacatio> cornell})>{};
final _detalhePilulasEmVoo =
    <String, Future<({String resumo, List<ParCornellVacatio> cornell})?>>{};

Future<({String resumo, List<ParCornellVacatio> cornell})?>
buscarDetalhePilula({
  required String areaId,
  required String leiId,
  required String artigoId,
  required int numero,
}) {
  final chave = '$leiId|$artigoId';
  final pronto = _detalhePilulasCache.remove(chave);
  if (pronto != null) {
    _detalhePilulasCache[chave] = pronto;
    return Future.value(pronto);
  }
  return _detalhePilulasEmVoo.putIfAbsent(chave, () async {
    try {
      final linhas = await Supabase.instance.client
          .from('pilulas_catalogo')
          .select('artigo, resumo, cornell')
          .eq('area_id', areaId)
          .eq('lei_id', leiId)
          .eq('numero', numero)
          .limit(12)
          .timeout(const Duration(seconds: 12));
      for (final linha in linhas as List) {
        if (linha is! Map) continue;
        if (normalizarArtigoPilulas('${linha['artigo'] ?? ''}') != artigoId) {
          continue;
        }
        final cornellBruto = linha['cornell'];
        final detalhe = (
          resumo: '${linha['resumo'] ?? ''}',
          cornell: <ParCornellVacatio>[
            if (cornellBruto is List)
              for (final par in cornellBruto)
                if (par is Map)
                  ParCornellVacatio(
                    '${par['pergunta'] ?? ''}',
                    '${par['resposta'] ?? ''}',
                  ),
          ],
        );
        _detalhePilulasCache[chave] = detalhe;
        while (_detalhePilulasCache.length > 24) {
          _detalhePilulasCache.remove(_detalhePilulasCache.keys.first);
        }
        return detalhe;
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      _detalhePilulasEmVoo.remove(chave);
    }
  });
}

/// lei já com todas as pílulas ligadas. Regra 663.
Future<void> carregarCatalogoPilulasTodas() async {
  await Future.wait([
    atualizarTotaisPilulasCatalogo(),
    atualizarLigacaoLeiAreaPilulas(),
  ]);
  // Regra 673: nao aquece area nenhuma na abertura. Baixar
}

String normalizarBuscaPilulas(String texto) {
  const mapa = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };
  var saida = texto.toLowerCase();
  mapa.forEach((k, v) => saida = saida.replaceAll(k, v));
  return saida.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

// Regra 705 B: alvo de busca de cada lei normalizado uma vez
// e guardado pela identidade do objeto. Antes cada tecla e
// cada build normalizava nome, sigla, descricao e tags de
// todas as leis de novo, e o termo uma vez por lei.
final _alvoBuscaLeiPilulasCache =
    Expando<({String alvo, String compacto})>('alvoBuscaLeiPilulas');

({String alvo, String compacto}) _alvoBuscaLeiPilulas(LeiPilulas lei) =>
    _alvoBuscaLeiPilulasCache[lei] ??= () {
      final alvo = normalizarBuscaPilulas(
        [lei.nome, lei.sigla, lei.descricao, ...lei.tags].join(' '),
      );
      return (alvo: alvo, compacto: alvo.replaceAll(' ', ''));
    }();

String alvoBuscaLeiPilulas(LeiPilulas lei) => _alvoBuscaLeiPilulas(lei).alvo;

/// Termos ja normalizados por quem chama, uma vez por busca.
bool leiCasaBuscaPilulasTermos(LeiPilulas lei, List<String> termos) {
  if (termos.isEmpty) return true;
  final (:alvo, :compacto) = _alvoBuscaLeiPilulas(lei);
  return termos.every(
    (termo) => alvo.contains(termo) || compacto.contains(termo),
  );
}

bool leiCasaBuscaPilulas(LeiPilulas lei, String busca) =>
    leiCasaBuscaPilulasTermos(
      lei,
      normalizarBuscaPilulas(busca)
          .split(' ')
          .where((t) => t.isNotEmpty)
          .toList(),
    );

// Mapa lei por id montado uma vez: a busca varria o catalogo
// inteiro para cada pilula encontrada, duas vezes por pilula.
final _leiPilulasPorId = <String, LeiPilulas>{
  for (final lei in catalogoLeisPilulas) lei.id: lei,
};

LeiPilulas? leiPilulasPorId(String id) =>
    ehConstituicaoAntiga(id: id) ? null : _leiPilulasPorId[id];

// Texto de busca da pilula normalizado uma vez por pilula e
// area: a varredura das 20.451 pilulas prontas vira so
// contains em texto pronto, sem normalizar a cada tecla.
final _alvoBuscaPilulaCache = Expando<Map<String, String>>('alvoBuscaPilula');

String alvoBuscaPilulaNormalizado(PilulaDisponivel pilula, AreaPilulas area) {
  final porArea = _alvoBuscaPilulaCache[pilula] ??= {};
  return porArea[area.id] ??= normalizarBuscaPilulas(
    '${pilula.artigo} ${pilula.idArtigo} ${pilula.titulo} '
    '${area.lei} ${area.nome}',
  );
}

const _leisPenaisIds = {
  'lep',
  'lmp',
  'ld',
  'loc',
  'laa',
  'lit',
  'lat',
  'lch',
  'ltort',
  'lca',
  'lrac',
  'llav',
  'lcsf',
  'lci',
  'lcp',
  'lei-identificacao-criminal',
  'lei-crimes-responsabilidade',
  'lei-crimes-tributario',
  'lei-prisao-temporaria',
  'lei-pacote-anticrime',
  'lei-henry-borel',
  'lei-escuta-protegida',
  'lpt',
};
const _leisEspeciaisIds = {
  'lgpd',
  'mci',
  'lf',
  'la',
  'li',
  'lrp',
  'lai',
  'ldb',
  'lsa',
  'lpi',
  'lda',
  'lcon',
  'lppp',
  'lbio',
  'lsus',
  'lpsu',
  'lalp',
  'lalim',
  'lcade',
  'lle',
  'lei-residuos-solidos',
  'lei-superendividamento',
  'lei-greve',
  'lei-meio-ambiente',
  'lei-recursos-hidricos',
  'lei-mediacao',
  'lei-oscip',
  'lei-governo-digital',
};

/// Categoria do Explorar Catálogo, regra única de categoriaCatalogo do
String categoriaCatalogoPilulas(LeiPilulas lei) {
  // Regra 465: so a CF tem audio, ela fica em Codigos.
  if (lei.id == 'cf88') return 'codigos';
  if (lei.tipo == 'constituicao') return 'constituicoes-antigas';
  if (lei.tipo == 'codigo') return 'codigos';
  if (lei.tipo == 'oab') return 'oab';
  if (lei.tipo == 'estatuto' || lei.nome.startsWith('Estatuto')) {
    return 'estatutos';
  }
  if (_leisPenaisIds.contains(lei.id)) return 'leis-penais';
  final d = lei.descricao;
  if (RegExp(r'^LC\b|Lei Complementar', caseSensitive: false).hasMatch(d)) {
    return 'complementares';
  }
  if (d.startsWith('Decreto-Lei')) return 'decretos-leis';
  if (RegExp(r'^Decreto\b').hasMatch(d)) return 'decretos';
  if (d.contains('Medida Provisória') || RegExp(r'^MP\b').hasMatch(d)) {
    return 'medidas-provisorias';
  }
  if (_leisEspeciaisIds.contains(lei.id)) return 'leis-especiais';
  return 'ordinarias';
}

List<LeiPilulas> leisDaCategoriaPilulas(String categoria) {
  final lista = catalogoLeisPilulas
      .where(
        (lei) =>
            !ehConstituicaoAntiga(id: lei.id, sigla: lei.sigla) &&
            categoriaCatalogoPilulas(lei) == categoria,
      )
      .toList();
  return lista;
}

class CategoriaPilulas {
  const CategoriaPilulas(this.id, this.rotulo, this.icone, this.formato);
  final String id;
  final String rotulo;
  final IconData icone;

  final String formato;
}

const categoriasPilulas = <CategoriaPilulas>[
  CategoriaPilulas(
    'codigos',
    'Códigos principais',
    Icons.menu_book,
    'quadrado',
  ),
  CategoriaPilulas('estatutos', 'Estatutos', Icons.receipt_long, 'retangulo'),
  CategoriaPilulas('leis-penais', 'Leis Penais', Icons.gavel, 'lista'),
  CategoriaPilulas(
    'leis-especiais',
    'Leis Especiais',
    Icons.auto_awesome,
    'lista',
  ),
  CategoriaPilulas('ordinarias', 'Leis Ordinárias', Icons.description, 'lista'),
  CategoriaPilulas(
    'complementares',
    'Leis Complementares',
    Icons.description,
    'lista',
  ),
  CategoriaPilulas(
    'decretos-leis',
    'Decretos-Leis',
    Icons.receipt_long,
    'lista',
  ),
  CategoriaPilulas('decretos', 'Decretos', Icons.receipt_long, 'lista'),
  CategoriaPilulas(
    'medidas-provisorias',
    'Medidas Provisórias',
    Icons.schedule,
    'lista',
  ),
  CategoriaPilulas('oab', 'OAB', Icons.balance, 'lista'),
];

const corCategoriaPilulas = <String, Color>{
  'codigos': Color(0xFF2563EB),
  'estatutos': Color(0xFFD97706),
  'leis-penais': Color(0xFFDC2626),
  'leis-especiais': Color(0xFFE11D48),
  'ordinarias': Color(0xFF0891B2),
  'complementares': Color(0xFF4F46E5),
  'decretos-leis': Color(0xFFEA580C),
  'decretos': Color(0xFF0D9488),
  'medidas-provisorias': Color(0xFF7C3AED),
  'oab': Color(0xFFDB2777),
};

const itensCatalogoPilulas = <ItemCatalogoVacatio>[
  ItemCatalogoVacatio('Códigos', Icons.menu_book, Color(0xFF2563EB)),
  ItemCatalogoVacatio('Estatutos', Icons.receipt_long, Color(0xFFD97706)),
  ItemCatalogoVacatio('Leis Penais', Icons.gavel, Color(0xFFDC2626)),
  ItemCatalogoVacatio('OAB', Icons.balance, Color(0xFFDB2777)),
  ItemCatalogoVacatio('Ordinárias', Icons.description, Color(0xFF0891B2)),
  ItemCatalogoVacatio('Complementares', Icons.description, Color(0xFF4F46E5)),
  ItemCatalogoVacatio('Decretos', Icons.receipt_long, Color(0xFF0D9488)),
  ItemCatalogoVacatio('Decretos-Leis', Icons.receipt_long, Color(0xFFEA580C)),
  ItemCatalogoVacatio('Leis Especiais', Icons.auto_awesome, Color(0xFFE11D48)),
  ItemCatalogoVacatio('Medidas Provisórias', Icons.schedule, Color(0xFF7C3AED)),
];

const categoriaPilulasPorRotulo = <String, String>{
  'Códigos': 'codigos',
  'Estatutos': 'estatutos',
  'Leis Penais': 'leis-penais',
  'OAB': 'oab',
  'Ordinárias': 'ordinarias',
  'Complementares': 'complementares',
  'Decretos': 'decretos',
  'Decretos-Leis': 'decretos-leis',
  'Leis Especiais': 'leis-especiais',
  'Medidas Provisórias': 'medidas-provisorias',
};

const codigosPrincipaisPilulas = [
  'cf88',
  'cp',
  'cc',
  'cpc',
  'cpp',
  'clt',
  'ctn',
  'cdc',
  'ctb',
];

const rotuloCodigoPilulas = <String, String>{
  'cf88': 'Constituição',
  'cp': 'Penal',
  'cc': 'Civil',
  'cpc': 'Processo Civil',
  'cpp': 'Processo Penal',
  'ctn': 'Tributário',
  'cdc': 'Consumidor',
  'clt': 'Trabalho',
  'ctb': 'Trânsito',
  'ce': 'Eleitoral',
  'cpm': 'Penal Militar',
  'cppm': 'Processo Penal Militar',
  'cflor': 'Florestal',
  'ccom': 'Comercial',
  'cba': 'Aeronáutica',
  'cagua': 'Águas',
  'cmin': 'Minas',
  'ctel': 'Telecomunicações',
};

class ItemEmAltaPilulas {
  const ItemEmAltaPilulas({
    required this.leiId,
    required this.artigo,
    required this.titulo,
    required this.detalhe,
    required this.cor,
    required this.icone,
    this.numero,
    this.disponivel = false,
  });
  final String leiId;
  final String artigo;
  final String titulo;
  final String detalhe;
  final Color cor;
  final IconData icone;
  final int? numero;
  final bool disponivel;
}

const _candidatosEmAltaPilulas = <ItemEmAltaPilulas>[
  ItemEmAltaPilulas(
    leiId: 'cp',
    artigo: 'Art. 5º',
    titulo: 'Territorialidade',
    detalhe: 'Código Penal · 2 min 16 s',
    cor: Color(0xFFFF2E55),
    icone: Icons.gavel,
    numero: 5,
    disponivel: true,
  ),
  ItemEmAltaPilulas(
    leiId: 'cc',
    artigo: 'Art. 186',
    titulo: 'Ato ilícito',
    detalhe: 'Código Civil',
    cor: Color(0xFF3B82F6),
    icone: Icons.balance,
    numero: 186,
  ),
  ItemEmAltaPilulas(
    leiId: 'cf88',
    artigo: 'Art. 5º',
    titulo: 'Direitos e garantias',
    detalhe: 'Constituição Federal',
    cor: Color(0xFF22C55E),
    icone: Icons.account_balance,
    numero: 5,
  ),
  ItemEmAltaPilulas(
    leiId: 'cdc',
    artigo: 'Art. 6º',
    titulo: 'Direitos do consumidor',
    detalhe: 'Código de Defesa do Consumidor',
    cor: Color(0xFFF97316),
    icone: Icons.shopping_bag,
    numero: 6,
  ),
  ItemEmAltaPilulas(
    leiId: 'clt',
    artigo: 'Art. 3º',
    titulo: 'Empregado',
    detalhe: 'CLT',
    cor: Color(0xFF2DD4BF),
    icone: Icons.work,
    numero: 3,
  ),
];

List<ItemEmAltaPilulas> get emAltaPilulas => [
  for (final item in _candidatosEmAltaPilulas)
    () {
      final pilula = item.numero == null
          ? null
          : pilulaDisponivelArtigoDaLei(item.leiId, '${item.numero}');
      final areaId = leiAreaPilulas[item.leiId];
      final disponivel =
          pilula != null ||
          (totalPilulasPorLei[item.leiId] ?? 0) > 0 ||
          (areaId != null && (totalPilulasCatalogoPorArea[areaId] ?? 0) > 0);
      final base = item.detalhe.split(' · ').first;
      return ItemEmAltaPilulas(
        leiId: item.leiId,
        artigo: item.artigo,
        titulo: item.titulo,
        detalhe: pilula != null
            ? '$base · ${pilula.duracao}'
            : disponivel
            ? '$base · Pílula pronta'
            : base,
        cor: item.cor,
        icone: item.icone,
        numero: item.numero,
        disponivel: disponivel,
      );
    }(),
];

String _hexCor(Color cor) =>
    '#${(cor.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

Color _corDeHex(Object? valor) {
  final texto = valor?.toString().replaceAll('#', '') ?? '';
  final numero = int.tryParse(texto, radix: 16);
  if (numero == null || texto.length != 6) return const Color(0xFF5B3DF0);
  return Color(0xFF000000 | numero);
}

class PilulaSnapshotVacatio {
  const PilulaSnapshotVacatio({
    required this.pilulaId,
    required this.leiId,
    required this.leiNome,
    required this.artigoNumero,
    required this.artigoRotulo,
    required this.titulo,
    required this.cor,
    this.duracao,
    this.audioUrl,
    this.momento,
  });

  final String pilulaId;
  final String leiId;
  final String leiNome;
  final String artigoNumero;
  final String artigoRotulo;
  final String titulo;
  final Color cor;
  final String? duracao;
  final String? audioUrl;

  final DateTime? momento;

  PilulaSnapshotVacatio comMomento(DateTime valor) => PilulaSnapshotVacatio(
    pilulaId: pilulaId,
    leiId: leiId,
    leiNome: leiNome,
    artigoNumero: artigoNumero,
    artigoRotulo: artigoRotulo,
    titulo: titulo,
    cor: cor,
    duracao: duracao,
    audioUrl: audioUrl,
    momento: valor,
  );

  Map<String, dynamic> _campos() => {
    'pilula_id': pilulaId,
    'lei_id': leiId,
    'lei_nome': leiNome,
    'artigo_numero': artigoNumero,
    'artigo_rotulo': artigoRotulo,
    'titulo': titulo,
    'cor': _hexCor(cor),
    'duracao': duracao,
    'audio_url': audioUrl,
  };

  Map<String, dynamic> toJsonFavorito() => {
    ..._campos(),
    'criado_em': (momento ?? DateTime.now()).toUtc().toIso8601String(),
  };

  Map<String, dynamic> toJsonRecente() => {
    ..._campos(),
    'ultimo_acesso_em': (momento ?? DateTime.now()).toUtc().toIso8601String(),
  };

  static PilulaSnapshotVacatio? fromJson(Object? bruto) {
    if (bruto is! Map) return null;
    String texto(String chave) => bruto[chave]?.toString() ?? '';
    if (texto('pilula_id').isEmpty) return null;
    final momentoBruto = bruto['criado_em'] ?? bruto['ultimo_acesso_em'];
    return PilulaSnapshotVacatio(
      pilulaId: texto('pilula_id'),
      leiId: texto('lei_id'),
      leiNome: texto('lei_nome'),
      artigoNumero: texto('artigo_numero'),
      artigoRotulo: texto('artigo_rotulo'),
      titulo: texto('titulo'),
      cor: _corDeHex(bruto['cor']),
      duracao: bruto['duracao']?.toString(),
      audioUrl: bruto['audio_url']?.toString(),
      momento: DateTime.tryParse(momentoBruto?.toString() ?? ''),
    );
  }
}

class PilulasPessoaisVacatio {
  PilulasPessoaisVacatio({this.sincronizar = true});

  final bool sincronizar;

  static const chaveFavoritos = 'pilulas_favoritos_v1';
  static const chaveRecentes = 'pilulas_recentes_v1';
  static const chaveExcluidos = 'pilulas_favoritos_excluidos_v1';
  static const limiteRecentes = 30;

  Future<List<PilulaSnapshotVacatio>> _lerLocal(String chave) async {
    try {
      final bruto = await lerTextoComDono(chave);
      if (bruto == null || bruto.isEmpty) return [];
      final lista = jsonDecode(bruto);
      if (lista is! List) return [];
      return lista
          .map(PilulaSnapshotVacatio.fromJson)
          .whereType<PilulaSnapshotVacatio>()
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _gravarLocal(
    String chave,
    List<PilulaSnapshotVacatio> lista,
    bool favorito,
  ) async {
    try {
      await gravarTextoComDono(
        chave,
        jsonEncode([
          for (final item in lista)
            favorito ? item.toJsonFavorito() : item.toJsonRecente(),
        ]),
      );
    } catch (_) {
    }
  }

  Future<List<PilulaSnapshotVacatio>> lerFavoritosLocais() =>
      _lerLocal(chaveFavoritos);
  Future<List<PilulaSnapshotVacatio>> lerRecentesLocais() =>
      _lerLocal(chaveRecentes);

  SupabaseClient? get _cliente {
    if (!sincronizar) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<
    ({
      List<PilulaSnapshotVacatio> favoritos,
      List<PilulaSnapshotVacatio> recentes,
    })
  >
  carregar() async {
    final excluidos = (await lerListaComDono(chaveExcluidos)).toSet();
    final favLocal = (await lerFavoritosLocais())
        .where((f) => !excluidos.contains(f.pilulaId))
        .toList();
    final recLocal = await lerRecentesLocais();
    final cliente = _cliente;
    final usuario = cliente?.auth.currentUser;
    if (cliente == null || usuario == null) {
      return (favoritos: favLocal, recentes: recLocal);
    }
    try {
      for (final id in excluidos) {
        await cliente
            .from('pilulas_favoritos')
            .delete()
            .eq('user_id', usuario.id)
            .eq('pilula_id', id);
      }
      if (favLocal.isNotEmpty) {
        await cliente
            .from('pilulas_favoritos')
            .upsert(
              [
                for (final f in favLocal)
                  {'user_id': usuario.id, ...f.toJsonFavorito()},
              ],
              onConflict: 'user_id,pilula_id',
              ignoreDuplicates: true,
            );
      }
      if (recLocal.isNotEmpty) {
        await cliente
            .from('pilulas_recentes')
            .upsert(
              [
                for (final r in recLocal)
                  {'user_id': usuario.id, ...r.toJsonRecente()},
              ],
              onConflict: 'user_id,pilula_id',
              ignoreDuplicates: true,
            );
      }
      final favRemoto = await cliente
          .from('pilulas_favoritos')
          .select()
          .eq('user_id', usuario.id)
          .order('created_at', ascending: false)
          .limit(200);
      final recRemoto = await cliente
          .from('pilulas_recentes')
          .select()
          .eq('user_id', usuario.id)
          .order('ultimo_acesso_em', ascending: false)
          .limit(limiteRecentes);
      final favoritos = _juntar(favLocal, [
        for (final linha in favRemoto as List)
          if (PilulaSnapshotVacatio.fromJson(_linhaFavorito(linha))
              case final item?)
            if (!excluidos.contains(item.pilulaId)) item,
      ]);
      final recentes = _juntar(recLocal, [
        for (final linha in recRemoto as List)
          if (PilulaSnapshotVacatio.fromJson(linha) case final item?) item,
      ]).take(limiteRecentes).toList();
      await _gravarLocal(chaveFavoritos, favoritos, true);
      await _gravarLocal(chaveRecentes, recentes, false);
      return (favoritos: favoritos, recentes: recentes);
    } catch (_) {
      return (favoritos: favLocal, recentes: recLocal);
    }
  }

  Map<String, dynamic> _linhaFavorito(Object? linha) {
    if (linha is! Map) return const {};
    return {
      ...linha.cast<String, dynamic>(),
      'criado_em': linha['created_at'] ?? linha['criado_em'],
    };
  }

  List<PilulaSnapshotVacatio> _juntar(
    List<PilulaSnapshotVacatio> a,
    List<PilulaSnapshotVacatio> b,
  ) {
    final mapa = <String, PilulaSnapshotVacatio>{};
    for (final item in [...a, ...b]) {
      final atual = mapa[item.pilulaId];
      if (atual == null ||
          (item.momento ?? DateTime(0)).isAfter(atual.momento ?? DateTime(0))) {
        mapa[item.pilulaId] = item;
      }
    }
    return mapa.values.toList()..sort(
      (x, y) => (y.momento ?? DateTime(0)).compareTo(x.momento ?? DateTime(0)),
    );
  }

  Future<bool> alternarFavorita(PilulaSnapshotVacatio snapshot) async {
    final local = await lerFavoritosLocais();
    final existe = local.any((f) => f.pilulaId == snapshot.pilulaId);
    final agora = DateTime.now();
    final proxima = existe
        ? local.where((f) => f.pilulaId != snapshot.pilulaId).toList()
        : [snapshot.comMomento(agora), ...local];
    await _gravarLocal(chaveFavoritos, proxima, true);
    await registrarExclusaoFavorito(
      chaveExcluidos,
      snapshot.pilulaId,
      excluido: existe,
    );
    final cliente = _cliente;
    final usuario = cliente?.auth.currentUser;
    if (cliente != null && usuario != null) {
      try {
        if (existe) {
          await cliente
              .from('pilulas_favoritos')
              .delete()
              .eq('user_id', usuario.id)
              .eq('pilula_id', snapshot.pilulaId);
        } else {
          await cliente
              .from('pilulas_favoritos')
              .upsert(
                {
                  'user_id': usuario.id,
                  ...snapshot.comMomento(agora).toJsonFavorito(),
                  'created_at': agora.toUtc().toIso8601String(),
                },
                onConflict: 'user_id,pilula_id',
                ignoreDuplicates: true,
              );
        }
      } catch (_) {
      }
    }
    return !existe;
  }

  /// duplicar, no máximo [limiteRecentes].
  Future<List<PilulaSnapshotVacatio>> registrarRecente(
    PilulaSnapshotVacatio snapshot,
  ) async {
    final agora = DateTime.now();
    final proxima = [
      snapshot.comMomento(agora),
      ...(await lerRecentesLocais()).where(
        (r) => r.pilulaId != snapshot.pilulaId,
      ),
    ].take(limiteRecentes).toList();
    await _gravarLocal(chaveRecentes, proxima, false);
    final cliente = _cliente;
    final usuario = cliente?.auth.currentUser;
    if (cliente != null && usuario != null) {
      try {
        await cliente.from('pilulas_recentes').upsert({
          'user_id': usuario.id,
          ...snapshot.comMomento(agora).toJsonRecente(),
        }, onConflict: 'user_id,pilula_id');
      } catch (_) {
        // Fica no aparelho e sobe na próxima sincronização.
      }
    }
    return proxima;
  }
}

/// Artigo da lei vindo de vade_mecum_artigos no Supabase.
class ArtigoPilulas {
  const ArtigoPilulas({
    required this.numeroBruto,
    required this.numero,
    required this.sufixo,
    required this.texto,
    required this.capitulo,
  });
  final String numeroBruto;
  final int numero;
  final String sufixo;
  final String texto;
  final String capitulo;

  String get rotulo =>
      sufixo.isEmpty && numero <= 9 ? 'Art. $numeroº' : 'Art. $numeroBruto';
}
