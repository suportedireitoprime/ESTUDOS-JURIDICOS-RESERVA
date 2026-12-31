// Parte de resumos.dart, regra 598: arquivo gigante quebrado por

part of 'resumos.dart';

const corPainelResumos = Color(0xFF10B981);

/// correcao de Mason em 2026-12-23 pelo print do Cornell: o
/// painel usava a capa verde generica de Resumos e o titulo
/// verde, enquanto o card do Cornell no Inicio e azul. Cada
/// metodo tem imagem propria de painel e a cor do painel segue
/// a cor do card no Inicio, igual ao Aprenda em audio.
/// Conceituais mantem a capa verde de Resumos, que ja e a cor
/// do card dele. Retorna cor, cor clara do titulo e asset.
(Color, Color, String) visualPainelMetodoResumo(String? metodo) =>
    switch (metodo) {
      'cornell' => (
          const Color(0xFF2563EB),
          const Color(0xFF93C5FD),
          'assets/images/cornell-painel.webp'
        ),
      'feynman' => (
          const Color(0xFFF59E0B),
          const Color(0xFFFCD34D),
          'assets/images/feynman-painel.webp'
        ),
      'sq3r' => (
          const Color(0xFF0891B2),
          const Color(0xFF67E8F9),
          'assets/images/sq3r-painel.webp'
        ),
      'comparativas' => (
          const Color(0xFFDB2777),
          const Color(0xFFF9A8D4),
          'assets/images/comparativas-painel.webp'
        ),
      'fluxograma' => (
          const Color(0xFF65A30D),
          const Color(0xFFBEF264),
          'assets/images/fluxogramas-painel.webp'
        ),
      // Mapas e Palacio na Lei Seca, regra 656: cor propria
      // do formato e capa de Resumos, sem asset novo na build.
      'mapas' => (
          const Color(0xFF8A2BE2),
          const Color(0xFFD8B4FE),
          'assets/images/praticar/resumos-hero.webp'
        ),
      'palacio' => (
          const Color(0xFF6D28D9),
          const Color(0xFFC4B5FD),
          'assets/images/praticar/resumos-hero.webp'
        ),
      _ => (
          corPainelResumos,
          const Color(0xFF86EFAC),
          'assets/images/praticar/resumos-hero.webp'
        ),
    };

/// Metodo canonico dos Resumos, estrutura de Wesley em
/// 2026-12-23: cada metodo e uma funcao propria no servico
/// generico, resumo_<metodo>, para progresso, favorito e
/// concluido de um metodo nunca vazarem para o outro.
String metodoCanonicoResumo(String? metodo) => switch (metodo) {
      'cornell' => 'cornell',
      'feynman' => 'feynman',
      'sq3r' => 'sq3r',
      'comparativas' => 'comparativas',
      'fluxograma' => 'fluxograma',
      'mapas' => 'mapas',
      'palacio' => 'palacio',
      _ => 'conceituais',
    };

String funcaoEstruturaResumo(String? metodo) =>
    'resumo_${metodoCanonicoResumo(metodo)}';

String rotuloMetodoResumo(String? metodo) =>
    switch (metodoCanonicoResumo(metodo)) {
      'cornell' => 'Cornell',
      'feynman' => 'Feynman',
      'sq3r' => 'SQ3R',
      'comparativas' => 'Tabelas Comparativas',
      'fluxograma' => 'Fluxograma',
      'mapas' => 'Mapas Mentais',
      'palacio' => 'Palácio da Memória',
      _ => 'Conceitual',
    };

/// Chave do item na estrutura: id, area, tema e subtema
/// codificados, para Concluidos, Favoritos e Em Alta do
/// metodo reabrirem o topico certo sem tabela nova.
String chaveEstruturaResumo(ResumoJuridico resumo) => [
      resumo.id,
      resumo.area,
      resumo.tema,
      resumo.subtema ?? '',
    ].map(Uri.encodeComponent).join('|');

ResumoJuridico? resumoDaChaveEstruturaResumo(String chave) {
  final partes = chave.split('|');
  if (partes.length < 4) return null;
  try {
    final dec = partes.map(Uri.decodeComponent).toList();
    if (dec[1].isEmpty || dec[2].isEmpty) return null;
    return ResumoJuridico(
      id: dec[0],
      area: dec[1],
      tema: dec[2],
      subtema: dec[3].isEmpty ? null : dec[3],
    );
  } catch (_) {
    return null;
  }
}

