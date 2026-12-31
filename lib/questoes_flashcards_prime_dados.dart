// Parte de questoes_flashcards_prime.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar questoes_flashcards_prime.dart.

part of 'questoes_flashcards_prime.dart';

const corFundoPraticarCinza = Color(0xFF181819);
const corCartaoFlashcardRoxo = Color(0xFFC7B3FF);

/// Colunas que a sessao de questoes realmente usa. Consulta de
/// questoes nunca pede a linha inteira: a tabela guarda campos
/// pesados que a tela nao le e cada toque pagava esse peso.
const colunasQuestaoPrimeEstudos =
    'id,cargo,cargo_id,nivel,disciplina,assunto,tema_central,ano,banca,orgao,prova,texto_associado,imagem_url,enunciado,alt_a,alt_b,alt_c,alt_d,alt_e,gabarito_oficial,gabarito_comentado,comentario_ia,correct_comment,incorrect_comment,base_legal,lei_slug,artigo_numero';

/// Cor viva de cada area no flashcard. Ambiental e verde, ordem de
/// Mason em 2026-12-21, nunca azul nem roxo generico para tudo.
Color corAreaFlashcard(String? area) {
  final a = (area ?? '').toLowerCase();
  if (a.contains('ambient')) return const Color(0xFF22C55E);
  if (a.contains('constitucional')) return const Color(0xFF3B82F6);
  if (a.contains('processo penal') || a.contains('processual penal')) {
    return const Color(0xFFF97316);
  }
  if (a.contains('penal')) return const Color(0xFFEF4444);
  if (a.contains('processo civil') || a.contains('processual civil')) {
    return const Color(0xFF06B6D4);
  }
  if (a.contains('civil')) return const Color(0xFF0EA5E9);
  if (a.contains('trabalh')) return const Color(0xFFF59E0B);
  if (a.contains('tribut')) return const Color(0xFFA855F7);
  if (a.contains('administrativ')) return const Color(0xFFEAB308);
  if (a.contains('consumidor')) return const Color(0xFFEC4899);
  if (a.contains('empresarial')) return const Color(0xFF6366F1);
  if (a.contains('eleitoral')) return const Color(0xFF2563EB);
  if (a.contains('previdenci')) return const Color(0xFF8B5CF6);
  if (a.contains('humanos')) return const Color(0xFF14B8A6);
  return corCartaoFlashcardRoxo;
}

