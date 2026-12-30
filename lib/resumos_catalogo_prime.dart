// Catálogo real do APP.PRIME usado por Resumos e Mapas Mentais.
// A reserva embutida guarda somente área, tema e subtema. O texto
// completo oficial mora no R2, em resumos/materias/<slug>.json,
// com Markdown, exemplos, termos, áudio e imagem por tópico. A
// tabela resumos_juridicos do Supabase Estudos continua como
// reserva, nunca como única fonte: ela ainda não existe no banco
// novo e depender só dela fazia o clique no tópico não abrir.
import 'dart:async' show unawaited;
import 'dart:convert';

import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'json_lotes.dart';
import 'r2_compartilhado.dart'; 

String textoCatalogoPrime(Object? valor) => valor?.toString().trim() ?? '';

int inteiroCatalogoPrime(Object? valor) {
  if (valor is num) return valor.toInt();
  return int.tryParse(textoCatalogoPrime(valor)) ?? 0;
}

/// Normaliza para busca e chave estável, sem acento e sem pontuação.
String normalizarCatalogoPrime(String texto) {
  const de = 'àáâãäåèéêëìíîïòóôõöùúûüçñýÿ';
  const para = 'aaaaaaeeeeiiiiooooouuuucnyy';
  var resultado = texto.toLowerCase();
  for (var i = 0; i < de.length; i++) {
    resultado = resultado.replaceAll(de[i], para[i]);
  }
  return resultado.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

String slugCatalogoPrime(String texto) =>
    normalizarCatalogoPrime(texto).replaceAll(' ', '-');

String formatarNumeroCatalogoPrime(int numero) {
  final bruto = numero.abs().toString();
  final partes = <String>[];
  for (var i = bruto.length; i > 0; i -= 3) {
    partes.insert(0, bruto.substring(i - 3 < 0 ? 0 : i - 3, i));
  }
  return '${numero < 0 ? '-' : ''}${partes.join('.')}';
}

class SubtemaCatalogoPrime {
  const SubtemaCatalogoPrime({
    required this.id,
    required this.subtema,
    this.ordem = '',
    this.markdown,
    this.exemplos,
    this.termos,
    this.audioUrl,
    this.imageUrl,
  });

  final String id;
  final String subtema;
  final String ordem;
  final String? markdown;
  final String? exemplos;
  final String? termos;
  final String? audioUrl;
  final String? imageUrl;

  bool get temMarkdown => markdown != null && markdown!.trim().isNotEmpty;

  factory SubtemaCatalogoPrime.deJson(Map<String, dynamic> json) {
    String? ouNulo(Object? valor) {
      final texto = valor?.toString();
      return texto == null || texto.trim().isEmpty ? null : texto;
    }

    return SubtemaCatalogoPrime(
      id: textoCatalogoPrime(json['id']),
      subtema: textoCatalogoPrime(json['subtema']),
      ordem: textoCatalogoPrime(json['ordem']),
      markdown: ouNulo(json['markdown']),
      exemplos: ouNulo(json['exemplos']),
      termos: ouNulo(json['termos']),
      audioUrl: ouNulo(json['audio_url'] ?? json['audioUrl']),
      imageUrl: ouNulo(json['imageUrl'] ?? json['image_url']),
    );
  }
}

class TemaCatalogoPrime {
  const TemaCatalogoPrime({
    required this.tema,
    required this.total,
    required this.subtemas,
  });

  final String tema;
  final int total;
  final List<SubtemaCatalogoPrime> subtemas;

  factory TemaCatalogoPrime.deJson(Map<String, dynamic> json) {
    final subtemas = <SubtemaCatalogoPrime>[];
    final bruto = json['subtemas'];
    if (bruto is List) {
      for (final item in bruto) {
        if (item is Map) {
          final subtema = SubtemaCatalogoPrime.deJson(
            item.cast<String, dynamic>(),
          );
          if (subtema.subtema.isNotEmpty) subtemas.add(subtema);
        }
      }
    }
    return TemaCatalogoPrime(
      tema: textoCatalogoPrime(json['tema']),
      total: inteiroCatalogoPrime(json['total']) == 0
          ? subtemas.length
          : inteiroCatalogoPrime(json['total']),
      subtemas: subtemas,
    );
  }
}

class AreaCatalogoPrime {
  const AreaCatalogoPrime({
    required this.area,
    required this.total,
    required this.temas,
  });

  final String area;
  final int total;
  final List<TemaCatalogoPrime> temas;

  factory AreaCatalogoPrime.deJson(Map<String, dynamic> json) {
    final temas = <TemaCatalogoPrime>[];
    final bruto = json['temas'];
    if (bruto is List) {
      for (final item in bruto) {
        if (item is Map) {
          final tema = TemaCatalogoPrime.deJson(item.cast<String, dynamic>());
          if (tema.tema.isNotEmpty) temas.add(tema);
        }
      }
    }
    final soma = temas.fold<int>(0, (total, tema) => total + tema.total);
    return AreaCatalogoPrime(
      area: textoCatalogoPrime(json['area']),
      total: inteiroCatalogoPrime(json['total']) == 0
          ? soma
          : inteiroCatalogoPrime(json['total']),
      temas: temas,
    );
  }
}

List<AreaCatalogoPrime> interpretarCatalogoResumosPrime(Object? bruto) {
  if (bruto is! List) return const [];
  return [
    for (final item in bruto)
      if (item is Map) AreaCatalogoPrime.deJson(item.cast<String, dynamic>()),
  ].where((area) => area.area.isNotEmpty).toList();
}

Future<List<AreaCatalogoPrime>>? _catalogoEmCache;

/// Reserva real conferida no APP.PRIME: 22 áreas, 421 temas e
/// 3.341 subtemas. Banco com chave substitui as contagens da tela.
Future<List<AreaCatalogoPrime>> carregarCatalogoResumosPrime() {
  return _catalogoEmCache ??= () async {
    try {
      final bruto = await rootBundle.loadString(
        'assets/resumos/catalogo_reserva.ndjson',
      );
      // NDJSON em lotes com respiro, regra 185: 22 areas, uma
      // por linha, sem jsonDecode unico de 433 KB na transicao.
      final linhas = await decodificarObjetosEmLotes(bruto, tamanhoLote: 4);
      final catalogo = interpretarCatalogoResumosPrime(linhas);
      if (catalogo.isEmpty) {
        throw StateError('Catalogo reserva de resumos vazio.');
      }
      return catalogo;
    } catch (_) {
      // Falha de asset nao fica presa no cache: a proxima abertura
      // tenta de novo, igual no celular e no desktop.
      _catalogoEmCache = null;
      rethrow;
    }
  }();
}

AreaCatalogoPrime? areaCatalogoPrime(
  List<AreaCatalogoPrime> catalogo,
  String area,
) {
  final alvo = normalizarCatalogoPrime(area);
  for (final item in catalogo) {
    if (normalizarCatalogoPrime(item.area) == alvo) return item;
  }
  return null;
}

TemaCatalogoPrime? temaCatalogoPrime(
  List<AreaCatalogoPrime> catalogo,
  String area,
  String tema,
) {
  final areaEncontrada = areaCatalogoPrime(catalogo, area);
  if (areaEncontrada == null) return null;
  final alvo = normalizarCatalogoPrime(tema);
  for (final item in areaEncontrada.temas) {
    if (normalizarCatalogoPrime(item.tema) == alvo) return item;
  }
  return null;
}

/// Slug do arquivo completo da matéria no R2. A ordem importa:
/// Lei Penal Especial e os processuais vêm antes de Penal e Civil,
/// senão a matéria errada é baixada e nenhum tópico casa.
String slugMateriaResumosR2(String area) {
  final slug = slugCatalogoPrime(area);
  if (slug.contains('filoso') || slug.contains('teoria')) {
    return 'teoria-e-filosofia-do-direito';
  }
  if (slug.contains('portug')) return 'portugues';
  if (slug.contains('internac')) return 'direito-internacional-privado';
  if (slug.contains('admin')) return 'direito-administrativo';
  if (slug.contains('civil') && slug.contains('process')) {
    return 'direito-processual-civil';
  }
  if (slug.contains('penal') && slug.contains('process')) {
    return 'direito-processual-penal';
  }
  if (slug.contains('trab') && slug.contains('process')) {
    return 'direito-processual-do-trabalho';
  }
  if (slug.contains('lei-penal') || slug.contains('legislacao-penal')) {
    return 'lei-penal-especial';
  }
  if (slug.contains('penal')) return 'direito-penal';
  if (slug.contains('const')) return 'direito-constitucional';
  if (slug.contains('trab')) return 'direito-do-trabalho';
  if (slug.contains('civil')) return 'direito-civil';
  if (slug.contains('tribut')) return 'direito-tributario';
  if (slug.contains('empres')) return 'direito-empresarial';
  if (slug.contains('ambien')) return 'direito-ambiental';
  if (slug.contains('previd')) return 'direito-previdenciario';
  if (slug.contains('finan')) return 'direito-financeiro';
  if (slug.contains('urban')) return 'direito-urbanistico';
  if (slug.contains('human')) return 'direitos-humanos';
  if (slug.contains('desport')) return 'direito-desportivo';
  if (slug.contains('politic')) return 'politicas-publicas';
  if (slug.contains('complem') || slug.contains('formacao')) {
    return 'formacao-complementar';
  }
  return slug;
}

Uri urlMateriaResumosR2(String area) => Uri.parse(
      '$r2BaseCompartilhado/resumos/materias/${slugMateriaResumosR2(area)}.json',
    );

AreaCatalogoPrime? interpretarMateriaResumosR2(Object? bruto) {
  if (bruto is! Map) return null;
  final area = AreaCatalogoPrime.deJson(bruto.cast<String, dynamic>());
  if (area.area.isEmpty || area.temas.isEmpty) return null;
  final comMarkdown = area.temas.fold<int>(
    0,
    (total, tema) =>
        total + tema.subtemas.where((subtema) => subtema.temMarkdown).length,
  );
  return comMarkdown == 0 ? null : area;
}

/// Decodifica e interpreta a materia inteira numa funcao de topo,
/// para rodar fora da tela no aparelho pelo compute.
AreaCatalogoPrime? _interpretarMateriaResumosR2Bytes(Uint8List bytes) =>
    interpretarMateriaResumosR2(jsonDecode(utf8.decode(bytes)));

final _materiasResumosR2EmCache = <String, (DateTime, AreaCatalogoPrime)>{};
final _materiasResumosR2EmVoo = <String, Future<AreaCatalogoPrime?>>{};
const _validadeMateriaResumosR2 = Duration(minutes: 30);

/// Baixa a matéria completa uma vez, com deduplicação em voo e
/// cache curto de duas matérias. Cada arquivo tem de 0,1 a 3,1 MB:
/// guardar as 22 em memória pesaria sem necessidade.
Future<AreaCatalogoPrime?> carregarMateriaResumosR2(
  String area, {
  http.Client? cliente,
}) {
  final slug = slugMateriaResumosR2(area);
  final pronta = _materiasResumosR2EmCache.remove(slug);
  if (pronta != null) {
    _materiasResumosR2EmCache[slug] = pronta;
    // Pronta volta na hora; vencida revalida em segundo plano
    // para a proxima abertura pegar a correcao do R2.
    if (DateTime.now().difference(pronta.$1) >=
            _validadeMateriaResumosR2 &&
        !_materiasResumosR2EmVoo.containsKey(slug)) {
      unawaited(_baixarMateriaResumosR2(area, slug, cliente: cliente));
    }
    return Future.value(pronta.$2);
  }
  return _baixarMateriaResumosR2(area, slug, cliente: cliente);
}

Future<AreaCatalogoPrime?> _baixarMateriaResumosR2(
  String area,
  String slug, {
  http.Client? cliente,
}) {
  return _materiasResumosR2EmVoo[slug] ??= () async {
    try {
      final resposta = await (cliente ?? http.Client())
          .get(urlMateriaResumosR2(area))
          .timeout(const Duration(seconds: 30));
      if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
        return null;
      }
      // Arquivo de 0,1 a 3,1 MB: fora da tela no aparelho, direto
      // na web, onde compute roda no mesmo laco da tela.
      final materia = kIsWeb
          ? _interpretarMateriaResumosR2Bytes(resposta.bodyBytes)
          : await compute(
              _interpretarMateriaResumosR2Bytes, resposta.bodyBytes);
      if (materia == null) return null;
      _materiasResumosR2EmCache[slug] = (DateTime.now(), materia);
      while (_materiasResumosR2EmCache.length > 2) {
        _materiasResumosR2EmCache.remove(_materiasResumosR2EmCache.keys.first);
      }
      return materia;
    } catch (_) {
      return null;
    } finally {
      _materiasResumosR2EmVoo.remove(slug);
    }
  }();
}