/// Piloto Conceituais do Codigo Penal, artigos 1 a 5, com o
/// conteudo conceitual real ja conferido do artigo
/// (montarResumoArtigo sobre o piloto CP 1 a 20), nunca texto
/// inventado nesta tela. Fora de 1 a 5 devolve null.
ResumoJuridico? resumoConceitualCpResumo(int numero) {
  if (numero < 1 || numero > 5) return null;
  final conteudo = montarResumoArtigo(
    leiNome: 'Código Penal',
    siglaLei: 'CP',
    numeroArtigo: '$numero',
    tituloArtigo: '',
    capitulo: '',
    textoArtigo: '',
  );
  final markdown = StringBuffer()
    ..writeln('## Ideia central')
    ..writeln(conteudo.ideiaCentral)
    ..writeln()
    ..writeln(conteudo.complemento);
  for (final bloco in conteudo.blocos) {
    markdown
      ..writeln()
      ..writeln('## ${bloco.titulo}')
      ..writeln(bloco.texto);
  }
  markdown
    ..writeln()
    ..writeln('## Exemplo, ${conteudo.exemploTitulo}')
    ..writeln(conteudo.exemploTexto);
  if (conteudo.pegadinhas.isNotEmpty) {
    markdown
      ..writeln()
      ..writeln('## Pegadinhas');
    for (final pegadinha in conteudo.pegadinhas) {
      markdown.writeln('- **${pegadinha.titulo}.** ${pegadinha.texto}');
    }
  }
  return ResumoJuridico(
    id: 'cp-art-$numero-conceitual',
    area: 'Direito Penal',
    tema: 'Código Penal',
    subtema: 'Art. $numeroº, ${conteudo.titulo}',
    ordemSubtema: numero,
    markdown: markdown.toString(),
    termos: [
      for (final termo in conteudo.termos)
        '## ${termo.titulo}\n${termo.texto}',
    ].join('\n\n'),
  );
}

const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _borda = Color(0x1FFFFFFF);
const _muted = Color(0xFF9E9E9E);
const _vermelho = Color(0xFFCC1F3D);

String _txt(Object? v) => v?.toString().trim() ?? '';

int? _intOuNulo(Object? v) {
  if (v is num) return v.toInt();
  return int.tryParse(_txt(v));
}

/// Mesma normalizacao de busca das Areas do real, sem acento.
String normalizarTextoResumo(String s) {
  const de = 'àáâãäåèéêëìíîïòóôõöùúûüçñýÿ';
  const para = 'aaaaaaeeeeiiiiooooouuuucnyy';
  var r = s.toLowerCase();
  for (var i = 0; i < de.length; i++) {
    r = r.replaceAll(de[i], para[i]);
  }
  return r;
}

class AreaResumo {
  const AreaResumo({required this.area, required this.total});
  final String area;
  final int total;

  Map<String, dynamic> toJson() => {'area': area, 'total': total};
  factory AreaResumo.deJson(Map<String, dynamic> j) => AreaResumo(
        area: _txt(j['area']),
        total: _intOuNulo(j['total']) ?? 0,
      );
}

class TemaResumo {
  const TemaResumo({required this.tema, this.ordemTema, required this.total});
  final String tema;
  final int? ordemTema;
  final int total;

  Map<String, dynamic> toJson() =>
      {'tema': tema, 'ordem_tema': ordemTema, 'total': total};
  factory TemaResumo.deJson(Map<String, dynamic> j) => TemaResumo(
        tema: _txt(j['tema']),
        ordemTema: _intOuNulo(j['ordem_tema']),
        total: _intOuNulo(j['total']) ?? 0,
      );
}

/// Linha real de resumos_juridicos, mesmo ResumoRow do leitor real.
class ResumoJuridico {
  const ResumoJuridico({
    required this.id,
    required this.area,
    required this.tema,
    this.subtema,
    this.ordemSubtema,
    this.markdown,
    this.exemplos,
    this.termos,
    this.audioUrl,
    this.imageUrl,
  });
  final String id;
  final String area;
  final String tema;
  final String? subtema;
  final int? ordemSubtema;
  final String? markdown;
  final String? exemplos;
  final String? termos;
  final String? audioUrl;
  final String? imageUrl;

  String get titulo =>
      (subtema == null || subtema!.isEmpty) ? tema : subtema!;

