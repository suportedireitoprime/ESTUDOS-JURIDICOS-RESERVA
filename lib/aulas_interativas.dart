// Aulas interativas APP.PRIME no Estudos Jurídicos.
//
// Catálogo real embutido: 370 matérias e 3.003 aulas prontas em
// 22 disciplinas, gerado do aulasInterativasCatalogoCompleto do
// APP.PRIME. O conteúdo de cada aula mora no R2, no bucket
// aplicativo-midias, em aulas-interativas/<disciplina>/<matéria>/
// <aula>/aula.html, com imagens em assets/img e narração por etapa
// em assets/audio/sNN.mp3. O player lê o SLIDES e o IMG do HTML,
// igual ao PlayerAulaNativo do APP.PRIME, e monta as etapas em
// Flutter: capa, conteúdo, questão, flashcard, completar,
// verdadeiro ou falso, ligar termos, linha do tempo, mapa mental,
// desafio, comparador, explorar, toque e revele e karaokê.
import 'dart:async';
import 'dart:convert';
import 'dart:math' show atan2, pi;

import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'design_vacatio.dart';
import 'json_lotes.dart';
import 'praticar_padrao_estudos.dart';
import 'zoom_entrada_capa.dart';
import 'r2_compartilhado.dart';
import 'registro_erros.dart';
import 'motion_estudo_estudos.dart';
import 'rolagem_fluida.dart';
import 'tema_estudos.dart';
import 'motion_studio_estudos.dart';

const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
// Cinza escuro um pouco mais claro que o fundo 0xFF181819,
// ordem de Mason: card de area nao nasce preto.
const _cardCinza = Color(0xFF2E3036);
const _bordaCinza = Color(0xFF454A57);
const _borda = Color(0xFF3A2E12);
const _muted = Color(0xFFD6C9A8);
const _amarelo = Color(0xFFFACC15);
const _amareloClaro = Color(0xFFFDE68A);

class DisciplinaAula {
  const DisciplinaAula(this.id, this.nome, this.cor, this.icone);
  final String id;
  final String nome;
  final Color cor;
  final IconData icone;

  /// Capa da area embutida na build, ordem de Mason em
  /// 2026-12-19: a capa que aparece na frente, no card da area,
  /// vem junto no aplicativo e carrega instantaneo, sem rede.
  /// Antes ela era a capa da primeira materia buscada no R2, e
  /// Direito Tributario caia no icone porque as capas das
  /// materias dele respondem 404 no R2.
  String get capaAsset =>
      'assets/aulas-interativas/capas-areas/$id.webp';
}

const disciplinasAulas = <DisciplinaAula>[
  DisciplinaAula('penal', 'Direito Penal', Color(0xFFE23E57),
      Icons.gavel_outlined),
  DisciplinaAula('constitucional', 'Direito Constitucional',
      Color(0xFF22C55E), Icons.account_balance_outlined),
  DisciplinaAula('administrativo', 'Direito Administrativo',
      Color(0xFFD9A00A), Icons.apartment_outlined),
  DisciplinaAula(
      'civil', 'Direito Civil', Color(0xFF38BDF8), Icons.handshake_outlined),
  DisciplinaAula('processual-civil', 'Processo Civil', Color(0xFF818CF8),
      Icons.description_outlined),
  DisciplinaAula('processual-penal', 'Processo Penal', Color(0xFFF472B6),
      Icons.policy_outlined),
  DisciplinaAula('trabalho', 'Direito do Trabalho', Color(0xFFA855F7),
      Icons.work_outline),
  DisciplinaAula('processual-trabalho', 'Processo do Trabalho',
      Color(0xFFC084FC), Icons.badge_outlined),
  DisciplinaAula('tributario', 'Direito Tributário', Color(0xFFF59E0B),
      Icons.receipt_long_outlined),
  DisciplinaAula('empresarial', 'Direito Empresarial', Color(0xFF2DD4BF),
      Icons.business_center_outlined),
  DisciplinaAula('previdenciario', 'Direito Previdenciário',
      Color(0xFF60A5FA), Icons.health_and_safety_outlined),
  DisciplinaAula('financeiro', 'Direito Financeiro', Color(0xFF34D399),
      Icons.account_balance_wallet_outlined),
  DisciplinaAula('ambiental', 'Direito Ambiental', Color(0xFF4ADE80),
      Icons.eco_outlined),
  DisciplinaAula('direitos-humanos', 'Direitos Humanos', Color(0xFFFB7185),
      Icons.diversity_3_outlined),
  DisciplinaAula('filosofia', 'Filosofia do Direito', Color(0xFFFACC15),
      Icons.psychology_outlined),
  DisciplinaAula('lei-penal-especial', 'Leis Penais Especiais',
      Color(0xFFEF4444), Icons.shield_outlined),
  DisciplinaAula('politicas-publicas', 'Políticas Públicas',
      Color(0xFF93C5FD), Icons.campaign_outlined),
  DisciplinaAula('formacao-complementar', 'Formação Complementar',
      Color(0xFFA78BFA), Icons.school_outlined),
  DisciplinaAula('portugues', 'Português', Color(0xFFFDBA74),
      Icons.translate_outlined),
  DisciplinaAula('urbanistico', 'Direito Urbanístico', Color(0xFF67E8F9),
      Icons.location_city_outlined),
  DisciplinaAula('desportivo', 'Direito Desportivo', Color(0xFF86EFAC),
      Icons.sports_soccer_outlined),
  DisciplinaAula('internacional-privado', 'Direito Internacional Privado',
      Color(0xFF7DD3FC), Icons.public_outlined),
];

DisciplinaAula disciplinaAula(String id) => disciplinasAulas.firstWhere(
      (d) => d.id == id,
      orElse: () => const DisciplinaAula(
          'penal', 'Direito', _amarelo, Icons.menu_book_outlined),
    );

class MateriaAula {
  const MateriaAula({
    required this.id,
    required this.disciplinaId,
    required this.numero,
    required this.titulo,
    required this.subtitulo,
    required this.descricao,
    required this.capa,
  });
  final String id, disciplinaId, numero, titulo, subtitulo, descricao, capa;
  String get capaUrl => capa.startsWith('http') ? capa : '$r2BaseCompartilhado/$capa';
  factory MateriaAula.fromJson(Map<String, dynamic> j) => MateriaAula(
        id: '${j['id']}',
        disciplinaId: '${j['d']}',
        numero: '${j['n'] ?? ''}',
        titulo: '${j['t'] ?? ''}',
        subtitulo: '${j['s'] ?? ''}',
        descricao: '${j['desc'] ?? ''}',
        capa: '${j['capa'] ?? ''}',
      );
}

class AulaInterativa {
  const AulaInterativa({
    required this.id,
    required this.disciplinaId,
    required this.materiaId,
    required this.numero,
    required this.titulo,
    required this.descricao,
    required this.etapas,
    required this.html,
    required this.capa,
  });
  final String id, disciplinaId, materiaId, numero, titulo, descricao;
  final int etapas;
  final String html, capa;
  String get htmlUrl =>
      html.startsWith('http') ? html : '$r2BaseCompartilhado/$html';
  String get capaUrl =>
      capa.startsWith('http') ? capa : '$r2BaseCompartilhado/$capa';
  String get basePasta => htmlUrl.replaceAll(RegExp(r'/aula\.html.*$'), '');
  factory AulaInterativa.fromJson(Map<String, dynamic> j) => AulaInterativa(
        id: '${j['id']}',
        disciplinaId: '${j['d']}',
        materiaId: '${j['m']}',
        numero: '${j['n'] ?? ''}',
        titulo: '${j['t'] ?? ''}',
        descricao: '${j['desc'] ?? ''}',
        etapas: (j['etapas'] as num?)?.toInt() ?? 0,
        html: '${j['html'] ?? ''}',
        capa: '${j['capa'] ?? ''}',
      );
}

class CatalogoAulas {
  CatalogoAulas(this.materias, this.aulas) {
    // Indices diretos montados uma vez na carga do catalogo.
    // Antes cada build varria todas as aulas por materia, por
    // disciplina, pela ultima aberta e normalizava titulo e
    // descricao de todas a cada tecla da busca.
    for (final m in materias) {
      _porDisciplina.putIfAbsent(m.disciplinaId, () => []).add(m);
    }
    for (final a in aulas) {
      _porMateria.putIfAbsent(a.materiaId, () => []).add(a);
      _porId[a.id] = a;
      _alvoBusca[a.id] = _normalizarBuscaAula(
          '${a.titulo} ${a.descricao} ${disciplinaAula(a.disciplinaId).nome}');
    }
  }
  final List<MateriaAula> materias;
  final List<AulaInterativa> aulas;
  final _porMateria = <String, List<AulaInterativa>>{};
  final _porDisciplina = <String, List<MateriaAula>>{};
  final _porId = <String, AulaInterativa>{};
  final _alvoBusca = <String, String>{};
  List<AulaInterativa> daMateria(String id) => _porMateria[id] ?? const [];
  List<MateriaAula> daDisciplina(String id) =>
      _porDisciplina[id] ?? const [];
  AulaInterativa? porId(String id) => _porId[id];
  String alvoBusca(AulaInterativa aula) => _alvoBusca[aula.id] ?? '';
}

Future<CatalogoAulas>? _catalogoFuturo;

Future<CatalogoAulas> carregarCatalogoAulas() {
  return _catalogoFuturo ??= () async {
    try {
      final bruto = await rootBundle
          .loadString('assets/aulas-interativas/catalogo.ndjson');
      // Catalogo de 1,8 MB em NDJSON decodificado em lotes com
      // respiro, regra 185: compute no web roda no mesmo event
      // loop da tela e o jsonDecode unico segurava a transicao.
      final linhas = await decodificarObjetosEmLotes(bruto, tamanhoLote: 150);
      return CatalogoAulas(
        [
          for (final linha in linhas)
            if (linha['_t'] == 'm')
              MateriaAula.fromJson(
                  Map<String, dynamic>.from(linha['d'] as Map)),
        ],
        [
          for (final linha in linhas)
            if (linha['_t'] == 'a')
              AulaInterativa.fromJson(
                  Map<String, dynamic>.from(linha['d'] as Map)),
        ],
      );
    } catch (_) {
      _catalogoFuturo = null;
      rethrow;
    }
  }();
}

/// Extrai o literal JavaScript depois de `var NOME =` no HTML da
/// aula. O conteúdo do APP.PRIME nem sempre é JSON puro: parte das
/// aulas traz comentários de etapa, por exemplo `/* 1: CAPA */`,
/// aspas simples, chave sem aspas e vírgula sobrando. Tratar isso
/// como JSON derrubava a aula inteira com FormatException.
String? extrairJsonDoHtml(String html, String nome) {
  final marcador = RegExp(
    '(?:var|let|const)\\s+$nome\\s*=|(?:window\\.)?$nome\\s*=',
  );
  final m = marcador.firstMatch(html);
  if (m == null) return null;
  var i = m.end;
  while (i < html.length) {
    if (html.startsWith('//', i)) {
      final fim = html.indexOf('\n', i);
      i = fim < 0 ? html.length : fim + 1;
    } else if (html.startsWith('/*', i)) {
      final fim = html.indexOf('*/', i + 2);
      i = fim < 0 ? html.length : fim + 2;
    } else if (html[i] == '[' || html[i] == '{') {
      break;
    } else {
      i++;
    }
  }
  if (i >= html.length) return null;
  final pilha = <String>[];
  String? aspas;
  var escape = false;
  for (var j = i; j < html.length; j++) {
    final c = html[j];
    if (aspas != null) {
      if (escape) {
        escape = false;
      } else if (c == r'\') {
        escape = true;
      } else if (c == aspas) {
        aspas = null;
      }
      continue;
    }
    if (html.startsWith('//', j)) {
      final fim = html.indexOf('\n', j);
      j = fim < 0 ? html.length : fim;
      continue;
    }
    if (html.startsWith('/*', j)) {
      final fim = html.indexOf('*/', j + 2);
      j = fim < 0 ? html.length : fim + 1;
      continue;
    }
    if (c == '"' || c == "'" || c == '`') {
      aspas = c;
    } else if (c == '[' || c == '{') {
      pilha.add(c);
    } else if (c == ']' || c == '}') {
      if (pilha.isEmpty) return null;
      final abertura = pilha.removeLast();
      if ((abertura == '[' && c != ']') ||
          (abertura == '{' && c != '}')) {
        return null;
      }
      if (pilha.isEmpty) return html.substring(i, j + 1);
    }
  }
  return null;
}

bool _ehLetraJs(String c) =>
    RegExp(r'[A-Za-z_$À-ÖØ-öø-ÿ]').hasMatch(c);
bool _ehDigitoJs(String c) => RegExp(r'[0-9]').hasMatch(c);

int _pularEspacosEComentariosJs(String fonte, int i) {
  while (i < fonte.length) {
    if (RegExp(r'\s').hasMatch(fonte[i])) {
      i++;
    } else if (fonte.startsWith('//', i)) {
      final fim = fonte.indexOf('\n', i);
      i = fim < 0 ? fonte.length : fim + 1;
    } else if (fonte.startsWith('/*', i)) {
      final fim = fonte.indexOf('*/', i + 2);
      i = fim < 0 ? fonte.length : fim + 2;
    } else {
      break;
    }
  }
  return i;
}

