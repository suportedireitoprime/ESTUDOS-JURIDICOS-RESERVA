// Praticar de verdade, convertido do Vacatio real:
// Praticar.tsx, PraticarArea.tsx, PraticarLei.tsx, PraticarSessao.tsx,
// components/praticar (hero, trilha, runner e os 5 desafios) e
// lib/praticarAreas.ts, praticarLeiEstrutura.ts e praticarProgress.ts.
//
// Mesmo Supabase: vade_mecum_leis, vade_mecum_artigos,
// praticar_progresso_artigo.
// Mesmas chaves locais do real: praticar:leis:v1,
// praticar_progress_v2, praticar_modo_<leiSlug> e leis_favoritas_v1.
//
// Rotas fechadas aqui: /praticar/area/:areaSlug, /praticar/:leiSlug e
// /praticar/:leiSlug/sessao. A entrada /praticar continua em
// lib/estudar.dart e navega para estas telas com o contexto da lei.
import 'registro_erros.dart';
import 'motion_estudo_estudos.dart';
import 'dart:async' show unawaited;
import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'carregamento_honesto.dart';
import 'conta_planos.dart';
import 'metricas_supabase.dart';
import 'paginacao_postgrest.dart';

const corVermelhoPraticar = Color(0xFFAD1F1F); // hsl(0 70% 40%)
const corVermelhoClaroPraticar = Color(0xFFEB3333); // hsl(0 84% 55%)
const gradientePraticar = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [corVermelhoPraticar, corVermelhoClaroPraticar],
);

/// Lei simples do Praticar, igual ao LeiSimples do praticarAreas.ts real.
class LeiPraticarVacatio {
  const LeiPraticarVacatio({required this.id, required this.nome, this.slug});

  final String id;
  final String nome;
  final String? slug;

  String get slugOuId => slug ?? id;

  factory LeiPraticarVacatio.fromJson(Map<String, dynamic> json) =>
      LeiPraticarVacatio(
        id: json['id']?.toString() ?? '',
        nome: json['nome']?.toString() ?? '',
        slug: json['slug']?.toString(),
      );

  Map<String, dynamic> toJson() => {'id': id, 'nome': nome, 'slug': slug};
}

/// Area do Praticar, mesma lista, ordem, nomes e tints do
/// PRATICAR_AREAS real, com a capa do getPraticarAreaCover real.
class AreaPraticarVacatio {
  const AreaPraticarVacatio(this.slug, this.nome, this.cor, this.capa);
  final String slug;
  final String nome;
  final Color cor;
  final String capa;
}

const areasPraticarVacatio = <AreaPraticarVacatio>[
  AreaPraticarVacatio(
      'constitucional',
      'Direito Constitucional',
      Color(0xFF1E40AF),
      'assets/images/praticar/areas/direito-constitucional.webp'),
  AreaPraticarVacatio('penal', 'Direito Penal', Color(0xFF991B1B),
      'assets/images/praticar/areas/direito-penal.webp'),
  AreaPraticarVacatio(
      'processo-penal',
      'Direito Processual Penal',
      Color(0xFF78350F),
      'assets/images/praticar/areas/direito-processual-penal.webp'),
  AreaPraticarVacatio('civil', 'Direito Civil', Color(0xFF15803D),
      'assets/images/praticar/areas/direito-civil.webp'),
  AreaPraticarVacatio(
      'processo-civil',
      'Direito Processual Civil',
      Color(0xFF047857),
      'assets/images/praticar/areas/direito-processual-civil.webp'),
  AreaPraticarVacatio('trabalho', 'Direito do Trabalho', Color(0xFFB45309),
      'assets/images/praticar/areas/direito-do-trabalho.webp'),
  AreaPraticarVacatio('tributario', 'Direito Tributário', Color(0xFF581C87),
      'assets/images/praticar/areas/direito-tributario.webp'),
  AreaPraticarVacatio(
      'administrativo',
      'Direito Administrativo',
      Color(0xFFCA8A04),
      'assets/images/praticar/areas/direito-administrativo.webp'),
  AreaPraticarVacatio('consumidor', 'Direito do Consumidor', Color(0xFFBE185D),
      'assets/images/praticar/areas/direito-empresarial.webp'),
  AreaPraticarVacatio('empresarial', 'Direito Empresarial', Color(0xFF0F766E),
      'assets/images/praticar/areas/direito-empresarial.webp'),
  AreaPraticarVacatio('ambiental', 'Direito Ambiental', Color(0xFF166534),
      'assets/images/praticar/areas/direito-ambiental.webp'),
  AreaPraticarVacatio('estatutos', 'Estatutos & Proteções', Color(0xFF7E22CE),
      'assets/images/praticar/areas/direitos-humanos.webp'),
  AreaPraticarVacatio('eleitoral', 'Direito Eleitoral', Color(0xFF2563EB),
      'assets/images/praticar/areas/direito-constitucional.webp'),
  AreaPraticarVacatio(
      'transito-transporte',
      'Trânsito & Transporte',
      Color(0xFFDC2626),
      'assets/images/praticar/areas/direito-administrativo.webp'),
  AreaPraticarVacatio('outras', 'Outras normas', Color(0xFF475569),
      'assets/images/praticar/areas/formacao-complementar.webp'),
];

AreaPraticarVacatio? areaPraticarPorSlug(String slug) {
  for (final area in areasPraticarVacatio) {
    if (area.slug == slug) return area;
  }
  return null;
}

bool _tem(String texto, List<String> termos) => termos.any(texto.contains);

/// match de cada area, na mesma ordem do PRATICAR_AREAS real. A ordem
/// importa: penal vem antes de processo-penal, civil antes de
/// processo-civil, igual ao classificarLei real.
bool _areaCombina(String areaSlug, LeiPraticarVacatio lei) {
  final s = (lei.slug ?? '').toLowerCase();
  final n = lei.nome.toLowerCase();
  switch (areaSlug) {
    case 'constitucional':
      return s == 'cf' ||
          _tem(n, ['constituição', 'constituicao']) ||
          _tem(n, ['direitos humanos', 'igualdade racial']);
    case 'penal':
      if (s == 'cp' || s == 'cpm') return true;
      if (_tem(s, ['lei-crimes', 'estatuto-desarmamento'])) return true;
      return _tem(n, ['penal', 'crimes', 'drogas', 'lavagem', 'organiza']) &&
          !_tem(n, ['processo', 'processual']);
    case 'processo-penal':
      return s == 'cpp' ||
          s == 'cppm' ||
          _tem(n, ['processo penal', 'processual penal', 'escuta protegida']);
    case 'civil':
      if (s == 'cc') return true;
      return (_tem(n, ['civil']) && !_tem(n, ['processo', 'processual'])) ||
          _tem(n, ['registros públicos', 'locação', 'condomínio']);
    case 'processo-civil':
      return s == 'cpc' ||
          _tem(n,
              ['processo civil', 'processual civil', 'arbitragem', 'mediação']);
    case 'trabalho':
      return s == 'clt' ||
          s == 'lc-domestico' ||
          _tem(n, ['trabalho', 'doméstico', 'estágio', 'sindical']);
    case 'tributario':
      return s == 'ctn' || _tem(n, ['tributár', 'fiscal', 'icms', 'imposto']);
    case 'administrativo':
      if (s == 'lei-servidor' || s == 'decreto-etica') return true;
      return _tem(n, [
        'servidor',
        'licitações',
        'licitacao',
        'improbidade',
        'processo administrativo',
        'administração pública'
      ]);
    case 'consumidor':
      return s == 'cdc' ||
          s == 'decreto-ecommerce' ||
          _tem(n, ['consumidor', 'e-commerce']);
    case 'empresarial':
      return s == 'ccom' ||
          s == 'cpi' ||
          _tem(n, [
            'comercial',
            'empresarial',
            'propriedade industrial',
            'falência',
            'sociedade'
          ]);
    case 'ambiental':
      return const ['cflorestal', 'ca', 'ccaca', 'cpesca', 'cdm'].contains(s) ||
          _tem(n, [
            'ambiental',
            'águas',
            'aguas',
            'florestal',
            'caça',
            'pesca',
            'mineração',
            'minas'
          ]);
    case 'estatutos':
      return s.startsWith('estatuto-') ||
          _tem(n, [
            'estatuto',
            'idoso',
            'criança',
            'juventude',
            'refugiado',
            'migração'
          ]);
    case 'eleitoral':
      return s == 'ce' || n.contains('eleitoral') || n.contains('partid');
    case 'transito-transporte':
      return s == 'ctb' ||
          s == 'cba' ||
          s == 'cbt' ||
          _tem(n, [
            'trânsito',
            'transito',
            'aeronáutica',
            'aeronautica',
            'telecomunicações',
            'telecomunicacoes'
          ]);
    default:
      return true;
  }
}

/// classificarLei do real: primeira area que combina, senao outras.
String areaDaLeiPraticar(LeiPraticarVacatio lei) {
  for (final area in areasPraticarVacatio) {
    if (area.slug == 'outras') continue;
    if (_areaCombina(area.slug, lei)) return area.slug;
  }
  return 'outras';
}

/// Leis da area igual ao PraticarArea real: outras usa a classificacao,
/// as demais usam o match da area (uma lei pode cair em mais de uma).
List<LeiPraticarVacatio> leisDaAreaPraticar(
    String areaSlug, List<LeiPraticarVacatio> todas) {
  if (areaSlug == 'outras') {
    return todas.where((l) => areaDaLeiPraticar(l) == 'outras').toList();
  }
  return todas.where((l) => _areaCombina(areaSlug, l)).toList();
}

/// Linha de vade_mecum_artigos usada pelo Praticar real.
class LinhaLeiPraticarVacatio {
  const LinhaLeiPraticarVacatio({
    required this.id,
    this.numero,
    this.texto,
    this.epigrafe,
    this.ordem,
  });

  final String id;
  final String? numero;
  final String? texto;
  final String? epigrafe;
  final num? ordem;

  factory LinhaLeiPraticarVacatio.fromJson(Map<String, dynamic> json) =>
      LinhaLeiPraticarVacatio(
        id: json['id']?.toString() ?? '',
        numero: json['numero']?.toString(),
        texto: json['texto']?.toString(),
        epigrafe: json['epigrafe']?.toString(),
        ordem: json['ordem'] is num ? json['ordem'] as num : null,
      );

  LinhaLeiPraticarVacatio copiar({
    String? id,
    String? numero,
    String? texto,
    String? epigrafe,
    num? ordem,
    bool limparEpigrafe = false,
  }) =>
      LinhaLeiPraticarVacatio(
        id: id ?? this.id,
        numero: numero ?? this.numero,
        texto: texto ?? this.texto,
        epigrafe: limparEpigrafe ? null : (epigrafe ?? this.epigrafe),
        ordem: ordem ?? this.ordem,
      );
}

class ArtigoTrilhaPraticar {
  const ArtigoTrilhaPraticar({
    required this.id,
    this.numero,
    this.epigrafe,
    this.texto,
    this.ordem,
  });

  final String id;
  final String? numero;
  final String? epigrafe;
  final String? texto;
  final num? ordem;
}

class BlocoLeiPraticar {
  const BlocoLeiPraticar({
    required this.titulo,
    required this.tipo,
    required this.artigos,
    this.ordemInicio,
    this.ordemFim,
  });

  final String titulo;

  /// PARTE, TITULO, CAPITULO, SECAO, SUBSECAO ou ARTIGOS, igual ao real.
  final String tipo;
  final List<ArtigoTrilhaPraticar> artigos;
  final num? ordemInicio;
  final num? ordemFim;
}

/// splitArtigosEmbutidos do real: separa cabecalho estrutural que
/// carrega um Art. N embutido na mesma linha, sem duplicar o artigo
/// quando a linha seguinte ja e ele.
List<LinhaLeiPraticarVacatio> splitArtigosEmbutidosPraticar(
    List<LinhaLeiPraticarVacatio> rows) {
  const marcador =
      r'(?:PARTE|LIVRO|T[ÍI]TULO|CAP[ÍI]TULO|SE[ÇC][ÃA]O|SUBSE[ÇC][ÃA]O)';
  const rotulo =
      r'(?:[IVXLCDM]+|ÚNICO|ÚNICA|PRELIMINAR|GERAL|ESPECIAL|\d+[ºª°]?)';
  final embutidoRe = RegExp(
    '($marcador\\s+$rotulo\\b[\\s\\S]{0,160}?)\\s+((?:Art(?:igo)?|ART(?:IGO)?)\\.?\\s*(\\d+(?:\\.\\d+)*)[º°]?(?:-([A-Z0-9]+))?(?=[\\s.:])[\\s\\S]*)\$',
  );
  final marcadorRe = RegExp('^$marcador\\b', caseSensitive: false);

  (String, String) partirCabecalho(String trecho) {
    final limpo = trecho.replaceAll(RegExp(r'\s+'), ' ').trim();
    final m = RegExp('^($marcador\\s+$rotulo)\\b\\s*[-–—:]?\\s*([\\s\\S]*)\$',
            caseSensitive: false)
        .firstMatch(limpo);
    if (m == null) return (limpo.toUpperCase(), limpo);
    final sigla =
        m.group(1)!.replaceAll(RegExp(r'\s+'), ' ').trim().toUpperCase();
    final nome = (m.group(2) ?? '').trim();
    return (sigla, nome.isEmpty ? sigla : '$sigla\n$nome');
  }

  final out = <LinhaLeiPraticarVacatio>[];
  for (var i = 0; i < rows.length; i++) {
    final linha = rows[i];
    final texto = linha.texto ?? '';
    final numeroLinha = (linha.numero ?? '').trim();
    final m = embutidoRe.firstMatch(texto);
    if (m == null) {
      out.add(linha);
      continue;
    }
    final antes = texto.substring(0, m.start).trim();
    final cabecalhoBruto = m.group(1)!;
    final artigoTexto = m.group(2)!.trim();
    final sufixo = m.group(4);
    final numero =
        sufixo == null ? m.group(3)! : '${m.group(3)}-${sufixo.toUpperCase()}';

    final proxima = i + 1 < rows.length ? rows[i + 1] : null;
    final proximoNumero =
        (proxima?.numero ?? '').trim().replaceAll(RegExp(r'[º°]$'), '');
    if (proximoNumero == numero) {
      out.add(linha);
      continue;
    }
    final linhaEstrutural =
        marcadorRe.hasMatch(numeroLinha) || marcadorRe.hasMatch(texto.trim());
    final artigoComCabecalhoDepois =
        RegExp(r'^\d').hasMatch(numeroLinha) && antes.isNotEmpty;
    if (!linhaEstrutural && !artigoComCabecalhoDepois) {
      out.add(linha);
      continue;
    }
    if (antes.isNotEmpty) out.add(linha.copiar(texto: antes));
    final (cabNumero, cabTexto) = partirCabecalho(cabecalhoBruto);
    final ordemBase = linha.ordem;
    out.add(linha.copiar(
      numero: cabNumero,
      texto: cabTexto,
      limparEpigrafe: true,
      ordem:
          (ordemBase != null && antes.isNotEmpty) ? ordemBase + 0.4 : ordemBase,
    ));
    out.add(linha.copiar(
      id: linha.id.isEmpty ? linha.id : '${linha.id}-art$numero',
      numero: numero,
      texto: artigoTexto,
      limparEpigrafe: true,
      ordem: ordemBase != null ? ordemBase + 0.5 : ordemBase,
    ));
  }
  return out;
}