String _s(Object? v) => v?.toString().trim() ?? '';
int? _i(Object? v) => v is num ? v.toInt() : int.tryParse(_s(v));
List<Map<String, dynamic>> _linhas(Object? v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : const [];
List<String> _lista(Object? v) => v is List
    ? v.map(_s).where((e) => e.isNotEmpty).toList()
    : _s(v)
          .split(RegExp(r'[,|]'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

/// Segmento derivado de cargo, nivel, orgao e prova. Nao existe coluna
/// segmento confiavel na tabela questoes, entao a mesma regra vale na
/// consulta direta, nas contagens de reserva e na RPC da migration 003.
bool segmentoQuestaoPrimeCombina(String campo, String segmento) {
  final texto = campo.toLowerCase();
  bool contem(List<String> termos) => termos.any(texto.contains);
  return switch (segmento) {
    'conceituais' => contem(['conceitu', 'faculdade', 'teoria', 'fundamento']),
    'concursos' => contem(['concurso']),
    'policiais' => contem([
      'policia',
      'polícia',
      'policial',
      'carreira policial',
    ]),
    'oab' => contem(['oab', 'exame de ordem', 'ordem dos advogados']),
    _ => texto.contains(segmento.toLowerCase()),
  };
}

/// Contagens da gaveta de filtros a partir de linhas reais da tabela
/// questoes, no mesmo formato da RPC questoes_filtro_counts: total,
/// segmentos, disciplinas, assuntos, bancas e anos. Cada dimensao conta
/// aplicando os outros filtros e ignorando o proprio, para a pessoa
/// conseguir trocar a selecao sem a opcao sumir. Assunto selecionado e o
/// principal da gaveta, por isso casa por trecho em assunto ou
/// tema_central. Disciplina e banca casam exatas, ano casa exato.
class _LinhaContagemQuestoes {
  const _LinhaContagemQuestoes({
    required this.disciplina,
    required this.disciplinaLower,
    required this.assunto,
    required this.assuntoLower,
    required this.materia,
    required this.materiaLower,
    required this.temaLower,
    required this.banca,
    required this.bancaLower,
    required this.ano,
    required this.campoLower,
    required this.segmentosMask,
  });
  final String disciplina;
  final String disciplinaLower;
  final String assunto;
  final String assuntoLower;
  final String materia;
  final String materiaLower;
  final String temaLower;
  final String banca;
  final String bancaLower;
  final int? ano;
  final String campoLower;
  final int segmentosMask;
}

const _segmentosContagemQuestoes = <String>[
  'conceituais',
  'concursos',
  'policiais',
  'oab',
];

/// Linhas normalizadas uma vez por lista: sem isto, cada contagem
/// remontava texto de segmento, minusculas e comparacoes para as
/// 18.815 questoes em varias passadas, e o prefetch por materia
/// repetia isso 23 vezes na thread da tela, piscando o catalogo.
final _linhasContagemQuestoesCache =
    Expando<List<_LinhaContagemQuestoes>>('linhasContagemQuestoes');

Map<String, dynamic> contagensFiltroQuestoesPrime(
  List<Map<String, dynamic>> linhas, {
  List<String> segmentos = const [],
  List<String> disciplinas = const [],
  List<String> materias = const [],
  List<String> assuntos = const [],
  List<int> anos = const [],
  List<String> bancas = const [],
}) {
  var normalizadas = _linhasContagemQuestoesCache[linhas];
  if (normalizadas == null) {
    normalizadas = [
      for (final r in linhas)
        () {
          final disciplina = _s(r['disciplina']);
          final assuntoBruto = _s(r['assunto']);
          final tema = _s(r['tema_central'] ?? r['tema']);
          final assunto = assuntoBruto.isNotEmpty ? assuntoBruto : tema;
          final banca = _s(r['banca']);
          final campo = [r['cargo'], r['nivel'], r['orgao'], r['prova']]
              .map(_s)
              .join(' ');
          var mask = 0;
          for (var i = 0; i < _segmentosContagemQuestoes.length; i++) {
            if (segmentoQuestaoPrimeCombina(
              campo,
              _segmentosContagemQuestoes[i],
            )) {
              mask |= 1 << i;
            }
          }
          return _LinhaContagemQuestoes(
            disciplina: disciplina,
            disciplinaLower: disciplina.toLowerCase(),
            assunto: assunto,
            assuntoLower: assunto.toLowerCase(),
            materia: tema,
            materiaLower: tema.toLowerCase(),
            temaLower: tema.toLowerCase(),
            banca: banca,
            bancaLower: banca.toLowerCase(),
            ano: _i(r['ano']),
            campoLower: campo.toLowerCase(),
            segmentosMask: mask,
          );
        }(),
    ];
    _linhasContagemQuestoesCache[linhas] = normalizadas;
  }
  final disciplinasLower = {
    for (final d in disciplinas) d.trim().toLowerCase(),
  };
  final materiasLower = {
    for (final m in materias) m.trim().toLowerCase(),
  };
  final assuntosLower = [
    for (final a in assuntos) a.trim().toLowerCase(),
  ];
  final bancasLower = {for (final b in bancas) b.trim().toLowerCase()};
  final anosSet = anos.toSet();
  var segmentosMaskFiltro = 0;
  final segmentosDesconhecidos = <String>[];
  for (final s in segmentos) {
    final i = _segmentosContagemQuestoes.indexOf(s);
    if (i >= 0) {
      segmentosMaskFiltro |= 1 << i;
    } else {
      segmentosDesconhecidos.add(s.toLowerCase());
    }
  }
  var total = 0;
  final segmentosMapa = <String, int>{
    for (final s in _segmentosContagemQuestoes) s: 0,
  };
  final disciplinasMapa = <String, int>{};
  final materiasMapa = <String, int>{};
  final assuntosMapa = <String, int>{};
  final bancasMapa = <String, int>{};
  final anosMapa = <String, int>{};
  // Uma passada so: cada dimensao conta aplicando os outros filtros
  // e ignorando o proprio, igual ao formato da RPC.
  for (final l in normalizadas) {
    final okSegmento =
        segmentos.isEmpty ||
        (l.segmentosMask & segmentosMaskFiltro) != 0 ||
        segmentosDesconhecidos.any(l.campoLower.contains);
    final okDisciplina =
        disciplinasLower.isEmpty ||
        disciplinasLower.contains(l.disciplinaLower);
    final okMateria =
        materiasLower.isEmpty || materiasLower.contains(l.materiaLower);
    final okAssunto =
        assuntosLower.isEmpty ||
        assuntosLower.any(
          (a) =>
              l.assuntoLower == a ||
              l.assuntoLower.startsWith('$a >') ||
              l.temaLower == a,
        );
    final okBanca = bancasLower.isEmpty || bancasLower.contains(l.bancaLower);
    final okAno = anosSet.isEmpty || anosSet.contains(l.ano);
    if (okSegmento && okDisciplina && okMateria && okAssunto && okBanca && okAno) {
      total++;
    }
    if (okDisciplina && okMateria && okAssunto && okBanca && okAno) {
      for (var i = 0; i < _segmentosContagemQuestoes.length; i++) {
        if ((l.segmentosMask & (1 << i)) != 0) {
          final s = _segmentosContagemQuestoes[i];
          segmentosMapa[s] = segmentosMapa[s]! + 1;
        }
      }
    }
    if (okSegmento && okMateria && okAssunto && okBanca && okAno &&
        l.disciplina.isNotEmpty) {
      disciplinasMapa[l.disciplina] =
          (disciplinasMapa[l.disciplina] ?? 0) + 1;
    }
    if (okSegmento && okDisciplina && okAssunto && okBanca && okAno &&
        l.materia.isNotEmpty) {
      materiasMapa[l.materia] = (materiasMapa[l.materia] ?? 0) + 1;
    }
    if (okSegmento && okDisciplina && okMateria && okBanca && okAno &&
        l.assunto.isNotEmpty) {
      assuntosMapa[l.assunto] = (assuntosMapa[l.assunto] ?? 0) + 1;
    }
    if (okSegmento && okDisciplina && okMateria && okAssunto && okAno &&
        l.banca.isNotEmpty) {
      bancasMapa[l.banca] = (bancasMapa[l.banca] ?? 0) + 1;
    }
    if (okSegmento && okDisciplina && okMateria && okAssunto && okBanca && l.ano != null) {
      final k = l.ano.toString();
      anosMapa[k] = (anosMapa[k] ?? 0) + 1;
    }
  }
  return {
    'total': total,
    'segmentos': segmentosMapa,
    'disciplinas': disciplinasMapa,
    'materias': materiasMapa,
    'assuntos': assuntosMapa,
    'bancas': bancasMapa,
    'anos': anosMapa,
  };
}

class QuestaoPrime {
  const QuestaoPrime({
    required this.id,
    required this.enunciado,
    required this.alternativas,
    required this.gabarito,
    this.disciplina,
    this.assunto,
    this.tema,
    this.nivel,
    this.ano,
    this.banca,
    this.orgao,
    this.prova,
    this.textoAssociado,
    this.imagemUrl,
    this.explicacao,
    this.comentarioIncorretas,
    this.baseLegal,
    this.leiSlug,
    this.artigoNumero,
    this.leiNome,
    this.segmento,
    this.cargo,
    this.origem = 'questoes',
  });
  final String id;
  final String enunciado;
  final Map<String, String> alternativas;
  final String gabarito;
  final String? disciplina;
  final String? assunto;
  final String? tema;
  final String? nivel;
  final int? ano;
  final String? banca;
  final String? orgao;
  final String? prova;
  final String? textoAssociado;
  final String? imagemUrl;
  final String? explicacao;
  final String? comentarioIncorretas;
  final String? baseLegal;
  final String? leiSlug;
  final String? artigoNumero;
  final String? leiNome;
  final String? segmento;
  final String? cargo;
  final String origem;

  factory QuestaoPrime.fromJson(Map<String, dynamic> r) {
    final payload = r['payload'] is Map
        ? Map<String, dynamic>.from(r['payload'] as Map)
        : const <String, dynamic>{};
    final resposta = r['resposta_correta'] is Map
        ? Map<String, dynamic>.from(r['resposta_correta'] as Map)
        : const <String, dynamic>{};
    final alt = <String, String>{};
    for (final letra in const ['a', 'b', 'c', 'd', 'e']) {
      final texto = _s(r['alt_$letra'] ?? r['alternativa_$letra']);
      if (texto.isNotEmpty) alt[letra] = texto;
    }
    final opcoes = payload['opcoes'] ?? r['opcoes'] ?? r['alternativas'] ?? r['options'];
    if (opcoes is List) {
      for (var i = 0; i < opcoes.length && i < 5; i++) {
        final o = opcoes[i];
        if (o is Map) {
          final id = _s(o['id'] ?? o['letra']).toLowerCase();
          final letra = id.isEmpty ? 'abcde'[i] : id[0];
          final texto = _s(o['texto'] ?? o['label'] ?? o['alternativa']);
          if (texto.isNotEmpty) alt[letra] = texto;
        } else if (_s(o).isNotEmpty) {
          alt['abcde'[i]] = _s(o);
        }
      }
    } else if (opcoes is Map) {
      opcoes.forEach((k, v) {
        if (_s(v).isNotEmpty) alt[_s(k).toLowerCase()[0]] = _s(v);
      });
    }
    var gabarito = _s(
      r['gabarito_oficial'] ??
          r['gabarito'] ??
          resposta['id_correto'] ??
          resposta['gabarito'] ??
          payload['gabarito'],
    ).toLowerCase();
    final m = RegExp(r'[a-e]').firstMatch(gabarito);
    gabarito = m?.group(0) ?? '';
    return QuestaoPrime(
      id: _s(r['id']),
      enunciado: _s(
        r['enunciado'] ?? r['text'] ?? payload['enunciado'] ?? payload['pergunta'],
      ),
      alternativas: alt,
      gabarito: gabarito,
      disciplina:
          _s(r['disciplina'] ?? payload['disciplina'] ?? payload['area'])
              .isEmpty
          ? null
          : _s(r['disciplina'] ?? payload['disciplina'] ?? payload['area']),
      assunto: _s(r['assunto'] ?? payload['assunto']).isEmpty
          ? null
          : _s(r['assunto'] ?? payload['assunto']),
      tema: _s(r['tema_central'] ?? r['tema'] ?? payload['tema']).isEmpty
          ? null
          : _s(r['tema_central'] ?? r['tema'] ?? payload['tema']),
      nivel: _s(r['nivel'] ?? payload['nivel']).isEmpty
          ? null
          : _s(r['nivel'] ?? payload['nivel']),
      ano: _i(r['ano'] ?? r['year'] ?? payload['ano']),
      banca: _s(r['banca'] ?? payload['banca']).isEmpty
          ? null
          : _s(r['banca'] ?? payload['banca']),
      orgao: _s(r['orgao']).isEmpty ? null : _s(r['orgao']),
      prova: _s(r['prova']).isEmpty ? null : _s(r['prova']),
      textoAssociado:
          _s(r['texto_associado'] ?? payload['texto_associado']).isEmpty
          ? null
          : _s(r['texto_associado'] ?? payload['texto_associado']),
      imagemUrl: _s(r['imagem_url'] ?? payload['imagem_url']).isEmpty
          ? null
          : _s(r['imagem_url'] ?? payload['imagem_url']),
      explicacao:
          _s(
            r['gabarito_comentado'] ??
                r['correct_comment'] ??
                r['comentario_ia'] ??
                r['comentario'] ??
                resposta['explicacao'] ??
                payload['explicacao'],
          ).isEmpty
          ? null
          : _s(
              r['gabarito_comentado'] ??
                  r['correct_comment'] ??
                  r['comentario_ia'] ??
                  r['comentario'] ??
                  resposta['explicacao'] ??
                  payload['explicacao'],
            ),
      comentarioIncorretas:
          _s(r['incorrect_comment'] ?? r['comentario_incorretas']).isEmpty
          ? null
          : _s(r['incorrect_comment'] ?? r['comentario_incorretas']),
      baseLegal:
          _s(r['base_legal'] ?? payload['base_legal'] ?? payload['baseLegal'])
                  .isEmpty
              ? null
              : _s(
                  r['base_legal'] ??
                      payload['base_legal'] ??
                      payload['baseLegal'],
                ),
      segmento: _s(r['segmento'] ?? payload['segmento']).isEmpty
          ? null
          : _s(r['segmento'] ?? payload['segmento']),
      cargo: _s(r['cargo'] ?? payload['cargo']).isEmpty
          ? null
          : _s(r['cargo'] ?? payload['cargo']),
      origem: payload.isEmpty ? 'questoes' : 'aprender_blocos',
    );
  }
  bool get valida =>
      id.isNotEmpty &&
      enunciado.isNotEmpty &&
      alternativas.length >= 2 &&
      gabarito.isNotEmpty;
}

class FlashcardPrime {
  const FlashcardPrime({
    required this.id,
    required this.pergunta,
    required this.resposta,
    this.area,
    this.tema,
    this.subtema,
    this.exemplo,
    this.baseLegal,
    this.dica,
    this.reforco,
    this.artigoNumero,
    this.leiSlug,
    this.leiNome,
    this.parteArtigo,
    this.status,
    this.tipo,
  });
  final String id;
  final String pergunta;
  final String resposta;
  final String? area;
  final String? tema;
  final String? subtema;
  final String? exemplo;
  final String? baseLegal;
  final String? dica;
  final String? reforco;
  final String? artigoNumero;
  final String? leiSlug;
  final String? leiNome;
  final String? parteArtigo;
  final String? status;
  final String? tipo;

  factory FlashcardPrime.fromJson(Map<String, dynamic> r) {
    final p = r['payload'] is Map
        ? Map<String, dynamic>.from(r['payload'] as Map)
        : const <String, dynamic>{};
    String? campo(String a, [String? b]) {
      final v = _s(
        r[a] ?? (b == null ? null : r[b]) ?? p[a] ?? (b == null ? null : p[b]),
      );
      return v.isEmpty ? null : v;
    }

    return FlashcardPrime(
      id: _s(r['id']),
      pergunta: _s(r['pergunta'] ?? p['pergunta'] ?? p['frente']),
      resposta: _s(r['resposta'] ?? p['resposta'] ?? p['verso']),
      area: campo('area', 'disciplina'),
      tema: campo('tema', 'assunto'),
      subtema: campo('subtema'),
      exemplo: campo('exemplo'),
      baseLegal: campo('base_legal'),
      dica: campo('dica'),
      reforco: campo('reforco_conteudo', 'reforco'),
      artigoNumero: campo('artigo_numero', 'artigo'),
      leiSlug: campo('lei_slug'),
      leiNome: campo('lei_nome', 'lei'),
      parteArtigo: campo('parte_artigo', 'dispositivo'),
      status: campo('status'),
      tipo: campo('tipo'),
    );
  }
  bool get valido =>
      id.isNotEmpty && pergunta.isNotEmpty && resposta.isNotEmpty;
}


String _semAcentoArtigoPrime(String valor) => valor
    .toLowerCase()
    .replaceAll(RegExp(r'[áàâã]'), 'a')
    .replaceAll(RegExp(r'[éê]'), 'e')
    .replaceAll('í', 'i')
    .replaceAll(RegExp(r'[óôõ]'), 'o')
    .replaceAll('ú', 'u')
    .replaceAll('ç', 'c')
    .replaceAll('º', '')
    .replaceAll('°', '');

const _aliasesLeiArtigoPrime = <String, List<String>>{
  'cp': ['codigo penal', 'decreto-lei 2.848', 'decreto lei 2848'],
  'cf88': ['constituicao federal', 'constituicao de 1988', 'cf/88', 'cf 88'],
  'cf': ['constituicao federal', 'constituicao de 1988', 'cf/88', 'cf 88'],
  'cc': ['codigo civil', 'lei 10.406', 'lei 10406'],
  'cpc': ['codigo de processo civil', 'lei 13.105', 'lei 13105'],
  'cpp': ['codigo de processo penal', 'decreto-lei 3.689', 'decreto lei 3689'],
  'clt': ['consolidacao das leis do trabalho', 'decreto-lei 5.452'],
  'cdc': ['codigo de defesa do consumidor', 'lei 8.078', 'lei 8078'],
  'eca': ['estatuto da crianca e do adolescente', 'lei 8.069', 'lei 8069'],
  'ctn': ['codigo tributario nacional', 'lei 5.172', 'lei 5172'],
};

bool _slugLeiCombinaPrime(String? slug, String? leiSlug) {
  if (slug == null || leiSlug == null) return false;
  final a = _semAcentoArtigoPrime(slug).replaceAll(RegExp(r'[^a-z0-9]'), '');
  final b = _semAcentoArtigoPrime(leiSlug).replaceAll(RegExp(r'[^a-z0-9]'), '');
  if (a == b) return true;
  const equivalentes = {
    'cf': 'cf88',
    'cf88': 'cf',
    'constituicaofederal': 'cf88',
    'codigopenal': 'cp',
    'codigocivil': 'cc',
  };
  return equivalentes[a] == b || equivalentes[b] == a;
}

bool _textoLeiCombinaPrime(String texto, String? leiSlug, String? leiNome) {
  final t = _semAcentoArtigoPrime(texto);
  if (leiNome != null && leiNome.trim().isNotEmpty) {
    if (t.contains(_semAcentoArtigoPrime(leiNome))) return true;
  }
  final slug = leiSlug?.toLowerCase();
  if (slug == null) return false;
  if ((_aliasesLeiArtigoPrime[slug] ?? const []).any(t.contains)) return true;
  return RegExp('(^|[^a-z0-9])${RegExp.escape(slug)}([^a-z0-9]|\$)')
      .hasMatch(t);
}

/// Regra 672: rotulo exato do artigo com letra, 3º-C nunca mistura
/// com o art. 3 nem com o 3-A. Normaliza ordinal, espaco e caixa.
String normalizarRotuloArtigoPrime(String? valor) => _s(valor)
    .toLowerCase()
    .replaceAll('art.', '')
    .replaceAll('artigo', '')
    .replaceAll('º', '')
    .replaceAll('°', '')
    .replaceAll(RegExp(r'\s+'), '')
    .replaceAll(RegExp(r'\.$'), '');

bool rotuloArtigoCombinaPrime(String? gravado, String? rotulo) {
  if (rotulo == null || rotulo.trim().isEmpty) return true;
  final alvo = normalizarRotuloArtigoPrime(rotulo);
  final atual = normalizarRotuloArtigoPrime(gravado);
  if (atual.isEmpty) return false;
  return atual == alvo;
}

bool _textoArtigoCombinaPrime(String texto, int artigo) {
  final t = _semAcentoArtigoPrime(texto);
  return RegExp(
    '(?:art\\.?|artigo)\\s*$artigo(?![0-9])',
  ).hasMatch(t);
}

/// Trava do Atlas, regra 588: artigo 5 nunca casa com artigo 50,
/// e a lei precisa casar por slug, nome ou alias conhecido.
bool questaoCombinaLeiArtigoPrime(
  QuestaoPrime q, {
  required String leiSlug,
  required int artigo,
  String? leiNome,
  String? materia,
  String? artigoRotulo,
}) {
  if (_slugLeiCombinaPrime(q.leiSlug, leiSlug) &&
      int.tryParse(RegExp(r'^\d+').firstMatch(_s(q.artigoNumero))?.group(0) ?? '') ==
          artigo &&
      rotuloArtigoCombinaPrime(q.artigoNumero, artigoRotulo)) {
    return true;
  }
  if (artigoRotulo != null &&
      normalizarRotuloArtigoPrime(artigoRotulo).contains('-')) {
    return false;
  }
  final base = [q.baseLegal, q.leiNome, q.assunto, q.tema]
      .map(_s)
      .join(' ');
  if (!_textoArtigoCombinaPrime(base, artigo)) return false;
  if (_textoLeiCombinaPrime(base, leiSlug, leiNome)) return true;
  if (materia == null || materia.trim().isEmpty) return false;
  final disciplina = _semAcentoArtigoPrime(_s(q.disciplina));
  final alvo = _semAcentoArtigoPrime(materia);
  return disciplina.contains(alvo) || alvo.contains(disciplina);
}

bool flashcardCombinaLeiArtigoPrime(
  FlashcardPrime c, {
  required String leiSlug,
  required int artigo,
  String? leiNome,
  String? artigoRotulo,
}) {
  if (artigoRotulo != null &&
      normalizarRotuloArtigoPrime(artigoRotulo).contains('-') &&
      !rotuloArtigoCombinaPrime(c.artigoNumero, artigoRotulo)) {
    return false;
  }
  final numero = int.tryParse(
    RegExp(r'^\d+').firstMatch(_s(c.artigoNumero))?.group(0) ?? '',
  );
  if (numero == artigo &&
      (_slugLeiCombinaPrime(c.leiSlug, leiSlug) ||
          _textoLeiCombinaPrime(_s(c.leiNome), leiSlug, leiNome))) {
    return true;
  }
  final base = [c.baseLegal, c.leiNome, c.tema, c.subtema].map(_s).join(' ');
  return _textoArtigoCombinaPrime(base, artigo) &&
      _textoLeiCombinaPrime(base, leiSlug, leiNome);
}

class FiltroQuestoesPrime {
  const FiltroQuestoesPrime({
    this.modo = 'sortear',
    this.area,
    this.disciplinas = const [],
    this.materias = const [],
    this.assuntos = const [],
    this.anos = const [],
    this.bancas = const [],
    this.segmentos = const [],
    this.status = const [],
    this.quantidade = 20,
    this.quantidadeTodas = false,
    this.embaralhado = true,
    this.novas = false,
    this.leiSlug,
    this.artigoNumero,
    this.leiNome,
    this.materia,
    this.artigoRotulo,
  });
  final String modo;
  final String? area;
  final List<String> disciplinas;
  final List<String> materias;
  final List<String> assuntos;
  final List<int> anos;
  final List<String> bancas;
  final List<String> segmentos;
  final List<String> status;
  final int quantidade;
  final bool quantidadeTodas;
  final bool embaralhado;
  final bool novas;
  final String? leiSlug;
  final int? artigoNumero;
  final String? leiNome;
  final String? materia;
  final String? artigoRotulo;
  bool get artigoExato => leiSlug != null && artigoNumero != null;
  bool get avancado =>
      disciplinas.isNotEmpty ||
      materias.isNotEmpty ||
      assuntos.isNotEmpty ||
      anos.isNotEmpty ||
      bancas.isNotEmpty ||
      segmentos.isNotEmpty ||
      status.isNotEmpty;
  Map<String, dynamic> toJson() => {
    'modo': modo,
    'area': area,
    'disciplinas': disciplinas,
    'materias': materias,
    'assuntos': assuntos,
    'anos': anos,
    'bancas': bancas,
    'segmentos': segmentos,
    'status': status,
    'quantidade': quantidade,
    'quantidade_todas': quantidadeTodas,
    'ordem': embaralhado ? 'embaralhado' : 'original',
    'novas': novas,
    'lei_slug': leiSlug,
    'artigo_numero': artigoNumero,
    'lei_nome': leiNome,
    'materia': materia,
  };
  factory FiltroQuestoesPrime.fromJson(Map<String, dynamic> r) =>
      FiltroQuestoesPrime(
        modo: _s(r['modo']).isEmpty ? 'sortear' : _s(r['modo']),
        area: _s(r['area']).isEmpty ? null : _s(r['area']),
        disciplinas: _lista(r['disciplinas']),
        materias: _lista(r['materias']),
        assuntos: _lista(r['assuntos']),
        anos: _lista(r['anos']).map(int.tryParse).whereType<int>().toList(),
        bancas: _lista(r['bancas']),
        segmentos: _lista(r['segmentos']),
        status: _lista(r['status']),
        quantidade: _i(r['quantidade']) ?? 20,
        quantidadeTodas:
            r['quantidade_todas'] == true || r['quantidadeTodas'] == true,
        embaralhado: r['ordem'] != 'original',
        novas: r['novas'] == true,
        leiSlug: _s(r['lei_slug']).isEmpty ? null : _s(r['lei_slug']),
        artigoNumero: _i(r['artigo_numero']),
        leiNome: _s(r['lei_nome']).isEmpty ? null : _s(r['lei_nome']),
        materia: _s(r['materia']).isEmpty ? null : _s(r['materia']),
      );
}

class FiltroFlashcardsPrime {
  const FiltroFlashcardsPrime({
    this.modo = 'todos',
    this.segmento,
    this.area,
    this.tema,
    this.temas = const [],
    this.assuntos = const [],
    this.quantidade = 50,
    this.embaralhado = true,
    this.tipos = const [],
    this.leiSlug,
    this.artigoNumero,
    this.leiNome,
    this.materia,
    this.artigoRotulo,
  });
  final String modo;
  final String? segmento;
  final String? area;
  final String? tema;
  final List<String> temas;
  final List<String> assuntos;
  final int quantidade;
  final bool embaralhado;
  final List<String> tipos;
  final String? leiSlug;
  final int? artigoNumero;
  final String? leiNome;
  final String? materia;
  final String? artigoRotulo;
  bool get artigoExato => leiSlug != null && artigoNumero != null;
  List<String> get temasEfetivos =>
      temas.isNotEmpty ? temas : (tema == null ? const [] : [tema!]);
}