/// Lê uma string JavaScript com aspas duplas, simples ou crase e
/// devolve o texto já sem os escapes. Interpolação de crase vira
/// espaço, porque dado de aula não pode executar código.
(String, int) _lerStringJs(String fonte, int inicio) {
  final aspas = fonte[inicio];
  final texto = StringBuffer();
  var i = inicio + 1;
  while (i < fonte.length) {
    final c = fonte[i];
    if (c == aspas) return (texto.toString(), i + 1);
    if (aspas == '`' && fonte.startsWith(r'${', i)) {
      var profundidade = 1;
      i += 2;
      String? aspasInternas;
      var escapeInterno = false;
      while (i < fonte.length && profundidade > 0) {
        final d = fonte[i];
        if (aspasInternas != null) {
          if (escapeInterno) {
            escapeInterno = false;
          } else if (d == r'\') {
            escapeInterno = true;
          } else if (d == aspasInternas) {
            aspasInternas = null;
          }
        } else if (d == '"' || d == "'" || d == '`') {
          aspasInternas = d;
        } else if (d == '{') {
          profundidade++;
        } else if (d == '}') {
          profundidade--;
        }
        i++;
      }
      texto.write(' ');
      continue;
    }
    if (c != r'\') {
      texto.write(c);
      i++;
      continue;
    }
    i++;
    if (i >= fonte.length) break;
    final e = fonte[i];
    switch (e) {
      case 'n':
        texto.write('\n');
      case 'r':
        texto.write('\r');
      case 't':
        texto.write('\t');
      case 'b':
        texto.write('\b');
      case 'f':
        texto.write('\f');
      case 'v':
        texto.write('\v');
      case '0':
        texto.write('\u0000');
      case 'x':
        final hex = i + 2 < fonte.length
            ? fonte.substring(i + 1, i + 3)
            : '';
        final valor = int.tryParse(hex, radix: 16);
        if (valor != null) {
          texto.writeCharCode(valor);
          i += 2;
        } else {
          texto.write('x');
        }
      case 'u':
        if (i + 1 < fonte.length && fonte[i + 1] == '{') {
          final fim = fonte.indexOf('}', i + 2);
          final valor = fim > i
              ? int.tryParse(fonte.substring(i + 2, fim), radix: 16)
              : null;
          if (valor != null) {
            texto.writeCharCode(valor);
            i = fim;
          }
        } else {
          final hex = i + 4 < fonte.length
              ? fonte.substring(i + 1, i + 5)
              : '';
          final valor = int.tryParse(hex, radix: 16);
          if (valor != null) {
            texto.writeCharCode(valor);
            i += 4;
          } else {
            texto.write('u');
          }
        }
      case '\n':
        break;
      default:
        texto.write(e);
    }
    i++;
  }
  return (texto.toString(), i);
}

/// Converte o literal JavaScript da aula em JSON válido sem
/// executar nada: comentários saem, aspas simples e crase viram
/// string JSON, chave sem aspas ganha aspas, vírgula sobrando sai
/// e undefined, NaN e Infinity viram null.
String converterJsParaJson(String fonte) {
  final saida = StringBuffer();
  var i = 0;
  var ultimoSignificativo = '';
  while (i < fonte.length) {
    final c = fonte[i];
    if (fonte.startsWith('//', i) || fonte.startsWith('/*', i)) {
      i = _pularEspacosEComentariosJs(fonte, i);
      saida.write(' ');
      continue;
    }
    if (c == '"' || c == "'" || c == '`') {
      final (texto, fim) = _lerStringJs(fonte, i);
      saida.write(jsonEncode(texto));
      ultimoSignificativo = '"';
      i = fim;
      continue;
    }
    if (_ehLetraJs(c)) {
      var fim = i + 1;
      while (fim < fonte.length &&
          (_ehLetraJs(fonte[fim]) || _ehDigitoJs(fonte[fim]))) {
        fim++;
      }
      final palavra = fonte.substring(i, fim);
      final depois = _pularEspacosEComentariosJs(fonte, fim);
      final ehChave = depois < fonte.length &&
          fonte[depois] == ':' &&
          (ultimoSignificativo == '{' || ultimoSignificativo == ',');
      if (ehChave) {
        saida.write(jsonEncode(palavra));
      } else if (palavra == 'true' ||
          palavra == 'false' ||
          palavra == 'null') {
        saida.write(palavra);
      } else if (palavra == 'undefined' ||
          palavra == 'NaN' ||
          palavra == 'Infinity') {
        saida.write('null');
      } else {
        saida.write(jsonEncode(palavra));
      }
      ultimoSignificativo = '"';
      i = fim;
      continue;
    }
    if (_ehDigitoJs(c) ||
        (c == '.' &&
            i + 1 < fonte.length &&
            _ehDigitoJs(fonte[i + 1])) ||
        (c == '-' &&
            i + 1 < fonte.length &&
            (_ehDigitoJs(fonte[i + 1]) || fonte[i + 1] == '.'))) {
      var fim = i;
      if (fonte[fim] == '-') fim++;
      if (fonte.startsWith('0x', fim) || fonte.startsWith('0X', fim)) {
        var hexFim = fim + 2;
        while (hexFim < fonte.length &&
            RegExp(r'[0-9A-Fa-f]').hasMatch(fonte[hexFim])) {
          hexFim++;
        }
        final valor =
            int.tryParse(fonte.substring(fim + 2, hexFim), radix: 16);
        saida.write('${c == '-' ? '-' : ''}${valor ?? 0}');
        ultimoSignificativo = '0';
        i = hexFim;
        continue;
      }
      while (fim < fonte.length &&
          RegExp(r'[0-9.eE+-]').hasMatch(fonte[fim])) {
        // Sinal só continua o número depois de expoente.
        if ((fonte[fim] == '+' || fonte[fim] == '-') &&
            !(fim > i && (fonte[fim - 1] == 'e' || fonte[fim - 1] == 'E'))) {
          break;
        }
        fim++;
      }
      var numero = fonte.substring(i, fim);
      if (numero.startsWith('-.')) numero = '-0${numero.substring(1)}';
      if (numero.startsWith('.')) numero = '0$numero';
      if (numero.endsWith('.')) numero = '${numero}0';
      saida.write(numero);
      ultimoSignificativo = '0';
      i = fim;
      continue;
    }
    if (c == ',') {
      final depois = _pularEspacosEComentariosJs(fonte, i + 1);
      if (depois < fonte.length &&
          (fonte[depois] == ']' || fonte[depois] == '}')) {
        i++;
        continue;
      }
    }
    saida.write(c);
    if (!RegExp(r'\s').hasMatch(c)) ultimoSignificativo = c;
    i++;
  }
  return saida.toString();
}

Object? _decodificarLiteralAula(String bruto) {
  try {
    return jsonDecode(bruto);
  } on FormatException {
    var convertido = converterJsParaJson(bruto);
    final concatJs = RegExp(r'"\s*\+\s*"');
    while (concatJs.hasMatch(convertido)) {
      convertido = convertido.replaceAll(concatJs, '');
    }
    return jsonDecode(convertido);
  }
}

class EtapaAula {
  const EtapaAula(this.dados);
  final Map<String, dynamic> dados;
  String get tipo => '${dados['tipo'] ?? 'Conteúdo'}';
  String get titulo => '${dados['titulo'] ?? ''}';
  String get kicker => '${dados['kicker'] ?? ''}';
  String get corpo => '${dados['corpo'] ?? ''}';
  String get narr => '${dados['narr'] ?? dados['intro'] ?? ''}';
  String get img => '${dados['img'] ?? ''}';
}

class ConteudoAula {
  const ConteudoAula(this.etapas, this.imagens);
  final List<EtapaAula> etapas;
  final Map<String, String> imagens;
}

ConteudoAula parseAulaHtml(String html) {
  final slidesBruto = extrairJsonDoHtml(html, 'SLIDES');
  if (slidesBruto == null) {
    throw const FormatException('aula sem SLIDES no HTML');
  }
  final decodificado = _decodificarLiteralAula(slidesBruto);
  if (decodificado is! List) {
    throw const FormatException('SLIDES da aula não é uma lista');
  }
  final etapas = <EtapaAula>[
    for (final s in decodificado)
      if (s is Map) EtapaAula(Map<String, dynamic>.from(s)),
  ];
  if (etapas.isEmpty) {
    throw const FormatException('aula sem etapas no HTML');
  }
  // IMG quebrado não derruba a aula: a capa do catálogo cobre a
  // primeira etapa e as demais seguem sem imagem.
  final imagens = <String, String>{};
  final imgBruto = extrairJsonDoHtml(html, 'IMG');
  if (imgBruto != null) {
    try {
      final mapa = _decodificarLiteralAula(imgBruto);
      if (mapa is Map) {
        mapa.forEach((k, v) => imagens['$k'] = '$v');
      }
    } catch (_) {
      imagens.clear();
    }
  }
  return ConteudoAula(etapas, imagens);
}

/// Texto limpo do corpo HTML, com negrito preservado como marca
/// simples para o renderizador de parágrafos.
List<String> paragrafosDoCorpo(String corpo) {
  if (corpo.trim().isEmpty) return const [];
  var texto = corpo
      .replaceAll(RegExp(r'<img[^>]*>', caseSensitive: false), '')
      .replaceAll(RegExp(r'</(p|div|li|h3|h4)>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<(b|strong)[^>]*>', caseSensitive: false), '**')
      .replaceAll(RegExp(r'</(b|strong)>', caseSensitive: false), '**')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"');
  return texto
      .split(RegExp(r'\n\s*\n'))
      .map((p) => p.replaceAll(RegExp(r'\s+'), ' ').trim())
      .where((p) => p.isNotEmpty)
      .toList();
}

TextSpan _spanNegrito(String texto, TextStyle base) {
  final partes = texto.split('**');
  return TextSpan(children: [
    for (var i = 0; i < partes.length; i++)
      TextSpan(
        text: partes[i],
        style: i.isOdd
            ? base.copyWith(fontWeight: FontWeight.w400, color: Colors.white)
            : base,
      ),
  ]);
}


/// Bloco de leitura da etapa, no mesmo texto da aula, só que com a
/// estrutura que o HTML original já tinha: título, tópico, citação
/// e tabela. Antes o conversor apagava essas marcas e juntava tudo
/// em texto corrido, print de Mason em Direito Penal, Noções Gerais.
enum TipoBlocoAula { paragrafo, titulo, topico, numerado, citacao, tabela }

class BlocoMarkdownAula {
  const BlocoMarkdownAula(
    this.tipo, {
    this.texto = '',
    this.nivel = 2,
    this.numero = 0,
    this.linhas = const [],
  });
  final TipoBlocoAula tipo;
  final String texto;
  final int nivel;
  final int numero;

  /// Linhas da tabela, primeira linha é o cabeçalho.
  final List<List<String>> linhas;
}

String _limparTextoAula(String texto) {
  var limpo = texto
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'");
  limpo = limpo.replaceAllMapped(
    RegExp(r'&#(\d+);'),
    (m) => String.fromCharCode(int.tryParse(m.group(1)!) ?? 32),
  );
  limpo = limpo.replaceAll(RegExp(r'\s+'), ' ').trim();
  // Negrito com espaço dentro da marca vira marca colada na palavra.
  limpo = limpo.replaceAllMapped(
    RegExp(r'\*\*([^*]*)\*\*'),
    (m) => '**${m.group(1)!.trim()}**',
  );
  return limpo.replaceAll('****', '').trim();
}