  Map<String, dynamic> toJson() => {
        'id': id,
        'area': area,
        'tema': tema,
        'subtema': subtema,
        'ordem_subtema': ordemSubtema,
        'markdown': markdown,
        'exemplos': exemplos,
        'termos': termos,
        'audio_url': audioUrl,
        'imageUrl': imageUrl,
      };

  factory ResumoJuridico.deLinha(Map<String, dynamic> r) {
    String? ouNulo(Object? v) => _txt(v).isEmpty ? null : _txt(v);
    return ResumoJuridico(
      id: _txt(r['id']),
      area: _txt(r['area']),
      tema: _txt(r['tema']),
      subtema: ouNulo(r['subtema']),
      ordemSubtema: _intOuNulo(r['ordem_subtema']),
      markdown: ouNulo(r['markdown']),
      exemplos: ouNulo(r['exemplos']),
      termos: ouNulo(r['termos']),
      audioUrl: ouNulo(r['audio_url'] ?? r['audioUrl']),
      imageUrl: ouNulo(r['imageUrl'] ?? r['image_url']),
    );
  }
}

class PerguntaCornell {
  const PerguntaCornell({required this.pergunta, this.resposta = ''});
  final String pergunta;
  final String resposta;
}

class AnotacaoCornell {
  const AnotacaoCornell({required this.topico, required this.conteudo});
  final String topico;
  final String conteudo;
}

/// CornellContent de metodologias.ts.
class CornellResumo {
  const CornellResumo({
    this.palavrasChave = const [],
    this.perguntas = const [],
    this.anotacoes = const [],
    this.resumoGeral,
  });
  final List<String> palavrasChave;
  final List<PerguntaCornell> perguntas;
  final List<AnotacaoCornell> anotacoes;
  final String? resumoGeral;

  bool get vazio =>
      palavrasChave.isEmpty &&
      perguntas.isEmpty &&
      anotacoes.isEmpty &&
      (resumoGeral == null || resumoGeral!.isEmpty);

  factory CornellResumo.deMapa(Map<String, dynamic> m) {
    final perguntas = <PerguntaCornell>[];
    final brutoPerguntas = m['perguntas'];
    if (brutoPerguntas is List) {
      for (final p in brutoPerguntas) {
        if (p is Map) {
          final pergunta = _txt(p['pergunta']);
          if (pergunta.isNotEmpty) {
            perguntas.add(PerguntaCornell(
                pergunta: pergunta, resposta: _txt(p['resposta'])));
          }
        } else if (_txt(p).isNotEmpty) {
          perguntas.add(PerguntaCornell(pergunta: _txt(p)));
        }
      }
    }
    final anotacoes = <AnotacaoCornell>[];
    final brutoAnotacoes = m['anotacoes'];
    if (brutoAnotacoes is List) {
      for (final a in brutoAnotacoes) {
        if (a is Map && _txt(a['conteudo']).isNotEmpty) {
          anotacoes.add(AnotacaoCornell(
              topico: _txt(a['topico']), conteudo: _txt(a['conteudo'])));
        }
      }
    }
    final palavras = <String>[];
    final brutoPalavras = m['palavras_chave'];
    if (brutoPalavras is List) {
      palavras.addAll(brutoPalavras.map(_txt).where((e) => e.isNotEmpty));
    }
    return CornellResumo(
      palavrasChave: palavras,
      perguntas: perguntas,
      anotacoes: anotacoes,
      resumoGeral:
          _txt(m['resumo_geral']).isEmpty ? null : _txt(m['resumo_geral']),
    );
  }
}

class PontoFeynman {
  const PontoFeynman({required this.titulo, required this.texto});
  final String titulo;
  final String texto;
}

/// FeynmanContent de metodologias.ts.
class FeynmanResumo {
  const FeynmanResumo({
    this.conceito = '',
    this.explicacaoSimples = '',
    this.lacunas = const [],
    this.analogias = const [],
    this.revisaoFinal,
  });
  final String conceito;
  final String explicacaoSimples;
  final List<PontoFeynman> lacunas;
  final List<PontoFeynman> analogias;
  final String? revisaoFinal;

  bool get vazio =>
      conceito.isEmpty &&
      explicacaoSimples.isEmpty &&
      lacunas.isEmpty &&
      analogias.isEmpty &&
      (revisaoFinal == null || revisaoFinal!.isEmpty);