String? tipoEstruturaPraticar(LinhaLeiPraticarVacatio row) {
  String? primeira;
  for (final valor in [row.numero, row.texto]) {
    for (final linha in (valor ?? '').split(RegExp(r'\n+'))) {
      if (linha.trim().isNotEmpty) {
        primeira = linha.trim();
        break;
      }
    }
    if (primeira != null) break;
  }
  if (primeira == null) return null;
  if (RegExp(r'^PARTE\b', caseSensitive: false).hasMatch(primeira)) {
    return 'PARTE';
  }
  if (RegExp(r'^T[ÍI]TULO\b', caseSensitive: false).hasMatch(primeira)) {
    return 'TITULO';
  }
  if (RegExp(r'^CAP[ÍI]TULO\b', caseSensitive: false).hasMatch(primeira)) {
    return 'CAPITULO';
  }
  if (RegExp(r'^SUBSE[ÇC][ÃA]O\b', caseSensitive: false).hasMatch(primeira)) {
    return 'SUBSECAO';
  }
  if (RegExp(r'^SE[ÇC][ÃA]O\b', caseSensitive: false).hasMatch(primeira)) {
    return 'SECAO';
  }
  return null;
}

bool ehLinhaDeArtigoPraticar(LinhaLeiPraticarVacatio row) {
  final numero = row.numero?.trim() ?? '';
  return (row.texto?.trim().isNotEmpty ?? false) &&
      tipoEstruturaPraticar(row) == null &&
      RegExp(r'^\d').hasMatch(numero);
}

String formatarFaixaArtigosPraticar(List<ArtigoTrilhaPraticar> artigos) {
  final numeros = artigos
      .map((a) => a.numero?.trim())
      .whereType<String>()
      .where((n) => n.isNotEmpty)
      .toList();
  if (numeros.isEmpty) return '${artigos.length} art.';
  if (numeros.first == numeros.last) return 'Art. ${numeros.first}';
  return 'Art. ${numeros.first} – Art. ${numeros.last}';
}

String _limparLinhaEstrutural(String linha) => linha
    .replaceAll(
        RegExp(
            r'\s*\((?:Reda[çc][ãa]o dada|Inclu[ií]do|Inclu[ií]da|Vide|Vig[êe]ncia|Revogado|Revogada|Renumerado|Renumerada)[^)]+\)',
            caseSensitive: false),
        '')
    .replaceAll(
        RegExp(
            r'^\(?\s*(?:Reda[çc][ãa]o dada|Inclu[ií]do|Inclu[ií]da|Vide|Vig[êe]ncia|Revogado|Revogada|Renumerado|Renumerada)\b.*$',
            caseSensitive: false),
        '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

bool _ehLinhaMarcador(String linha) => RegExp(
        r'^(?:PARTE\b|T[ÍI]TULO\b|CAP[ÍI]TULO\b|SE[ÇC][ÃA]O\b|SUBSE[ÇC][ÃA]O\b)',
        caseSensitive: false)
    .hasMatch(linha);

String _tituloInlineEstrutural(String linha) => linha
    .replaceAll(
        RegExp(
            r'^(?:PARTE\s+\S+|T[ÍI]TULO\s+[\wºª-]+|CAP[ÍI]TULO\s+[\wºª-]+|SE[ÇC][ÃA]O\s+[\wºª-]+|SUBSE[ÇC][ÃA]O\s+[\wºª-]+)\s*[-–—:]?\s*',
            caseSensitive: false),
        '')
    .trim();

String _humanizarTituloEstrutural(String titulo) {
  final limpo = _limparLinhaEstrutural(titulo);
  if (limpo.isEmpty) return 'Sem título';
  final temMinusculas = RegExp(r'[a-záéíóúâêôãõç]').hasMatch(limpo);
  final base = temMinusculas ? limpo : limpo.toLowerCase();
  return base[0].toUpperCase() + base.substring(1);
}

String _extrairTituloEstrutural(LinhaLeiPraticarVacatio row) {
  final linhas = (row.texto ?? row.numero ?? '')
      .split(RegExp(r'\n+'))
      .map(_limparLinhaEstrutural)
      .where((l) => l.isNotEmpty)
      .toList();
  String? marcador;
  for (final l in linhas) {
    if (_ehLinhaMarcador(l)) {
      marcador = l;
      break;
    }
  }
  final aposMarcador =
      marcador == null ? '' : _tituloInlineEstrutural(marcador);
  String? titulo;
  for (final l in linhas) {
    if (!_ehLinhaMarcador(l)) {
      titulo = l;
      break;
    }
  }
  titulo ??= aposMarcador.isNotEmpty
      ? aposMarcador
      : (marcador ?? row.numero ?? 'Sem título');
  return _humanizarTituloEstrutural(titulo);
}

/// montarBlocosDaLei do real: bloco pelo nivel estrutural com varios
/// blocos, senao o primeiro nivel presente, senao artigos da lei seca.
List<BlocoLeiPraticar> montarBlocosDaLeiPraticar(
    List<LinhaLeiPraticarVacatio> rows) {
  final ordenadas = [...rows]
    ..sort((a, b) => (a.ordem ?? 0).compareTo(b.ordem ?? 0));
  final linhas = splitArtigosEmbutidosPraticar(ordenadas);

  ArtigoTrilhaPraticar paraArtigo(LinhaLeiPraticarVacatio l) =>
      ArtigoTrilhaPraticar(
          id: l.id,
          numero: l.numero,
          epigrafe: l.epigrafe,
          texto: l.texto,
          ordem: l.ordem);

  const tiposEmOrdem = ['TITULO', 'CAPITULO', 'SECAO', 'SUBSECAO'];
  final contagem = <String, int>{};
  for (final row in linhas) {
    final tipo = tipoEstruturaPraticar(row);
    if (tipo != null && tipo != 'PARTE') {
      contagem[tipo] = (contagem[tipo] ?? 0) + 1;
    }
  }
  String? tipoAlvo;
  for (final tipo in tiposEmOrdem) {
    if ((contagem[tipo] ?? 0) >= 2) {
      tipoAlvo = tipo;
      break;
    }
  }
  tipoAlvo ??= tiposEmOrdem.where((t) => (contagem[t] ?? 0) > 0).firstOrNull;

  if (tipoAlvo == null) {
    final artigos =
        linhas.where(ehLinhaDeArtigoPraticar).map(paraArtigo).toList();
    return artigos.isEmpty
        ? const []
        : [
            BlocoLeiPraticar(
              titulo: 'Artigos da lei seca',
              tipo: 'ARTIGOS',
              artigos: artigos,
              ordemInicio: artigos.first.ordem,
              ordemFim: artigos.last.ordem,
            )
          ];
  }

  final tipoBloco = tipoAlvo;
  final blocos = <BlocoLeiPraticar>[];
  String? tituloAtual;
  var artigosAtual = <ArtigoTrilhaPraticar>[];
  num? inicioAtual;
  num? fimAtual;

  void fechar() {
    if (tituloAtual != null && artigosAtual.isNotEmpty) {
      blocos.add(BlocoLeiPraticar(
        titulo: tituloAtual,
        tipo: tipoBloco,
        artigos: artigosAtual,
        ordemInicio: inicioAtual,
        ordemFim: fimAtual,
      ));
    }
  }

  for (final linha in linhas) {
    final tipo = tipoEstruturaPraticar(linha);
    if (tipo == tipoAlvo) {
      fechar();
      tituloAtual = _extrairTituloEstrutural(linha);
      artigosAtual = [];
      inicioAtual = linha.ordem;
      fimAtual = linha.ordem;
      continue;
    }
    if (tipo != null) continue;
    if (!ehLinhaDeArtigoPraticar(linha)) continue;
    final artigo = paraArtigo(linha);
    if (tituloAtual == null) {
      tituloAtual = 'Disposições iniciais';
      artigosAtual = [];
      inicioAtual = artigo.ordem;
      fimAtual = artigo.ordem;
    }
    artigosAtual.add(artigo);
    fimAtual = artigo.ordem;
  }
  fechar();
  // Bloco inicial sem estrutura mantem o tipo ARTIGOS do real.
  return [
    for (final b in blocos)
      b.titulo == 'Disposições iniciais'
          ? BlocoLeiPraticar(
              titulo: b.titulo,
              tipo: 'ARTIGOS',
              artigos: b.artigos,
              ordemInicio: b.ordemInicio,
              ordemFim: b.ordemFim)
          : b,
  ];
}

/// Progresso por artigo, igual ao ArtigoProgress do praticarProgress.ts.
class ProgressoArtigoPraticar {
  const ProgressoArtigoPraticar({
    this.acertos = 0,
    this.tentativas = 0,
    this.dominado = false,
    this.estrelas = 0,
    this.melhorPct = 0,
    this.updatedAt = '',
  });

  final int acertos;
  final int tentativas;
  final bool dominado;
  final int estrelas;
  final int melhorPct;
  final String updatedAt;

  factory ProgressoArtigoPraticar.fromJson(Map<String, dynamic> json) =>
      ProgressoArtigoPraticar(
        acertos: (json['acertos'] as num?)?.toInt() ?? 0,
        tentativas: (json['tentativas'] as num?)?.toInt() ?? 0,
        dominado: json['dominado'] == true,
        estrelas: (json['estrelas'] as num?)?.toInt() ?? 0,
        melhorPct: (json['melhor_pct'] as num?)?.toInt() ?? 0,
        updatedAt: json['updated_at']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'acertos': acertos,
        'tentativas': tentativas,
        'dominado': dominado,
        'estrelas': estrelas,
        'melhor_pct': melhorPct,
        'updated_at': updatedAt,
      };
}

enum NivelDominioPraticar { dominante, mediano, aprendiz, novo }

NivelDominioPraticar nivelDoArtigoPraticar(ProgressoArtigoPraticar? p) {
  if (p == null || p.tentativas == 0) return NivelDominioPraticar.novo;
  if (p.dominado || p.estrelas >= 3) return NivelDominioPraticar.dominante;
  if (p.acertos / p.tentativas >= 0.5 || p.estrelas >= 2) {
    return NivelDominioPraticar.mediano;
  }
  return NivelDominioPraticar.aprendiz;
}

NivelDominioPraticar nivelGeralPraticar(int pct, int tentativasTotais) {
  if (tentativasTotais == 0) return NivelDominioPraticar.novo;
  if (pct >= 80) return NivelDominioPraticar.dominante;
  if (pct >= 40) return NivelDominioPraticar.mediano;
  return NivelDominioPraticar.aprendiz;
}

int estrelasDoPctPraticar(int pct) =>
    pct >= 100 ? 3 : (pct >= 70 ? 2 : (pct > 0 ? 1 : 0));

({int dominados, int total, int pct}) calcularProgressoPctPraticar(
    List<String> artigoIds, Map<String, ProgressoArtigoPraticar> store) {
  final total = artigoIds.length;
  if (total == 0) return (dominados: 0, total: 0, pct: 0);
  var dominados = 0;
  for (final id in artigoIds) {
    final p = store[id];
    if (p != null && (p.dominado || p.estrelas >= 3)) dominados++;
  }
  return (
    dominados: dominados,
    total: total,
    pct: (dominados / total * 100).round()
  );
}

const chaveProgressoPraticar = 'praticar_progress_v2';
const chaveLeisPraticar = 'praticar:leis:v1';
const chaveFavoritosLeis = 'leis_favoritas_v1';

Future<Map<String, ProgressoArtigoPraticar>> lerProgressoLocalPraticar() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(chaveProgressoPraticar);
    if (raw == null || raw.isEmpty) return {};
    final mapa = jsonDecode(raw) as Map<String, dynamic>;
    return mapa.map((k, v) => MapEntry(k,
        ProgressoArtigoPraticar.fromJson(Map<String, dynamic>.from(v as Map))));
  } catch (_) {
    return {};
  }
}

Future<void> salvarProgressoLocalPraticar(
    Map<String, ProgressoArtigoPraticar> store) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(chaveProgressoPraticar,
        jsonEncode(store.map((k, v) => MapEntry(k, v.toJson()))));
  } catch (erro, stack) { registrarErroEstudos(erro, stack, 'praticar'); }
}

/// Porta de dados do Praticar. A implementacao real e o
/// SupabasePraticarGateway, mesmo Supabase dos Estudos.
abstract class PraticarGateway {
  Future<List<LeiPraticarVacatio>> leis();
  Future<LeiPraticarVacatio?> leiPorSlugOuId(String slug);
  Future<List<LinhaLeiPraticarVacatio>> artigos(
    String leiId, {
    int? inicio,
    int? fim,
    String? titulo,
    bool somenteComTexto = false,
  });

  /// Hidrata do Supabase e devolve o mapa local mesclado, igual ao
  /// hidratarProgressoDoSupabase mais getProgressoArtigos do real.
  Future<Map<String, ProgressoArtigoPraticar>> progresso(List<String> ids);
  Future<void> registrarSessao({
    required String artigoId,
    String? leiId,
    required int acertos,
    required int total,
  });

  // Sem gerarDesafios: a chamada antiga gerava desafio por IA a cada
  // pratica e descartava o resultado. Custo sem uso saiu na Fase 1.
}

class SupabasePraticarGateway implements PraticarGateway {
  // Cache de memoria com prazo e voo unico: reabrir a mesma
  // lei volta na hora, sem baixar o texto dos artigos de novo.
  static const _validadeArtigos = Duration(minutes: 10);
  static final _cacheArtigos =
      <String, (DateTime, List<LinhaLeiPraticarVacatio>)>{};
  static final _emVooArtigos =
      <String, Future<List<LinhaLeiPraticarVacatio>>>{};
  static bool _leisRevalidando = false;

  SupabaseClient? get _db {
    if (supabaseAnonKeyVacatio.isEmpty) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<LeiPraticarVacatio>> leis() async {
    final prefs = await SharedPreferences.getInstance();
    var cache = const <LeiPraticarVacatio>[];
    final raw = prefs.getString(chaveLeisPraticar);
    if (raw != null && raw.isNotEmpty) {
      try {
        cache = (jsonDecode(raw) as List)
            .map((l) => LeiPraticarVacatio.fromJson(
                Map<String, dynamic>.from(l as Map)))
            .where((l) => l.nome.isNotEmpty)
            .toList();
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'praticar'); }
    }
    final db = _db;
    if (db == null) return cache;
    Future<List<LeiPraticarVacatio>> buscar() async {
      try {
        final linhas = await db
            .from('vade_mecum_leis')
            .select('id, nome, slug')
            .order('nome', ascending: true)
            .limit(500);
        final leis = linhas
            .map((l) => LeiPraticarVacatio.fromJson(l))
            .where((l) => l.nome.isNotEmpty)
            .toList();
        if (leis.isNotEmpty) {
          await prefs.setString(chaveLeisPraticar,
              jsonEncode(leis.map((l) => l.toJson()).toList()));
          return leis;
        }
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'praticar');
      }
      return cache;
    }