/// Converte o corpo da etapa em blocos Markdown sem trocar palavra
/// nenhuma: HTML com título, lista, citação e tabela mantém a
/// estrutura, e corpo já escrito em Markdown também é aceito.
List<BlocoMarkdownAula> blocosMarkdownDoCorpo(String corpo) {
  if (corpo.trim().isEmpty) return const [];
  if (!corpo.contains('<')) return _blocosDeMarkdown(corpo);
  final blocos = <BlocoMarkdownAula>[];
  final buffer = StringBuffer();
  TipoBlocoAula? tipoAtual;
  var nivelAtual = 2;
  var numeroAtual = 0;
  final listas = <String>[];
  final contadores = <int>[];
  var ignorando = 0;
  var emTabela = false;
  var linhasTabela = <List<String>>[];
  List<String>? linhaAtual;
  StringBuffer? celulaAtual;

  void fecharBloco() {
    final texto = _limparTextoAula(buffer.toString());
    buffer.clear();
    if (texto.isNotEmpty) {
      blocos.add(BlocoMarkdownAula(
        tipoAtual ?? TipoBlocoAula.paragrafo,
        texto: texto,
        nivel: nivelAtual,
        numero: numeroAtual,
      ));
    }
    tipoAtual = null;
    numeroAtual = 0;
  }

  void escrever(String texto) {
    if (emTabela) {
      celulaAtual?.write(texto);
    } else if (ignorando == 0) {
      buffer.write(texto);
    }
  }

  for (final token in RegExp(r'<[^>]+>|[^<]+').allMatches(corpo)) {
    final parte = token.group(0)!;
    if (!parte.startsWith('<')) {
      escrever(parte);
      continue;
    }
    final nome = RegExp(r'^</?\s*([a-zA-Z][a-zA-Z0-9]*)')
            .firstMatch(parte)
            ?.group(1)
            ?.toLowerCase() ??
        '';
    final fechando = parte.startsWith('</');
    if (nome == 'script' || nome == 'style') {
      ignorando += fechando ? -1 : 1;
      if (ignorando < 0) ignorando = 0;
      continue;
    }
    if (ignorando > 0) continue;
    if (nome == 'b' || nome == 'strong') {
      escrever('**');
      continue;
    }
    if (nome == 'em' || nome == 'i') {
      escrever('*');
      continue;
    }
    if (nome == 'br') {
      escrever(' ');
      continue;
    }
    if (emTabela) {
      if (!fechando && nome == 'tr') {
        linhaAtual = [];
      } else if (!fechando && (nome == 'th' || nome == 'td')) {
        celulaAtual = StringBuffer();
      } else if (fechando && (nome == 'th' || nome == 'td')) {
        linhaAtual?.add(_limparTextoAula(celulaAtual?.toString() ?? ''));
        celulaAtual = null;
      } else if (fechando && nome == 'tr') {
        if (linhaAtual != null && linhaAtual!.isNotEmpty) {
          linhasTabela.add(linhaAtual!);
        }
        linhaAtual = null;
      } else if (fechando && nome == 'table') {
        if (linhasTabela.isNotEmpty) {
          blocos.add(BlocoMarkdownAula(TipoBlocoAula.tabela,
              linhas: linhasTabela));
        }
        emTabela = false;
        linhasTabela = [];
      }
      continue;
    }
    if (!fechando && nome == 'table') {
      fecharBloco();
      emTabela = true;
      linhasTabela = [];
    } else if (!fechando && RegExp(r'^h[1-6]$').hasMatch(nome)) {
      fecharBloco();
      tipoAtual = TipoBlocoAula.titulo;
      final nivel = int.parse(nome.substring(1));
      nivelAtual = nivel < 2 ? 2 : (nivel > 4 ? 4 : nivel);
    } else if (!fechando && (nome == 'ul' || nome == 'ol')) {
      fecharBloco();
      listas.add(nome);
      contadores.add(0);
    } else if (fechando && (nome == 'ul' || nome == 'ol')) {
      fecharBloco();
      if (listas.isNotEmpty) listas.removeLast();
      if (contadores.isNotEmpty) contadores.removeLast();
    } else if (!fechando && nome == 'li') {
      fecharBloco();
      if (listas.isNotEmpty && listas.last == 'ol') {
        contadores[contadores.length - 1]++;
        numeroAtual = contadores.last;
        tipoAtual = TipoBlocoAula.numerado;
      } else {
        tipoAtual = TipoBlocoAula.topico;
      }
    } else if (!fechando && nome == 'blockquote') {
      fecharBloco();
      tipoAtual = TipoBlocoAula.citacao;
    } else if (!fechando && nome == 'p') {
      // Parágrafo dentro de tópico, citação ou título continua no
      // mesmo bloco, sem perder o marcador.
      if (tipoAtual == null || tipoAtual == TipoBlocoAula.paragrafo) {
        fecharBloco();
        tipoAtual = TipoBlocoAula.paragrafo;
      } else {
        escrever(' ');
      }
    } else if (nome == 'div' || nome == 'section' || nome == 'article') {
      if (tipoAtual == null || tipoAtual == TipoBlocoAula.paragrafo) {
        fecharBloco();
      } else {
        escrever(' ');
      }
    } else if (fechando &&
        (RegExp(r'^h[1-6]$').hasMatch(nome) ||
            nome == 'p' ||
            nome == 'li' ||
            nome == 'blockquote')) {
      fecharBloco();
    }
  }
  fecharBloco();
  return blocos;
}

List<BlocoMarkdownAula> _blocosDeMarkdown(String corpo) {
  final blocos = <BlocoMarkdownAula>[];
  final paragrafo = StringBuffer();
  var linhasTabela = <List<String>>[];

  void fecharParagrafo() {
    final texto = _limparTextoAula(paragrafo.toString());
    paragrafo.clear();
    if (texto.isNotEmpty) {
      blocos.add(BlocoMarkdownAula(TipoBlocoAula.paragrafo, texto: texto));
    }
  }

  void fecharTabela() {
    if (linhasTabela.isNotEmpty) {
      blocos.add(
          BlocoMarkdownAula(TipoBlocoAula.tabela, linhas: linhasTabela));
      linhasTabela = [];
    }
  }

  for (final linhaBruta in corpo.split('\n')) {
    final linha = linhaBruta.trim();
    if (linha.isEmpty) {
      fecharParagrafo();
      fecharTabela();
      continue;
    }
    final titulo = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(linha);
    final topico = RegExp(r'^[-*•]\s+(.*)$').firstMatch(linha);
    final numerado = RegExp(r'^(\d+)[.)]\s+(.*)$').firstMatch(linha);
    final citacao = RegExp(r'^>\s?(.*)$').firstMatch(linha);
    if (linha.startsWith('|') && linha.endsWith('|')) {
      fecharParagrafo();
      final celulas = linha
          .substring(1, linha.length - 1)
          .split('|')
          .map((c) => _limparTextoAula(c))
          .toList();
      final separador =
          celulas.every((c) => RegExp(r'^:?-{3,}:?$').hasMatch(c));
      if (!separador) linhasTabela.add(celulas);
    } else if (titulo != null) {
      fecharParagrafo();
      fecharTabela();
      final nivel = titulo.group(1)!.length;
      blocos.add(BlocoMarkdownAula(TipoBlocoAula.titulo,
          texto: _limparTextoAula(titulo.group(2)!),
          nivel: nivel < 2 ? 2 : (nivel > 4 ? 4 : nivel)));
    } else if (topico != null) {
      fecharParagrafo();
      fecharTabela();
      blocos.add(BlocoMarkdownAula(TipoBlocoAula.topico,
          texto: _limparTextoAula(topico.group(1)!)));
    } else if (numerado != null) {
      fecharParagrafo();
      fecharTabela();
      blocos.add(BlocoMarkdownAula(TipoBlocoAula.numerado,
          texto: _limparTextoAula(numerado.group(2)!),
          numero: int.parse(numerado.group(1)!)));
    } else if (citacao != null) {
      fecharParagrafo();
      fecharTabela();
      blocos.add(BlocoMarkdownAula(TipoBlocoAula.citacao,
          texto: _limparTextoAula(citacao.group(1)!)));
    } else {
      fecharTabela();
      if (paragrafo.isNotEmpty) paragrafo.write(' ');
      paragrafo.write(linha);
    }
  }
  fecharParagrafo();
  fecharTabela();
  return blocos;
}

/// O mesmo conteúdo em Markdown de verdade, para conferir, copiar
/// ou gravar a etapa sem perder título, tópico e tabela.
String markdownDoCorpo(String corpo) {
  final partes = <String>[];
  for (final bloco in blocosMarkdownDoCorpo(corpo)) {
    switch (bloco.tipo) {
      case TipoBlocoAula.titulo:
        partes.add('${'#' * bloco.nivel} ${bloco.texto}');
      case TipoBlocoAula.topico:
        partes.add('- ${bloco.texto}');
      case TipoBlocoAula.numerado:
        partes.add('${bloco.numero}. ${bloco.texto}');
      case TipoBlocoAula.citacao:
        partes.add('> ${bloco.texto}');
      case TipoBlocoAula.paragrafo:
        partes.add(bloco.texto);
      case TipoBlocoAula.tabela:
        final colunas =
            bloco.linhas.fold(0, (m, l) => l.length > m ? l.length : m);
        String linhaMd(List<String> linha) =>
            '| ${[for (var i = 0; i < colunas; i++) (i < linha.length ? linha[i] : '').replaceAll('|', r'\|')].join(' | ')} |';
        partes.add([
          linhaMd(bloco.linhas.first),
          '| ${List.filled(colunas, '---').join(' | ')} |',
          for (final linha in bloco.linhas.skip(1)) linhaMd(linha),
        ].join('\n'));
    }
  }
  return partes.join('\n\n');
}

const _chaveProgresso = 'aulas_interativas_progresso_v1';
const _chaveFavoritos = 'aulas_interativas_favoritos_v1';
const _chaveUltima = 'aulas_interativas_ultima_v1';
const _chaveRecentes = 'aulas_interativas_recentes_v1';

String _formatarNumeroAulas(int numero) {
  final texto = numero.toString();
  final partes = <String>[];
  for (var fim = texto.length; fim > 0; fim -= 3) {
    final inicio = fim - 3 < 0 ? 0 : fim - 3;
    partes.insert(0, texto.substring(inicio, fim));
  }
  return partes.join('.');
}

String _normalizarBuscaAula(String texto) {
  const mapa = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c', 'ñ': 'n',
  };
  return texto
      .toLowerCase()
      .split('')
      .map((c) => mapa[c] ?? c)
      .join();
}

class TelaAulasInterativas extends StatefulWidget {
  const TelaAulasInterativas({super.key, this.onVoltar});

  /// Na aba central do rodape, voltar entrega o Inicio. Aberta
  /// por rota empurrada, sem callback, fecha a rota atual.
  final VoidCallback? onVoltar;
  @override
  State<TelaAulasInterativas> createState() => _TelaAulasInterativasState();
}