  factory FeynmanResumo.deMapa(Map<String, dynamic> m) {
    List<PontoFeynman> pontos(Object? bruto, String chaveTitulo,
        String chaveTexto) {
      final lista = <PontoFeynman>[];
      if (bruto is List) {
        for (final item in bruto) {
          if (item is Map) {
            final titulo = _txt(item[chaveTitulo]);
            final texto = _txt(item[chaveTexto]);
            if (titulo.isNotEmpty || texto.isNotEmpty) {
              lista.add(PontoFeynman(titulo: titulo, texto: texto));
            }
          }
        }
      }
      return lista;
    }

    return FeynmanResumo(
      conceito: _txt(m['conceito']),
      explicacaoSimples: _txt(m['explicacao_simples']),
      lacunas: pontos(m['lacunas'], 'ponto', 'explicacao'),
      analogias: pontos(m['analogias'], 'analogia', 'relacao'),
      revisaoFinal:
          _txt(m['revisao_final']).isEmpty ? null : _txt(m['revisao_final']),
    );
  }
}

class MetodologiasResumo {
  const MetodologiasResumo({this.cornell, this.feynman});
  final CornellResumo? cornell;
  final FeynmanResumo? feynman;

  /// Linhas reais de resumo_metodologias: metodo e conteudo jsonb.
  factory MetodologiasResumo.deLinhas(List<Map<String, dynamic>> linhas) {
    CornellResumo? cornell;
    FeynmanResumo? feynman;
    for (final linha in linhas) {
      final conteudo = linha['conteudo'];
      final mapa = conteudo is Map
          ? conteudo.cast<String, dynamic>()
          : conteudo is String && conteudo.isNotEmpty
              ? (jsonDecode(conteudo) as Map).cast<String, dynamic>()
              : null;
      if (mapa == null) continue;
      if (_txt(linha['metodo']) == 'cornell') {
        final c = CornellResumo.deMapa(mapa);
        if (!c.vazio) cornell = c;
      } else if (_txt(linha['metodo']) == 'feynman') {
        final f = FeynmanResumo.deMapa(mapa);
        if (!f.vazio) feynman = f;
      }
    }
    return MetodologiasResumo(cornell: cornell, feynman: feynman);
  }
}

/// Agrupa areas com total, ordenado por nome, igual as Areas do real.
List<AreaResumo> agruparAreasResumo(List<Map<String, dynamic>> linhas) {
  final mapa = <String, int>{};
  for (final linha in linhas) {
    final area = _txt(linha['area']);
    if (area.isEmpty) continue;
    mapa[area] = (mapa[area] ?? 0) + 1;
  }
  final lista = mapa.entries
      .map((e) => AreaResumo(area: e.key, total: e.value))
      .toList()
    ..sort((a, b) => a.area.compareTo(b.area));
  return lista;
}

/// Agrupa temas com total e ordem_tema, mesma ordenacao do real.
List<TemaResumo> agruparTemasResumo(List<Map<String, dynamic>> linhas) {
  final mapa = <String, TemaResumo>{};
  for (final linha in linhas) {
    final tema = _txt(linha['tema']);
    if (tema.isEmpty) continue;
    final anterior = mapa[tema];
    mapa[tema] = TemaResumo(
      tema: tema,
      ordemTema: anterior?.ordemTema ?? _intOuNulo(linha['ordem_tema']),
      total: (anterior?.total ?? 0) + 1,
    );
  }
  final lista = mapa.values.toList()
    ..sort((a, b) {
      if (a.ordemTema != null && b.ordemTema != null) {
        return a.ordemTema!.compareTo(b.ordemTema!);
      }
      if (a.ordemTema != null) return -1;
      if (b.ordemTema != null) return 1;
      return a.tema.compareTo(b.tema);
    });
  return lista;
}

/// Ordem dos subtemas: ordem_subtema crescente sem nulo na frente,
/// depois nome, igual a consulta do real.
List<ResumoJuridico> ordenarSubtemasResumo(List<ResumoJuridico> lista) {
  final copia = [...lista]
    ..sort((a, b) {
      final oa = a.ordemSubtema;
      final ob = b.ordemSubtema;
      if (oa != null && ob != null && oa != ob) return oa.compareTo(ob);
      if (oa != null && ob == null) return -1;
      if (oa == null && ob != null) return 1;
      return a.titulo.compareTo(b.titulo);
    });
  return copia;
}

void _exigirChave() {
  if (supabaseAnonKeyVacatio.isEmpty) {
    throw StateError('Chave publica nao configurada nesta build.');
  }
}