    // Ja visto abre na hora do aparelho e revalida em segundo
    // plano para a proxima abertura, sem segurar a tela na rede.
    if (cache.isNotEmpty) {
      if (!_leisRevalidando) {
        _leisRevalidando = true;
        unawaited(
          buscar().whenComplete(() => _leisRevalidando = false),
        );
      }
      return cache;
    }
    return buscar();
  }

  @override
  Future<LeiPraticarVacatio?> leiPorSlugOuId(String slug) async {
    final db = _db;
    if (db == null) return null;
    try {
      var linha = await db
          .from('vade_mecum_leis')
          .select('id, nome, slug')
          .eq('slug', slug)
          .maybeSingle();
      linha ??= await db
          .from('vade_mecum_leis')
          .select('id, nome, slug')
          .eq('id', slug)
          .maybeSingle();
      return linha == null ? null : LeiPraticarVacatio.fromJson(linha);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<LinhaLeiPraticarVacatio>> artigos(
    String leiId, {
    int? inicio,
    int? fim,
    String? titulo,
    bool somenteComTexto = false,
  }) async {
    final chave = '$leiId|$inicio|$fim|$titulo|$somenteComTexto';
    final emCache = _cacheArtigos[chave];
    if (emCache != null &&
        DateTime.now().difference(emCache.$1) < _validadeArtigos) {
      return emCache.$2;
    }
    return _emVooArtigos.putIfAbsent(chave, () async {
      try {
        return await _artigosSemCache(
          leiId,
          chave: chave,
          inicio: inicio,
          fim: fim,
          titulo: titulo,
          somenteComTexto: somenteComTexto,
        );
      } finally {
        _emVooArtigos.remove(chave);
      }
    });
  }

  Future<List<LinhaLeiPraticarVacatio>> _artigosSemCache(
    String leiId, {
    required String chave,
    int? inicio,
    int? fim,
    String? titulo,
    bool somenteComTexto = false,
  }) async {
    final db = _db;
    if (db == null) return const [];
    try {
      // Lei grande passa de 1000 artigos: range em loop.
      final linhas = await paginarPostgrest(
        (de, ate) {
          var q = db
              .from('vade_mecum_artigos')
              .select('id, numero, texto, epigrafe, ordem')
              .eq('lei_id', leiId);
          if (somenteComTexto) q = q.not('texto', 'is', null);
          if (inicio != null) q = q.gte('ordem', inicio);
          if (fim != null) q = q.lte('ordem', fim);
          if (titulo != null) q = q.eq('epigrafe', titulo);
          return q
              .order('ordem', ascending: true)
              .order('id', ascending: true)
              .range(de, ate);
        },
        tamanhoPagina: 400,
      );
      final artigos = linhas.map(LinhaLeiPraticarVacatio.fromJson).toList();
      if (artigos.isNotEmpty) {
        _cacheArtigos[chave] = (DateTime.now(), artigos);
      }
      return artigos;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'praticar');
      return const [];
    }
  }

  @override
  Future<Map<String, ProgressoArtigoPraticar>> progresso(
      List<String> ids) async {
    final store = await lerProgressoLocalPraticar();
    final db = _db;
    final user = db?.auth.currentUser;
    if (db == null || user == null || ids.isEmpty) return store;
    try {
      // Lotes de 200 ids, 6 em paralelo: nao estoura a URL do
      // PostgREST nem espera lote por lote em lei grande.
      final lotes = <List<String>>[
        for (var i = 0; i < ids.length; i += 200)
          ids.sublist(i, min(i + 200, ids.length)),
      ];
      final respostas = <dynamic>[];
      for (var i = 0; i < lotes.length; i += 6) {
        respostas.addAll(
          await Future.wait([
            for (final lote in lotes.skip(i).take(6))
              db
                  .from('praticar_progresso_artigo')
                  .select(
                      'artigo_id, estrelas, melhor_pct, tentativas, acertos_total, ultima_sessao_em')
                  .eq('user_id', user.id)
                  .inFilter('artigo_id', lote)
                  .limit(lote.length),
          ]),
        );
      }
      for (final linhas in respostas) {
        for (final row in linhas as List) {
          final id = row['artigo_id']?.toString() ?? '';
          if (id.isEmpty) continue;
          final prev = store[id];
          store[id] = ProgressoArtigoPraticar(
            acertos: max(prev?.acertos ?? 0,
                (row['acertos_total'] as num?)?.toInt() ?? 0),
            tentativas: max(prev?.tentativas ?? 0,
                (row['tentativas'] as num?)?.toInt() ?? 0),
            dominado: ((row['estrelas'] as num?)?.toInt() ?? 0) >= 3,
            estrelas: max(
                prev?.estrelas ?? 0, (row['estrelas'] as num?)?.toInt() ?? 0),
            melhorPct: max(prev?.melhorPct ?? 0,
                (row['melhor_pct'] as num?)?.toInt() ?? 0),
            updatedAt: row['ultima_sessao_em']?.toString() ??
                DateTime.now().toUtc().toIso8601String(),
          );
        }
      }
      await salvarProgressoLocalPraticar(store);
    } catch (_) {
      // Cache local ja preservou, igual ao real.
    }
    return store;
  }

  @override
  Future<void> registrarSessao({
    required String artigoId,
    String? leiId,
    required int acertos,
    required int total,
  }) async {
    final pct = total > 0 ? (acertos / total * 100).round() : 0;
    final estrelas = estrelasDoPctPraticar(pct);
    final store = await lerProgressoLocalPraticar();
    final prev = store[artigoId] ?? const ProgressoArtigoPraticar();
    final novasEstrelas = max(prev.estrelas, estrelas);
    store[artigoId] = ProgressoArtigoPraticar(
      acertos: prev.acertos + acertos,
      tentativas: prev.tentativas + total,
      dominado: novasEstrelas >= 3,
      estrelas: novasEstrelas,
      melhorPct: max(prev.melhorPct, pct),
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    await salvarProgressoLocalPraticar(store);

    final db = _db;
    final user = db?.auth.currentUser;
    if (db == null || user == null) return;
    try {
      final existente = await db
          .from('praticar_progresso_artigo')
          .select('id, estrelas, melhor_pct, tentativas, acertos_total')
          .eq('user_id', user.id)
          .eq('artigo_id', artigoId)
          .maybeSingle();
      if (existente != null) {
        await db.from('praticar_progresso_artigo').update({
          'estrelas':
              max((existente['estrelas'] as num?)?.toInt() ?? 0, estrelas),
          'melhor_pct':
              max((existente['melhor_pct'] as num?)?.toInt() ?? 0, pct),
          'tentativas':
              ((existente['tentativas'] as num?)?.toInt() ?? 0) + total,
          'acertos_total':
              ((existente['acertos_total'] as num?)?.toInt() ?? 0) + acertos,
          'ultima_sessao_em': DateTime.now().toUtc().toIso8601String(),
          'lei_id': leiId,
        }).eq('id', existente['id']);
      } else {
        await db.from('praticar_progresso_artigo').insert({
          'user_id': user.id,
          'artigo_id': artigoId,
          'lei_id': leiId,
          'estrelas': estrelas,
          'melhor_pct': pct,
          'tentativas': total,
          'acertos_total': acertos,
        });
      }
    } catch (_) {
      // Silencioso, cache local ja preservou, igual ao real.
    }
  }

}

/// Favoritos de leis do PraticarArea real, leis_favoritas_v1.
Future<Set<String>> lerFavoritosLeisPraticar() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(chaveFavoritosLeis);
    if (raw == null || raw.isEmpty) return {};
    return (jsonDecode(raw) as List)
        .map((f) => (f as Map)['leiId']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
  } catch (_) {
    return {};
  }
}

Future<bool> alternarFavoritoLeiPraticar({
  required LeiPraticarVacatio lei,
  required String descricao,
}) async {
  final prefs = await SharedPreferences.getInstance();
  var lista = <Map<String, dynamic>>[];
  try {
    final raw = prefs.getString(chaveFavoritosLeis);
    if (raw != null && raw.isNotEmpty) {
      lista = (jsonDecode(raw) as List)
          .map((f) => Map<String, dynamic>.from(f as Map))
          .toList();
    }
  } catch (erro, stack) { registrarErroEstudos(erro, stack, 'praticar'); }
  final jaEra = lista.any((f) => f['leiId'] == lei.id);
  if (jaEra) {
    lista = lista.where((f) => f['leiId'] != lei.id).toList();
  } else {
    lista = [
      {
        'tipo': 'praticar',
        'leiId': lei.id,
        'nome': lei.nome,
        'descricao': descricao,
        'tabela_nome': 'vade_mecum_leis',
        'favoritedAt': DateTime.now().millisecondsSinceEpoch,
      },
      ...lista.where((f) => f['leiId'] != lei.id),
    ];
  }
  await prefs.setString(chaveFavoritosLeis, jsonEncode(lista));
  await gravarFavoritoConta('lei', lei.id, !jaEra);
  return !jaEra;
}

// ---------------------------------------------------------------------
// Desafios deterministicos, utils.ts do real.
// ---------------------------------------------------------------------

List<T> embaralharPraticar<T>(List<T> lista, [Random? random]) {
  final copia = [...lista];
  final r = random ?? Random();
  for (var i = copia.length - 1; i > 0; i--) {
    final j = r.nextInt(i + 1);
    final tmp = copia[i];
    copia[i] = copia[j];
    copia[j] = tmp;
  }
  return copia;
}

String limparTextoArtigoPraticar(String texto) => texto
    .replaceAll(
        RegExp(
            r'\s*\((?:Redação|Incluíd[oa]|Renumerad[oa]|Vide|Revogad[oa]|Nova redação|Alterad[oa])[^)]*\)',
            caseSensitive: false),
        '')
    .replaceAll(
        RegExp(
            r'^\s*(?:Redação|Incluíd[oa]|Renumerad[oa]|Vide|Revogad[oa]|Nova redação|Alterad[oa])[^\n]*$',
            caseSensitive: false,
            multiLine: true),
        '')
    .replaceAll(
        RegExp(
            r'\s*[-–—]\s*(?:Redação|Incluíd[oa]|Renumerad[oa]|Vide|Revogad[oa]|Nova redação|Alterad[oa])[^\n]*',
            caseSensitive: false),
        '')
    .replaceAll(RegExp(r'[ \t]+\n'), '\n')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
    .trim();