class _TelaAulasInterativasState extends State<TelaAulasInterativas> {
  CatalogoAulas? _catalogo;
  String? _erro;
  // Vazio vale Todas. Manter String evita quebrar o hot reload de um State ja montado.
  String _disciplina = '';
  String _busca = '';
  Map<String, int> _progresso = {};
  Set<String> _favoritos = {};
  String? _ultimaId;
  List<String>? _recentesGuardados;
  List<String> get _recentes => _recentesGuardados ?? const [];
  set _recentes(List<String> valor) => _recentesGuardados = valor;
  Timer? _esperaBusca;
  bool _abrindoAtalho = false;
  final _buscaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _esperaBusca?.cancel();
    _buscaCtrl.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final catalogo = await carregarCatalogoAulas();
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(_chaveProgresso);
      final progresso = <String, int>{};
      if (bruto != null) {
        (jsonDecode(bruto) as Map<String, dynamic>)
            .forEach((k, v) => progresso[k] = (v as num).toInt());
      }
      if (!mounted) return;
      setState(() {
        _catalogo = catalogo;
        _progresso = progresso;
        _favoritos = (prefs.getStringList(_chaveFavoritos) ?? []).toSet();
        _ultimaId = prefs.getString(_chaveUltima);
        _recentes = prefs.getStringList(_chaveRecentes) ??
            (_ultimaId == null ? const [] : [_ultimaId!]);
      });
    } catch (e) {
      if (mounted) {
        setState(() => _erro =
            'Não foi possível carregar o catálogo de aulas agora.');
      }
    }
  }

  Future<void> _alternarFavorito(AulaInterativa aula) async {
    setState(() {
      if (!_favoritos.remove(aula.id)) _favoritos.add(aula.id);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_chaveFavoritos, _favoritos.toList());
  }

  void _abrirAula(AulaInterativa aula, {VoidCallback? aoAtualizar}) {
    Navigator.of(context)
        .push(MaterialPageRoute(
          builder: (_) => PlayerAulaInterativa(aula: aula),
        ))
        .then((_) async {
          await _carregar();
          aoAtualizar?.call();
        });
  }

  void _abrirMateria(MateriaAula materia) {
    final catalogo = _catalogo;
    if (catalogo == null) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _TelaMateriaAula(
        materia: materia,
        aulas: catalogo.daMateria(materia.id),
        progresso: _progresso,
        favoritos: _favoritos,
        aoAbrir: _abrirAula,
        aoFavoritar: _alternarFavorito,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final catalogo = _catalogo;
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 32.0 : 16.0;
    final busca = _normalizarBuscaAula(_busca.trim());
    final resultadosBusca = busca.length < 3 || catalogo == null
        ? const <AulaInterativa>[]
        : catalogo.aulas
            .where((a) => catalogo.alvoBusca(a).contains(busca))
            .take(60)
            .toList();
    final disciplinaSelecionada =
        _disciplina.isEmpty ? null : disciplinaAula(_disciplina);
    final materias = disciplinaSelecionada == null || catalogo == null
        ? const <MateriaAula>[]
        : catalogo.daDisciplina(disciplinaSelecionada.id);
    final ultima =
        catalogo != null && _ultimaId != null ? catalogo.porId(_ultimaId!) : null;

    return Scaffold(
      backgroundColor: _fundo,
      body: RolagemPaginaEstudos(
        child: CustomScrollView(
          physics: fisicaCarrosselEstudos,
          slivers: [
            // Painel igual ao Início: mesmo tamanho, mesma borda
            // inferior de 32 e busca encaixada 32 atrás dele.
            // Aulas é função central do rodapé, então a capa não
            // tem botão voltar próprio.
            SliverToBoxAdapter(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                      top: (desktop
                              ? 225.0
                              : 250.0 +
                                  MediaQuery.paddingOf(context).top) -
                          (desktop ? 0 : 32),
                    ),
                    child: _buscaWidget(),
                  ),
                  _painel(),
                ],
              ),
            ),
            if (_erro != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        _erro!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _muted),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () {
                          setState(() => _erro = null);
                          _carregar();
                        },
                        child: const Text('Tentar de novo'),
                      ),
                    ],
                  ),
                ),
              ),
            if (busca.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(margem, 14, margem, 4),
                  child: _acoesAulas(),
                ),
              ),
            if (catalogo == null && _erro == null)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(margem, 18, margem, 40),
                sliver: SliverList.separated(
                  itemCount: 5,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, __) => Container(
                    key: const Key('aulas-esqueleto-catalogo'),
                    height: 132,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E3036),
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              )
            else if (busca.length >= 3 && resultadosBusca.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Nenhuma aula encontrada para essa busca.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted),
                  ),
                ),
              )
            else if (busca.length >= 3)
              SliverList.builder(
                itemCount: resultadosBusca.length,
                itemBuilder: (context, i) =>
                    _linhaAula(resultadosBusca[i], mostrarDisciplina: true),
              )
            else if (catalogo != null) ...[
              if (ultima != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(margem, 10, margem, 4),
                    child: _continuar(ultima),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(margem, 18, margem, 12),
                  child: _cabecalhoAreas(catalogo, disciplinaSelecionada),
                ),
              ),
              if (disciplinaSelecionada == null)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(margem, 2, margem, 40),
                  sliver: SliverGrid.builder(
                    itemCount: disciplinasAulas.length,
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount:
                          MediaQuery.sizeOf(context).width >= 768 ? 2 : 1,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 132,
                    ),
                    itemBuilder: (context, i) =>
                        _cardArea(disciplinasAulas[i], catalogo, i),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(margem, 2, margem, 40),
                  sliver: SliverList.separated(
                    itemCount: materias.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) =>
                        _cardMateria(materias[i], catalogo),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _painel() {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final insetTopo = desktop ? 0.0 : MediaQuery.paddingOf(context).top;
    final altura = desktop ? 225.0 : 250.0 + insetTopo;
    return Container(
      key: const Key('aulas-painel-padrao-inicio'),
      height: altura,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF2A1D03),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: ZoomEntradaCapa(
              alinhamento: desktop
                  ? const Alignment(0.35, -0.18)
                  : Alignment.centerRight,
              child: Image.asset(
              // Capa de Pilulas do APP.PRIME, a menina estudando
              // ao por do sol amarelo, trazida para Aulas.
              'assets/images/aulas-interativas-hero.webp',
              key: const Key('aulas-capa-pilulas-amarela'),
              fit: BoxFit.cover,
              alignment: desktop
                  ? const Alignment(0.35, -0.18)
                  : Alignment.centerRight,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
              cacheWidth: 1280,
              // Asset novo nao entra no pacote do preview so com
              // hot reload. Sem esta reserva, o Flutter desenha o
              // X vermelho de asset ausente sobre o painel ate o
              // preview reabrir e empacotar a imagem nova.
              errorBuilder: (_, __, ___) => const DecoratedBox(
                key: Key('aulas-capa-reserva-sem-x'),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      Color(0xFFF59E0B),
                      Color(0xFF92400E),
                      Color(0xFF241A05),
                    ],
                  ),
                ),
              ),
              ),
            ),
          ),
          // Efeito somente amarelo embaixo, correcao de Mason:
          // o painel de cima nao e vermelho. A parte de cima da
          // capa fica limpa, sem veu cobrindo a menina.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: altura * .52,
            child: const DecoratedBox(
              key: Key('aulas-capa-efeito-amarelo-embaixo'),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x00000000),
                    Color(0x2EFACC15),
                    Color(0x66D97706),
                    Color(0xE62A1D03),
                  ],
                  stops: [0, .38, .72, 1],
                ),
              ),
            ),
          ),
          // Mesma animacao do painel da Biblioteca, elementos
          // juridicos subindo e brilho vindo por baixo, so que
          // amarela nas Aulas, ordem de Mason.
          const Positioned.fill(
            child: BrilhoAmbiente(
              key: Key('aulas-painel-brilho-amarelo'),
              corDestaque: _amarelo,
              veuLeitura: true,
              protegerTituloEsquerda: true,
            ),
          ),
          const Positioned.fill(
            child: BrilhoDiscretoVacatio(
              duracao: Duration(milliseconds: 3200),
              alfa: .10,
              repetir: false,
            ),
          ),
          // Onda animada da base igual a da Biblioteca, ordem de
          // Mason em 2026-12-19, amarela nas Aulas e atras do
          // titulo, combinando com a capa.
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: OndaPainelVacatio(
              key: Key('aulas-painel-onda-amarela'),
              cor: _amarelo,
              corClara: _amareloClaro,
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                desktop ? 32 : 16,
                12 + insetTopo,
                desktop ? 32 : 16,
                24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Mesma tipografia da marca do Início: Playfair
                  // Display, primeira palavra branca e segunda em
                  // itálico na cor principal, sem tag na direita e
                  // sem botão voltar na capa da aba central.
                  Text(
                    'Aulas',
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: desktop ? 32 : 28,
                      fontWeight: FontWeight.w400,
                      height: 1.02,
                      color: Colors.white,
                      shadows: const [
                        Shadow(
                          color: Color(0xF2000000),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Interativas',
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontStyle: FontStyle.italic,
                      fontSize: desktop ? 34 : 30,
                      fontWeight: FontWeight.w400,
                      height: 1.02,
                      color: _amarelo,
                      shadows: const [
                        Shadow(
                          color: Color(0xB37C2D12),
                          blurRadius: 14,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Narrativa, casos, fixação ativa e questões práticas, etapa por etapa.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontStyle: FontStyle.italic,
                      fontSize: 12.5,
                      height: 1.3,
                      color: Color(0xE6FFFFFF),
                      shadows: [
                        Shadow(
                          color: Color(0xCC000000),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buscaWidget() => BuscaVacatio(
        titulo: 'Aprenda etapa por etapa',
        placeholder: 'Buscar aula por tema',
        subtitulo: 'Busque pelo tema e continue de onde parou',
        corDestaque: _amarelo,
        controller: _buscaCtrl,
        chaveCampo: const Key('aulas-busca-preta-padrao'),
        onChanged: (v) {
          _esperaBusca?.cancel();
          _esperaBusca = Timer(const Duration(milliseconds: 220), () {
            if (mounted) setState(() => _busca = v);
          });
        },
      );

  /// Funções dinâmicas iguais ao desenho de Resumos: só ícone e
  /// texto depois da busca, sem caixa atrás. Desempenho e Favoritos
  /// pedidos por Mason, mais Recentes e Em Alta. Cada atalho abre
  /// pagina dedicada empurrada, com titulo, voltar e busca propria,
  /// ordem de Wesley em 2026-12-23. Antes Desempenho e Em Alta
  /// abriam folha e Favoritos e Recentes trocavam a vista na mesma
  /// tela.
  Widget _acoesAulas() => Row(children: [
        _atalhoAulas(
          Icons.bar_chart_outlined,
          'Desempenho',
          _desempenhoPagina,
        ),
        _atalhoAulas(
          Icons.bookmark_border,
          'Favoritos',
          () => _listaPagina(favoritos: true),
        ),
        _atalhoAulas(
          Icons.history,
          'Recentes',
          () => _listaPagina(favoritos: false),
        ),
        _atalhoAulas(
          Icons.local_fire_department_outlined,
          'Em Alta',
          _emAltaPagina,
        ),
      ]);

  Widget _atalhoAulas(
    IconData icone,
    String rotulo,
    VoidCallback onTap,
  ) =>
      Expanded(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: Key('aulas-atalho-${rotulo.toLowerCase()}'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(icone, size: 28, color: _amarelo),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    rotulo,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 12,
                      // Correcao de Mason em 2026-12-19: titulo de
                      // funcao sem negrito, peso medio.
                      fontWeight: FontWeight.w400,
                      color: Color(0xE6FFFFFF),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 22,
                  height: 3,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );

  Future<void> _paginaAtalho(
    String titulo,
    String dicaBusca,
    String chaveBusca,
    Widget Function(
      BuildContext context,
      String busca,
      VoidCallback atualizar,
    ) builder,
  ) async {
    if (_abrindoAtalho) return;
    _abrindoAtalho = true;
    try {
      if (_catalogo == null) await _carregar();
    } finally {
      _abrindoAtalho = false;
    }
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaginaAtalhoPraticarEstudos(
          titulo: titulo,
          dicaBusca: dicaBusca,
          chaveBusca: Key(chaveBusca),
          fundo: _fundo,
          builder: builder,
        ),
      ),
    );
  }

  bool _combinaBuscaAula(AulaInterativa aula, String termo) =>
      termo.isEmpty ||
      normalizarTextoBuscaEstudos(
              '${aula.titulo} ${aula.descricao} '
              '${disciplinaAula(aula.disciplinaId).nome}')
          .contains(termo);

  Widget _vazioAulas(String texto, IconData icone) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: VazioAtalhoPraticarEstudos(texto: texto, icone: icone),
      );

  void _listaPagina({required bool favoritos}) {
    _paginaAtalho(
      favoritos ? 'FAVORITOS' : 'RECENTES',
      favoritos ? 'Buscar aula favorita' : 'Buscar aula recente',
      favoritos ? 'aulas-favoritos-busca' : 'aulas-recentes-busca',
      (context, busca, atualizar) {
        final catalogo = _catalogo;
        if (catalogo == null) {
          return _vazioAulas(
            'Não foi possível carregar o catálogo de aulas agora.',
            favoritos ? Icons.bookmark_border : Icons.history,
          );
        }
        final porId = {for (final a in catalogo.aulas) a.id: a};
        final ids = favoritos ? _favoritos : _recentes;
        final todas = [
          for (final id in ids)
            if (porId[id] != null) porId[id]!,
        ];
        final termo = normalizarTextoBuscaEstudos(busca);
        final aulas =
            todas.where((a) => _combinaBuscaAula(a, termo)).toList();
        return ListView(
          padding: const EdgeInsets.only(top: 4, bottom: 40),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                favoritos
                    ? '${_formatarNumeroAulas(todas.length)} aulas guardadas para rever quando quiser.'
                    : 'Continue de onde parou, da última aula aberta para trás.',
                style: const TextStyle(color: _muted, fontSize: 12.5),
              ),
            ),
            if (aulas.isEmpty)
              _vazioAulas(
                todas.isNotEmpty
                    ? 'Nenhuma aula encontrada para essa busca.'
                    : favoritos
                        ? 'Nenhuma aula favoritada ainda. Toque no coração de uma aula para guardar aqui.'
                        : 'Nenhuma aula aberta ainda. A última aula estudada aparece aqui para continuar.',
                favoritos ? Icons.bookmark_border : Icons.history,
              )
            else
              for (final aula in aulas)
                _linhaAula(
                  aula,
                  mostrarDisciplina: true,
                  aoAtualizar: atualizar,
                ),
          ],
        );
      },
    );
  }

  void _desempenhoPagina() {
    _paginaAtalho(
      'DESEMPENHO',
      'Buscar aula iniciada',
      'aulas-desempenho-busca',
      (context, busca, atualizar) {
        final catalogo = _catalogo;
        if (catalogo == null) {
          return _vazioAulas(
            'Não foi possível carregar o catálogo de aulas agora.',
            Icons.bar_chart_outlined,
          );
        }
        var iniciadas = 0;
        var concluidas = 0;
        var etapasFeitas = 0;
        var etapasTotal = 0;
        for (final aula in catalogo.aulas) {
          final etapa = _progresso[aula.id] ?? 0;
          etapasTotal += aula.etapas;
          etapasFeitas += etapa.clamp(0, aula.etapas).toInt();
          if (etapa > 0) iniciadas++;
          if (aula.etapas > 0 && etapa >= aula.etapas) concluidas++;
        }
        final percentual =
            etapasTotal == 0 ? 0 : (etapasFeitas * 100 / etapasTotal).round();
        final termo = normalizarTextoBuscaEstudos(busca);
        final aulasIniciadas = catalogo.aulas
            .where((a) => (_progresso[a.id] ?? 0) > 0)
            .where((a) => _combinaBuscaAula(a, termo))
            .toList();
        return ListView(
          padding: const EdgeInsets.only(top: 4, bottom: 40),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    _numeroDesempenho(
                        Icons.play_circle_outline, iniciadas, 'Iniciadas'),
                    const SizedBox(width: 10),
                    _numeroDesempenho(
                        Icons.check_circle_outline, concluidas, 'Concluídas'),
                    const SizedBox(width: 10),
                    _numeroDesempenho(Icons.bookmark_border,
                        _favoritos.length, 'Favoritos'),
                  ]),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _borda),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Expanded(
                            child: Text(
                              'Etapas concluídas',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                          Text(
                            '$percentual%',
                            style: const TextStyle(
                              color: _amareloClaro,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ]),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value:
                              etapasTotal == 0 ? 0 : etapasFeitas / etapasTotal,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(99),
                          backgroundColor: _borda,
                          color: _amarelo,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${_formatarNumeroAulas(etapasFeitas)} de ${_formatarNumeroAulas(etapasTotal)} etapas no catálogo de ${_formatarNumeroAulas(catalogo.aulas.length)} aulas.',
                          style: const TextStyle(color: _muted, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Aulas iniciadas',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            if (aulasIniciadas.isEmpty)
              _vazioAulas(
                iniciadas > 0
                    ? 'Nenhuma aula iniciada encontrada para essa busca.'
                    : 'Nenhuma aula iniciada ainda. Comece uma aula e seu progresso aparece aqui.',
                Icons.bar_chart_outlined,
              )
            else
              for (final aula in aulasIniciadas)
                _linhaAula(
                  aula,
                  mostrarDisciplina: true,
                  aoAtualizar: atualizar,
                ),
          ],
        );
      },
    );
  }

  Widget _numeroDesempenho(IconData icone, int numero, String rotulo) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF2E3036),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borda),
          ),
          child: Column(children: [
            Icon(icone, color: _amarelo, size: 21),
            const SizedBox(height: 6),
            Text(
              _formatarNumeroAulas(numero),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                rotulo.toUpperCase(),
                maxLines: 1,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ]),
        ),
      );

  void _emAltaPagina() {
    const ids = [
      'constitucional',
      'penal',
      'administrativo',
      'processual-penal',
      'civil',
      'processual-civil',
      'tributario',
      'trabalho',
    ];
    _paginaAtalho(
      'EM ALTA',
      'Buscar área em alta',
      'aulas-em-alta-busca',
      (context, busca, atualizar) {
        final catalogo = _catalogo;
        if (catalogo == null) {
          return _vazioAulas(
            'Não foi possível carregar o catálogo de aulas agora.',
            Icons.local_fire_department_outlined,
          );
        }
        final termo = normalizarTextoBuscaEstudos(busca);
        final disciplinas = [
          for (final id in ids)
            if (termo.isEmpty ||
                normalizarTextoBuscaEstudos(disciplinaAula(id).nome)
                    .contains(termo))
              disciplinaAula(id),
        ];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
          children: [
            const Text(
              'Áreas fundamentais para estudo diário, faculdade e concursos:',
              style: TextStyle(color: _muted, fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            if (disciplinas.isEmpty)
              VazioAtalhoPraticarEstudos(
                texto: 'Nenhuma área em alta encontrada para essa busca.',
                icone: Icons.local_fire_department_outlined,
              )
            else
              for (final disciplina in disciplinas) ...[
                Material(
                  color: const Color(0xFF2E3036),
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _disciplina = disciplina.id);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _borda),
                      ),
                      child: Row(children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: disciplina.cor.withValues(alpha: .14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: disciplina.cor.withValues(alpha: .35),
                            ),
                          ),
                          child: Icon(disciplina.icone,
                              color: disciplina.cor, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                disciplina.nome,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              Text(
                                '${_formatarNumeroAulas(catalogo.aulas.where((a) => a.disciplinaId == disciplina.id).length)} aulas interativas',
                                style: const TextStyle(
                                    color: _muted, fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right,
                            color: _muted, size: 20),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
              ],
          ],
        );
      },
    );
  }

  Widget _cabecalhoAreas(
    CatalogoAulas catalogo,
    DisciplinaAula? disciplina,
  ) {
    final totalAulas = disciplina == null
        ? catalogo.aulas.length
        : catalogo.aulas.where((a) => a.disciplinaId == disciplina.id).length;
    final totalMaterias = disciplina == null
        ? catalogo.materias.length
        : catalogo.daDisciplina(disciplina.id).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (disciplina != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('aulas-voltar-areas'),
            onPressed: () => setState(() => _disciplina = ''),
            icon: const Icon(Icons.arrow_back, size: 17, color: _amarelo),
            label: const Text(
              'Todas as áreas',
              style: TextStyle(color: _amarelo, fontWeight: FontWeight.w400),
            ),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 48),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
          ),
        ),
      Text(
        disciplina?.nome ?? 'Áreas de Aulas',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        disciplina == null
            ? '${_formatarNumeroAulas(totalAulas)} aulas em ${_formatarNumeroAulas(totalMaterias)} matérias e ${disciplinasAulas.length} áreas'
            : '${_formatarNumeroAulas(totalAulas)} aulas em ${_formatarNumeroAulas(totalMaterias)} matérias',
        style: const TextStyle(color: _muted, fontSize: 12.5),
      ),
    ]);
  }

  Widget _continuar(AulaInterativa aula) {
    final etapa = _progresso[aula.id] ?? 0;
    final disciplina = disciplinaAula(aula.disciplinaId);
    final concluida = aula.etapas > 0 && etapa >= aula.etapas;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: const Key('aulas-continuar'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => _abrirAula(aula),
        child: Ink(
          height: 88,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _amarelo.withValues(alpha: .20),
                _amarelo.withValues(alpha: .05),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _amarelo.withValues(alpha: .35)),
          ),
          child: Row(children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(16)),
              child: Image.network(
                aula.capaUrl,
                width: 76,
                height: 88,
                fit: BoxFit.cover,
                cacheWidth: 228,
                errorBuilder: (_, __, ___) => Container(
                  width: 76,
                  height: 88,
                  color: disciplina.cor.withValues(alpha: .25),
                  child: Icon(Icons.play_circle_outline,
                      color: disciplina.cor),
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.play_lesson_outlined,
                        size: 12, color: _amareloClaro),
                    const SizedBox(width: 5),
                    const Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'CONTINUAR AULA',
                          maxLines: 1,
                          style: TextStyle(
                            color: _amareloClaro,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 3),
                  Text(
                    aula.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontStyle: FontStyle.italic,
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: disciplina.cor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        concluida
                            ? '${disciplina.nome} · concluída'
                            : aula.etapas > 0
                                ? '${disciplina.nome} · etapa ${etapa + 1} de ${aula.etapas}'
                                : disciplina.nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xE6FFC2CC),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 14),
              child: Icon(Icons.arrow_forward, color: _amarelo, size: 28),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _barraProgressoAula({
    required Key chave,
    required double fracao,
    required Color cor,
  }) {
    final percentual = (fracao.clamp(0, 1) * 100).round();
    return Row(children: [
      Expanded(
        // Piloto flutter_motion_studio regra 655: barra de
        // progresso animada do pacote, chave e semantica iguais.
        child: Semantics(
          key: chave,
          label: 'Progresso',
          value: '$percentual%',
          child: BarraProgressoMotionEstudos(
            valor: fracao.clamp(0, 1).toDouble(),
            cor: cor,
          ),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        '$percentual%',
        maxLines: 1,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: cor,
        ),
      ),
    ]);
  }

  Widget _acaoAula({
    required Key chave,
    required String rotulo,
    required Color cor,
  }) {
    return Container(
      key: chave,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        rotulo,
        maxLines: 1,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w400,
          color: cor.computeLuminance() > 0.45
              ? const Color(0xFF1C1603)
              : Colors.white,
        ),
      ),
    );
  }

  Widget _cardArea(
    DisciplinaAula disciplina,
    CatalogoAulas catalogo,
    int indice,
  ) {
    final materias = catalogo.daDisciplina(disciplina.id);
    final aulas =
        catalogo.aulas.where((a) => a.disciplinaId == disciplina.id).toList();
    final concluidas = aulas
        .where((a) => a.etapas > 0 && (_progresso[a.id] ?? 0) >= a.etapas)
        .length;
    final fracao =
        aulas.isEmpty ? 0.0 : (concluidas / aulas.length).clamp(0, 1).toDouble();
    final iniciadas =
        aulas.where((a) => (_progresso[a.id] ?? 0) > 0).length;
    final rotuloAcao = aulas.isNotEmpty && concluidas >= aulas.length
        ? 'Revisar'
        : iniciadas > 0
            ? 'Continuar'
            : 'Começar';
    return Material(
      color: _cardCinza,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('aulas-area-${disciplina.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _disciplina = disciplina.id),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _bordaCinza),
          ),
          child: Row(children: [
            Stack(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                // Capa embutida na build: nasce instantanea, sem
                // esperar rede, e Tributario nao cai mais no icone.
                child: Image.asset(
                  disciplina.capaAsset,
                  key: Key('aulas-area-capa-${disciplina.id}'),
                  width: 64,
                  height: 92,
                  fit: BoxFit.cover,
                  cacheWidth: 192,
                  errorBuilder: (_, __, ___) => Container(
                    width: 64,
                    height: 92,
                    color: disciplina.cor.withValues(alpha: .22),
                    child: Icon(disciplina.icone, color: disciplina.cor),
                  ),
                ),
              ),
              Positioned(
                right: 3,
                bottom: 3,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.86),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    (indice + 1).toString().padLeft(2, '0'),
                    style: TextStyle(
                      color: disciplina.cor,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ]),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    disciplina.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${_formatarNumeroAulas(aulas.length)} aulas em ${_formatarNumeroAulas(materias.length)} matérias',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: _muted),
                  ),
                  const SizedBox(height: 10),
                  _barraProgressoAula(
                    chave: Key('aulas-area-progresso-${disciplina.id}'),
                    fracao: fracao,
                    cor: disciplina.cor,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _acaoAula(
              chave: Key('aulas-area-acao-${disciplina.id}'),
              rotulo: rotuloAcao,
              cor: disciplina.cor,
            ),
          ]),
        ),
      ),
    );
  }

  Widget _cardMateria(MateriaAula materia, CatalogoAulas? catalogo) {
    final aulas = catalogo?.daMateria(materia.id) ?? const [];
    final concluidas = aulas
        .where((a) => a.etapas > 0 && (_progresso[a.id] ?? 0) >= a.etapas)
        .length;
    final cor = disciplinaAula(materia.disciplinaId).cor;
    final fracao =
        aulas.isEmpty ? 0.0 : (concluidas / aulas.length).clamp(0, 1).toDouble();
    final iniciadas =
        aulas.where((a) => (_progresso[a.id] ?? 0) > 0).length;
    final rotuloAcao = aulas.isNotEmpty && concluidas >= aulas.length
        ? 'Revisar'
        : iniciadas > 0
            ? 'Continuar'
            : 'Começar';
    return Material(
      color: _cardCinza,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _abrirMateria(materia),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  materia.capaUrl,
                  width: 72,
                  height: 92,
                  fit: BoxFit.cover,
                  cacheWidth: 216,
                  errorBuilder: (_, __, ___) => Container(
                    width: 72,
                    height: 92,
                    color: cor.withValues(alpha: 0.25),
                    child: Icon(Icons.menu_book_outlined, color: cor),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(materia.titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w400)),
                    if (materia.subtitulo.isNotEmpty)
                      Text(materia.subtitulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: _muted, fontSize: 12)),
                    if (aulas.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _barraProgressoAula(
                        chave: Key('aulas-materia-progresso-${materia.id}'),
                        fracao: fracao,
                        cor: cor,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _acaoAula(
                chave: Key('aulas-materia-acao-${materia.id}'),
                rotulo: rotuloAcao,
                cor: cor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linhaAula(
    AulaInterativa aula, {
    bool mostrarDisciplina = false,
    VoidCallback? aoAtualizar,
  }) {
    return _LinhaAula(
      aula: aula,
      etapa: _progresso[aula.id] ?? 0,
      favorita: _favoritos.contains(aula.id),
      mostrarDisciplina: mostrarDisciplina,
      aoAbrir: () => _abrirAula(aula, aoAtualizar: aoAtualizar),
      aoFavoritar: () async {
        await _alternarFavorito(aula);
        aoAtualizar?.call();
      },
    );
  }
}

class _LinhaAula extends StatelessWidget {
  const _LinhaAula({
    required this.aula,
    required this.etapa,
    required this.favorita,
    required this.aoAbrir,
    required this.aoFavoritar,
    this.mostrarDisciplina = false,
  });
  final AulaInterativa aula;
  final int etapa;
  final bool favorita, mostrarDisciplina;
  final VoidCallback aoAbrir, aoFavoritar;

  @override
  Widget build(BuildContext context) {
    final cor = disciplinaAula(aula.disciplinaId).cor;
    final concluida = aula.etapas > 0 && etapa >= aula.etapas;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Material(
        color: _cardCinza,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: aoAbrir,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    aula.capaUrl,
                    width: 52,
                    height: 68,
                    fit: BoxFit.cover,
                    cacheWidth: 156,
                    errorBuilder: (_, __, ___) => Container(
                      width: 52,
                      height: 68,
                      color: cor.withValues(alpha: 0.25),
                      child: Icon(Icons.play_lesson_outlined, color: cor),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mostrarDisciplina
                            ? disciplinaAula(aula.disciplinaId).nome
                            : 'Aula interativa',
                        style: TextStyle(
                            color: cor,
                            fontSize: 11,
                            fontWeight: FontWeight.w400),
                      ),
                      Text(aula.titulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w400)),
                      Text(
                        concluida
                            ? 'Concluída · ${aula.etapas} etapas'
                            : etapa > 0
                                ? 'Etapa ${etapa + 1} de ${aula.etapas}'
                                : '${aula.etapas} etapas com narração',
                        style:
                            const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: favorita ? 'Remover dos favoritos' : 'Favoritar',
                  onPressed: aoFavoritar,
                  icon: Icon(
                    favorita ? Icons.favorite : Icons.favorite_border,
                    color: favorita ? _amarelo : _muted,
                  ),
                ),
                Icon(
                  concluida
                      ? Icons.check_circle
                      : Icons.play_circle_outline,
                  color: concluida ? const Color(0xFF22C55E) : cor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TelaMateriaAula extends StatelessWidget {
  const _TelaMateriaAula({
    required this.materia,
    required this.aulas,
    required this.progresso,
    required this.favoritos,
    required this.aoAbrir,
    required this.aoFavoritar,
  });
  final MateriaAula materia;
  final List<AulaInterativa> aulas;
  final Map<String, int> progresso;
  final Set<String> favoritos;
  final void Function(AulaInterativa) aoAbrir, aoFavoritar;

  @override
  Widget build(BuildContext context) {
    final cor = disciplinaAula(materia.disciplinaId).cor;
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _fundo,
        foregroundColor: Colors.white,
        title: Text(materia.titulo,
            maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: RolagemPaginaEstudos(
        child: ListView.builder(
          physics: fisicaCarrosselEstudos,
          padding: const EdgeInsets.only(bottom: 32),
          itemCount: aulas.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.network(
                        materia.capaUrl,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        cacheWidth: 1080,
                        errorBuilder: (_, __, ___) => Container(
                          height: 180,
                          color: cor.withValues(alpha: 0.25),
                          child: Icon(Icons.menu_book_outlined,
                              color: cor, size: 48),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(materia.titulo,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900)),
                    if (materia.descricao.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(materia.descricao,
                            style: const TextStyle(color: _muted)),
                      ),
                  ],
                ),
              );
            }
            final aula = aulas[i - 1];
            return _LinhaAula(
              aula: aula,
              etapa: progresso[aula.id] ?? 0,
              favorita: favoritos.contains(aula.id),
              aoAbrir: () => aoAbrir(aula),
              aoFavoritar: () => aoFavoritar(aula),
            );
          },
        ),
      ),
    );
  }
}

class _AulaNaoPublicada implements Exception {
  const _AulaNaoPublicada();
}

/// Últimas aulas abertas já convertidas: reabrir não baixa nem
/// converte o HTML de novo.
final _cacheConteudoAulas = <String, ConteudoAula>{};

class PlayerAulaInterativa extends StatefulWidget {
  const PlayerAulaInterativa({super.key, required this.aula});
  final AulaInterativa aula;
  @override
  State<PlayerAulaInterativa> createState() => _PlayerAulaInterativaState();
}

class _PlayerAulaInterativaState extends State<PlayerAulaInterativa> {
  ConteudoAula? _conteudo;
  String? _erro;
  int _idx = 0;
  final _player = AudioPlayer();
  bool _tocando = false;
  double _velocidade = 1;
  Duration _posicao = Duration.zero;
  Duration _duracao = Duration.zero;
  StreamSubscription<Duration>? _subPosicao;
  StreamSubscription<Duration?>? _subDuracao;
  StreamSubscription<PlayerState>? _subEstado;

  @override
  void initState() {
    super.initState();
    // Freio de redesenho: a tela da etapa so redesenha quando o
    // segundo muda, nao a cada tick de posicao do player.
    _subPosicao = _player.positionStream.listen((d) {
      if (mounted && d.inSeconds != _posicao.inSeconds) {
        setState(() => _posicao = d);
      }
    });
    _subDuracao = _player.durationStream.listen((d) {
      final nova = d ?? Duration.zero;
      if (mounted && nova.inSeconds != _duracao.inSeconds) {
        setState(() => _duracao = nova);
      }
    });
    _subEstado = _player.playerStateStream.listen((estado) {
      if (!mounted) return;
      setState(() => _tocando = estado.playing);
      if (estado.processingState == ProcessingState.completed) {
        _avancarAutomatico();
      }
    });
    _carregar();
  }

  @override
  void dispose() {
    _subPosicao?.cancel();
    _subDuracao?.cancel();
    _subEstado?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_chaveUltima, widget.aula.id);
      final recentes = prefs.getStringList(_chaveRecentes) ?? <String>[];
      recentes.remove(widget.aula.id);
      recentes.insert(0, widget.aula.id);
      await prefs.setStringList(
        _chaveRecentes,
        recentes.take(30).toList(),
      );
      final bruto = prefs.getString(_chaveProgresso);
      var etapaSalva = 0;
      if (bruto != null) {
        final mapa = jsonDecode(bruto) as Map<String, dynamic>;
        etapaSalva = (mapa[widget.aula.id] as num?)?.toInt() ?? 0;
      }
      var conteudo = _cacheConteudoAulas[widget.aula.id];
      if (conteudo == null) {
        final resposta = await http
            .get(
              Uri.parse(widget.aula.htmlUrl),
              headers: const {'Accept': 'text/html'},
            )
            .timeout(const Duration(seconds: 30));
        if (resposta.statusCode == 404) {
          throw const _AulaNaoPublicada();
        }
        if (resposta.statusCode != 200) {
          throw Exception('R2 respondeu ${resposta.statusCode}');
        }
        // Conversão do HTML fora da thread da tela.
        final htmlTexto = utf8.decode(resposta.bodyBytes, allowMalformed: true);
        final carregado = kIsWeb
            ? parseAulaHtml(htmlTexto)
            : await compute(parseAulaHtml, htmlTexto);
        conteudo = carregado;
        _cacheConteudoAulas[widget.aula.id] = carregado;
        while (_cacheConteudoAulas.length > 3) {
          _cacheConteudoAulas.remove(_cacheConteudoAulas.keys.first);
        }
      }
      if (!mounted) return;
      setState(() {
        _conteudo = conteudo;
        _idx = etapaSalva.clamp(0, conteudo!.etapas.length - 1);
      });
    } catch (e, stack) {
      registrarErroEstudos(e, stack, 'aulas_interativas_abrir_${widget.aula.id}');
      if (!mounted) return;
      setState(() => _erro = e is _AulaNaoPublicada
          ? 'Esta aula ainda não foi publicada no servidor. Escolha outra aula ou tente de novo mais tarde.'
          : 'Não foi possível abrir esta aula agora. Confira a conexão e tente de novo.');
    }
  }

  String _audioDaEtapa(int idx) {
    final numero = (idx + 1).toString().padLeft(2, '0');
    return '${widget.aula.basePasta}/assets/audio/s$numero.mp3';
  }

  Future<void> _tocarPausar() async {
    if (_tocando) {
      await _player.pause();
      return;
    }
    try {
      if (_player.audioSource == null ||
          _player.sequenceState?.currentSource?.tag != _idx) {
        await _player.setAudioSource(
          AudioSource.uri(Uri.parse(_audioDaEtapa(_idx)), tag: _idx),
        );
        await _player.setSpeed(_velocidade);
      }
      await _player.play();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Narração desta etapa não encontrada no R2.'),
        ),
      );
    }
  }

  Future<void> _irPara(int novo) async {
    final conteudo = _conteudo;
    if (conteudo == null) return;
    final destino = novo.clamp(0, conteudo.etapas.length - 1);
    final estavaTocando = _tocando;
    await _player.stop();
    if (!mounted) return;
    setState(() {
      _idx = destino;
      _posicao = Duration.zero;
      _duracao = Duration.zero;
    });
    await _salvarProgresso(destino);
    // Sugestão aplicada: imagem da próxima etapa já decodifica em
    // segundo plano para a troca não piscar.
    if (destino + 1 < conteudo.etapas.length && mounted) {
      final proxima = conteudo.etapas[destino + 1];
      final caminho = conteudo.imagens[proxima.img] ?? proxima.img;
      if (caminho.isNotEmpty) {
        final url = caminho.startsWith('http')
            ? caminho
            : '${widget.aula.basePasta}/$caminho';
        unawaited(precacheImage(NetworkImage(url), context)
            .onError((_, __) {}));
      }
    }
    if (estavaTocando) await _tocarPausar();
  }

  void _avancarAutomatico() {
    final conteudo = _conteudo;
    if (conteudo == null) return;
    if (_idx < conteudo.etapas.length - 1) {
      _irPara(_idx + 1).then((_) => _tocarPausar());
    } else {
      _salvarProgresso(conteudo.etapas.length);
    }
  }

  Future<void> _salvarProgresso(int etapa) async {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveProgresso);
    final mapa = bruto == null
        ? <String, dynamic>{}
        : jsonDecode(bruto) as Map<String, dynamic>;
    final atual = (mapa[widget.aula.id] as num?)?.toInt() ?? 0;
    if (etapa > atual) mapa[widget.aula.id] = etapa;
    await prefs.setString(_chaveProgresso, jsonEncode(mapa));
  }

  Future<void> _concluir() async {
    final conteudo = _conteudo;
    if (conteudo == null) return;
    await _player.stop();
    await _salvarProgresso(conteudo.etapas.length);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _card,
        title: const Text('Aula concluída',
            style: TextStyle(color: Colors.white)),
        content: Text(
          'Você concluiu ${widget.aula.titulo}, com ${conteudo.etapas.length} etapas. Revise com flashcards e pratique com questões para fixar.',
          style: const TextStyle(color: _muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final conteudo = _conteudo;
    final cor = disciplinaAula(widget.aula.disciplinaId).cor;
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _fundo,
        foregroundColor: Colors.white,
        title: Text(widget.aula.titulo,
            maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      bottomNavigationBar: _erro == null && conteudo != null
          ? _barraPlayer(conteudo, cor)
          : null,
      body: _erro != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined,
                        color: _muted, size: 44),
                    const SizedBox(height: 12),
                    Text(
                      _erro!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _muted),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        setState(() => _erro = null);
                        _carregar();
                      },
                      child: const Text('Tentar de novo'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Text('Voltar para as aulas'),
                    ),
                  ],
                ),
              ),
            )
          : conteudo == null
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(children: [
                    Container(
                      key: const Key('aula-esqueleto-etapa'),
                      height: 220,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E3036),
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (var i = 0; i < 3; i++)
                      Container(
                        height: 18,
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E3036),
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                  ]),
                )
              : Column(
                  children: [
                    LinearProgressIndicator(
                      value: (_idx + 1) / conteudo.etapas.length,
                      minHeight: 5,
                      backgroundColor: _borda,
                      color: cor,
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 320),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animacao) =>
                            FadeTransition(
                          opacity: animacao,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0.04, 0),
                              end: Offset.zero,
                            ).animate(animacao),
                            child: child,
                          ),
                        ),
                        child: RolagemPaginaEstudos(
                          key: ValueKey(_idx),
                          child: ListView(
                          physics: fisicaCarrosselEstudos,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          children: [
                            _EtapaConteudo(
                              etapa: conteudo.etapas[_idx],
                              imagens: conteudo.imagens,
                              basePasta: widget.aula.basePasta,
                              capaUrl: widget.aula.capaUrl,
                              cor: cor,
                              posicaoAudio: _posicao,
                              duracaoAudio: _duracao,
                              tocando: _tocando,
                            ),
                            const SizedBox(height: 24),
                            // Motion studio: trilha das etapas reais
                            // da aula, toque vai para a etapa.
                            TrilhaLicoesMotion(
                              icones: [
                                for (var i = 0;
                                    i < conteudo.etapas.length;
                                    i++)
                                  i < _idx
                                      ? Icons.check_circle_outline
                                      : Icons.play_circle_outline,
                              ],
                              rotulos: [
                                for (var i = 0;
                                    i < conteudo.etapas.length;
                                    i++)
                                  'Etapa ${i + 1}',
                              ],
                              atual: _idx,
                              onTocar: (i) => _irPara(i),
                              espacamento: 64,
                              cor: cor,
                            ),
                          ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _barraPlayer(ConteudoAula conteudo, Color cor) {
    final ultima = _idx >= conteudo.etapas.length - 1;
    return BarraPlayerAulaInterativa(
      cor: cor,
      tocando: _tocando,
      velocidade: _velocidade,
      posicao: _posicao,
      duracao: _duracao,
      etapaAtual: _idx + 1,
      totalEtapas: conteudo.etapas.length,
      ultima: ultima,
      onAnterior: _idx == 0 ? null : () => _irPara(_idx - 1),
      onTocarPausar: _tocarPausar,
      onAlternarVelocidade: () async {
        const velocidades = [1.0, 1.25, 1.5, 2.0];
        final proxima = velocidades[
            (velocidades.indexOf(_velocidade) + 1) % velocidades.length];
        setState(() => _velocidade = proxima);
        await _player.setSpeed(proxima);
      },
      onProxima: ultima ? _concluir : () => _irPara(_idx + 1),
      onSeek: (v) => _player.seek(
        Duration(milliseconds: (v * _duracao.inMilliseconds).round()),
      ),
    );
  }
}

/// Menu de rodape flutuante do player da aula, na mesma altura
/// do rodape do Inicio (78: item de 58 mais respiro de 10 em cima
/// e embaixo), mesma casca corDock e cantos de pilula. Minimalista:
/// o Ouvir etapa e so o botao circular de play no centro exato e o
/// progresso da narracao contorna esse botao em anel, sem barra de
/// progresso separada. Tocar no anel busca o ponto da narracao.
class BarraPlayerAulaInterativa extends StatelessWidget {
  const BarraPlayerAulaInterativa({
    super.key,
    required this.cor,
    required this.tocando,
    required this.velocidade,
    required this.posicao,
    required this.duracao,
    required this.etapaAtual,
    required this.totalEtapas,
    required this.ultima,
    required this.onAnterior,
    required this.onTocarPausar,
    required this.onAlternarVelocidade,
    required this.onProxima,
    required this.onSeek,
  });

  final Color cor;
  final bool tocando;
  final double velocidade;
  final Duration posicao;
  final Duration duracao;
  final int etapaAtual;
  final int totalEtapas;
  final bool ultima;
  final VoidCallback? onAnterior;
  final VoidCallback onTocarPausar;
  final VoidCallback onAlternarVelocidade;
  final VoidCallback onProxima;
  final ValueChanged<double> onSeek;

  String _fmt(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final progresso = duracao.inMilliseconds == 0
        ? 0.0
        : (posicao.inMilliseconds / duracao.inMilliseconds).clamp(0.0, 1.0);
    final anterior = IconButton(
      key: const Key('aulas-player-anterior'),
      tooltip: 'Etapa anterior',
      onPressed: onAnterior,
      constraints: const BoxConstraints.tightFor(width: 40, height: 48),
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.08),
        disabledBackgroundColor: Colors.white.withValues(alpha: 0.04),
        shape: const CircleBorder(),
      ),
      icon: const Icon(Icons.chevron_left, color: Colors.white),
    );
    final contador = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '$etapaAtual de $totalEtapas',
            key: const Key('aulas-player-contador'),
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '${_fmt(posicao)} / ${_fmt(duracao)}',
            key: const Key('aulas-player-tempo-texto'),
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(color: _muted, fontSize: 10),
          ),
        ),
      ],
    );
    // Botao de player minimalista no centro exato: so o play ou
    // pausa circular, com o progresso contornando em anel.
    final ouvir = Semantics(
      button: true,
      label: tocando ? 'Pausar' : 'Ouvir etapa',
      child: Tooltip(
        message: tocando ? 'Pausar' : 'Ouvir etapa',
        child: GestureDetector(
          key: const Key('aulas-player-anel-toque'),
          behavior: HitTestBehavior.opaque,
          onTapDown: duracao.inMilliseconds == 0
              ? null
              : (detalhes) {
                  final p = detalhes.localPosition;
                  final angulo = atan2(p.dx - 29, 29 - p.dy);
                  onSeek(((angulo / (2 * pi)) + 1) % 1);
                },
          child: SizedBox(
            width: 58,
            height: 58,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    key: const Key('aulas-player-progresso-anel'),
                    value: progresso,
                    strokeWidth: 3.5,
                    color: cor,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                FilledButton(
                  key: const Key('aulas-player-ouvir'),
                  onPressed: onTocarPausar,
                  style: FilledButton.styleFrom(
                    backgroundColor: cor,
                    fixedSize: const Size(48, 48),
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    shape: const CircleBorder(),
                  ),
                  child: Icon(
                    tocando ? Icons.pause : Icons.play_arrow,
                    size: 26,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final proxima = FilledButton(
      key: const Key('aulas-player-proxima'),
      onPressed: onProxima,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.10),
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: const StadiumBorder(),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          ultima ? 'Concluir' : 'Próxima',
          maxLines: 1,
          softWrap: false,
        ),
      ),
    );
    final velocidadeBotao = Tooltip(
      message: 'Velocidade da narração',
      child: TextButton(
        key: const Key('aulas-player-velocidade'),
        onPressed: onAlternarVelocidade,
        style: TextButton.styleFrom(
          minimumSize: const Size(40, 44),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          backgroundColor: Colors.white.withValues(alpha: 0.08),
          shape: const StadiumBorder(),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${velocidade}x',
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(color: _muted),
          ),
        ),
      ),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Container(
              key: const Key('aulas-player-barra'),
              // Mesma altura do rodape do Inicio: 78 no total.
              height: 78,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              decoration: BoxDecoration(
                color: corDock,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.15),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xBF000000),
                    blurRadius: 40,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        anterior,
                        const SizedBox(width: 6),
                        Flexible(child: contador),
                      ],
                    ),
                  ),
                  ouvir,
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Flexible(child: proxima),
                        const SizedBox(width: 6),
                        velocidadeBotao,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EtapaConteudo extends StatefulWidget {
  const _EtapaConteudo({
    required this.etapa,
    required this.imagens,
    required this.basePasta,
    required this.capaUrl,
    required this.cor,
    required this.posicaoAudio,
    required this.duracaoAudio,
    required this.tocando,
  });
  final EtapaAula etapa;
  final Map<String, String> imagens;
  final String basePasta, capaUrl;
  final Color cor;
  final Duration posicaoAudio, duracaoAudio;
  final bool tocando;
  @override
  State<_EtapaConteudo> createState() => _EtapaConteudoState();
}