/// Varredura paginada de 1000 em 1000, igual as Areas e Temas do
/// real, para contar sem baixar markdown de todo mundo.
Future<List<Map<String, dynamic>>> _varrerResumos(
    String select, Map<String, Object> filtros) async {
  _exigirChave();
  final linhas = <Map<String, dynamic>>[];
  var de = 0;
  const passo = 1000;
  while (true) {
    dynamic q = Supabase.instance.client.from('resumos_juridicos').select(select);
    filtros.forEach((k, v) => q = q.eq(k, v));
    final data =
        await q.range(de, de + passo - 1).timeout(const Duration(seconds: 15));
    final pagina = (data as List).cast<Map<String, dynamic>>();
    linhas.addAll(pagina);
    if (pagina.length < passo) break;
    de += passo;
  }
  return linhas;
}

Future<List<AreaResumo>> carregarAreasResumos() async {
  _exigirChave();
  try {
    final data = await Supabase.instance.client
        .rpc('get_resumos_areas_counts')
        .timeout(const Duration(seconds: 12));
    final areas = (data as List)
        .cast<Map<String, dynamic>>()
        .map(AreaResumo.deJson)
        .where((a) => a.area.isNotEmpty && a.total > 0)
        .toList()
      ..sort((a, b) => a.area.compareTo(b.area));
    if (areas.isNotEmpty) return areas;
  } catch (_) {
    // RPC ausente no banco novo nao pode zerar a tela.
  }
  return agruparAreasResumo(await _varrerResumos('area', const {}));
}

Future<List<TemaResumo>> carregarTemasResumos(String area) async {
  _exigirChave();
  try {
    final data = await Supabase.instance.client
        .rpc('get_resumos_temas_counts', params: {'p_area': area})
        .timeout(const Duration(seconds: 12));
    final temas = (data as List)
        .cast<Map<String, dynamic>>()
        .map(TemaResumo.deJson)
        .where((t) => t.tema.isNotEmpty && t.total > 0)
        .toList();
    if (temas.isNotEmpty) return temas;
  } catch (_) {
    // Sem RPC, a varredura da propria tabela continua valendo.
  }
  return agruparTemasResumo(
      await _varrerResumos('tema, ordem_tema', {'area': area}));
}

/// Busca no banco por materia, tema e topico. A reserva local entra
/// na tela e cobre o preview sem chave.
Future<List<ResumoJuridico>> buscarResumosBanco(String termo) async {
  _exigirChave();
  final limpo = termo.trim().replaceAll('%', '').replaceAll(',', ' ');
  if (limpo.length < 2) return const [];
  final data = await Supabase.instance.client
      .from('resumos_juridicos')
      .select('id, area, tema, subtema, ordem_subtema')
      .or('area.ilike.%$limpo%,tema.ilike.%$limpo%,subtema.ilike.%$limpo%')
      .limit(80)
      .timeout(const Duration(seconds: 12));
  return (data as List)
      .cast<Map<String, dynamic>>()
      .map(ResumoJuridico.deLinha)
      .where((r) => r.id.isNotEmpty)
      .toList();
}

/// Completa um resumo vindo da reserva, favorito ou recente.
Future<ResumoJuridico?> carregarResumoCompleto({
  String id = '',
  String area = '',
  String tema = '',
  String subtema = '',
}) async {
  _exigirChave();
  dynamic consulta = Supabase.instance.client
      .from('resumos_juridicos')
      .select('id, area, tema, subtema, ordem_subtema, markdown, exemplos, termos');
  if (id.trim().isNotEmpty) {
    consulta = consulta.eq('id', id.trim());
  } else {
    if (area.isNotEmpty) consulta = consulta.eq('area', area);
    if (tema.isNotEmpty) consulta = consulta.eq('tema', tema);
    if (subtema.isNotEmpty) consulta = consulta.eq('subtema', subtema);
  }
  final linha = await consulta
      .limit(1)
      .maybeSingle()
      .timeout(const Duration(seconds: 12));
  if (linha == null) return null;
  return ResumoJuridico.deLinha((linha as Map).cast<String, dynamic>());
}