List<String> segmentarArtigoPraticar(String texto) =>
    limparTextoArtigoPraticar(texto)
        .split(RegExp(r'\n+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

List<String> _quebrarApos(String texto, String pontuacao) {
  // Equivalente ao split com lookbehind (?<=[.;:])\s+ do real.
  final partes = <String>[];
  var inicio = 0;
  for (var i = 0; i < texto.length; i++) {
    if (pontuacao.contains(texto[i])) {
      var j = i + 1;
      while (j < texto.length && RegExp(r'\s').hasMatch(texto[j])) {
        j++;
      }
      if (j > i + 1 && j < texto.length) {
        partes.add(texto.substring(inicio, i + 1));
        inicio = j;
        i = j - 1;
      }
    }
  }
  partes.add(texto.substring(inicio));
  return partes;
}

List<String> segmentarParaMontarPraticar(String texto, [int minChunks = 3]) {
  final base = segmentarArtigoPraticar(texto);
  if (base.length >= minChunks) return base;
  final bruto = limparTextoArtigoPraticar(texto);
  final frases = _quebrarApos(bruto, '.;:')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  if (frases.length >= minChunks) return frases;
  final porVirgula = <String>[];
  for (final f in frases) {
    final partes = f.split(RegExp(r',\s+'));
    for (var i = 0; i < partes.length; i++) {
      porVirgula
          .add((i < partes.length - 1 ? '${partes[i]},' : partes[i]).trim());
    }
  }
  final virgulas = porVirgula.where((p) => p.isNotEmpty).toList();
  if (virgulas.length >= minChunks) return virgulas;
  final palavras =
      bruto.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  final grupos = <String>[];
  for (var i = 0; i < palavras.length; i += 3) {
    grupos.add(palavras.sublist(i, min(i + 3, palavras.length)).join(' '));
  }
  return grupos.isEmpty ? [bruto] : grupos;
}

List<String> extrairIncisosPraticar(String texto) =>
    segmentarArtigoPraticar(texto)
        .where((l) => RegExp(r'^[IVX]+\s*[-–—]').hasMatch(l))
        .toList();

class ParLigarPraticar {
  const ParLigarPraticar(this.esquerda, this.direita);
  final String esquerda;
  final String direita;
}

List<ParLigarPraticar> gerarParesLigarPraticar(String texto) {
  final bruto = limparTextoArtigoPraticar(texto);
  final frases = _quebrarApos(bruto, '.;')
      .map((s) => s.trim())
      .where((s) => s.length >= 20)
      .toList();
  final pares = <ParLigarPraticar>[];
  for (final f in frases) {
    final palavras = f.split(RegExp(r'\s+'));
    if (palavras.length < 5) continue;
    final meio = palavras.length ~/ 2;
    final esq = palavras.sublist(0, meio).join(' ');
    final dir = palavras.sublist(meio).join(' ');
    if (esq.length >= 8 && dir.length >= 8) {
      pares.add(ParLigarPraticar(esq, dir));
    }
  }
  return pares.take(4).toList();
}

const opostosPraticar = <String, String>{
  'sem': 'com',
  'com': 'sem',
  'anterior': 'posterior',
  'posterior': 'anterior',
  'poderá': 'deverá',
  'deverá': 'poderá',
  'pode': 'deve',
  'deve': 'pode',
  'devem': 'podem',
  'podem': 'devem',
  'condenado': 'absolvido',
  'absolvido': 'condenado',
  'punido': 'absolvido',
  'absolvida': 'punida',
  'punida': 'absolvida',
  'público': 'privado',
  'privado': 'público',
  'pública': 'privada',
  'privada': 'pública',
  'maior': 'menor',
  'menor': 'maior',
  'máximo': 'mínimo',
  'mínimo': 'máximo',
  'máxima': 'mínima',
  'mínima': 'máxima',
  'sempre': 'nunca',
  'nunca': 'sempre',
  'todos': 'nenhum',
  'todas': 'nenhuma',
  'nenhum': 'todos',
  'nenhuma': 'todas',
  'antes': 'depois',
  'depois': 'antes',
  'dentro': 'fora',
  'fora': 'dentro',
  'vedado': 'permitido',
  'permitido': 'vedado',
  'vedada': 'permitida',
  'permitida': 'vedada',
  'legal': 'ilegal',
  'ilegal': 'legal',
  'válido': 'inválido',
  'inválido': 'válido',
  'nacional': 'estrangeiro',
  'estrangeiro': 'nacional',
  'estrangeira': 'brasileira',
  'brasileira': 'estrangeira',
  'brasileiro': 'estrangeiro',
  'permanente': 'temporária',
  'temporária': 'permanente',
  'temporário': 'permanente',
  'benefício': 'prejuízo',
  'prejuízo': 'benefício',
  'beneficiar': 'prejudicar',
  'prejudicar': 'beneficiar',
  'agravante': 'atenuante',
  'atenuante': 'agravante',
  'aumentar': 'diminuir',
  'diminuir': 'aumentar',
  'aumento': 'diminuição',
  'diminuição': 'aumento',
};

String _palavraBasePraticar(String token) =>
    token.replaceAll(RegExp(r'''[.,;:!?()"'“”‘’]'''), '').toLowerCase();

class PegadinhaPraticar {
  const PegadinhaPraticar({
    required this.palavras,
    required this.correta,
    required this.substituta,
    required this.indice,
  });

  /// Tokens com espacos preservados, igual ao real.
  final List<({String token, bool adulterada})> palavras;
  final String correta;
  final String substituta;
  final int indice;
}

class TrechoPegadinhaPraticar {
  const TrechoPegadinhaPraticar(this.texto, this.rotulo);
  final String texto;
  final String rotulo;
}

bool _temOpostoPraticar(String texto) => texto
    .split(RegExp(r'(\s+)'))
    .any((tk) => opostosPraticar.containsKey(_palavraBasePraticar(tk)));

String _rotuloDoTrechoPraticar(String trecho, int index) {
  final texto = trecho.trim();
  if (RegExp(r'^Art\.\s*\d+', caseSensitive: false).hasMatch(texto)) {
    return 'Caput do artigo';
  }
  if (RegExp(r'^(Parágrafo\s+único|§)', caseSensitive: false).hasMatch(texto)) {
    return 'Parágrafo';
  }
  final inciso =
      RegExp(r'^([IVXLCDM]+)\s*[-–—]', caseSensitive: false).firstMatch(texto);
  if (inciso != null) return 'Inciso ${inciso.group(1)!.toUpperCase()}';
  final alinea = RegExp(r'^([a-z])\)', caseSensitive: false).firstMatch(texto);
  if (alinea != null) return 'Alínea ${alinea.group(1)!.toLowerCase()}';
  return index == 0 ? 'Trecho inicial' : 'Trecho curto';
}

List<String> _quebrarTrechoLongoPraticar(String trecho) {
  if (trecho.length <= 360) return [trecho];
  final partes =
      _quebrarApos(trecho, '.;:').where((p) => p.isNotEmpty).toList();
  if (partes.length <= 1) return [trecho.substring(0, 360).trim()];
  final grupos = <String>[];
  var atual = '';
  for (final parte in partes) {
    final proximo = atual.isEmpty ? parte : '$atual $parte';
    if (proximo.length > 320 && atual.isNotEmpty) {
      grupos.add(atual.trim());
      atual = parte;
    } else {
      atual = proximo;
    }
  }
  if (atual.trim().isNotEmpty) grupos.add(atual.trim());
  return grupos;
}

List<TrechoPegadinhaPraticar> gerarTrechosPegadinhaPraticar(String textoBruto) {
  final vistos = <String>{};
  final trechos = <String>[];
  for (final segmento in segmentarArtigoPraticar(textoBruto)) {
    for (final parte in _quebrarTrechoLongoPraticar(segmento)) {
      final texto = parte.trim();
      if (texto.length < 28 || !_temOpostoPraticar(texto)) continue;
      if (!vistos.add(texto.toLowerCase())) continue;
      trechos.add(texto);
    }
  }
  return [
    for (var i = 0; i < trechos.length; i++)
      TrechoPegadinhaPraticar(
          trechos[i], _rotuloDoTrechoPraticar(trechos[i], i)),
  ];
}

PegadinhaPraticar? gerarPegadinhaPraticar(String textoBruto, [Random? random]) {
  final texto = limparTextoArtigoPraticar(textoBruto);
  final tokens = <String>[];
  var ultimo = 0;
  for (final m in RegExp(r'\s+').allMatches(texto)) {
    tokens.add(texto.substring(ultimo, m.start));
    tokens.add(m.group(0)!);
    ultimo = m.end;
  }
  tokens.add(texto.substring(ultimo));
  final candidatos = <int>[];
  for (var i = 0; i < tokens.length; i++) {
    if (opostosPraticar.containsKey(_palavraBasePraticar(tokens[i]))) {
      candidatos.add(i);
    }
  }
  if (candidatos.isEmpty) return null;
  final idx = candidatos[(random ?? Random()).nextInt(candidatos.length)];
  final original = tokens[idx];
  final oposto = opostosPraticar[_palavraBasePraticar(original)]!;
  final comMaiuscula = RegExp(r'^[A-ZÁÉÍÓÚÂÊÎÔÛÃÕÇ]').hasMatch(original);
  final punct = RegExp(r'[.,;:!?)]+$').firstMatch(original)?.group(0) ?? '';
  final substituta =
      (comMaiuscula ? oposto[0].toUpperCase() + oposto.substring(1) : oposto) +
          punct;
  final novo = [...tokens];
  novo[idx] = substituta;
  return PegadinhaPraticar(
    palavras: [
      for (var i = 0; i < novo.length; i++)
        (token: novo[i], adulterada: i == idx),
    ],
    correta: original,
    substituta: substituta,
    indice: idx,
  );
}

class ItemVfPraticar {
  const ItemVfPraticar({
    required this.texto,
    required this.verdadeiro,
    this.correta,
    this.substituta,
  });
  final String texto;
  final bool verdadeiro;
  final String? correta;
  final String? substituta;
}

ItemVfPraticar? gerarItemVfPraticar(String trecho, [Random? random]) {
  final base = limparTextoArtigoPraticar(trecho).trim();
  if (base.length < 28) return null;
  final r = random ?? Random();
  if (r.nextDouble() < 0.5) {
    return ItemVfPraticar(texto: base, verdadeiro: true);
  }
  final p = gerarPegadinhaPraticar(base, r);
  if (p == null) return ItemVfPraticar(texto: base, verdadeiro: true);
  return ItemVfPraticar(
    texto: p.palavras.map((x) => x.token).join(),
    verdadeiro: false,
    correta: p.correta.trim(),
    substituta: p.substituta.trim(),
  );
}

enum ModoDesafioPraticar { monte, pegadinha, ordene, vf, ligar }

String rotuloModoPraticar(ModoDesafioPraticar modo) => switch (modo) {
      ModoDesafioPraticar.pegadinha => 'Caça-pegadinhas',
      ModoDesafioPraticar.vf => 'Verdadeiro ou falso',
      ModoDesafioPraticar.monte => 'Monte o artigo',
      ModoDesafioPraticar.ordene => 'Ordene os incisos',
      ModoDesafioPraticar.ligar => 'Ligar pares',
    };

class DesafioPraticar {
  const DesafioPraticar({
    required this.id,
    required this.modo,
    required this.artigo,
    this.trecho,
    this.rotulo,
  });
  final String id;
  final ModoDesafioPraticar modo;
  final ArtigoTrilhaPraticar artigo;
  final String? trecho;
  final String? rotulo;
}

/// criarDesafios do SessaoRunner real, cotas e intercalacao iguais.
List<DesafioPraticar> criarDesafiosPraticar(List<ArtigoTrilhaPraticar> artigos,
    [Random? random]) {
  final pegadinhas = <DesafioPraticar>[];
  final vfs = <DesafioPraticar>[];
  final ordenacoes = <DesafioPraticar>[];
  final montagens = <DesafioPraticar>[];
  final ligacoes = <DesafioPraticar>[];

  for (final artigo in artigos) {
    final texto = artigo.texto ?? '';
    final trechos = gerarTrechosPegadinhaPraticar(texto);
    for (var i = 0; i < trechos.length; i++) {
      pegadinhas.add(DesafioPraticar(
          id: '${artigo.id}-peg-$i',
          modo: ModoDesafioPraticar.pegadinha,
          artigo: artigo,
          trecho: trechos[i].texto,
          rotulo: trechos[i].rotulo));
      vfs.add(DesafioPraticar(
          id: '${artigo.id}-vf-$i',
          modo: ModoDesafioPraticar.vf,
          artigo: artigo,
          trecho: trechos[i].texto,
          rotulo: trechos[i].rotulo));
    }
    if (extrairIncisosPraticar(texto).length >= 3) {
      ordenacoes.add(DesafioPraticar(
          id: '${artigo.id}-ord',
          modo: ModoDesafioPraticar.ordene,
          artigo: artigo));
    }
    if (segmentarParaMontarPraticar(texto, 3).length >= 2) {
      montagens.add(DesafioPraticar(
          id: '${artigo.id}-mon',
          modo: ModoDesafioPraticar.monte,
          artigo: artigo));
    }
    if (gerarParesLigarPraticar(texto).length >= 2) {
      ligacoes.add(DesafioPraticar(
          id: '${artigo.id}-lig',
          modo: ModoDesafioPraticar.ligar,
          artigo: artigo));
    }
  }

  final p = embaralharPraticar(pegadinhas, random);
  final v = embaralharPraticar(vfs, random);
  final o = embaralharPraticar(ordenacoes, random);
  final m = embaralharPraticar(montagens, random);
  final l = embaralharPraticar(ligacoes, random);

  if (artigos.map((a) => a.id).toSet().length == 1) {
    return [
      if (m.isNotEmpty) m[0],
      if (l.isNotEmpty) l[0],
      if (p.isNotEmpty) p[0],
      if (v.isNotEmpty) v[0],
      if (o.isNotEmpty) o[0],
      if (p.length > 1) p[1],
      if (v.length > 1) v[1],
    ];
  }

  final cotas = [
    ...p.take(6),
    ...v.take(6),
    ...o.take(3),
    ...m.take(5),
    ...l.take(4),
  ];
  final usados = cotas.map((d) => d.id).toSet();
  final sobra = [...p, ...v, ...o, ...m, ...l]
      .where((d) => !usados.contains(d.id))
      .toList();
  final total = [...cotas, ...sobra].take(24).toList();

  final buckets = <ModoDesafioPraticar, List<DesafioPraticar>>{
    for (final modo in ModoDesafioPraticar.values) modo: [],
  };
  for (final d in embaralharPraticar(total, random)) {
    buckets[d.modo]!.add(d);
  }
  final resultado = <DesafioPraticar>[];
  while (resultado.length < total.length) {
    for (final modo in const [
      ModoDesafioPraticar.monte,
      ModoDesafioPraticar.pegadinha,
      ModoDesafioPraticar.ligar,
      ModoDesafioPraticar.vf,
      ModoDesafioPraticar.ordene,
    ]) {
      if (buckets[modo]!.isNotEmpty) resultado.add(buckets[modo]!.removeAt(0));
    }
  }
  return resultado;
}

// ---------------------------------------------------------------------
// /praticar/area/:areaSlug, PraticarArea.tsx do real.
// ---------------------------------------------------------------------

class _TierConquista {
  const _TierConquista(this.nome, this.img, this.cor1, this.cor2, this.faixa);
  final String nome;
  final String img;
  final Color cor1;
  final Color cor2;
  final String faixa;
}

const _tiersConquista = <_TierConquista>[
  _TierConquista('Aprendiz', 'assets/images/praticar/mira-erro.webp',
      Color(0xFF64748B), Color(0xFF475569), '0–39%'),
  _TierConquista('Atirador', 'assets/images/praticar/mira-arma.webp',
      Color(0xFFF59E0B), Color(0xFFEA580C), '40–79%'),
  _TierConquista('Certeiro', 'assets/images/praticar/mira-arco.webp',
      Color(0xFF10B981), Color(0xFF047857), '80–100%'),
];

int _tierDePct(int pct) => pct >= 80 ? 2 : (pct >= 40 ? 1 : 0);

class TelaPraticarAreaVacatio extends StatefulWidget {
  const TelaPraticarAreaVacatio({
    super.key,
    required this.areaSlug,
    this.gateway,
    this.leisInjetadas,
    this.onAbrirLei,
  });

  final String areaSlug;
  final PraticarGateway? gateway;
  final List<LeiPraticarVacatio>? leisInjetadas;
  final void Function(LeiPraticarVacatio lei)? onAbrirLei;

  @override
  State<TelaPraticarAreaVacatio> createState() =>
      _TelaPraticarAreaVacatioState();
}

class _TelaPraticarAreaVacatioState extends State<TelaPraticarAreaVacatio> {
  List<LeiPraticarVacatio> _leis = const [];
  Set<String> _favoritos = const {};
  bool _carregando = true;
  bool _erro = false;
  String _busca = '';

  PraticarGateway get _gateway => widget.gateway ?? SupabasePraticarGateway();

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    if (mounted) {
      setState(() {
        _carregando = true;
        _erro = false;
      });
    }
    final area = areaPraticarPorSlug(widget.areaSlug);
    if (area == null) {
      setState(() => _carregando = false);
      return;
    }
    try {
      final (todas, favoritos) = await (() async {
        final todas = widget.leisInjetadas ?? await _gateway.leis();
        return (todas, await lerFavoritosLeisPraticar());
      })().comPrazoHonesto();
      if (!mounted) return;
      setState(() {
        _leis = leisDaAreaPraticar(widget.areaSlug, todas);
        _favoritos = favoritos;
        _carregando = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _carregando = false;
          _erro = true;
        });
      }
    }
  }

  void _abrirLei(LeiPraticarVacatio lei) {
    if (widget.onAbrirLei != null) {
      widget.onAbrirLei!(lei);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TelaPraticarLeiVacatio(
          leiSlug: lei.slugOuId,
          leiInjetada: lei,
          gateway: widget.gateway,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final area = areaPraticarPorSlug(widget.areaSlug);
    if (area == null) {
      return const Scaffold(
        backgroundColor: corFundoConta,
        body: Column(
          children: [
            CabecalhoAreaVacatio(
              titulo: 'Área',
              icone: Icons.gps_fixed_outlined,
              cor: Color(0xFF991B1B),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Área não encontrada.',
                    style: TextStyle(color: corMutedTextoConta, fontSize: 14)),
              ),
            ),
          ],
        ),
      );
    }

    final termo = _busca.trim().toLowerCase();
    final filtradas = termo.isEmpty
        ? _leis
        : _leis.where((l) => l.nome.toLowerCase().contains(termo)).toList();
    // Progresso agregado da area e placeholder 0 no real.
    const progressoArea = 0;
    final tierAtual = _tierDePct(progressoArea);
    final tier = _tiersConquista[tierAtual];

    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          CabecalhoAreaVacatio(
            titulo: area.nome,
            subtitulo: 'Escolha uma lei',
            icone: Icons.gps_fixed_outlined,
            cor: area.cor,
          ),
          Expanded(
            child: ListView(
              padding:
                  const EdgeInsets.fromLTRB(margemConta, 16, margemConta, 32),
              children: [
                // Painel da area com a capa real a direita.
                Container(
                  decoration: BoxDecoration(
                    color: area.cor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned(
                        top: 0,
                        bottom: 0,
                        right: 0,
                        width: 180,
                        child: Image.asset(area.capa,
                            cacheWidth: 540,
                            fit: BoxFit.cover,
                            opacity: const AlwaysStoppedAnimation(0.45)),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('ÁREA',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.8,
                                    color: Color(0xCCFFFFFF))),
                            const SizedBox(height: 4),
                            Text(area.nome,
                                style: const TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white)),
                            const SizedBox(height: 4),
                            Text(
                                '${_leis.length} ${_leis.length == 1 ? 'lei' : 'leis'} disponíveis',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                    color: Color(0xD9FFFFFF))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Motion studio: nivel pela precisao real da area e
                // bau que so abre no nivel mais alto.
                BarraNivelMotion(
                    pontos: progressoArea, pontosPorNivel: 40),
                const SizedBox(height: 12),
                Center(
                  child: BauTesouroMotion(
                    aberto: tierAtual == _tiersConquista.length - 1,
                    recompensa: Text(tier.nome,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700)),
                    largura: 150,
                    rotuloSemantico: 'Conquista ${tier.nome}',
                  ),
                ),
                const SizedBox(height: 16),
                // Conquistas, nivel pela precisao, igual ao real.
                Container(
                  decoration: BoxDecoration(
                    color: corCardConta,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: corBordaConta),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient:
                              LinearGradient(colors: [tier.cor1, tier.cor2]),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('SUAS CONQUISTAS',
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.8,
                                    color: Color(0xD9FFFFFF))),
                            Text('Nível: ${tier.nome}',
                                style: const TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.white)),
                            const Text('Precisão nesta área: $progressoArea%',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w400,
                                    color: Color(0xE6FFFFFF))),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < _tiersConquista.length; i++)
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 12),
                                color: i == tierAtual
                                    ? const Color(0x0DEF4444)
                                    : Colors.transparent,
                                child: Opacity(
                                  opacity: i == tierAtual ? 1 : 0.6,
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 64,
                                        height: 64,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: i == tierAtual
                                                ? const Color(0xFFEF4444)
                                                : corBordaConta,
                                            width: 2,
                                          ),
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: ColorFiltered(
                                          colorFilter: i == tierAtual
                                              ? const ColorFilter.mode(
                                                  Colors.transparent,
                                                  BlendMode.multiply)
                                              : const ColorFilter.matrix([
                                                  0.2126,
                                                  0.7152,
                                                  0.0722,
                                                  0,
                                                  0,
                                                  0.2126,
                                                  0.7152,
                                                  0.0722,
                                                  0,
                                                  0,
                                                  0.2126,
                                                  0.7152,
                                                  0.0722,
                                                  0,
                                                  0,
                                                  0,
                                                  0,
                                                  0,
                                                  1,
                                                  0,
                                                ]),
                                          child: Padding(
                                            padding: const EdgeInsets.all(4),
                                            child: Image.asset(
                                                _tiersConquista[i].img,
                                                cacheWidth: 160,
                                                fit: BoxFit.contain),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(_tiersConquista[i].nome,
                                          style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w400,
                                              color: i == tierAtual
                                                  ? Colors.white
                                                  : corMutedTextoConta)),
                                      Text(_tiersConquista[i].faixa,
                                          style: const TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w400,
                                              color: corMutedTextoConta)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (v) => setState(() => _busca = v),
                  decoration: const InputDecoration(
                    hintText: 'Pesquisar nesta área...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 16),
                if (_carregando)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: corPrincipalConta)),
                  )
                else if (_erro)
                  ErroCarregamentoHonestoEstudos(
                    mensagem:
                        'Não consegui ler as leis desta área agora. Confira a conexão.',
                    aoTentarDeNovo: _iniciar,
                  )
                else if (filtradas.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        _busca.isNotEmpty
                            ? 'Nada encontrado.'
                            : 'Nenhuma lei disponível nesta área ainda.',
                        style: const TextStyle(color: corMutedTextoConta),
                      ),
                    ),
                  )
                else
                  for (final lei in filtradas)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () => _abrirLei(lei),
                        borderRadius: BorderRadius.circular(14),
                        child: CartaoVacatio(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: const BoxDecoration(
                                  color: Color(0x26EF4444),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.gps_fixed_outlined,
                                    color: Color(0xFFEF4444), size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(lei.nome,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w400)),
                                    const SizedBox(height: 6),
                                    Container(
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2E3036),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: _favoritos.contains(lei.id)
                                    ? 'Remover favorito'
                                    : 'Favoritar',
                                onPressed: () async {
                                  final fav = await alternarFavoritoLeiPraticar(
                                      lei: lei, descricao: area.nome);
                                  if (!mounted) return;
                                  setState(() {
                                    _favoritos = {..._favoritos};
                                    if (fav) {
                                      _favoritos.add(lei.id);
                                    } else {
                                      _favoritos.remove(lei.id);
                                    }
                                  });
                                },
                                icon: Icon(
                                  _favoritos.contains(lei.id)
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: _favoritos.contains(lei.id)
                                      ? const Color(0xFFF59E0B)
                                      : corMutedTextoConta,
                                ),
                              ),
                              const Icon(Icons.chevron_right,
                                  color: corMutedTextoConta, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// /praticar/:leiSlug, PraticarLei.tsx do real (trilha e lista).
// ---------------------------------------------------------------------

class TelaPraticarLeiVacatio extends StatefulWidget {
  const TelaPraticarLeiVacatio({
    super.key,
    required this.leiSlug,
    this.gateway,
    this.leiInjetada,
    this.linhasInjetadas,
    this.progressoInjetado,
    this.onSessao,
  });

  final String leiSlug;
  final PraticarGateway? gateway;
  final LeiPraticarVacatio? leiInjetada;
  final List<LinhaLeiPraticarVacatio>? linhasInjetadas;
  final Map<String, ProgressoArtigoPraticar>? progressoInjetado;

  /// Recebe os parametros da sessao igual a query do real:
  /// bloco, inicio, fim e artigoId quando e um artigo so.
  final void Function({
    required LeiPraticarVacatio lei,
    String? bloco,
    int? inicio,
    int? fim,
    String? artigoId,
  })? onSessao;

  @override
  State<TelaPraticarLeiVacatio> createState() => _TelaPraticarLeiVacatioState();
}

class _TelaPraticarLeiVacatioState extends State<TelaPraticarLeiVacatio> {
  LeiPraticarVacatio? _lei;
  List<BlocoLeiPraticar> _blocos = const [];
  Map<String, ProgressoArtigoPraticar> _progresso = const {};
  bool _carregando = true;
  bool _erro = false;
  String _modo = 'trilha';

  PraticarGateway get _gateway => widget.gateway ?? SupabasePraticarGateway();
  String get _modoKey => 'praticar_modo_${widget.leiSlug}';

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    if (mounted) {
      setState(() {
        _carregando = true;
        _erro = false;
      });
    }
    try {
      final resultado = await (() async {
        final prefs = await SharedPreferences.getInstance();
        _modo = prefs.getString(_modoKey) ?? 'trilha';
        final lei =
            widget.leiInjetada ?? await _gateway.leiPorSlugOuId(widget.leiSlug);
        if (lei == null) return null;
        final linhas = widget.linhasInjetadas ?? await _gateway.artigos(lei.id);
        final blocos = montarBlocosDaLeiPraticar(linhas);
        final ids = blocos.expand((b) => b.artigos.map((a) => a.id)).toList();
        final progresso =
            widget.progressoInjetado ?? await _gateway.progresso(ids);
        return (lei, blocos, progresso);
      })().comPrazoHonesto();
      if (!mounted) return;
      setState(() {
        if (resultado != null) {
          _lei = resultado.$1;
          _blocos = resultado.$2;
          _progresso = resultado.$3;
        }
        _carregando = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _carregando = false;
          _erro = true;
        });
      }
    }
  }

  Future<void> _trocarModo(String modo) async {
    setState(() => _modo = modo);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modoKey, modo);
  }

  void _abrirSessao({String? bloco, int? inicio, int? fim, String? artigoId}) {
    final lei = _lei;
    if (lei == null) return;
    if (widget.onSessao != null) {
      widget.onSessao!(
          lei: lei, bloco: bloco, inicio: inicio, fim: fim, artigoId: artigoId);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TelaPraticarSessaoVacatio(
          leiSlug: lei.slugOuId,
          leiInjetada: lei,
          bloco: bloco,
          inicio: inicio,
          fim: fim,
          artigoIdFoco: artigoId,
          gateway: widget.gateway,
        ),
      ),
    );
  }

  void _detalheBloco(BlocoLeiPraticar bloco) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corFundoConta,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.9,
        child: _DetalheBlocoPraticar(
          bloco: bloco,
          leiSlug: widget.leiSlug,
          progresso: _progresso,
          onPraticar: () {
            Navigator.pop(sheetContext);
            _abrirSessao(
              bloco: bloco.titulo,
              inicio: bloco.ordemInicio?.toInt(),
              fim: bloco.ordemFim?.toInt(),
            );
          },
        ),
      ),
    );
  }

  void _detalheArtigo(ArtigoTrilhaPraticar artigo, BlocoLeiPraticar bloco) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corFundoConta,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.7,
        child: _DetalheArtigoPraticar(
          artigo: artigo,
          bloco: bloco,
          progresso: _progresso[artigo.id],
          gateway: _gateway,
          onPraticar: () {
            Navigator.pop(sheetContext);
            _abrirSessao(
              bloco: bloco.titulo,
              artigoId: artigo.id,
              inicio: artigo.ordem?.toInt(),
              fim: artigo.ordem?.toInt(),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalArtigos =
        _blocos.fold<int>(0, (soma, b) => soma + b.artigos.length);
    final totalProgresso = calcularProgressoPctPraticar(
        _blocos.expand((b) => b.artigos.map((a) => a.id)).toList(), _progresso);

    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          CabecalhoAreaVacatio(
            titulo: _lei?.nome ?? 'Praticar',
            subtitulo: 'Trilha da lei',
            icone: Icons.gps_fixed_outlined,
            cor: const Color(0xFF991B1B),
          ),
          // Painel compacto vermelho do real.
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(gradient: gradientePraticar),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0x99FFFFFF), width: 2),
                  ),
                  child: const Icon(Icons.gps_fixed_outlined,
                      color: Color(0xFFD92626), size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('TRILHA',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                              color: Color(0xD9FFFFFF))),
                      Text(_lei?.nome ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                      Text(
                          '${_blocos.length} blocos · $totalArtigos artigos · ${totalProgresso.pct}% dominado',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: Color(0xD9FFFFFF))),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                          value: totalProgresso.pct / 100,
                          minHeight: 6,
                          backgroundColor: const Color(0x40000000),
                          color: const Color(0xF2FFFFFF),
                          borderRadius: BorderRadius.circular(99),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!_carregando && _blocos.isNotEmpty)
            Container(
              padding:
                  const EdgeInsets.fromLTRB(margemConta, 12, margemConta, 12),
              decoration: const BoxDecoration(
                color: corFundoConta,
                border: Border(bottom: BorderSide(color: corBordaConta)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E3036),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      children: [
                        for (final (modo, rotulo, icone) in const [
                          ('trilha', 'Trilha', Icons.route_outlined),
                          ('lista', 'Lista', Icons.list_outlined),
                        ])
                          InkWell(
                            onTap: () => _trocarModo(modo),
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: _modo == modo
                                    ? corPrincipalConta
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Row(
                                children: [
                                  Icon(icone,
                                      size: 16,
                                      color: _modo == modo
                                          ? Colors.white
                                          : corMutedTextoConta),
                                  const SizedBox(width: 6),
                                  Text(rotulo,
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w400,
                                          color: _modo == modo
                                              ? Colors.white
                                              : corMutedTextoConta)),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text('$totalArtigos art · ${totalProgresso.pct}%',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: corMutedTextoConta)),
                ],
              ),
            ),
          Expanded(
            child: _carregando
                ? const Center(
                    child: CircularProgressIndicator(color: corPrincipalConta))
                : _erro
                    ? ErroCarregamentoHonestoEstudos(
                        mensagem:
                            'Não consegui ler os artigos desta lei agora. Confira a conexão.',
                        aoTentarDeNovo: _iniciar,
                      )
                    : _blocos.isEmpty
                    ? const Center(
                        child: Text('Nenhum capítulo para essa lei ainda.',
                            style: TextStyle(color: corMutedTextoConta)))
                    : _modo == 'trilha'
                        ? _TrilhaArtigosPraticar(
                            blocos: _blocos,
                            progresso: _progresso,
                            onSelectArtigo: _detalheArtigo,
                          )
                        : _listaBlocos(),
          ),
        ],
      ),
    );
  }

  Widget _listaBlocos() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(margemConta, 16, margemConta, 32),
      children: [
        for (var i = 0; i < _blocos.length; i++)
          Builder(builder: (context) {
            final bloco = _blocos[i];
            final pct = calcularProgressoPctPraticar(
                bloco.artigos.map((a) => a.id).toList(), _progresso);
            final dominado = pct.pct >= 100;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () => _detalheBloco(bloco),
                borderRadius: BorderRadius.circular(16),
                child: CartaoVacatio(
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: dominado
                                ? const [Color(0xFF22A35A), Color(0xFF2ECC71)]
                                : const [
                                    corVermelhoPraticar,
                                    corVermelhoClaroPraticar
                                  ],
                          ),
                          border: Border.all(
                              color: dominado
                                  ? const Color(0xFF1B7A43)
                                  : const Color(0xFF7A1515),
                              width: 2),
                        ),
                        child: Center(
                          child: dominado
                              ? const Icon(Icons.check,
                                  color: Colors.white, size: 24)
                              : Text('${i + 1}',
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.white)),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(bloco.titulo,
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w400)),
                            const SizedBox(height: 4),
                            Text(
                                '${formatarFaixaArtigosPraticar(bloco.artigos)} · ${bloco.artigos.length} art · ${pct.pct}%',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                    color: corMutedTextoConta)),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                                value: pct.pct / 100,
                                minHeight: 8,
                                backgroundColor: const Color(0xFF242424),
                                color: dominado
                                    ? const Color(0xFF22A35A)
                                    : corVermelhoClaroPraticar,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right,
                          color: corMutedTextoConta, size: 20),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _TrilhaArtigosPraticar extends StatelessWidget {
  const _TrilhaArtigosPraticar({
    required this.blocos,
    required this.progresso,
    required this.onSelectArtigo,
  });

  final List<BlocoLeiPraticar> blocos;
  final Map<String, ProgressoArtigoPraticar> progresso;
  final void Function(ArtigoTrilhaPraticar, BlocoLeiPraticar) onSelectArtigo;

  static const _offsets = [0.0, 56.0, 84.0, 56.0, 0.0, -56.0, -84.0, -56.0];

  Color _corNivel(NivelDominioPraticar nivel) => switch (nivel) {
        NivelDominioPraticar.dominante => const Color(0xFFEAB308),
        NivelDominioPraticar.mediano => const Color(0xFFFB923C),
        NivelDominioPraticar.aprendiz => const Color(0xFFEF4444),
        NivelDominioPraticar.novo => const Color(0xFF525252),
      };

  @override
  Widget build(BuildContext context) {
    final todosIds = blocos.expand((b) => b.artigos.map((a) => a.id)).toList();
    String? proximoId;
    for (final id in todosIds) {
      if (progresso[id]?.dominado != true) {
        proximoId = id;
        break;
      }
    }
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF9E1B1B), Color(0xFFB32424), Color(0xFF8F1A1A)],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
        children: [
          for (var b = 0; b < blocos.length; b++) ...[
            Row(
              children: [
                const Expanded(child: Divider(color: Color(0x40FFFFFF))),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0x4D000000),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: const Color(0x33FFFFFF)),
                  ),
                  child: Column(
                    children: [
                      Text(
                          '${blocos[b].tipo == 'ARTIGOS' ? 'Bloco' : blocos[b].tipo.toLowerCase()} ${b + 1}'
                              .toUpperCase(),
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                              color: Color(0xCCFFFFFF))),
                      Text(blocos[b].titulo,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ],
                  ),
                ),
                const Expanded(child: Divider(color: Color(0x40FFFFFF))),
              ],
            ),
            const SizedBox(height: 16),
            for (var a = 0; a < blocos[b].artigos.length; a++)
              Builder(builder: (context) {
                final artigo = blocos[b].artigos[a];
                final prog = progresso[artigo.id];
                final nivel = nivelDoArtigoPraticar(prog);
                final dominado = prog?.dominado == true;
                final eProximo = artigo.id == proximoId;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Center(
                    child: Transform.translate(
                      offset: Offset(_offsets[a % _offsets.length], 0),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          InkWell(
                            onTap: () => onSelectArtigo(artigo, blocos[b]),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: _corNivel(nivel),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: eProximo
                                      ? Colors.white
                                      : const Color(0x4DFFFFFF),
                                  width: 4,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                      color: Color(0x66000000),
                                      blurRadius: 18,
                                      offset: Offset(0, 10)),
                                ],
                              ),
                              child: Center(
                                child: dominado
                                    ? const Icon(Icons.check,
                                        color: Colors.white, size: 28)
                                    : Text(
                                        (artigo.numero ?? '${a + 1}')
                                            .replaceAll(RegExp(r'\D+$'), ''),
                                        style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white)),
                              ),
                            ),
                          ),
                          if (prog != null && prog.estrelas > 0)
                            Positioned(
                              top: -12,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xB3000000),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      for (var n = 1; n <= 3; n++)
                                        Icon(Icons.star,
                                            size: 10,
                                            color: n <= prog.estrelas
                                                ? const Color(0xFFFACC15)
                                                : const Color(0x40FFFFFF)),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else if (prog != null && prog.tentativas > 0)
                            Positioned(
                              top: -8,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xB3000000),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                      '${(prog.acertos / prog.tentativas * 100).round()}%',
                                      style: const TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w400,
                                          color: Colors.white)),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 16),
          ],
          const Text('Toque num artigo pra começar a prática',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Color(0xB3FFFFFF))),
        ],
      ),
    );
  }
}