/// Acha o tópico pelo id oficial primeiro. Sem id, exige tema e
/// subtema normalizados iguais. Nunca devolve o primeiro tópico
/// como reserva, porque abrir o resumo errado é pior que avisar.
SubtemaCatalogoPrime? encontrarSubtemaResumosR2(
  AreaCatalogoPrime materia, {
  required String id,
  required String tema,
  String? subtema,
}) {
  if (id.trim().isNotEmpty) {
    for (final itemTema in materia.temas) {
      for (final item in itemTema.subtemas) {
        if (item.id == id.trim() && item.temMarkdown) return item;
      }
    }
  }
  final temaAlvo = normalizarCatalogoPrime(tema);
  final subtemaAlvo = normalizarCatalogoPrime(subtema ?? '');
  if (temaAlvo.isEmpty || subtemaAlvo.isEmpty) return null;
  for (final itemTema in materia.temas) {
    if (normalizarCatalogoPrime(itemTema.tema) != temaAlvo) continue;
    for (final item in itemTema.subtemas) {
      if (normalizarCatalogoPrime(item.subtema) == subtemaAlvo &&
          item.temMarkdown) {
        return item;
      }
    }
  }
  return null;
}

Future<SubtemaCatalogoPrime?> carregarConteudoResumoR2({
  required String area,
  required String tema,
  required String id,
  String? subtema,
  http.Client? cliente,
}) async {
  final materia = await carregarMateriaResumosR2(area, cliente: cliente);
  if (materia == null) return null;
  return encontrarSubtemaResumosR2(
    materia,
    id: id,
    tema: tema,
    subtema: subtema,
  );
}