Future<List<ResumoJuridico>> carregarSubtemasResumos(
    String area, String tema) async {
  _exigirChave();
  final data = await paginarPostgrest(
    (inicio, fim) => Supabase.instance.client
        .from('resumos_juridicos')
        // Lista leve: titulo e ordem. O texto completo vem
        // so do topico aberto, pelo R2 ou carregarResumoCompleto.
        .select('id, area, tema, subtema, ordem_subtema')
        .eq('area', area)
        .eq('tema', tema)
        .order('ordem_subtema', ascending: true, nullsFirst: false)
        .order('subtema', ascending: true)
        .order('id', ascending: true)
        .range(inicio, fim)
        .timeout(const Duration(seconds: 15)),
    tamanhoPagina: 400,
  );
  return ordenarSubtemasResumo((data as List)
      .cast<Map<String, dynamic>>()
      .map(ResumoJuridico.deLinha)
      .where((r) => r.id.isNotEmpty)
      .toList());
}

Future<MetodologiasResumo> carregarMetodologiasResumo(String resumoId) async {
  _exigirChave();
  final data = await Supabase.instance.client
      .from('resumo_metodologias')
      .select('metodo, conteudo')
      .eq('resumo_id', resumoId)
      .limit(10)
      .timeout(const Duration(seconds: 12));
  return MetodologiasResumo.deLinhas(
      (data as List).cast<Map<String, dynamic>>());
}