({String label, Color cor, Color fundo}) _metaNivelPraticar(
        NivelDominioPraticar nivel) =>
    switch (nivel) {
      NivelDominioPraticar.dominante => (
          label: 'Dominante',
          cor: const Color(0xFF1E9E57),
          fundo: const Color(0xFF123524)
        ),
      NivelDominioPraticar.mediano => (
          label: 'Mediano',
          cor: const Color(0xFFD97706),
          fundo: const Color(0xFF3A2A10)
        ),
      NivelDominioPraticar.aprendiz => (
          label: 'Aprendiz',
          cor: const Color(0xFFDC2626),
          fundo: const Color(0xFF3A1414)
        ),
      NivelDominioPraticar.novo => (
          label: 'Novo',
          cor: const Color(0xFF737373),
          fundo: const Color(0xFF262626)
        ),
    };

class _DetalheBlocoPraticar extends StatelessWidget {
  const _DetalheBlocoPraticar({
    required this.bloco,
    required this.leiSlug,
    required this.progresso,
    required this.onPraticar,
  });

  final BlocoLeiPraticar bloco;
  final String leiSlug;
  final Map<String, ProgressoArtigoPraticar> progresso;
  final VoidCallback onPraticar;

  @override
  Widget build(BuildContext context) {
    final ids = bloco.artigos.map((a) => a.id).toList();
    final pct = calcularProgressoPctPraticar(ids, progresso);
    final range = formatarFaixaArtigosPraticar(bloco.artigos);
    var tentativas = 0;
    var acertos = 0;
    for (final id in ids) {
      tentativas += progresso[id]?.tentativas ?? 0;
      acertos += progresso[id]?.acertos ?? 0;
    }
    final nivel = nivelGeralPraticar(pct.pct, tentativas);
    final meta = _metaNivelPraticar(nivel);
    final porNivel = <NivelDominioPraticar, List<ArtigoTrilhaPraticar>>{
      for (final n in NivelDominioPraticar.values) n: [],
    };
    for (final artigo in bloco.artigos) {
      porNivel[nivelDoArtigoPraticar(progresso[artigo.id])]!.add(artigo);
    }
    final accuracy = tentativas > 0 ? (acertos / tentativas * 100).round() : 0;

    return Column(
      children: [
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(gradient: gradientePraticar),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(bloco.titulo,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                    const SizedBox(height: 2),
                    Text(
                        '$range · ${bloco.artigos.length} artigo${bloco.artigos.length == 1 ? '' : 's'}',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xD9FFFFFF))),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Fechar',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CartaoVacatio(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('SEU NÍVEL',
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.8,
                                      color: corMutedTextoConta)),
                              Text(meta.label,
                                  style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800)),
                              Text(
                                  '${pct.dominados}/${pct.total} dominados · ${pct.pct}%',
                                  style: const TextStyle(
                                      fontSize: 11, color: corMutedTextoConta)),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('ACERTO',
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.8,
                                    color: corMutedTextoConta)),
                            Text(tentativas > 0 ? '$accuracy%' : '—',
                                style: const TextStyle(
                                    fontSize: 24, fontWeight: FontWeight.w800)),
                            Text('$acertos/$tentativas tentativas',
                                style: const TextStyle(
                                    fontSize: 10, color: corMutedTextoConta)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                        value: pct.pct / 100,
                        minHeight: 8,
                        backgroundColor: const Color(0xFF242424),
                        color: meta.cor,
                        borderRadius: BorderRadius.circular(99),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final n in const [
                    NivelDominioPraticar.dominante,
                    NivelDominioPraticar.mediano,
                    NivelDominioPraticar.aprendiz,
                    NivelDominioPraticar.novo,
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: CartaoVacatio(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            children: [
                              Text('${porNivel[n]!.length}',
                                  style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: _metaNivelPraticar(n).cor)),
                              Text(_metaNivelPraticar(n).label.toUpperCase(),
                                  style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w400,
                                      color: corMutedTextoConta)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              for (final (titulo, nivelGrupo) in const [
                ('Você domina', NivelDominioPraticar.dominante),
                ('Precisa reforçar', NivelDominioPraticar.aprendiz),
                ('Em progresso', NivelDominioPraticar.mediano),
                ('Ainda não praticados', NivelDominioPraticar.novo),
              ])
                if (porNivel[nivelGrupo]!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(titulo.toUpperCase(),
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                              color: corMutedTextoConta)),
                      const Spacer(),
                      Text('${porNivel[nivelGrupo]!.length}',
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: corMutedTextoConta)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final artigo in porNivel[nivelGrupo]!)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: corCardConta,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: corBordaConta),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: _metaNivelPraticar(nivelGrupo).cor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                  artigo.numero == null
                                      ? 'Art.'
                                      : 'Art. ${artigo.numero}',
                                  style: const TextStyle(fontSize: 11)),
                              if ((progresso[artigo.id]?.tentativas ?? 0) > 0)
                                Text(
                                    ' ${progresso[artigo.id]!.acertos}/${progresso[artigo.id]!.tentativas}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: corMutedTextoConta)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              const SizedBox(height: 16),
              Text('Lei: $leiSlug',
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 11, color: corMutedTextoConta)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: corBordaConta)),
          ),
          child: FilledButton.icon(
            onPressed: onPraticar,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Começar prática'),
          ),
        ),
      ],
    );
  }
}