class _EtapaConteudoState extends State<_EtapaConteudo> {
  int? _resposta;
  bool _virado = false;
  final Set<int> _reveladas = {};
  final Map<int, bool> _vfRespostas = {};
  int? _parEsquerda;
  final Map<int, int> _paresLigados = {};
  final Map<int, String> _lacunas = {};
  int _desafioIdx = 0;
  int _desafioAcertos = 0;
  int? _desafioResposta;

  EtapaAula get etapa => widget.etapa;
  Map<String, dynamic> get d => etapa.dados;

  String? get _imagemUrl {
    final img = etapa.img;
    if (img.isEmpty) return etapa.tipo == 'Capa' ? widget.capaUrl : null;
    final caminho = widget.imagens[img] ?? 'assets/img/$img.webp';
    if (caminho.startsWith('http')) return normalizarUrlR2Compartilhado(caminho);
    return '${widget.basePasta}/$caminho';
  }

  @override
  Widget build(BuildContext context) {
    final imagem = _imagemUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (etapa.kicker.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: widget.cor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: widget.cor.withValues(alpha: 0.55)),
            ),
            child: Text(etapa.kicker.toUpperCase(),
                style: TextStyle(
                    color: widget.cor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1)),
          ),
        if (etapa.titulo.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(etapa.titulo,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  height: 1.15)),
        ],
        if (imagem != null) ...[
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: widget.cor.withValues(alpha: 0.45)),
            ),
            child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.network(
              imagem,
              width: double.infinity,
              height: 220,
              fit: BoxFit.cover,
              cacheWidth: 1080,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        ..._corpo(),
      ],
    );
  }

  /// Corpo da etapa em blocos visuais padrão, regra 653: texto
  /// dividido em cartões com fundo próprio, título em faixa com
  /// seta, tópicos agrupados, passos numerados em fluxo com seta
  /// para baixo, citação em placa, tabela com cabeçalho e placas
  /// de atenção, exemplo e para guardar quando o próprio texto
  /// pede. Nenhuma palavra do conteúdo muda.
  List<Widget> _paragrafos(String corpo) {
    const estilo =
        TextStyle(color: Color(0xFFE7DCE1), fontSize: 16, height: 1.55);
    final blocos = blocosMarkdownDoCorpo(corpo);
    final widgets = <Widget>[];
    var i = 0;
    while (i < blocos.length) {
      final bloco = blocos[i];
      switch (bloco.tipo) {
        case TipoBlocoAula.titulo:
          widgets.add(Container(
            margin: const EdgeInsets.only(top: 6, bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                widget.cor.withValues(alpha: 0.30),
                _card,
              ]),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: widget.cor.withValues(alpha: 0.55)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: widget.cor,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_forward,
                      color: Colors.white, size: 17),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: RichText(
                      text: _spanNegrito(
                        bloco.texto,
                        TextStyle(
                          color: Colors.white,
                          fontSize: bloco.nivel <= 2 ? 20 : 18,
                          fontWeight: FontWeight.w400,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ));
          i++;
        case TipoBlocoAula.topico:
          final itens = <BlocoMarkdownAula>[];
          while (i < blocos.length &&
              blocos[i].tipo == TipoBlocoAula.topico) {
            itens.add(blocos[i]);
            i++;
          }
          widgets.add(Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF444852)),
            ),
            child: Column(
              children: [
                for (var j = 0; j < itens.length; j++) ...[
                  if (j > 0)
                    const Divider(height: 1, color: Color(0xFF444852)),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.check_circle,
                            color: widget.cor, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: RichText(
                              text: _spanNegrito(itens[j].texto, estilo)),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ));
        case TipoBlocoAula.numerado:
          final passos = <BlocoMarkdownAula>[];
          while (i < blocos.length &&
              blocos[i].tipo == TipoBlocoAula.numerado) {
            passos.add(blocos[i]);
            i++;
          }
          widgets.add(Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              children: [
                for (var j = 0; j < passos.length; j++) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF444852)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: widget.cor,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${passos[j].numero}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: RichText(
                                text: _spanNegrito(passos[j].texto, estilo)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (j < passos.length - 1)
                    Padding(
                      padding: const EdgeInsets.only(left: 13, top: 2, bottom: 2),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Icon(Icons.arrow_downward,
                            color: widget.cor, size: 20),
                      ),
                    ),
                ],
              ],
            ),
          ));
        case TipoBlocoAula.citacao:
          widgets.add(_placaAula(
            rotulo: 'CITAÇÃO',
            icone: Icons.format_quote,
            corPlaca: widget.cor,
            fundo: const Color(0xFF241A2E),
            texto: bloco.texto,
            estilo: estilo.copyWith(fontStyle: FontStyle.italic),
          ));
          i++;
        case TipoBlocoAula.tabela:
          widgets.add(_tabelaMarkdown(bloco.linhas));
          i++;
        case TipoBlocoAula.paragrafo:
          widgets.add(_paragrafoVisual(bloco.texto, estilo,
              destaque: widgets.isEmpty));
          i++;
      }
    }
    return widgets;
  }

  /// Placa padrão da aula: rótulo curto, ícone e fundo próprio,
  /// usada em atenção, exemplo, para guardar e citação.
  Widget _placaAula({
    required String rotulo,
    required IconData icone,
    required Color corPlaca,
    required Color fundo,
    required String texto,
    required TextStyle estilo,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: corPlaca),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icone, color: corPlaca, size: 20),
              const SizedBox(width: 8),
              Text(rotulo,
                  style: TextStyle(
                      color: corPlaca,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2)),
            ],
          ),
          const SizedBox(height: 10),
          RichText(text: _spanNegrito(texto, estilo)),
        ],
      ),
    );
  }

  /// Parágrafo em cartão. Parágrafo longo é dividido em partes
  /// de até duas frases, separadas por linha, para não virar
  /// parede de texto. Placa entra só quando o texto pede.
  Widget _paragrafoVisual(String texto, TextStyle estilo,
      {required bool destaque}) {
    final minusculo = texto.toLowerCase();
    bool contem(List<String> termos) => termos.any(minusculo.contains);
    if (contem(const [
      'atenção',
      'atencao',
      'cuidado',
      'pegadinha',
      'não confunda',
      'nao confunda',
      'cai em prova',
      'prova cobra',
      'exceção importante',
      'excecao importante',
    ])) {
      return _placaAula(
        rotulo: 'ATENÇÃO',
        icone: Icons.warning_amber_rounded,
        corPlaca: const Color(0xFFF59E0B),
        fundo: const Color(0xFF2E2103),
        texto: texto,
        estilo: estilo,
      );
    }
    if (contem(const ['por exemplo', 'exemplo:', 'imagine', 'pense em'])) {
      return _placaAula(
        rotulo: 'EXEMPLO',
        icone: Icons.lightbulb_outline,
        corPlaca: const Color(0xFF38BDF8),
        fundo: const Color(0xFF0B2233),
        texto: texto,
        estilo: estilo,
      );
    }
    if (contem(const [
          'em resumo',
          'portanto',
          'para guardar',
          'guarde isto',
          'conclusão:',
          'conclusao:',
        ]) ||
        minusculo.startsWith('logo,')) {
      return _placaAula(
        rotulo: 'PARA GUARDAR',
        icone: Icons.bookmark_outline,
        corPlaca: widget.cor,
        fundo: widget.cor.withValues(alpha: 0.14),
        texto: texto,
        estilo: estilo,
      );
    }
    final frases = texto
        .split(RegExp(r'(?<=[.?!])\s+(?=[A-ZÁÉÍÓÚÂÊÔÃÕÇ])'))
        .where((f) => f.trim().isNotEmpty)
        .toList();
    final partes = <String>[];
    if (texto.length > 300 && frases.length >= 3) {
      for (var j = 0; j < frases.length; j += 2) {
        partes.add(frases.skip(j).take(2).join(' '));
      }
    } else {
      partes.add(texto);
    }
    final estiloTexto =
        destaque ? estilo.copyWith(fontSize: 17, height: 1.6) : estilo;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: destaque
            ? LinearGradient(colors: [
                widget.cor.withValues(alpha: 0.26),
                _card,
              ])
            : null,
        color: destaque ? null : _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: destaque
                ? widget.cor.withValues(alpha: 0.55)
                : const Color(0xFF444852)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var j = 0; j < partes.length; j++) ...[
            if (j > 0) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 3,
                    decoration: BoxDecoration(
                      color: widget.cor,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                      child: Divider(height: 1, color: Color(0xFF444852))),
                ],
              ),
              const SizedBox(height: 12),
            ],
            RichText(text: _spanNegrito(partes[j], estiloTexto)),
          ],
        ],
      ),
    );
  }

  /// Tabela responsiva: duas colunas cabem na tela, tabela larga
  /// rola de lado sem barra de rolagem visível e sem cortar texto.
  Widget _tabelaMarkdown(List<List<String>> linhas) {
    final colunas = linhas.fold(0, (m, l) => l.length > m ? l.length : m);
    if (colunas == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final larguraMinima = colunas * 132.0;
          final largura = larguraMinima > constraints.maxWidth
              ? larguraMinima
              : constraints.maxWidth;
          final tabela = Container(
            width: largura,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _borda),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  color: widget.cor.withValues(alpha: 0.30),
                  child: Row(
                    children: [
                      Icon(Icons.table_chart_outlined,
                          color: widget.cor, size: 18),
                      const SizedBox(width: 8),
                      Text('TABELA',
                          style: TextStyle(
                              color: widget.cor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2)),
                    ],
                  ),
                ),
                Table(
              border: const TableBorder(
                horizontalInside: BorderSide(color: _borda),
                verticalInside: BorderSide(color: _borda),
              ),
              children: [
                for (var r = 0; r < linhas.length; r++)
                  TableRow(
                    decoration: BoxDecoration(
                      color: r == 0
                          ? widget.cor.withValues(alpha: 0.18)
                          : (r.isOdd
                              ? Colors.white.withValues(alpha: 0.02)
                              : Colors.transparent),
                    ),
                    children: [
                      for (var c = 0; c < colunas; c++)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          child: RichText(
                            text: _spanNegrito(
                              c < linhas[r].length ? linhas[r][c] : '',
                              TextStyle(
                                color: r == 0
                                    ? Colors.white
                                    : const Color(0xFFE7DCE1),
                                fontSize: 14.5,
                                fontWeight:
                                    r == 0 ? FontWeight.w400 : FontWeight.w400,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
                ),
              ],
            ),
          );
          if (largura <= constraints.maxWidth) return tabela;
          return ScrollConfiguration(
            behavior:
                ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: tabela,
            ),
          );
        },
      ),
    );
  }

  List<Widget> _corpo() {
    final tipo = etapa.tipo;
    if (d['opcoes'] is List) return _questao();
    if (d['frente'] != null && d['verso'] != null) return _flashcard();
    if (d['partes'] is List && d['respostas'] is List) return _completar();
    if (d['afirmacoes'] is List) return _verdadeiroFalso();
    if (d['pares'] is List) return _ligarTermos();
    if (d['marcos'] is List) return _linhaDoTempo();
    if (d['ramos'] is List || d['centro'] != null) return _mapaMental();
    if (d['perguntas'] is List) return _desafio();
    if (d['cartas'] is List) return _toqueRevele();
    if (d['pontos'] is List) return _explorar();
    if (d['frases'] is List) return _karaoke();
    if (d['rotuloL'] != null && d['rotuloR'] != null) return _comparador();
    final corpo = etapa.corpo.isNotEmpty ? etapa.corpo : etapa.narr;
    return [
      if (tipo == 'Ouro')
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF3A2A05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF59E0B)),
          ),
          child: const Row(
            children: [
              Icon(Icons.emoji_events_outlined, color: Color(0xFFFBBF24)),
              SizedBox(width: 10),
              Expanded(
                child: Text('Pergunta de ouro da aula',
                    style: TextStyle(
                        color: Color(0xFFFDE68A),
                        fontWeight: FontWeight.w400)),
              ),
            ],
          ),
        ),
      ..._paragrafos(corpo),
    ];
  }

  Widget _opcao(String texto, int i, int? correta) {
    final escolhida = _resposta == i;
    final certa = correta != null && i == correta;
    final cor = _resposta == null
        ? _card
        : certa
            ? const Color(0xFF14532D)
            : escolhida
                ? const Color(0xFF7F1D2D)
                : _card;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: cor,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: _resposta == null
              ? () => setState(() => _resposta = i)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: widget.cor.withValues(alpha: 0.25),
                  child: Text(String.fromCharCode(65 + i),
                      style: TextStyle(
                          color: widget.cor,
                          fontSize: 12,
                          fontWeight: FontWeight.w400)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(texto,
                      style: const TextStyle(color: Colors.white)),
                ),
                if (_resposta != null && certa)
                  const Icon(Icons.check_circle, color: Color(0xFF4ADE80)),
                if (_resposta != null && escolhida && !certa)
                  const Icon(Icons.cancel, color: Color(0xFFFB7185)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _questao() {
    final opcoes = (d['opcoes'] as List).map((e) => '$e').toList();
    final correta = (d['correta'] as num?)?.toInt() ??
        (d['certa'] as num?)?.toInt();
    final explicacao = '${d['explicacao'] ?? d['feedback'] ?? d['comentario'] ?? ''}';
    return [
      if ('${d['intro'] ?? ''}'.isNotEmpty) ..._paragrafos('${d['intro']}'),
      if ('${d['questao'] ?? ''}'.isNotEmpty) ..._paragrafos('${d['questao']}'),
      for (var i = 0; i < opcoes.length; i++) _opcao(opcoes[i], i, correta),
      if (_resposta != null && explicacao.isNotEmpty)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _borda),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _paragrafos(explicacao),
          ),
        ),
    ];
  }

  List<Widget> _flashcard() {
    return [
      GestureDetector(
        onTap: () => setState(() => _virado = !_virado),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              widget.cor.withValues(alpha: _virado ? 0.45 : 0.25),
              _card,
            ]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: widget.cor.withValues(alpha: 0.6)),
          ),
          child: Column(
            children: [
              Text(_virado ? 'RESPOSTA' : 'TOQUE PARA REVELAR',
                  style: TextStyle(
                      color: widget.cor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2)),
              const SizedBox(height: 14),
              Text('${_virado ? d['verso'] : d['frente']}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      height: 1.4)),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _completar() {
    final partes = (d['partes'] as List).map((e) => '$e').toList();
    final respostas = (d['respostas'] as List).map((e) => '$e').toList();
    final banco = ((d['banco'] as List?) ?? respostas)
        .map((e) => '$e')
        .toList();
    return [
      if ('${d['intro'] ?? ''}'.isNotEmpty) ..._paragrafos('${d['intro']}'),
      Wrap(
        spacing: 6,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < partes.length; i++) ...[
            Text(partes[i],
                style: const TextStyle(
                    color: Color(0xFFE7DCE1), fontSize: 16, height: 1.5)),
            if (i < respostas.length)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _lacunas[i] == null
                      ? _card
                      : _lacunas[i] == respostas[i]
                          ? const Color(0xFF14532D)
                          : const Color(0xFF7F1D2D),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: widget.cor),
                ),
                child: Text(_lacunas[i] ?? '____',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w400)),
              ),
          ],
        ],
      ),
      const SizedBox(height: 18),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final palavra in banco)
            ChoiceChip(
              label: Text(palavra),
              selected: _lacunas.values.contains(palavra),
              onSelected: (_) {
                final alvo = respostas.asMap().entries.firstWhere(
                      (e) => _lacunas[e.key] == null,
                      orElse: () => const MapEntry(-1, ''),
                    );
                if (alvo.key >= 0) {
                  setState(() => _lacunas[alvo.key] = palavra);
                }
              },
            ),
        ],
      ),
      if (_lacunas.isNotEmpty)
        TextButton(
          onPressed: () => setState(_lacunas.clear),
          child: const Text('Limpar lacunas'),
        ),
      if ('${d['fecho'] ?? ''}'.isNotEmpty) ..._paragrafos('${d['fecho']}'),
    ];
  }

  List<Widget> _verdadeiroFalso() {
    final afirmacoes = d['afirmacoes'] as List;
    return [
      for (var i = 0; i < afirmacoes.length; i++) ...[
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borda),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${(afirmacoes[i] as Map)['t']}',
                  style: const TextStyle(color: Colors.white, height: 1.45)),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final valor in [true, false])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(valor ? 'Verdadeiro' : 'Falso'),
                        selected: _vfRespostas[i] == valor,
                        onSelected: _vfRespostas.containsKey(i)
                            ? null
                            : (_) =>
                                setState(() => _vfRespostas[i] = valor),
                      ),
                    ),
                ],
              ),
              if (_vfRespostas.containsKey(i)) ...[
                const SizedBox(height: 10),
                Text(
                  _vfRespostas[i] == (afirmacoes[i] as Map)['v']
                      ? 'Certo. ${(afirmacoes[i] as Map)['exp'] ?? ''}'
                      : 'Não é isso. ${(afirmacoes[i] as Map)['exp'] ?? ''}',
                  style: TextStyle(
                    color: _vfRespostas[i] == (afirmacoes[i] as Map)['v']
                        ? const Color(0xFF4ADE80)
                        : const Color(0xFFFB7185),
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _ligarTermos() {
    final pares = (d['pares'] as List)
        .map((p) => ((p as List).map((e) => '$e').toList()))
        .toList();
    final direita = pares.map((p) => p.length > 1 ? p[1] : '').toList();
    final ordem = List<int>.generate(direita.length, (i) => i)
      ..sort((a, b) => direita[a].compareTo(direita[b]));
    return [
      if ('${d['instrucao'] ?? d['intro'] ?? ''}'.isNotEmpty)
        ..._paragrafos('${d['instrucao'] ?? d['intro']}'),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: [
                for (var i = 0; i < pares.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ChoiceChip(
                      label: Text(pares[i][0]),
                      selected: _parEsquerda == i || _paresLigados.containsKey(i),
                      onSelected: _paresLigados.containsKey(i)
                          ? null
                          : (_) => setState(() => _parEsquerda = i),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              children: [
                for (final j in ordem)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ChoiceChip(
                      label: Text(direita[j]),
                      selected: _paresLigados.values.contains(j),
                      onSelected: _parEsquerda == null ||
                              _paresLigados.values.contains(j)
                          ? null
                          : (_) => setState(() {
                                _paresLigados[_parEsquerda!] = j;
                                _parEsquerda = null;
                              }),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      if (_paresLigados.length == pares.length)
        Text(
          _paresLigados.entries.every((e) => e.key == e.value)
              ? 'Todos os pares ligados corretamente.'
              : 'Confira os pares, algum ligou com o termo errado.',
          style: TextStyle(
            color: _paresLigados.entries.every((e) => e.key == e.value)
                ? const Color(0xFF4ADE80)
                : const Color(0xFFFB7185),
            fontWeight: FontWeight.w400,
          ),
        ),
    ];
  }

  List<Widget> _linhaDoTempo() {
    final marcos = d['marcos'] as List;
    return [
      for (var i = 0; i < marcos.length; i++)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: widget.cor,
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w400)),
                  ),
                  if (i < marcos.length - 1)
                    Expanded(child: Container(width: 2, color: _borda)),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${(marcos[i] as Map)['ano']}',
                          style: TextStyle(
                              color: widget.cor,
                              fontWeight: FontWeight.w400)),
                      Text('${(marcos[i] as Map)['titulo']}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w400,
                              fontSize: 16)),
                      Text('${(marcos[i] as Map)['texto']}',
                          style: const TextStyle(
                              color: _muted, height: 1.45)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    ];
  }

  List<Widget> _mapaMental() {
    final ramos = (d['ramos'] as List?) ?? const [];
    return [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: widget.cor.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: widget.cor),
        ),
        child: Text('${d['centro'] ?? etapa.titulo}',
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700)),
      ),
      const SizedBox(height: 14),
      for (final ramo in ramos)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(16),
            border: Border(left: BorderSide(color: widget.cor, width: 4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${(ramo as Map)['nome']}',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w400)),
              if ('${ramo['texto'] ?? ''}'.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('${ramo['texto']}',
                      style: const TextStyle(color: _muted, height: 1.45)),
                ),
              if (ramo['chips'] is List)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final chip in ramo['chips'] as List)
                        Chip(
                          label: Text('$chip'),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
    ];
  }

  List<Widget> _desafio() {
    final perguntas = d['perguntas'] as List;
    if (_desafioIdx >= perguntas.length) {
      return [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: widget.cor),
          ),
          child: Column(
            children: [
              Icon(Icons.emoji_events_outlined,
                  color: widget.cor, size: 42),
              const SizedBox(height: 10),
              Text('Desafio concluído: $_desafioAcertos de ${perguntas.length}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ];
    }
    final pergunta = Map<String, dynamic>.from(perguntas[_desafioIdx] as Map);
    final opcoes =
        ((pergunta['opcoes'] as List?) ?? const []).map((e) => '$e').toList();
    final correta = (pergunta['correta'] as num?)?.toInt() ??
        (pergunta['certa'] as num?)?.toInt();
    return [
      Text('Pergunta ${_desafioIdx + 1} de ${perguntas.length}',
          style: TextStyle(color: widget.cor, fontWeight: FontWeight.w400)),
      const SizedBox(height: 10),
      ..._paragrafos('${pergunta['questao'] ?? pergunta['pergunta'] ?? ''}'),
      for (var i = 0; i < opcoes.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: _desafioResposta == null
                ? _card
                : i == correta
                    ? const Color(0xFF14532D)
                    : i == _desafioResposta
                        ? const Color(0xFF7F1D2D)
                        : _card,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _desafioResposta == null
                  ? () => setState(() {
                        _desafioResposta = i;
                        if (i == correta) _desafioAcertos++;
                      })
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(opcoes[i],
                    style: const TextStyle(color: Colors.white)),
              ),
            ),
          ),
        ),
      if (_desafioResposta != null)
        FilledButton(
          onPressed: () => setState(() {
            _desafioIdx++;
            _desafioResposta = null;
          }),
          child: Text(_desafioIdx + 1 >= perguntas.length
              ? 'Ver resultado'
              : 'Próxima pergunta'),
        ),
    ];
  }

  List<Widget> _toqueRevele() {
    final cartas = d['cartas'] as List;
    return [
      for (var i = 0; i < cartas.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: _card,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() {
                if (!_reveladas.remove(i)) _reveladas.add(i);
              }),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${(cartas[i] as Map)['p']}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w400,
                            height: 1.4)),
                    const SizedBox(height: 8),
                    Text(
                      _reveladas.contains(i)
                          ? '${(cartas[i] as Map)['r']}'
                          : 'Toque para revelar',
                      style: TextStyle(
                          color: _reveladas.contains(i)
                              ? const Color(0xFFE7DCE1)
                              : widget.cor,
                          height: 1.45),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _explorar() {
    final pontos = d['pontos'] as List;
    return [
      for (var i = 0; i < pontos.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: _card,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() {
                if (!_reveladas.remove(i)) _reveladas.add(i);
              }),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: widget.cor,
                      child: Text('${i + 1}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w400)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${(pontos[i] as Map)['titulo'] ?? (pontos[i] as Map)['nome'] ?? 'Ponto ${i + 1}'}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w400)),
                          if (_reveladas.contains(i))
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                  '${(pontos[i] as Map)['texto'] ?? (pontos[i] as Map)['descricao'] ?? ''}',
                                  style: const TextStyle(
                                      color: _muted, height: 1.45)),
                            ),
                        ],
                      ),
                    ),
                    Icon(
                        _reveladas.contains(i)
                            ? Icons.expand_less
                            : Icons.expand_more,
                        color: _muted),
                  ],
                ),
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _karaoke() {
    final frases = (d['frases'] as List).map((e) => '$e').toList();
    final fracao = widget.duracaoAudio.inMilliseconds == 0
        ? 0.0
        : widget.posicaoAudio.inMilliseconds /
            widget.duracaoAudio.inMilliseconds;
    final ativa = frases.isEmpty
        ? -1
        : (fracao * frases.length).floor().clamp(0, frases.length - 1);
    return [
      for (var i = 0; i < frases.length; i++)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: widget.tocando && i == ativa
                ? widget.cor.withValues(alpha: 0.28)
                : _card,
            borderRadius: BorderRadius.circular(14),
            border: Border(
              left: BorderSide(
                color: widget.tocando && i == ativa
                    ? widget.cor
                    : Colors.transparent,
                width: 4,
              ),
            ),
          ),
          child: Text(frases[i],
              style: TextStyle(
                color: widget.tocando && i < ativa
                    ? _muted
                    : Colors.white,
                fontSize: 16,
                height: 1.5,
                fontWeight:
                    widget.tocando && i == ativa ? FontWeight.w400 : null,
              )),
        ),
    ];
  }

  List<Widget> _comparador() {
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _colunaComparador(
                '${d['rotuloL']}', '${d['textoL'] ?? d['esquerda'] ?? ''}'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _colunaComparador(
                '${d['rotuloR']}', '${d['textoR'] ?? d['direita'] ?? ''}'),
          ),
        ],
      ),
      if (etapa.corpo.isNotEmpty) ...[
        const SizedBox(height: 16),
        ..._paragrafos(etapa.corpo),
      ],
    ];
  }

  Widget _colunaComparador(String rotulo, String texto) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: widget.cor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rotulo,
              style: TextStyle(
                  color: widget.cor, fontWeight: FontWeight.w400)),
          const SizedBox(height: 8),
          ..._paragrafos(texto),
        ],
      ),
    );
  }
}