class ResultadoBuscaCatalogoPrime {
  const ResultadoBuscaCatalogoPrime({
    required this.area,
    this.tema,
    this.subtema,
    this.id = '',
    required this.total,
  });

  final String area;
  final String? tema;
  final String? subtema;
  final String id;
  final int total;

  String get titulo => subtema ?? tema ?? area;
  String get tipo => subtema != null
      ? 'Tópico'
      : tema != null
      ? 'Tema'
      : 'Matéria';
}

/// Busca de verdade em matéria, tema e tópico, sem depender da rede.
final _indiceBuscaCatalogo = Expando<
    List<
        ({
          String area,
          List<({String tema, List<String> subtemas})> temas
        })>>('indiceBuscaResumos');

List<ResultadoBuscaCatalogoPrime> buscarCatalogoResumosPrime(
  List<AreaCatalogoPrime> catalogo,
  String consulta, {
  int limite = 80,
}) {
  final alvo = normalizarCatalogoPrime(consulta);
  if (alvo.isEmpty) return const [];
  // Textos normalizados uma vez por catalogo: a busca varria
  // 3.341 subtemas renormalizando tudo a cada tecla.
  var indice = _indiceBuscaCatalogo[catalogo];
  if (indice == null) {
    indice = [
      for (final area in catalogo)
        (
          area: normalizarCatalogoPrime(area.area),
          temas: [
            for (final tema in area.temas)
              (
                tema: normalizarCatalogoPrime(tema.tema),
                subtemas: [
                  for (final subtema in tema.subtemas)
                    normalizarCatalogoPrime(subtema.subtema),
                ],
              ),
          ],
        ),
    ];
    _indiceBuscaCatalogo[catalogo] = indice;
  }
  final resultados = <ResultadoBuscaCatalogoPrime>[];
  for (var iArea = 0; iArea < catalogo.length; iArea++) {
    final area = catalogo[iArea];
    if (indice[iArea].area.contains(alvo)) {
      resultados.add(
        ResultadoBuscaCatalogoPrime(area: area.area, total: area.total),
      );
    }
    for (var iTema = 0; iTema < area.temas.length; iTema++) {
      final tema = area.temas[iTema];
      if (indice[iArea].temas[iTema].tema.contains(alvo)) {
        resultados.add(
          ResultadoBuscaCatalogoPrime(
            area: area.area,
            tema: tema.tema,
            total: tema.total,
          ),
        );
      }
      for (var iSub = 0; iSub < tema.subtemas.length; iSub++) {
        final subtema = tema.subtemas[iSub];
        if (indice[iArea].temas[iTema].subtemas[iSub].contains(alvo)) {
          resultados.add(
            ResultadoBuscaCatalogoPrime(
              area: area.area,
              tema: tema.tema,
              subtema: subtema.subtema,
              id: subtema.id,
              total: 1,
            ),
          );
        }
        if (resultados.length >= limite) return resultados;
      }
    }
  }
  return resultados.take(limite).toList();
}