class _DetalheArtigoPraticar extends StatefulWidget {
  const _DetalheArtigoPraticar({
    required this.artigo,
    required this.bloco,
    required this.progresso,
    required this.gateway,
    required this.onPraticar,
  });

  final ArtigoTrilhaPraticar artigo;
  final BlocoLeiPraticar bloco;
  final ProgressoArtigoPraticar? progresso;
  final PraticarGateway gateway;
  final VoidCallback onPraticar;

  @override
  State<_DetalheArtigoPraticar> createState() => _DetalheArtigoPraticarState();
}

class _DetalheArtigoPraticarState extends State<_DetalheArtigoPraticar> {
  bool _gerando = false;
  int _step = 0;

  static const _steps = [
    'Lendo o artigo',
    'Montando pegadinhas e V/F',
    'Montando a sessão',
    'Pronto para praticar',
  ];

  Future<void> _praticar() async {
    setState(() {
      _gerando = true;
      _step = 0;
    });
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (mounted) setState(() => _step = 1);
    if (mounted) setState(() => _step = 2);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _step = 3);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() => _gerando = false);
    widget.onPraticar();
  }

  @override
  Widget build(BuildContext context) {
    final prog = widget.progresso;
    final meta = _metaNivelPraticar(nivelDoArtigoPraticar(prog));
    final accuracy = prog != null && prog.tentativas > 0
        ? (prog.acertos / prog.tentativas * 100).round()
        : 0;
    return Stack(
      children: [
        Column(
          children: [
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(gradient: gradientePraticar),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.bloco.titulo.toUpperCase(),
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.8,
                                color: Color(0xCCFFFFFF))),
                        Text('Art. ${widget.artigo.numero ?? '—'}',
                            style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: Colors.white)),
                        if (widget.artigo.epigrafe != null)
                          Text(widget.artigo.epigrafe!,
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xD9FFFFFF))),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  CartaoVacatio(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('NÍVEL',
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w400,
                                      color: corMutedTextoConta)),
                              Text(meta.label,
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('ACERTO',
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w400,
                                    color: corMutedTextoConta)),
                            Text(
                                prog != null && prog.tentativas > 0
                                    ? '$accuracy%'
                                    : '—',
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w700)),
                            Text(
                                '${prog?.acertos ?? 0}/${prog?.tentativas ?? 0} tentativas',
                                style: const TextStyle(
                                    fontSize: 10, color: corMutedTextoConta)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (widget.artigo.texto != null) ...[
                    const SizedBox(height: 12),
                    CartaoVacatio(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('TEXTO DO ARTIGO',
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                  color: corMutedTextoConta)),
                          const SizedBox(height: 8),
                          Text(widget.artigo.texto!,
                              style:
                                  const TextStyle(fontSize: 14, height: 1.6)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: corBordaConta)),
              ),
              child: FilledButton.icon(
                onPressed: _gerando ? null : _praticar,
                icon: _gerando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.play_arrow),
                label: Text(
                    _gerando ? 'Preparando desafios…' : 'Praticar este artigo'),
              ),
            ),
          ],
        ),
        if (_gerando)
          Positioned.fill(
            child: Container(
              color: const Color(0xE60C0F12),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: corPrincipalConta),
                      const SizedBox(height: 16),
                      const Text('Preparando seus desafios',
                          style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 18,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 16),
                      for (var i = 0; i < _steps.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                i < _step
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                size: 16,
                                color: i <= _step
                                    ? corPrincipalConta
                                    : corMutedTextoConta,
                              ),
                              const SizedBox(width: 8),
                              Text(_steps[i],
                                  style: TextStyle(
                                      color: i <= _step
                                          ? Colors.white
                                          : corMutedTextoConta)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------
// /praticar/:leiSlug/sessao, PraticarSessao.tsx e SessaoRunner.tsx.
// ---------------------------------------------------------------------

class TelaPraticarSessaoVacatio extends StatefulWidget {
  const TelaPraticarSessaoVacatio({
    super.key,
    required this.leiSlug,
    this.gateway,
    this.leiInjetada,
    this.artigosInjetados,
    this.bloco,
    this.titulo,
    this.inicio,
    this.fim,
    this.artigoIdFoco,
    this.random,
    this.onSair,
  });

  final String leiSlug;
  final PraticarGateway? gateway;
  final LeiPraticarVacatio? leiInjetada;
  final List<ArtigoTrilhaPraticar>? artigosInjetados;
  final String? bloco;
  final String? titulo;
  final int? inicio;
  final int? fim;
  final String? artigoIdFoco;
  final Random? random;
  final VoidCallback? onSair;

  @override
  State<TelaPraticarSessaoVacatio> createState() =>
      _TelaPraticarSessaoVacatioState();
}

class _TelaPraticarSessaoVacatioState extends State<TelaPraticarSessaoVacatio> {
  bool _carregando = true;
  bool _erro = false;
  List<ArtigoTrilhaPraticar> _artigos = const [];
  LeiPraticarVacatio? _lei;

  PraticarGateway get _gateway => widget.gateway ?? SupabasePraticarGateway();

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    if (widget.artigosInjetados != null) {
      setState(() {
        _lei = widget.leiInjetada;
        _artigos = embaralharPraticar(widget.artigosInjetados!, widget.random);
        _carregando = false;
      });
      return;
    }
    if (mounted) {
      setState(() {
        _carregando = true;
        _erro = false;
      });
    }
    final LeiPraticarVacatio? lei;
    final List<LinhaLeiPraticarVacatio> linhas;
    try {
      final resultado = await (() async {
        final lei =
            widget.leiInjetada ?? await _gateway.leiPorSlugOuId(widget.leiSlug);
        if (lei == null) return null;
        final linhas = await _gateway.artigos(
          lei.id,
          inicio: widget.inicio,
          fim: widget.fim,
          titulo: widget.titulo,
          somenteComTexto: true,
        );
        return (lei, linhas);
      })().comPrazoHonesto();
      if (resultado == null) {
        if (mounted) setState(() => _carregando = false);
        return;
      }
      lei = resultado.$1;
      linhas = resultado.$2;
    } catch (_) {
      if (mounted) {
        setState(() {
          _carregando = false;
          _erro = true;
        });
      }
      return;
    }
    final artigos = linhas
        .where(ehLinhaDeArtigoPraticar)
        .map((l) => ArtigoTrilhaPraticar(
            id: l.id,
            numero: l.numero ?? '',
            texto: l.texto,
            epigrafe: l.epigrafe,
            ordem: l.ordem))
        .toList();
    if (!mounted) return;
    setState(() {
      _lei = lei;
      _artigos = embaralharPraticar(artigos, widget.random);
      _carregando = false;
    });
  }

  void _sair() {
    if (widget.onSair != null) {
      widget.onSair!();
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtitulo = widget.bloco ?? widget.titulo ?? _lei?.nome ?? 'Praticar';
    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          CabecalhoAreaVacatio(
            titulo: 'Sessão',
            subtitulo: subtitulo,
            icone: Icons.gps_fixed_outlined,
            cor: const Color(0xFF991B1B),
            aoVoltar: _sair,
          ),
          Expanded(
            child: _carregando
                ? const Center(
                    child: CircularProgressIndicator(color: corPrincipalConta))
                : _erro
                    ? ErroCarregamentoHonestoEstudos(
                        mensagem:
                            'Não consegui montar a sessão agora. Confira a conexão.',
                        aoTentarDeNovo: _iniciar,
                      )
                    : RunnerSessaoPraticarVacatio(
                    artigos: _artigos,
                    leiNome: _lei?.nome,
                    leiId: _lei?.id,
                    artigoIdFoco: widget.artigoIdFoco,
                    gateway: _gateway,
                    random: widget.random,
                    onSair: _sair,
                  ),
          ),
        ],
      ),
    );
  }
}