class GeracaoMetodoResumoException implements Exception {
  const GeracaoMetodoResumoException(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

/// Prompt igual ao gerarViaOmni do real.
String promptMetodologiaResumo(ResumoJuridico resumo, String metodo) {
  // Texto com teto: resumo gigante nao vira custo gigante.
  final markdown = resumo.markdown ?? '';
  final texto =
      markdown.length > 20000 ? markdown.substring(0, 20000) : markdown;
  var prompt =
      'LEGISLAÇÃO: ${resumo.area} / ${resumo.tema} / ${resumo.subtema}\nRESUMO ORIGINAL: $texto\n\n';
  if (metodo == 'cornell') {
    prompt += 'Crie um resumo usando o Método Cornell. Retorne ESTRITAMENTE JSON:\n'
        '{\n'
        '  "palavras_chave": ["...", "..."],\n'
        '  "perguntas": [\n'
        '    { "pergunta": "...", "resposta": "..." }\n'
        '  ],\n'
        '  "anotacoes": [\n'
        '    { "topico": "...", "conteudo": "..." }\n'
        '  ],\n'
        '  "resumo_geral": "..."\n'
        '}';
  } else {
    prompt += 'Crie um resumo usando a Técnica Feynman. Retorne ESTRITAMENTE JSON:\n'
        '{\n'
        '  "conceito": "...",\n'
        '  "explicacao_simples": "...",\n'
        '  "lacunas": [\n'
        '    { "ponto": "...", "explicacao": "..." }\n'
        '  ],\n'
        '  "analogias": [\n'
        '    { "analogia": "...", "relacao": "..." }\n'
        '  ],\n'
        '  "revisao_final": "..."\n'
        '}';
  }
  return prompt;
}

/// Extrai o JSON da resposta, igual ao real: sem bloco markdown,
/// do primeiro { ao ultimo }.
Map<String, dynamic> jsonMetodologiaResumo(String texto) {
  var limpo = texto.replaceAll('```json', '').replaceAll('```', '').trim();
  final inicio = limpo.indexOf('{');
  final fim = limpo.lastIndexOf('}');
  if (inicio >= 0 && fim >= inicio) limpo = limpo.substring(inicio, fim + 1);
  final dec = jsonDecode(limpo);
  if (dec is! Map) {
    throw const GeracaoMetodoResumoException(
        'Não foi possível gerar agora. Tente novamente.');
  }
  return dec.cast<String, dynamic>();
}

/// Gera o metodo que falta e grava em resumo_metodologias.
/// Destino, modelo, Premium e cota diaria sao do servidor. Antes de
/// gerar, confere se outro aparelho ja gerou: metodo pronto nao se
/// paga de novo.
Future<Map<String, dynamic>> gerarMetodologiaResumoSupabase(
    ResumoJuridico resumo, String metodo) async {
  _exigirChave();
  final cliente = Supabase.instance.client;
  final sessao = cliente.auth.currentSession;
  if (sessao == null) {
    throw const GeracaoMetodoResumoException(
        'Entre na sua conta para gerar este método.');
  }
  try {
    final pronto = await cliente
        .from('resumo_metodologias')
        .select('conteudo')
        .eq('resumo_id', resumo.id)
        .eq('metodo', metodo)
        .maybeSingle()
        .timeout(const Duration(seconds: 12));
    final conteudoPronto = pronto?['conteudo'];
    if (conteudoPronto is Map && conteudoPronto.isNotEmpty) {
      return conteudoPronto.cast<String, dynamic>();
    }
  } catch (_) {
    // Leitura do cache falhando nao gera sozinha sem trava: a geracao
    // abaixo passa pela cota do servidor e grava com upsert unico.
  }
  Object? dados;
  try {
    final res = await cliente.functions.invoke(
      'assistente-juridica',
      headers: {'Authorization': 'Bearer ${sessao.accessToken}'},
      body: corpoIaServidorVacatio(recurso: 'resumos', mensagens: [
        {
          'role': 'system',
          'content':
              'Você é um professor de direito muito didático. Escreva em português do Brasil com acentuação completa e correta em todas as palavras, nunca sem acentos. Retorne apenas JSON puro sem blocos de markdown.',
        },
        {
          'role': 'user',
          'content': promptMetodologiaResumo(resumo, metodo),
        },
      ]),
    ).timeout(const Duration(seconds: 120));
    dados = res.data;
  } on FunctionException catch (e) {
    if (e.status == 403) {
      throw const GeracaoMetodoResumoException(
          'A geração de métodos é um recurso Premium.');
    }
    if (e.status == 429) {
      throw const GeracaoMetodoResumoException(
          'Você atingiu o limite de geração de hoje. Tente de novo amanhã.');
    }
    throw const GeracaoMetodoResumoException(
        'Não foi possível gerar agora. Tente novamente.');
  } catch (_) {
    throw const GeracaoMetodoResumoException(
        'Não foi possível gerar agora. Tente novamente.');
  }
  if (dados is String) {
    try {
      dados = jsonDecode(dados);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'resumos'); }
  }
  var texto = '';
  if (dados is Map) {
    if (dados['error'] != null) {
      throw const GeracaoMetodoResumoException(
          'Não foi possível gerar agora. Tente novamente.');
    }
    final escolhas = dados['choices'];
    if (escolhas is List && escolhas.isNotEmpty && escolhas.first is Map) {
      final mensagem = (escolhas.first as Map)['message'];
      if (mensagem is Map) texto = '${mensagem['content'] ?? ''}'.trim();
    }
    if (texto.isEmpty) {
      texto = '${dados['reply'] ?? dados['text'] ?? ''}'.trim();
    }
  }
  if (texto.isEmpty) {
    throw const GeracaoMetodoResumoException(
        'Não foi possível gerar agora. Tente novamente.');
  }
  final conteudo = jsonMetodologiaResumo(texto);
  final valido = metodo == 'cornell'
      ? !CornellResumo.deMapa(conteudo).vazio
      : !FeynmanResumo.deMapa(conteudo).vazio;
  if (!valido) {
    throw const GeracaoMetodoResumoException(
        'Não foi possível gerar agora. Tente novamente.');
  }
  // Grava para a proxima abertura vir da base. Upsert na chave unica
  // resumo e metodo: dois aparelhos gerando juntos gravam uma linha
  // so, e falha de gravacao nao faz gerar e pagar de novo na mesma
  // leitura, o metodo aparece agora e a conferencia anterior pega o
  // pronto na proxima abertura.
  try {
    // ignoreDuplicates: grava so se ainda nao existe, nunca
    // sobrescreve metodo pronto de outra pessoa. A policy do
    // banco fecha o UPDATE para admin, auditoria 2026-12-31.
    await cliente.from('resumo_metodologias').upsert(
      {
        'resumo_id': resumo.id,
        'metodo': metodo,
        'conteudo': conteudo,
      },
      onConflict: 'resumo_id,metodo',
      ignoreDuplicates: true,
    ).timeout(const Duration(seconds: 15));
  } catch (erro, stack) { registrarErroEstudos(erro, stack, 'resumos'); }
  return conteudo;
}

typedef GeradorMetodologiaResumo = Future<Map<String, dynamic>> Function(
    ResumoJuridico resumo, String metodo);

typedef CarregadorAreasResumo = Future<List<AreaResumo>> Function();
typedef CarregadorTemasResumo = Future<List<TemaResumo>> Function(String area);
typedef CarregadorSubtemasResumo = Future<List<ResumoJuridico>> Function(
    String area, String tema);
typedef CarregadorMetodologiasResumo = Future<MetodologiasResumo> Function(
    String resumoId);