class RunnerSessaoPraticarVacatio extends StatefulWidget {
  const RunnerSessaoPraticarVacatio({
    super.key,
    required this.artigos,
    required this.onSair,
    this.leiNome,
    this.leiId,
    this.artigoIdFoco,
    this.gateway,
    this.random,
  });

  final List<ArtigoTrilhaPraticar> artigos;
  final VoidCallback onSair;
  final String? leiNome;
  final String? leiId;
  final String? artigoIdFoco;
  final PraticarGateway? gateway;
  final Random? random;

  @override
  State<RunnerSessaoPraticarVacatio> createState() =>
      _RunnerSessaoPraticarVacatioState();
}

class _RunnerSessaoPraticarVacatioState
    extends State<RunnerSessaoPraticarVacatio> {
  late final List<DesafioPraticar> _desafios;
  int _idx = 0;
  int _xp = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _acertos = 0;
  bool _respondeuAtual = false;
  bool _salvou = false;

  PraticarGateway get _gateway => widget.gateway ?? SupabasePraticarGateway();

  @override
  void initState() {
    super.initState();
    _desafios = criarDesafiosPraticar(
      widget.artigos.where((a) => (a.texto ?? '').trim().length > 45).toList(),
      widget.random,
    );
  }

  void _resultado(bool ok) {
    if (_respondeuAtual) return;
    setState(() {
      _respondeuAtual = true;
      if (ok) {
        _streak++;
        _bestStreak = max(_bestStreak, _streak);
        _acertos++;
        _xp += 10 + min(_streak, 5) * 2;
      } else {
        _streak = 0;
      }
    });
  }

  void _proximo() {
    setState(() {
      _idx++;
      _respondeuAtual = false;
    });
    if (_idx >= _desafios.length) _persistir();
  }

  Future<void> _persistir() async {
    if (_salvou) return;
    _salvou = true;
    final total = _desafios.length;
    if (widget.artigoIdFoco != null) {
      await _gateway.registrarSessao(
          artigoId: widget.artigoIdFoco!,
          leiId: widget.leiId,
          acertos: _acertos,
          total: total);
      return;
    }
    // Credito proporcional por artigo tocado, igual ao real.
    final ids = _desafios.map((d) => d.artigo.id).toSet();
    final count = ids.isEmpty ? 1 : ids.length;
    final acertosPorArtigo = (_acertos / count).round();
    final totalPorArtigo = max(1, (total / count).round());
    for (final id in ids) {
      await _gateway.registrarSessao(
          artigoId: id,
          leiId: widget.leiId,
          acertos: acertosPorArtigo,
          total: totalPorArtigo);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_desafios.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.gps_fixed_outlined,
                size: 40, color: corPrincipalConta),
            const SizedBox(height: 12),
            const Text('Nenhum artigo com desafios disponíveis neste escopo.',
                textAlign: TextAlign.center,
                style: TextStyle(color: corMutedTextoConta)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: widget.onSair,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              child: const Text('Voltar'),
            ),
          ],
        ),
      );
    }

    final total = _desafios.length;
    if (_idx >= total) {
      final pct = (100 * _acertos / total).round();
      final estrelas = estrelasDoPctPraticar(pct);
      final mensagem = switch (estrelas) {
        3 => 'Perfeito! Você dominou este trecho.',
        2 => 'Muito bom! Ainda dá pra fechar 100%.',
        1 => 'Progresso registrado. Tente de novo pra subir.',
        _ => 'Continue tentando, cada erro ensina.',
      };
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                gradient: gradientePraticar,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.gps_fixed_outlined,
                  color: Colors.white, size: 48),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Sessão concluída',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 24,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('$_acertos de $total certos · $pct%',
              textAlign: TextAlign.center,
              style: const TextStyle(color: corMutedTextoConta)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var n = 1; n <= 3; n++)
                Icon(
                  n <= estrelas ? Icons.star : Icons.star_border,
                  size: 56,
                  color: n <= estrelas
                      ? const Color(0xFFFACC15)
                      : const Color(0xFF737373),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(mensagem,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: corMutedTextoConta, fontStyle: FontStyle.italic)),
          const SizedBox(height: 20),
          Row(
            children: [
              for (final (valor, rotulo) in [
                ('$_xp', 'XP'),
                ('$_bestStreak', 'Melhor combo'),
                ('$pct%', 'Acerto'),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: CartaoVacatio(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Text(valor,
                              style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: corPrincipalConta)),
                          Text(rotulo,
                              style: const TextStyle(
                                  fontSize: 11, color: corMutedTextoConta)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: widget.onSair, child: const Text('Voltar')),
        ],
      );
    }

    final atual = _desafios[_idx];
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(margemConta, 12, margemConta, 12),
          decoration: const BoxDecoration(
            color: corFundoConta,
            border: Border(bottom: BorderSide(color: corBordaConta)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('DESAFIO ${_idx + 1} DE $total',
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                                color: corMutedTextoConta)),
                        Text(rotuloModoPraticar(atual.modo),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w400)),
                      ],
                    ),
                  ),
                  const Icon(Icons.auto_awesome,
                      size: 16, color: corPrincipalConta),
                  const SizedBox(width: 4),
                  Text('$_xp',
                      style: const TextStyle(
                          fontWeight: FontWeight.w400,
                          color: corPrincipalConta)),
                  const SizedBox(width: 12),
                  Icon(Icons.local_fire_department,
                      size: 16,
                      color:
                          _streak > 0 ? corPrincipalConta : corMutedTextoConta),
                  const SizedBox(width: 4),
                  Text('$_streak',
                      style: TextStyle(
                          fontWeight: FontWeight.w400,
                          color: _streak > 0
                              ? corPrincipalConta
                              : corMutedTextoConta)),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                  value: _idx / total,
                  minHeight: 8,
                  backgroundColor: const Color(0xFF242424),
                  color: corPrincipalConta,
                  borderRadius: BorderRadius.circular(99),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding:
                const EdgeInsets.fromLTRB(margemConta, 20, margemConta, 32),
            children: [
              _desafioWidget(atual),
              if (_respondeuAtual) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _proximo,
                  icon: const Icon(Icons.chevron_right),
                  label: const Text('Próximo'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _desafioWidget(DesafioPraticar desafio) {
    final key = ValueKey('desafio-${desafio.id}-$_idx');
    return switch (desafio.modo) {
      ModoDesafioPraticar.monte => _MonteOArtigoPraticar(
          key: key,
          artigo: desafio.artigo,
          leiNome: widget.leiNome,
          random: widget.random,
          onResult: _resultado),
      ModoDesafioPraticar.pegadinha => _CacaPegadinhaPraticar(
          key: key,
          artigo: desafio.artigo,
          leiNome: widget.leiNome,
          trecho: desafio.trecho,
          rotulo: desafio.rotulo,
          random: widget.random,
          onResult: _resultado),
      ModoDesafioPraticar.vf => _VerdadeiroFalsoPraticar(
          key: key,
          artigo: desafio.artigo,
          leiNome: widget.leiNome,
          trecho: desafio.trecho,
          rotulo: desafio.rotulo,
          random: widget.random,
          onResult: _resultado),
      ModoDesafioPraticar.ordene => _OrdeneIncisosPraticar(
          key: key,
          artigo: desafio.artigo,
          leiNome: widget.leiNome,
          random: widget.random,
          onResult: _resultado),
      ModoDesafioPraticar.ligar => _LigarParesPraticar(
          key: key,
          artigo: desafio.artigo,
          leiNome: widget.leiNome,
          random: widget.random,
          onResult: _resultado),
    };
  }
}

Widget _cabecalhoDesafioPraticar({
  required IconData icone,
  required String titulo,
  required List<TextSpan> instrucao,
  required ArtigoTrilhaPraticar artigo,
  String? leiNome,
  String? rotulo,
  String? extra,
}) {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0x1AE61942),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0x4DE61942)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: corPrincipalConta,
                shape: BoxShape.circle,
              ),
              child: Icon(icone, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo,
                      style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 24,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text.rich(
                    TextSpan(children: instrucao),
                    style: const TextStyle(fontSize: 15, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            // Contexto da lei na sessao, alem do artigo do real.
            if (leiNome != null && leiNome.isNotEmpty) _chipDesafio(leiNome),
            _chipDesafio('Art. ${artigo.numero ?? ''}'),
            if (rotulo != null) _chipDesafio(rotulo),
            if (extra != null) _chipDesafio(extra),
          ],
        ),
      ],
    ),
  );
}

Widget _chipDesafio(String texto) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: corCardConta,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: const Color(0x33E61942)),
      ),
      child: Text(texto.toUpperCase(),
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: corPrincipalConta)),
    );

Widget _feedbackDesafio(bool ok, Widget conteudo) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ok ? const Color(0x2622C55E) : const Color(0x26E61942),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: ok ? const Color(0x6622C55E) : const Color(0x66E61942)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ok ? Icons.check : Icons.close,
              size: 20,
              color: ok ? const Color(0xFF4ADE80) : corPrincipalConta),
          const SizedBox(width: 8),
          Expanded(child: conteudo),
        ],
      ),
    );

const _negrito = TextStyle(fontWeight: FontWeight.w400);

class _MonteOArtigoPraticar extends StatefulWidget {
  const _MonteOArtigoPraticar({
    super.key,
    required this.artigo,
    required this.onResult,
    this.leiNome,
    this.random,
  });
  final ArtigoTrilhaPraticar artigo;
  final String? leiNome;
  final Random? random;
  final void Function(bool) onResult;

  @override
  State<_MonteOArtigoPraticar> createState() => _MonteOArtigoPraticarState();
}

class _MonteOArtigoPraticarState extends State<_MonteOArtigoPraticar> {
  late final List<String> _original;
  late List<String> _pool;
  List<String> _montado = [];
  String _status = 'idle';

  @override
  void initState() {
    super.initState();
    _original = segmentarParaMontarPraticar(widget.artigo.texto ?? '', 3);
    _pool = embaralharPraticar(_original, widget.random);
  }

  void _mover(String seg, bool paraMontado) {
    if (_status != 'idle') return;
    setState(() {
      if (paraMontado) {
        _pool = _pool.where((x) => x != seg).toList();
        _montado = [..._montado, seg];
      } else {
        _montado = _montado.where((x) => x != seg).toList();
        _pool = [..._pool, seg];
      }
    });
  }

  void _verificar() {
    final ok = _montado.length == _original.length &&
        List.generate(_original.length, (i) => _montado[i] == _original[i])
            .every((v) => v);
    setState(() => _status = ok ? 'ok' : 'err');
    widget.onResult(ok);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cabecalhoDesafioPraticar(
          icone: Icons.view_module_outlined,
          titulo: 'Monte o artigo',
          instrucao: const [
            TextSpan(text: 'Toque nos trechos abaixo na '),
            TextSpan(text: 'ordem correta', style: _negrito),
            TextSpan(text: ' para reconstruir o artigo.'),
          ],
          artigo: widget.artigo,
          leiNome: widget.leiNome,
          extra: '${_original.length} trechos',
        ),
        const SizedBox(height: 16),
        const Text('SUA ORDEM',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
                color: corMutedTextoConta)),
        const SizedBox(height: 8),
        Container(
          constraints: const BoxConstraints(minHeight: 140),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0x0DE61942),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x66E61942), width: 2),
          ),
          child: _montado.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text('Toque nos trechos abaixo para montar aqui.',
                        style: TextStyle(color: corMutedTextoConta)),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < _montado.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () => _mover(_montado[i], false),
                          borderRadius: BorderRadius.circular(12),
                          child: CartaoVacatio(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _numeroBolha(i + 1),
                                const SizedBox(width: 8),
                                Expanded(
                                    child: Text(_montado[i],
                                        style: const TextStyle(
                                            fontSize: 15, height: 1.5))),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        if (_pool.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('TRECHOS EMBARALHADOS',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                  color: corMutedTextoConta)),
          const SizedBox(height: 8),
          for (final seg in _pool)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () => _mover(seg, true),
                borderRadius: BorderRadius.circular(12),
                child: CartaoVacatio(
                  padding: const EdgeInsets.all(12),
                  child: Text(seg,
                      style: const TextStyle(fontSize: 15, height: 1.5)),
                ),
              ),
            ),
        ],
        const SizedBox(height: 16),
        if (_status == 'idle')
          FilledButton.icon(
            onPressed: _montado.length == _original.length ? _verificar : null,
            icon: const Icon(Icons.check),
            label: const Text('Conferir'),
          )
        else if (_status == 'ok')
          _feedbackDesafio(
              true,
              const Text('Ordem correta!',
                  style: TextStyle(fontWeight: FontWeight.w400)))
        else ...[
          _feedbackDesafio(
              false,
              const Text('A ordem está errada.',
                  style: TextStyle(fontWeight: FontWeight.w400))),
          const SizedBox(height: 12),
          CartaoVacatio(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('REDAÇÃO OFICIAL',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        color: corMutedTextoConta)),
                const SizedBox(height: 8),
                for (var i = 0; i < _original.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _numeroBolha(i + 1, claro: true),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(_original[i],
                                style: const TextStyle(
                                    fontSize: 15, height: 1.5))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => setState(() {
              _montado = [];
              _pool = embaralharPraticar(_original, widget.random);
              _status = 'idle';
            }),
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar de novo'),
          ),
        ],
      ],
    );
  }
}

Widget _numeroBolha(int n, {bool claro = false}) => Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: claro ? const Color(0x26E61942) : corPrincipalConta,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text('$n',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: claro ? corPrincipalConta : Colors.white)),
      ),
    );

class _CacaPegadinhaPraticar extends StatefulWidget {
  const _CacaPegadinhaPraticar({
    super.key,
    required this.artigo,
    required this.onResult,
    this.leiNome,
    this.trecho,
    this.rotulo,
    this.random,
  });
  final ArtigoTrilhaPraticar artigo;
  final String? leiNome;
  final String? trecho;
  final String? rotulo;
  final Random? random;
  final void Function(bool) onResult;

  @override
  State<_CacaPegadinhaPraticar> createState() => _CacaPegadinhaPraticarState();
}

class _CacaPegadinhaPraticarState extends State<_CacaPegadinhaPraticar> {
  late final PegadinhaPraticar? _pegadinha;
  int? _escolha;

  @override
  void initState() {
    super.initState();
    _pegadinha = gerarPegadinhaPraticar(
        widget.trecho ?? widget.artigo.texto ?? '', widget.random);
  }

  @override
  Widget build(BuildContext context) {
    final pegadinha = _pegadinha;
    if (pegadinha == null) {
      return CartaoVacatio(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Flexible(
              child: Text('Não encontrei uma troca boa neste trecho.',
                  style: TextStyle(color: corMutedTextoConta)),
            ),
            TextButton(
              onPressed: () => widget.onResult(true),
              child: const Text('Pular'),
            ),
          ],
        ),
      );
    }
    final respondido = _escolha != null;
    final ok = _escolha == pegadinha.indice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cabecalhoDesafioPraticar(
          icone: Icons.gps_fixed_outlined,
          titulo: 'Caça-pegadinhas',
          instrucao: const [
            TextSpan(text: 'Uma palavra foi trocada pelo '),
            TextSpan(text: 'oposto', style: _negrito),
            TextSpan(text: '. Toque na palavra que está errada.'),
          ],
          artigo: widget.artigo,
          leiNome: widget.leiNome,
          rotulo: widget.rotulo,
        ),
        const SizedBox(height: 16),
        CartaoVacatio(
          padding: const EdgeInsets.all(20),
          child: Wrap(
            children: [
              for (var i = 0; i < pegadinha.palavras.length; i++)
                if (RegExp(r'^\s+$').hasMatch(pegadinha.palavras[i].token))
                  Text(pegadinha.palavras[i].token,
                      style: const TextStyle(fontSize: 18, height: 1.85))
                else
                  InkWell(
                    onTap: respondido
                        ? null
                        : () {
                            setState(() => _escolha = i);
                            widget.onResult(i == pegadinha.indice);
                          },
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: respondido && i == pegadinha.indice
                            ? const Color(0x4022C55E)
                            : (respondido && _escolha == i && !ok
                                ? const Color(0x33E61942)
                                : Colors.transparent),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(pegadinha.palavras[i].token,
                          style: TextStyle(
                              fontSize: 18,
                              height: 1.85,
                              fontWeight: respondido && i == pegadinha.indice
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                              color: respondido && _escolha == i && !ok
                                  ? corPrincipalConta
                                  : Colors.white)),
                    ),
                  ),
            ],
          ),
        ),
        if (respondido) ...[
          const SizedBox(height: 16),
          _feedbackDesafio(
            ok,
            Text.rich(TextSpan(children: [
              const TextSpan(text: 'A palavra correta é '),
              TextSpan(text: '"${pegadinha.correta.trim()}"', style: _negrito),
              const TextSpan(text: ', foi trocada por '),
              TextSpan(
                  text: '"${pegadinha.substituta.trim()}"', style: _negrito),
              const TextSpan(text: ', que é o oposto.'),
            ])),
          ),
        ],
      ],
    );
  }
}

class _VerdadeiroFalsoPraticar extends StatefulWidget {
  const _VerdadeiroFalsoPraticar({
    super.key,
    required this.artigo,
    required this.onResult,
    this.leiNome,
    this.trecho,
    this.rotulo,
    this.random,
  });
  final ArtigoTrilhaPraticar artigo;
  final String? leiNome;
  final String? trecho;
  final String? rotulo;
  final Random? random;
  final void Function(bool) onResult;

  @override
  State<_VerdadeiroFalsoPraticar> createState() =>
      _VerdadeiroFalsoPraticarState();
}

class _VerdadeiroFalsoPraticarState extends State<_VerdadeiroFalsoPraticar> {
  late final ItemVfPraticar? _item;
  bool? _resposta;

  @override
  void initState() {
    super.initState();
    _item = gerarItemVfPraticar(
        widget.trecho ?? widget.artigo.texto ?? '', widget.random);
  }

  void _responder(bool v) {
    if (_resposta != null || _item == null) return;
    setState(() => _resposta = v);
    widget.onResult(v == _item.verdadeiro);
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    if (item == null) {
      return CartaoVacatio(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Sem trecho válido.',
                style: TextStyle(color: corMutedTextoConta)),
            TextButton(
              onPressed: () => widget.onResult(true),
              child: const Text('Pular'),
            ),
          ],
        ),
      );
    }
    final respondido = _resposta != null;
    final ok = _resposta == item.verdadeiro;
    Widget botao(bool valor, String rotulo, IconData icone) {
      final corBorda = respondido && item.verdadeiro == valor
          ? const Color(0xFF22C55E)
          : (respondido && _resposta == valor
              ? corPrincipalConta
              : corBordaConta);
      return OutlinedButton.icon(
        onPressed: respondido ? null : () => _responder(valor),
        icon: Icon(icone, size: 20),
        label: Text(rotulo),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          side: BorderSide(color: corBorda, width: 2),
          backgroundColor: respondido && item.verdadeiro == valor
              ? const Color(0x3322C55E)
              : (respondido && _resposta == valor
                  ? const Color(0x26E61942)
                  : corCardConta),
          foregroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cabecalhoDesafioPraticar(
          icone: Icons.balance_outlined,
          titulo: 'Verdadeiro ou falso',
          instrucao: const [
            TextSpan(text: 'Leia o trecho abaixo. Ele corresponde '),
            TextSpan(text: 'exatamente', style: _negrito),
            TextSpan(text: ' ao texto oficial?'),
          ],
          artigo: widget.artigo,
          leiNome: widget.leiNome,
          rotulo: widget.rotulo,
        ),
        const SizedBox(height: 16),
        CartaoVacatio(
          padding: const EdgeInsets.all(20),
          child: Text(item.texto,
              style: const TextStyle(fontSize: 17, height: 1.85)),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: botao(true, 'Verdadeiro', Icons.check)),
            const SizedBox(width: 12),
            Expanded(child: botao(false, 'Falso', Icons.close)),
          ],
        ),
        if (respondido) ...[
          const SizedBox(height: 16),
          _feedbackDesafio(
            ok,
            item.verdadeiro
                ? const Text.rich(TextSpan(children: [
                    TextSpan(text: 'O trecho está '),
                    TextSpan(text: 'fiel', style: _negrito),
                    TextSpan(text: ' ao texto oficial.'),
                  ]))
                : Text.rich(TextSpan(children: [
                    const TextSpan(text: 'O trecho é '),
                    const TextSpan(text: 'falso', style: _negrito),
                    const TextSpan(text: '. A palavra '),
                    TextSpan(text: '"${item.substituta}"', style: _negrito),
                    const TextSpan(text: ' foi trocada, o texto oficial usa '),
                    TextSpan(text: '"${item.correta}"', style: _negrito),
                    const TextSpan(text: '.'),
                  ])),
          ),
        ],
      ],
    );
  }
}

class _OrdeneIncisosPraticar extends StatefulWidget {
  const _OrdeneIncisosPraticar({
    super.key,
    required this.artigo,
    required this.onResult,
    this.leiNome,
    this.random,
  });
  final ArtigoTrilhaPraticar artigo;
  final String? leiNome;
  final Random? random;
  final void Function(bool) onResult;

  @override
  State<_OrdeneIncisosPraticar> createState() => _OrdeneIncisosPraticarState();
}

class _OrdeneIncisosPraticarState extends State<_OrdeneIncisosPraticar> {
  late final List<String> _incisos;
  late List<String> _ordem;
  String _status = 'idle';

  @override
  void initState() {
    super.initState();
    _incisos = extrairIncisosPraticar(widget.artigo.texto ?? '');
    _ordem = embaralharPraticar(_incisos, widget.random);
  }

  void _mover(int de, int dir) {
    if (_status != 'idle') return;
    final para = de + dir;
    if (para < 0 || para >= _ordem.length) return;
    setState(() {
      final tmp = _ordem[de];
      _ordem[de] = _ordem[para];
      _ordem[para] = tmp;
    });
  }

  void _verificar() {
    final ok = List.generate(_incisos.length, (i) => _ordem[i] == _incisos[i])
        .every((v) => v);
    setState(() => _status = ok ? 'ok' : 'err');
    widget.onResult(ok);
  }

  @override
  Widget build(BuildContext context) {
    if (_incisos.length < 2) {
      return CartaoVacatio(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Flexible(
              child: Text('Este artigo não tem incisos suficientes.',
                  style: TextStyle(color: corMutedTextoConta)),
            ),
            TextButton(
              onPressed: () => widget.onResult(true),
              child: const Text('Pular'),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cabecalhoDesafioPraticar(
          icone: Icons.format_list_numbered_outlined,
          titulo: 'Ordene os incisos',
          instrucao: const [
            TextSpan(text: 'Reorganize os incisos na '),
            TextSpan(text: 'ordem oficial', style: _negrito),
            TextSpan(text: ' usando as setas.'),
          ],
          artigo: widget.artigo,
          leiNome: widget.leiNome,
          extra: '${_incisos.length} incisos',
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < _ordem.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              decoration: BoxDecoration(
                color: corCardConta,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: corBordaConta),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: const BoxDecoration(
                      color: Color(0x1AE61942),
                      borderRadius:
                          BorderRadius.horizontal(left: Radius.circular(12)),
                    ),
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w400,
                            color: corPrincipalConta)),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 12),
                      child: Text(_ordem[i],
                          style: const TextStyle(fontSize: 15, height: 1.5)),
                    ),
                  ),
                  Column(
                    children: [
                      IconButton(
                        tooltip: 'Subir',
                        onPressed: i == 0 || _status != 'idle'
                            ? null
                            : () => _mover(i, -1),
                        icon: const Icon(Icons.arrow_upward, size: 16),
                      ),
                      IconButton(
                        tooltip: 'Descer',
                        onPressed: i == _ordem.length - 1 || _status != 'idle'
                            ? null
                            : () => _mover(i, 1),
                        icon: const Icon(Icons.arrow_downward, size: 16),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        if (_status == 'idle')
          FilledButton.icon(
            onPressed: _verificar,
            icon: const Icon(Icons.check),
            label: const Text('Conferir'),
          )
        else if (_status == 'ok')
          _feedbackDesafio(
              true,
              const Text('Ordem correta!',
                  style: TextStyle(fontWeight: FontWeight.w700)))
        else ...[
          _feedbackDesafio(
              false,
              const Text('Ordem errada.',
                  style: TextStyle(fontWeight: FontWeight.w400))),
          const SizedBox(height: 12),
          CartaoVacatio(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ORDEM OFICIAL',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        color: corMutedTextoConta)),
                const SizedBox(height: 8),
                for (var i = 0; i < _incisos.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _numeroBolha(i + 1, claro: true),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(_incisos[i],
                                style: const TextStyle(
                                    fontSize: 15, height: 1.5))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _LigarParesPraticar extends StatefulWidget {
  const _LigarParesPraticar({
    super.key,
    required this.artigo,
    required this.onResult,
    this.leiNome,
    this.random,
  });
  final ArtigoTrilhaPraticar artigo;
  final String? leiNome;
  final Random? random;
  final void Function(bool) onResult;

  @override
  State<_LigarParesPraticar> createState() => _LigarParesPraticarState();
}

class _LigarParesPraticarState extends State<_LigarParesPraticar> {
  late final List<ParLigarPraticar> _pares;
  late final List<({String dir, int idx})> _direita;
  int? _selecionadaEsq;
  Map<int, int> _ligacoes = {};
  String _status = 'idle';

  @override
  void initState() {
    super.initState();
    _pares = gerarParesLigarPraticar(widget.artigo.texto ?? '');
    _direita = embaralharPraticar([
      for (var i = 0; i < _pares.length; i++) (dir: _pares[i].direita, idx: i)
    ], widget.random);
  }

  void _selecionarEsq(int i) {
    if (_status != 'idle') return;
    setState(() {
      if (_ligacoes.containsKey(i)) {
        _ligacoes = {..._ligacoes}..remove(i);
      } else {
        _selecionadaEsq = i;
      }
    });
  }

  void _selecionarDir(int dirIdx) {
    if (_status != 'idle' || _selecionadaEsq == null) return;
    setState(() {
      _ligacoes = {
        for (final e in _ligacoes.entries)
          if (e.value != dirIdx) e.key: e.value,
        _selecionadaEsq!: dirIdx,
      };
      _selecionadaEsq = null;
    });
  }

  void _verificar() {
    final ok =
        List.generate(_pares.length, (i) => _ligacoes[i] == i).every((v) => v);
    setState(() => _status = ok ? 'ok' : 'err');
    widget.onResult(ok);
  }

  @override
  Widget build(BuildContext context) {
    final completo = _ligacoes.length == _pares.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cabecalhoDesafioPraticar(
          icone: Icons.link_outlined,
          titulo: 'Ligar pares',
          instrucao: const [
            TextSpan(text: 'Toque em um '),
            TextSpan(text: 'início', style: _negrito),
            TextSpan(text: ' à esquerda e depois no '),
            TextSpan(text: 'fim', style: _negrito),
            TextSpan(text: ' correspondente à direita.'),
          ],
          artigo: widget.artigo,
          leiNome: widget.leiNome,
          extra: '${_pares.length} pares',
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('INÍCIO',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                          color: corMutedTextoConta)),
                  const SizedBox(height: 8),
                  for (var i = 0; i < _pares.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () => _selecionarEsq(i),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _selecionadaEsq == i
                                ? corPrincipalConta
                                : corCardConta,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: _ligacoes.containsKey(i) ||
                                        _selecionadaEsq == i
                                    ? corPrincipalConta
                                    : corBordaConta),
                          ),
                          child: Text(_pares[i].esquerda,
                              style: TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: _selecionadaEsq == i
                                      ? Colors.white
                                      : Colors.white)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('FIM',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                          color: corMutedTextoConta)),
                  const SizedBox(height: 8),
                  for (final item in _direita)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () => _selecionarDir(item.idx),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: corCardConta,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: _ligacoes.values.contains(item.idx)
                                    ? corPrincipalConta
                                    : corBordaConta),
                          ),
                          child: Opacity(
                            opacity:
                                _ligacoes.values.contains(item.idx) ? 0.7 : 1,
                            child: Text(item.dir,
                                style: const TextStyle(
                                    fontSize: 13, height: 1.45)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_status == 'idle')
          FilledButton.icon(
            onPressed: completo ? _verificar : null,
            icon: const Icon(Icons.check),
            label: const Text('Conferir'),
          )
        else if (_status == 'ok')
          _feedbackDesafio(
              true,
              const Text('Todos os pares corretos!',
                  style: TextStyle(fontWeight: FontWeight.w400)))
        else ...[
          _feedbackDesafio(
              false,
              const Text('Alguns pares estão errados.',
                  style: TextStyle(fontWeight: FontWeight.w400))),
          const SizedBox(height: 12),
          CartaoVacatio(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PARES CORRETOS',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        color: corMutedTextoConta)),
                const SizedBox(height: 8),
                for (final par in _pares)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text.rich(TextSpan(children: [
                      TextSpan(
                          text: par.esquerda,
                          style: const TextStyle(
                              color: corPrincipalConta,
                              fontWeight: FontWeight.w400)),
                      TextSpan(text: ', ${par.direita}'),
                    ])),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => setState(() {
              _ligacoes = {};
              _selecionadaEsq = null;
              _status = 'idle';
            }),
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar de novo'),
          ),
        ],
      ],
    );
  }
}
