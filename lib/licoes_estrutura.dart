// Estrutura de Licoes, ordem de Wesley em 2026-12-23: montar
// primeiro a estrutura de todas as leis secas e sumulas para a
// pessoa fazer e acompanhar o progresso, depois disparar o
// conteudo em massa. Catalogo em licoes_catalogo, uma licao
// por artigo e por sumula, etapas texto, audio, questoes,
// flashcards, revisao e conclusao com status honesto do que
// ja existe. Progresso na conta em licoes_progresso_conta,
// sequencia de dias em licoes_atividade_diaria, Em Alta
// agregado de todos os usuarios. Piloto CP 1 a 5 publicado
// abre a trilha real do Praticar do artigo. Nada de conteudo
// inventado: etapa sem conteudo diz aguardando.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'artigo_praticar_cp.dart' show TelaLicoesCpTrilha;
import 'design_vacatio.dart' show PainelAprendaAudioEstudos;
import 'folha_atalho_estudos.dart';
import 'transicoes_pagina.dart' show RotaPaginaEstudos;
import 'registro_erros.dart' show registrarErroEstudos;
import 'praticar_padrao_estudos.dart';
import 'tema_estudos.dart';

const etapasLicaoEstudos = <(String, String, IconData)>[
  ('texto', 'Texto', Icons.menu_book_outlined),
  ('audio', 'Áudio', Icons.headphones_outlined),
  ('questoes', 'Questões', Icons.help_outline),
  ('flashcards', 'Flashcards', Icons.layers_outlined),
  ('revisao', 'Revisão', Icons.replay_outlined),
  ('conclusao', 'Conclusão', Icons.emoji_events_outlined),
];

String _s(Object? v) => v?.toString().trim() ?? '';
int _i(Object? v) => v is num ? v.toInt() : int.tryParse(_s(v)) ?? 0;
List<Map<String, dynamic>> _linhas(Object? v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : const [];

/// Tres estrelas da etapa ou do capitulo, regra 542: estrela
/// cheia conforme a fracao feita, nunca inventada.
int estrelasLicoes(double fracao) => fracao <= 0
    ? 0
    : fracao >= 1
    ? 3
    : fracao >= .66
    ? 2
    : 1;

/// Grupo da trilha, regra 568: capitulo real gravado no
/// catalogo a partir dos titulos da lei, nunca texto do artigo
/// fingindo capitulo. Sem capitulo no banco, bloco de 10 pelo
/// numero do artigo, nunca pela ordem interna da linha.
String grupoCapituloLicao(LicaoCatalogo licao) {
  final cap = (licao.capitulo ?? '').trim();
  if (cap.isNotEmpty) return cap;
  final sub = licao.subtitulo.trim();
  final capitulo = RegExp(
    r'^(cap[ií]tulo|t[ií]tulo|se[cç][aã]o)[^·,;]*',
    caseSensitive: false,
  ).firstMatch(sub);
  if (capitulo != null) return capitulo.group(0)!.trim();
  final numero =
      int.tryParse(
        RegExp(r'^\d+').firstMatch(licao.artigoNumero ?? '')?.group(0) ?? '',
      ) ??
      licao.ordem;
  final bloco = (numero - 1) ~/ 10;
  return 'Artigos ${bloco * 10 + 1} a ${bloco * 10 + 10}';
}

/// Ordem da trilha, regra 568: artigo crescente sempre, do
/// artigo 1 ao fim, ordenado no aparelho mesmo se o banco
/// devolver fora de ordem.
List<LicaoCatalogo> ordenarItensTrilhaLicoes(List<LicaoCatalogo> itens) {
  (int, String)? numero(LicaoCatalogo item) {
    final m = RegExp(r'^(\d+)\s*[-.]?\s*([A-Za-z]*)')
        .firstMatch((item.artigoNumero ?? '').trim());
    if (m == null) return null;
    return (int.parse(m.group(1)!), m.group(2)!.toUpperCase());
  }

  final ordenados = [...itens]
    ..sort((a, b) {
      // Artigo manda, nunca a ordem interna da linha: no CP o
      // artigo 361 tem ordem interna 517 e abria a trilha no
      // bloco Artigos 511 a 520 mesmo depois da regra 568.
      final na = numero(a);
      final nb = numero(b);
      if (na != null && nb != null) {
        final c = na.$1.compareTo(nb.$1);
        if (c != 0) return c;
        final s = na.$2.compareTo(nb.$2);
        if (s != 0) return s;
      } else if (na != null) {
        return -1;
      } else if (nb != null) {
        return 1;
      }
      final cap = (a.capituloOrdem ?? 1 << 30).compareTo(
        b.capituloOrdem ?? 1 << 30,
      );
      if (cap != 0) return cap;
      final c = a.ordem.compareTo(b.ordem);
      return c != 0 ? c : a.chave.compareTo(b.chave);
    });
  return ordenados;
}

class _EstrelasLicoes extends StatelessWidget {
  const _EstrelasLicoes(this.cheias);
  final int cheias;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++)
        Icon(
          i < cheias ? Icons.star : Icons.star_border,
          size: 18,
          color: i < cheias ? const Color(0xFFFBBF24) : const Color(0xFF6B7280),
        ),
    ],
  );
}

class TrilhaLicoes {
  const TrilhaLicoes({
    required this.slug,
    required this.nome,
    required this.tipo,
    required this.total,
    this.publicadas = 0,
    this.etapasProntas = 0,
  });
  final String slug;
  final String nome;
  final String tipo;
  final int total;
  final int publicadas;
  final int etapasProntas;
  bool get ehSumula => tipo == 'sumula';
}

class LicaoCatalogo {
  const LicaoCatalogo({
    required this.chave,
    required this.tipo,
    required this.trilhaSlug,
    required this.trilhaNome,
    required this.titulo,
    required this.subtitulo,
    required this.ordem,
    required this.status,
    required this.etapasProntas,
    this.leiSlug,
    this.artigoNumero,
    this.capitulo,
    this.capituloOrdem,
  });
  final String chave;
  final String tipo;
  final String trilhaSlug;
  final String trilhaNome;
  final String titulo;
  final String subtitulo;
  final int ordem;
  final String status;
  final Set<String> etapasProntas;
  final String? leiSlug;
  final String? artigoNumero;
  final String? capitulo;
  final int? capituloOrdem;

  bool get publicada => status == 'publicada';
  int? get artigoCpPiloto {
    if (leiSlug != 'cp') return null;
    final n = int.tryParse(artigoNumero ?? '');
    return n != null && n >= 1 && n <= 5 ? n : null;
  }

  factory LicaoCatalogo.fromJson(Map<String, dynamic> r) {
    final prontas = <String>{};
    for (final e in _linhas(r['etapas'])) {
      if (e['pronta'] == true) prontas.add(_s(e['chave']));
    }
    return LicaoCatalogo(
      chave: _s(r['chave']),
      tipo: _s(r['tipo']),
      trilhaSlug: _s(r['trilha_slug']),
      trilhaNome: _s(r['trilha_nome']),
      titulo: _s(r['titulo']),
      subtitulo: _s(r['subtitulo']),
      ordem: _i(r['ordem']),
      status: _s(r['status']).isEmpty ? 'estrutura' : _s(r['status']),
      etapasProntas: prontas,
      leiSlug: _s(r['lei_slug']).isEmpty ? null : _s(r['lei_slug']),
      artigoNumero: _s(r['artigo_numero']).isEmpty
          ? null
          : _s(r['artigo_numero']),
      capitulo: _s(r['capitulo']).isEmpty ? null : _s(r['capitulo']),
      capituloOrdem: r['capitulo_ordem'] == null
          ? null
          : _i(r['capitulo_ordem']),
    );
  }
}

/// Capitulo da trilha, regra 576: a trilha grande mostra
/// primeiro os capitulos reais com faixa de artigos, contagem
/// e progresso vindos do resumo do servidor, sem baixar a lei
/// inteira. Tocar no capitulo busca so os artigos dele.
class CapituloTrilhaLicoes {
  const CapituloTrilhaLicoes({
    required this.chave,
    required this.nome,
    required this.total,
    this.ordem,
    this.artigoInicio = '',
    this.artigoFim = '',
    this.etapasFeitas = 0,
    this.concluidas = 0,
    this.favoritos = 0,
    this.continuarChave,
    this.continuarTitulo = '',
    this.ultimoAcesso,
  });
  final String chave;
  final String nome;
  final int? ordem;
  final int total;
  final String artigoInicio;
  final String artigoFim;
  final int etapasFeitas;
  final int concluidas;
  final int favoritos;
  final String? continuarChave;
  final String continuarTitulo;
  final DateTime? ultimoAcesso;

  double get fracao => total == 0 ? 0 : etapasFeitas / (total * 6);
  String get faixaArtigos => artigoInicio.isEmpty
      ? '$total lições'
      : artigoInicio == artigoFim
      ? 'Art. $artigoInicio · $total lições'
      : 'Arts. $artigoInicio a $artigoFim · $total lições';

  factory CapituloTrilhaLicoes.fromJson(Map<String, dynamic> r) =>
      CapituloTrilhaLicoes(
        chave: _s(r['capitulo_chave']),
        nome: _s(r['capitulo']),
        ordem: r['capitulo_ordem'] == null ? null : _i(r['capitulo_ordem']),
        total: _i(r['total']),
        artigoInicio: _s(r['artigo_inicio']),
        artigoFim: _s(r['artigo_fim']),
        etapasFeitas: _i(r['etapas_feitas']),
        concluidas: _i(r['concluidas']),
        favoritos: _i(r['favoritos']),
        continuarChave: _s(r['continuar_chave']).isEmpty
            ? null
            : _s(r['continuar_chave']),
        continuarTitulo: _s(r['continuar_titulo']),
        ultimoAcesso: DateTime.tryParse(_s(r['ultimo_acesso'])),
      );
}

class ProgressoLicao {
  const ProgressoLicao({
    required this.chave,
    this.etapasFeitas = const {},
    this.percentual = 0,
    this.concluida = false,
    this.favorito = false,
    this.aberturas = 0,
    this.ultimoAcesso,
  });
  final String chave;
  final Set<String> etapasFeitas;
  final int percentual;
  final bool concluida;
  final bool favorito;
  final int aberturas;
  final DateTime? ultimoAcesso;

  factory ProgressoLicao.fromJson(Map<String, dynamic> r) => ProgressoLicao(
    chave: _s(r['chave']),
    etapasFeitas: {
      for (final e in (r['etapas_concluidas'] as List? ?? const [])) _s(e),
    }..remove(''),
    percentual: _i(r['percentual']),
    concluida: r['concluida'] == true,
    favorito: r['favorito'] == true,
    aberturas: _i(r['aberturas']),
    ultimoAcesso: DateTime.tryParse(_s(r['ultimo_acesso_em'])),
  );

  Map<String, dynamic> toJson() => {
    'chave': chave,
    'etapas_concluidas': etapasFeitas.toList(),
    'percentual': percentual,
    'concluida': concluida,
    'favorito': favorito,
    'aberturas': aberturas,
    'ultimo_acesso_em': ultimoAcesso?.toIso8601String(),
  };

  ProgressoLicao copyWith({
    Set<String>? etapasFeitas,
    bool? favorito,
    int? aberturas,
    DateTime? ultimoAcesso,
  }) {
    final etapas = etapasFeitas ?? this.etapasFeitas;
    return ProgressoLicao(
      chave: chave,
      etapasFeitas: etapas,
      percentual: (etapas.length * 100 / 6).round(),
      concluida: etapas.length >= 6,
      favorito: favorito ?? this.favorito,
      aberturas: aberturas ?? this.aberturas,
      ultimoAcesso: ultimoAcesso ?? this.ultimoAcesso,
    );
  }
}

/// Sequencia de dias seguidos estudando, hoje ou ontem conta
/// como dia vivo para a sequencia nao zerar de manha.
int sequenciaDiasLicoes(Set<DateTime> dias, DateTime hoje) {
  DateTime soDia(DateTime d) => DateTime(d.year, d.month, d.day);
  final conjunto = dias.map(soDia).toSet();
  var cursor = soDia(hoje);
  if (!conjunto.contains(cursor)) {
    cursor = cursor.subtract(const Duration(days: 1));
    if (!conjunto.contains(cursor)) return 0;
  }
  var total = 0;
  while (conjunto.contains(cursor)) {
    total++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return total;
}

/// Atividade real de um dia na conta, regra 554: etapas e
/// licoes concluidas gravadas em licoes_atividade_diaria.
class AtividadeDiaLicoes {
  const AtividadeDiaLicoes({
    required this.dia,
    this.etapas = 0,
    this.licoesConcluidas = 0,
  });
  final DateTime dia;
  final int etapas;
  final int licoesConcluidas;
  bool get desafioFeito => etapas >= 6;
  int get pontos => etapas * 10 + licoesConcluidas * 50;
}

const mesesLicoes = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];
const semanasLicoes = [
  'segunda-feira',
  'terça-feira',
  'quarta-feira',
  'quinta-feira',
  'sexta-feira',
  'sábado',
  'domingo',
];

/// Categoria do carrossel de decks das Licoes, regras 554 e 566.
/// Sem deck Jurisprudencia: Sumulas ja sao a jurisprudencia.
/// Constituicao e so a de 1988, antigas ficam na lista abaixo.
/// Penais especiais saem de Leis e do Estatuto do Desarmamento
/// para nao contar duas vezes. Categorias reais do banco em
/// 2026-12-23: codigos, estatutos, leis, OAB e constituicao.
const slugsPenaisEspeciaisLicoes = <String>{
  'lei:lei-abuso-autoridade',
  'lei:lei-antiterrorismo',
  'lei:lei-contravencoes',
  'lei:lei-crimes-ambientais',
  'lei:lei-crimes-democraticos',
  'lei:lei-crimes-financeiro',
  'lei:lei-crimes-hediondos',
  'lei:lei-crimes-responsabilidade',
  'lei:lei-crimes-transnacionais',
  'lei:lei-crimes-tributario',
  'lei:lei-drogas',
  'lei:lei-feminicidio',
  'lei:lei-henry-borel',
  'lei:lei-identificacao-criminal',
  'lei:lei-interceptacao-telefonica',
  'lei:lei-lavagem-dinheiro',
  'lei:lei-lep',
  'lei:lei-maria-penha',
  'lei:lei-organizacoes-criminosas',
  'lei:lei-pacote-anticrime',
  'lei:lei-prisao-temporaria',
  'lei:lei-tortura',
  'lei:lrac',
  'lei:estatuto-desarmamento',
};

String categoriaTrilhaLicoes(TrilhaLicoes t) {
  if (t.ehSumula) return 'sumulas';
  if (t.slug == 'lei:cf') return 'constituicao';
  if (slugsPenaisEspeciaisLicoes.contains(t.slug)) {
    return 'penais-especiais';
  }
  final nome = t.nome.toLowerCase();
  if (t.slug.contains('oab') ||
      nome.contains('oab') ||
      t.slug.contains('codigo-etica') ||
      t.slug.contains('provimento-') ||
      t.slug.contains('resolucao-0')) {
    return 'oab';
  }
  if (nome.contains('estatuto') || t.slug.contains('estatuto')) {
    return 'estatutos';
  }
  const codigos = {
    'lei:cp',
    'lei:cpc',
    'lei:cc',
    'lei:clt',
    'lei:cpp',
    'lei:ctn',
    'lei:cdc',
    'lei:ctb',
    'lei:ce',
    'lei:cba',
    'lei:ccom',
    'lei:cpm',
    'lei:cppm',
    'lei:cpi',
    'lei:ca',
    'lei:cbt',
    'lei:cdm',
    'lei:cflorestal',
    'lei:ccaca',
    'lei:cpesca',
    'lei:cdus',
  };
  if (codigos.contains(t.slug) || nome.contains('código')) {
    return 'codigos';
  }
  if (t.slug.startsWith('lei:constituicao-')) return 'leis';
  return 'leis-especiais';
}

class _ServicoLicoes {
  SupabaseClient? get db {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String? get uid => db?.auth.currentUser?.id;

  Future<List<TrilhaLicoes>> trilhas() async {
    final banco = db;
    if (banco == null) return const [];
    final linhas = _linhas(
      await banco
          .rpc('licoes_trilhas_resumo')
          .timeout(const Duration(seconds: 15)),
    );
    return [
      for (final r in linhas)
        TrilhaLicoes(
          slug: _s(r['trilha_slug']),
          nome: _s(r['trilha_nome']),
          tipo: _s(r['tipo']),
          total: _i(r['total']),
          publicadas: _i(r['publicadas']),
          etapasProntas: _i(r['etapas_prontas']),
        ),
    ];
  }

  Future<List<LicaoCatalogo>> itensTrilha(
    String trilhaSlug, {
    String busca = '',
  }) async {
    final banco = db;
    if (banco == null) return const [];
    // Trilha inteira, paginada de 1000 em 1000: o teto antigo
    // de 200 escondia o resto da trilha, a do Codigo Civil tem
    // 2.083 licoes e so as 200 primeiras apareciam. O servidor
    // tambem corta qualquer consulta em 1000 linhas.
    final itens = <LicaoCatalogo>[];
    var inicio = 0;
    while (true) {
      var consulta = banco
          .from('licoes_catalogo')
          .select(
            'chave,tipo,trilha_slug,trilha_nome,lei_slug,artigo_numero,titulo,subtitulo,ordem,status,etapas,capitulo,capitulo_ordem',
          )
          .eq('trilha_slug', trilhaSlug);
      final termo = busca.trim();
      if (termo.isNotEmpty) {
        final seguro = termo.replaceAll(RegExp(r'[%(),*]'), ' ').trim();
        if (seguro.isNotEmpty) {
          consulta = consulta.or(
            'titulo.ilike.%$seguro%,subtitulo.ilike.%$seguro%,artigo_numero.ilike.%$seguro%,capitulo.ilike.%$seguro%',
          );
        }
      }
      final linhas = _linhas(
        await consulta
            .order('ordem')
            .order('chave')
            .range(inicio, inicio + 999)
            .timeout(const Duration(seconds: 15)),
      );
      itens.addAll([for (final r in linhas) LicaoCatalogo.fromJson(r)]);
      if (linhas.length < 1000) break;
      inicio += 1000;
    }
    return itens;
  }

  /// Capitulos da trilha pelo resumo do servidor, regra 576:
  /// uma consulta leve com faixa, contagem e progresso por
  /// capitulo, sem baixar os 2.083 artigos do Codigo Civil.
  Future<List<CapituloTrilhaLicoes>> capitulosTrilha(String trilhaSlug) async {
    final banco = db;
    if (banco == null) return const [];
    final linhas = _linhas(
      await banco
          .rpc('licoes_capitulos_resumo', params: {'p_trilha_slug': trilhaSlug})
          .timeout(const Duration(seconds: 15)),
    );
    return [for (final r in linhas) CapituloTrilhaLicoes.fromJson(r)];
  }

  /// Artigos de um capitulo so, paginado de 200 em 200 ate
  /// acabar o capitulo, nunca a lei inteira.
  Future<List<LicaoCatalogo>> itensCapitulo(
    String trilhaSlug,
    String capituloChave,
  ) async {
    final banco = db;
    if (banco == null) return const [];
    final itens = <LicaoCatalogo>[];
    var deslocamento = 0;
    while (true) {
      final linhas = _linhas(
        await banco
            .rpc(
              'licoes_itens_capitulo',
              params: {
                'p_trilha_slug': trilhaSlug,
                'p_capitulo_chave': capituloChave,
                'p_limite': 200,
                'p_deslocamento': deslocamento,
              },
            )
            .timeout(const Duration(seconds: 15)),
      );
      itens.addAll([for (final r in linhas) LicaoCatalogo.fromJson(r)]);
      if (linhas.length < 200) break;
      deslocamento += 200;
    }
    return ordenarItensTrilhaLicoes(itens);
  }

  /// Uma licao do catalogo pela chave, para o atalho tocavel
  /// de Favoritos, Recentes e Em Alta abrir a licao real.
  Future<LicaoCatalogo?> itemPorChave(String chave) async {
    final banco = db;
    if (banco == null) return null;
    final linhas = _linhas(
      await banco
          .from('licoes_catalogo')
          .select(
            'chave,tipo,trilha_slug,trilha_nome,lei_slug,artigo_numero,titulo,subtitulo,ordem,status,etapas,capitulo,capitulo_ordem',
          )
          .eq('chave', chave)
          .limit(1)
          .timeout(const Duration(seconds: 12)),
    );
    return linhas.isEmpty ? null : LicaoCatalogo.fromJson(linhas.first);
  }

  Future<List<LicaoCatalogo>> buscar(String termo) async {
    final banco = db;
    if (banco == null || termo.trim().isEmpty) return const [];
    // Regra 570: busca por licao, lei, artigo, capitulo e tema.
    // Virgula e parenteses quebram o or do PostgREST, saem fora.
    final t = termo.trim().replaceAll(RegExp(r'[,()%]'), ' ').trim();
    if (t.isEmpty) return const [];
    final numero = int.tryParse(
      t.toLowerCase().replaceAll('artigo', '').replaceAll('art.', '').trim(),
    );
    final linhas = _linhas(
      await banco
          .from('licoes_catalogo')
          .select(
            'chave,tipo,trilha_slug,trilha_nome,lei_slug,artigo_numero,titulo,subtitulo,ordem,status,etapas,capitulo,capitulo_ordem',
          )
          .or(
            'titulo.ilike.%$t%,subtitulo.ilike.%$t%,trilha_nome.ilike.%$t%,capitulo.ilike.%$t%,lei_slug.ilike.%$t%${numero == null ? '' : ',artigo_numero.eq.$numero'}',
          )
          .order('etapas_prontas', ascending: false)
          .limit(40)
          .timeout(const Duration(seconds: 15)),
    );
    return [for (final r in linhas) LicaoCatalogo.fromJson(r)];
  }

  Future<Map<String, ProgressoLicao>> progresso() async {
    final mapa = <String, ProgressoLicao>{};
    final prefs = await SharedPreferences.getInstance();
    try {
      for (final r in _linhas(
        jsonDecode(prefs.getString('licoes_progresso_v1') ?? '[]'),
      )) {
        final p = ProgressoLicao.fromJson(r);
        if (p.chave.isNotEmpty) mapa[p.chave] = p;
      }
    } catch (_) {}
    final banco = db;
    final usuario = uid;
    if (banco != null && usuario != null) {
      try {
        // Colunas nomeadas e paginado: select sem colunas
        // baixava a linha inteira e o teto de 500 apagava
        // progresso antigo da tela.
        final linhas = <Map<String, dynamic>>[];
        var inicio = 0;
        while (true) {
          final lote = _linhas(
            await banco
                .from('licoes_progresso_conta')
                .select(
                  'chave,etapas_concluidas,percentual,concluida,favorito,aberturas,ultimo_acesso_em',
                )
                .eq('user_id', usuario)
                .order('ultimo_acesso_em', ascending: false)
                .order('chave')
                .range(inicio, inicio + 999)
                .timeout(const Duration(seconds: 12)),
          );
          linhas.addAll(lote);
          if (lote.length < 1000) break;
          inicio += 1000;
        }
        for (final r in linhas) {
          final p = ProgressoLicao.fromJson(r);
          if (p.chave.isEmpty) continue;
          final local = mapa[p.chave];
          mapa[p.chave] = local == null
              ? p
              : p.copyWith(
                  etapasFeitas: {...p.etapasFeitas, ...local.etapasFeitas},
                  favorito: p.favorito || local.favorito,
                );
        }
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'licoes_progresso_conta');
      }
    }
    return mapa;
  }

  Future<void> salvarLocal(Map<String, ProgressoLicao> mapa) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'licoes_progresso_v1',
      jsonEncode([for (final p in mapa.values) p.toJson()]),
    );
  }

  Future<void> registrarAbertura(String chave) async {
    final banco = db;
    if (banco == null || uid == null) return;
    try {
      await banco
          .rpc('licoes_registrar_abertura', params: {'p_chave': chave})
          .timeout(const Duration(seconds: 10));
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_registrar_abertura');
    }
  }

  Future<void> registrarEtapa(String chave, String etapa) async {
    final banco = db;
    if (banco == null || uid == null) return;
    try {
      await banco
          .rpc(
            'licoes_registrar_etapa',
            params: {'p_chave': chave, 'p_etapa': etapa},
          )
          .timeout(const Duration(seconds: 10));
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_registrar_etapa');
    }
  }

  Future<void> salvarFavorito(ProgressoLicao p) async {
    final banco = db;
    final usuario = uid;
    if (banco == null || usuario == null) return;
    try {
      await banco.from('licoes_progresso_conta').upsert({
        'user_id': usuario,
        'chave': p.chave,
        'favorito': p.favorito,
        'etapas_concluidas': p.etapasFeitas.toList(),
        'percentual': p.percentual,
        'concluida': p.concluida,
        'ultimo_acesso_em': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,chave');
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_favorito');
    }
  }

  Future<List<AtividadeDiaLicoes>> atividadeDiaria() async {
    final banco = db;
    final usuario = uid;
    if (banco == null || usuario == null) return const [];
    try {
      final linhas = _linhas(
        await banco
            .from('licoes_atividade_diaria')
            .select('dia,etapas,licoes_concluidas')
            .eq('user_id', usuario)
            .order('dia', ascending: false)
            .limit(365)
            .timeout(const Duration(seconds: 10)),
      );
      return [
        for (final r in linhas)
          if (DateTime.tryParse(_s(r['dia'])) != null)
            AtividadeDiaLicoes(
              dia: DateTime.parse(_s(r['dia'])),
              etapas: _i(r['etapas']),
              licoesConcluidas: _i(r['licoes_concluidas']),
            ),
      ];
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_atividade');
      return const [];
    }
  }

  Future<List<({String chave, String titulo, int alunos, int aberturas})>>
  emAlta() async {
    final banco = db;
    if (banco == null || uid == null) return const [];
    try {
      final linhas = _linhas(
        await banco
            .rpc('licoes_em_alta', params: {'p_limite': 25})
            .timeout(const Duration(seconds: 10)),
      );
      return [
        for (final r in linhas)
          (
            chave: _s(r['chave']),
            titulo: _s(r['titulo']),
            alunos: _i(r['alunos']),
            aberturas: _i(r['aberturas']),
          ),
      ];
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_em_alta');
      return const [];
    }
  }
}

final _servico = _ServicoLicoes();

const _principais = <String>[
  'lei:cf',
  'lei:cp',
  'lei:cpc',
  'lei:cc',
  'lei:clt',
  'lei:cpp',
  'lei:ctn',
  'lei:cdc',
];

class TelaLicoesEstrutura extends StatefulWidget {
  const TelaLicoesEstrutura({
    super.key,
    this.trilhasIniciais,
    this.progressoInicial,
    this.atividadeInicial,
    this.hojeInicial,
    this.leiSlugInicial,
    this.artigoInicial,
    this.leiNomeInicial,
    this.materiaInicial,
  });

  /// Injecao para teste e reserva, sem rede.
  final List<TrilhaLicoes>? trilhasIniciais;
  final Map<String, ProgressoLicao>? progressoInicial;
  final List<AtividadeDiaLicoes>? atividadeInicial;
  final DateTime? hojeInicial;
  final String? leiSlugInicial;
  final int? artigoInicial;
  final String? leiNomeInicial;
  final String? materiaInicial;

  @override
  State<TelaLicoesEstrutura> createState() => _TelaLicoesEstruturaState();
}

class _TelaLicoesEstruturaState extends State<TelaLicoesEstrutura> {
  final _buscaCtrl = TextEditingController();
  final _rolagem = ScrollController();
  bool _mostrarTopo = false;
  bool _mostrarTodasLeis = false;
  List<TrilhaLicoes> _trilhas = const [];
  Map<String, ProgressoLicao> _progresso = const {};
  List<LicaoCatalogo> _resultados = const [];
  List<AtividadeDiaLicoes> _atividade = const [];
  Set<DateTime> get _dias => {for (final a in _atividade) a.dia};
  Set<DateTime> get _diasDesafioFeito => {
    for (final a in _atividade)
      if (a.desafioFeito) a.dia,
  };
  DateTime get _hoje => widget.hojeInicial ?? DateTime.now();
  bool _carregando = true;
  bool _erroCatalogo = false;
  bool _buscando = false;
  Timer? _debounce;
  String? _avisoAtlas;

  @override
  void initState() {
    super.initState();
    _trilhas = widget.trilhasIniciais ?? const [];
    _progresso = widget.progressoInicial ?? const {};
    _atividade = widget.atividadeInicial ?? const [];
    _carregando = widget.trilhasIniciais == null;
    if (widget.trilhasIniciais == null) unawaited(_carregar());
    if (widget.leiSlugInicial != null && widget.artigoInicial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_abrirArtigoAtlas());
      });
    }
    _rolagem.addListener(() {
      final mostrar = _rolagem.hasClients && _rolagem.offset > 600;
      if (mostrar != _mostrarTopo && mounted) {
        setState(() => _mostrarTopo = mostrar);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _buscaCtrl.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final resultados = await Future.wait<dynamic>([
        _servico.trilhas(),
        _servico.progresso(),
        _servico.atividadeDiaria(),
      ]);
      if (!mounted) return;
      setState(() {
        _trilhas = resultados[0] as List<TrilhaLicoes>;
        _progresso = resultados[1] as Map<String, ProgressoLicao>;
        _atividade = resultados[2] as List<AtividadeDiaLicoes>;
        _carregando = false;
        _erroCatalogo = _trilhas.isEmpty;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_catalogo');
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erroCatalogo = true;
      });
    }
  }

  void _buscar(String termo) {
    _debounce?.cancel();
    if (termo.trim().isEmpty) {
      setState(() {
        _resultados = const [];
        _buscando = false;
      });
      return;
    }
    setState(() => _buscando = true);
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final achados = await _servico.buscar(termo);
        if (mounted && _buscaCtrl.text == termo) {
          setState(() {
            _resultados = achados;
            _buscando = false;
          });
        }
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'licoes_busca');
        if (mounted && _buscaCtrl.text == termo) {
          setState(() => _buscando = false);
        }
      }
    });
  }

  int _concluidasTrilha(String slug) => _progresso.values
      .where((p) => p.concluida && p.chave.startsWith(_prefixoChave(slug)))
      .length;

  String _prefixoChave(String trilhaSlug) {
    // lei:cp -> lei:cp: ; sumula:STF -> sumula:STF:
    return '$trilhaSlug:';
  }

  List<ProgressoLicao> get _recentes {
    final lista =
        _progresso.values
            .where((p) => p.ultimoAcesso != null || p.aberturas > 0)
            .toList()
          ..sort(
            (a, b) => (b.ultimoAcesso ?? DateTime(2000)).compareTo(
              a.ultimoAcesso ?? DateTime(2000),
            ),
          );
    return lista;
  }

  String _nomeChave(String chave) {
    final partes = chave.split(':');
    if (partes.length >= 3 && partes.first == 'lei') {
      return '${partes[1].toUpperCase()} · Art. ${partes.sublist(2).join(':')}';
    }
    if (partes.length >= 4 && partes.first == 'sumula') {
      return 'Súmula ${partes[3]} ${partes[1]}';
    }
    return chave;
  }

  Future<void> _atualizarProgresso(ProgressoLicao p) async {
    setState(() => _progresso = {..._progresso, p.chave: p});
    await _servico.salvarLocal(_progresso);
  }

  Future<void> _abrirLicao(LicaoCatalogo licao) async {
    final atual = _progresso[licao.chave] ?? ProgressoLicao(chave: licao.chave);
    await _atualizarProgresso(
      atual.copyWith(
        aberturas: atual.aberturas + 1,
        ultimoAcesso: DateTime.now(),
      ),
    );
    unawaited(_servico.registrarAbertura(licao.chave));
    if (!mounted) return;
    final piloto = licao.artigoCpPiloto;
    if (piloto != null) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TelaLicoesCpTrilha(artigoInicial: piloto),
        ),
      );
      if (mounted) unawaited(_carregar());
      return;
    }
    await _folhaEtapas(licao);
  }

  /// Atalho tocavel: favorito, recente e Em Alta abrem a
  /// licao real do catalogo pela chave, sem inventar etapa.
  /// Piloto CP 1 a 5 abre direto mesmo sem rede, porque a
  /// trilha real dele ja esta no aplicativo.
  Future<void> _abrirLicaoPorChave(String chave) async {
    final partes = chave.split(':');
    if (partes.length >= 3 && partes[0] == 'lei' && partes[1] == 'cp') {
      final numero = int.tryParse(partes[2]);
      if (numero != null && numero >= 1 && numero <= 5) {
        await _abrirLicao(
          LicaoCatalogo(
            chave: chave,
            tipo: 'lei',
            trilhaSlug: 'lei:cp',
            trilhaNome: 'Código Penal',
            titulo: 'Art. $numero',
            subtitulo: '',
            ordem: numero,
            status: 'publicada',
            etapasProntas: const {},
            leiSlug: 'cp',
            artigoNumero: '$numero',
          ),
        );
        return;
      }
    }
    try {
      final licao = await _servico.itemPorChave(chave);
      if (!mounted) return;
      if (licao != null) {
        await _abrirLicao(licao);
        return;
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_abrir_chave');
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível abrir esta lição agora.'),
        ),
      );
    }
  }


  /// Atlas, regra 588: Lição abre direto pela chave real da lei
  /// e do artigo. Sem lição exata, mostra 0 e não inventa etapa.
  Future<void> _abrirArtigoAtlas() async {
    final slugBruto = widget.leiSlugInicial!;
    final slug = slugBruto == 'cf88' ? 'cf' : slugBruto;
    final artigo = widget.artigoInicial!;
    final chave = 'lei:$slug:$artigo';
    if (slug == 'cp' && artigo >= 1 && artigo <= 5) {
      await _abrirLicaoPorChave(chave);
      return;
    }
    try {
      final licao = await _servico.itemPorChave(chave);
      if (!mounted) return;
      if (licao != null) {
        await _abrirLicao(licao);
        return;
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'licoes_atlas_artigo');
    }
    if (mounted) {
      setState(() {
        _avisoAtlas =
            '0 lições encontradas para o artigo $artigo de ${widget.leiNomeInicial ?? slugBruto.toUpperCase()}. '
            'Nada de outro artigo entrou aqui.';
      });
    }
  }

  Future<void> _folhaEtapas(LicaoCatalogo licao) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (contextoFolha) => DraggableScrollableSheet(
        initialChildSize: .78,
        minChildSize: .45,
        maxChildSize: .95,
        expand: false,
        builder: (_, rolagem) => StatefulBuilder(
          builder: (contexto, setFolha) {
            final progresso =
                _progresso[licao.chave] ?? ProgressoLicao(chave: licao.chave);
            return Container(
              key: Key('licoes-etapas-${licao.chave}'),
              decoration: const BoxDecoration(
                color: Color(0xFF1F2126),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: ListView(
                controller: rolagem,
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${licao.trilhaNome} · ${licao.titulo}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              licao.subtitulo,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFB8BCC6),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const Key('licoes-fechar-etapas'),
                        tooltip: 'Fechar',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.of(contextoFolha).pop(),
                      ),
                      IconButton(
                        key: Key('licoes-favorito-${licao.chave}'),
                        tooltip: 'Favoritar',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: Icon(
                          progresso.favorito
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                          color: corLicoesClaraEstudos,
                        ),
                        onPressed: () async {
                          final novo = progresso.copyWith(
                            favorito: !progresso.favorito,
                          );
                          await _atualizarProgresso(novo);
                          unawaited(_servico.salvarFavorito(novo));
                          setFolha(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _BarraProgressoLicao(
                    percentual: progresso.percentual,
                    rotulo:
                        '${progresso.etapasFeitas.length} de 6 etapas · ${progresso.percentual}%',
                  ),
                  const SizedBox(height: 16),
                  for (final (chave, rotulo, icone) in etapasLicaoEstudos)
                    _LinhaEtapa(
                      rotulo: rotulo,
                      icone: icone,
                      pronta: licao.etapasProntas.contains(chave),
                      feita: progresso.etapasFeitas.contains(chave),
                      onMarcar:
                          licao.etapasProntas.contains(chave) &&
                              !progresso.etapasFeitas.contains(chave) &&
                              (chave != 'conclusao' ||
                                  progresso.etapasFeitas.length >= 5)
                          ? () async {
                              final novo = progresso.copyWith(
                                etapasFeitas: {
                                  ...progresso.etapasFeitas,
                                  chave,
                                },
                                ultimoAcesso: DateTime.now(),
                              );
                              await _atualizarProgresso(novo);
                              unawaited(
                                _servico.registrarEtapa(licao.chave, chave),
                              );
                              setFolha(() {});
                            }
                          : null,
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    'Etapa aguardando conteúdo entra quando o conteúdo for disparado. Seu progresso já fica salvo na conta.',
                    style: TextStyle(color: Color(0xFFB8BCC6), height: 1.45),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _deckCategoriaLicoes({
    required String chave,
    required String titulo,
    required List<TrilhaLicoes> trilhas,
    required IconData icone,
    required List<Color> cores,
  }) {
    final total = trilhas.fold(0, (soma, t) => soma + t.total);
    final feitas = trilhas.fold(
      0,
      (soma, t) => soma + _concluidasTrilha(t.slug),
    );
    return DeckCategoriaPraticarEstudos(
      key: Key('licoes-deck-$chave'),
      titulo: titulo,
      sub: total == 0
          ? 'Sem lições ainda'
          : '$total lições · ${trilhas.length} leis',
      detalhe: '$feitas concluídas',
      fracao: total == 0 ? 0 : feitas / total,
      cores: cores,
      icone: icone,
      rotuloAcao: 'Escolher lei',
      onTap: () => _escolhaLeiLicoes(titulo.toUpperCase(), chave, trilhas),
    );
  }

  // Tela de escolha da lei, regra 557: categoria no carrossel,
  // lei especifica so aqui com contagem e porcentagem, e a lei
  // escolhida abre as trilhas dela.
  void _escolhaLeiLicoes(
    String titulo,
    String chave,
    List<TrilhaLicoes> trilhas,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaginaAtalhoPraticarEstudos(
          titulo: titulo,
          dicaBusca: 'Buscar lei',
          chaveBusca: Key('licoes-escolha-$chave-busca'),
          builder: (contexto, busca, atualizar) {
            final termo = normalizarTextoBuscaEstudos(busca);
            final visiveis =
                [
                  for (final t in trilhas)
                    if (termo.isEmpty ||
                        normalizarTextoBuscaEstudos(
                          nomeCompletoLeiEstudos(t.slug, t.nome),
                        ).contains(termo))
                      t,
                ]..sort(
                  (a, b) => compararLeisMaisCobradasEstudos(
                    a.slug,
                    a.nome,
                    b.slug,
                    b.nome,
                  ),
                );
            if (visiveis.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: VazioAtalhoPraticarEstudos(
                  texto: 'Sem lições nesta categoria ainda.',
                ),
              );
            }
            return ListView(
              key: Key('licoes-escolha-$chave'),
              padding: EdgeInsets.fromLTRB(
                margemPaginaPraticarEstudos(contexto),
                respiroBlocoPraticarEstudos,
                margemPaginaPraticarEstudos(contexto),
                40,
              ),
              children: [
                for (final trilha in visiveis) ...[
                  _LinhaTrilha(
                    trilha: trilha,
                    concluidas: _concluidasTrilha(trilha.slug),
                    onTap: () => _abrirTrilha(trilha),
                  ),
                  const SizedBox(height: respiroItemPraticarEstudos),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  /// Folha da trilha, regras 568 e 576: primeiro os capitulos
  /// reais em ordem, com nome, faixa de artigos, contagem,
  /// estrelas e progresso, carregados pelo resumo leve do
  /// servidor sem baixar a lei inteira. Tocar no capitulo abre
  /// folha de baixo para cima ate 90% com os artigos dele.
  /// Causa do vazio demorando no Codigo Civil: a folha baixava
  /// as 2.083 licoes em paginas sequenciais antes de mostrar
  /// qualquer coisa e, enquanto carregava, dizia que nao havia
  /// nada neste filtro.
  Future<void> _abrirTrilha(TrilhaLicoes trilha) async {
    List<CapituloTrilhaLicoes> capitulos = const [];
    var estado = 'carregando';
    var filtro = 'todos';
    var busca = '';
    var mostrarTopo = false;
    var iniciou = false;
    final buscaCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (contextoFolha) => DraggableScrollableSheet(
        initialChildSize: .92,
        minChildSize: .5,
        maxChildSize: .98,
        expand: false,
        builder: (_, rolagem) => StatefulBuilder(
          builder: (contexto, setFolha) {
            Future<void> carregar() async {
              setFolha(() => estado = 'carregando');
              try {
                capitulos = await _servico.capitulosTrilha(trilha.slug);
                estado = 'pronto';
              } catch (erro, stack) {
                registrarErroEstudos(erro, stack, 'licoes_capitulos');
                estado = 'erro';
              }
              if (contexto.mounted) setFolha(() {});
            }

            if (!iniciou) {
              iniciou = true;
              unawaited(carregar());
            }
            final termo = busca.trim().toLowerCase();
            final visiveis = capitulos.where((cap) {
              final passaFiltro = switch (filtro) {
                'concluidos' => cap.concluidas > 0,
                'favoritos' => cap.favoritos > 0,
                _ => true,
              };
              if (!passaFiltro) return false;
              if (termo.isEmpty) return true;
              return cap.nome.toLowerCase().contains(termo) ||
                  cap.faixaArtigos.toLowerCase().contains(termo) ||
                  cap.artigoInicio == termo ||
                  cap.artigoFim == termo;
            }).toList();
            // Continuar onde parou: capitulo com abertura mais
            // recente nao concluida, senao o primeiro capitulo.
            CapituloTrilhaLicoes? continuarCap;
            for (final cap in capitulos) {
              if (cap.continuarChave == null) continue;
              if (continuarCap == null ||
                  (cap.ultimoAcesso ?? DateTime(2000)).isAfter(
                    continuarCap.ultimoAcesso ?? DateTime(2000),
                  )) {
                continuarCap = cap;
              }
            }
            final comecou = continuarCap != null;
            continuarCap ??= capitulos.firstOrNull;
            return Container(
              key: Key('licoes-trilha-${trilha.slug}'),
              decoration: const BoxDecoration(
                color: Color(0xFF1F2126),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Stack(
                children: [
                  NotificationListener<ScrollNotification>(
                    onNotification: (notificacao) {
                      final mostrar =
                          notificacao.metrics.pixels >
                          limiteVoltarTopoTrilhaEstudos;
                      if (mostrar != mostrarTopo) {
                        setFolha(() => mostrarTopo = mostrar);
                      }
                      return false;
                    },
                    child: ListView.builder(
                      key: const Key('licoes-capitulos'),
                      controller: rolagem,
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 96),
                      itemCount: visiveis.length + 2,
                      itemBuilder: (_, indiceLista) {
                        if (indiceLista == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Center(
                                  child: Container(
                                    width: 44,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: Colors.white24,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        nomeCompletoLeiEstudos(
                                          trilha.slug,
                                          trilha.nome,
                                        ),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 21,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 56),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                _BarraProgressoLicao(
                                  percentual: trilha.total == 0
                                      ? 0
                                      : (_concluidasTrilha(trilha.slug) *
                                                100 /
                                                trilha.total)
                                            .round(),
                                  rotulo:
                                      '${_concluidasTrilha(trilha.slug)} de ${trilha.total} lições concluídas nesta trilha',
                                ),
                                if (continuarCap != null &&
                                    estado == 'pronto') ...[
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      key: const Key('licoes-trilha-continuar'),
                                      onPressed: () => unawaited(
                                        _abrirCapituloLicoes(
                                          trilha,
                                          continuarCap!,
                                          contextoFolha,
                                        ),
                                      ),
                                      icon: const Icon(Icons.play_arrow),
                                      label: Text(
                                        comecou
                                            ? 'Continuar onde parou · ${continuarCap.continuarTitulo}'
                                            : 'Começar · ${continuarCap.nome}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                TextField(
                                  key: Key(
                                    'licoes-busca-trilha-${trilha.slug}',
                                  ),
                                  controller: buscaCtrl,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    hintText: 'Buscar capítulo ou artigo',
                                    hintStyle: const TextStyle(
                                      color: Color(0xFF8E939F),
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.search,
                                      color: Color(0xFF8E939F),
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFF0A0A0C),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(999),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  onChanged: (v) => setFolha(() => busca = v),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final (valor, rotulo) in const [
                                      ('todos', 'Todos'),
                                      ('concluidos', 'Concluídos'),
                                      ('favoritos', 'Favoritos'),
                                    ])
                                      ChoiceChip(
                                        key: Key('licoes-filtro-$valor'),
                                        label: Text(rotulo),
                                        selected: filtro == valor,
                                        onSelected: (_) =>
                                            setFolha(() => filtro = valor),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                              ],
                            ),
                          );
                        }
                        if (indiceLista == visiveis.length + 1) {
                          if (estado == 'carregando') {
                            return const Padding(
                              padding: EdgeInsets.all(32),
                              child: Column(
                                children: [
                                  CircularProgressIndicator(
                                    color: corLicoesClaraEstudos,
                                  ),
                                  SizedBox(height: 14),
                                  Text(
                                    'Carregando capítulos da lei',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Color(0xFFB8BCC6)),
                                  ),
                                ],
                              ),
                            );
                          }
                          if (estado == 'erro') {
                            return Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                children: [
                                  const Text(
                                    'Não foi possível carregar os capítulos agora.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Color(0xFFB8BCC6)),
                                  ),
                                  const SizedBox(height: 12),
                                  FilledButton(
                                    key: const Key('licoes-capitulos-tentar'),
                                    onPressed: () => unawaited(carregar()),
                                    child: const Text('Tentar de novo'),
                                  ),
                                ],
                              ),
                            );
                          }
                          if (visiveis.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Nada aqui ainda neste filtro.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Color(0xFFB8BCC6)),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        }
                        final cap = visiveis[indiceLista - 1];
                        final indiceReal = capitulos.indexOf(cap);
                        final anterior = indiceReal > 0
                            ? capitulos[indiceReal - 1]
                            : null;
                        final trancado =
                            anterior != null &&
                            cap.fracao == 0 &&
                            anterior.fracao == 0;
                        return _CartaoCapituloTrilhaLicoes(
                          capitulo: cap,
                          indice: indiceReal,
                          trancado: trancado,
                          onTap: () => unawaited(
                            _abrirCapituloLicoes(trilha, cap, contextoFolha),
                          ),
                        );
                      },
                    ),
                  ),
                  Positioned(
                    top: 14,
                    right: 16,
                    child: BotaoFecharVermelhoFlutuanteEstudos(
                      key: const Key('licoes-fechar-trilha'),
                      onPressed: () => Navigator.of(contextoFolha).pop(),
                    ),
                  ),
                  Positioned(
                    right: 16,
                    bottom: 20,
                    child: BotaoVoltarTopoFlutuanteEstudos(
                      key: const Key('licoes-trilha-voltar-topo'),
                      visivel: mostrarTopo,
                      onPressed: () => rolagem.animateTo(
                        0,
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    buscaCtrl.dispose();
  }

  /// Folha dos artigos do capitulo, regra 576: sobe de baixo
  /// para cima ate 90% com fundo ofuscado e botao abaixar no
  /// lado direito, busca dentro do capitulo, cards todos do
  /// mesmo tamanho com titulo completo, ordem do artigo.
  Future<void> _abrirCapituloLicoes(
    TrilhaLicoes trilha,
    CapituloTrilhaLicoes capitulo,
    BuildContext contextoTrilha,
  ) async {
    List<LicaoCatalogo> itens = const [];
    var estado = 'carregando';
    var filtro = 'todos';
    var busca = '';
    var iniciou = false;
    final buscaCtrl = TextEditingController();
    await abrirFolhaAtalhoEstudos(
      context,
      fundo: const Color(0xFF1F2126),
      builder: (contextoFolha) => StatefulBuilder(
        builder: (contexto, setFolha) {
          Future<void> carregar() async {
            setFolha(() => estado = 'carregando');
            try {
              itens = await _servico.itensCapitulo(trilha.slug, capitulo.chave);
              estado = 'pronto';
            } catch (erro, stack) {
              registrarErroEstudos(erro, stack, 'licoes_itens_capitulo');
              estado = 'erro';
            }
            if (contexto.mounted) setFolha(() {});
          }

          if (!iniciou) {
            iniciou = true;
            unawaited(carregar());
          }
          final termo = busca.trim().toLowerCase();
          final visiveis = itens.where((item) {
            final p = _progresso[item.chave];
            final passaFiltro = switch (filtro) {
              'concluidos' => p?.concluida == true,
              'favoritos' => p?.favorito == true,
              _ => true,
            };
            if (!passaFiltro) return false;
            if (termo.isEmpty) return true;
            return item.titulo.toLowerCase().contains(termo) ||
                item.subtitulo.toLowerCase().contains(termo) ||
                (item.artigoNumero ?? '').toLowerCase() == termo ||
                capitulo.nome.toLowerCase().contains(termo);
          }).toList();
          return ListView.builder(
            key: Key('licoes-capitulo-${capitulo.chave}'),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
            itemCount: visiveis.length + 2,
            itemBuilder: (_, indiceLista) {
              if (indiceLista == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FaixaCapituloLicoes(
                      nome: capitulo.nome,
                      fracao: capitulo.fracao,
                      trancado: false,
                      indice: 0,
                    ),
                    Text(
                      capitulo.faixaArtigos,
                      style: const TextStyle(
                        color: Color(0xFFB8BCC6),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('licoes-busca-capitulo'),
                      controller: buscaCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Buscar artigo neste capítulo',
                        hintStyle: const TextStyle(color: Color(0xFF8E939F)),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Color(0xFF8E939F),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF0A0A0C),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (v) => setFolha(() => busca = v),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (valor, rotulo) in const [
                          ('todos', 'Todos'),
                          ('concluidos', 'Concluídos'),
                          ('favoritos', 'Favoritos'),
                        ])
                          ChoiceChip(
                            key: Key('licoes-capitulo-filtro-$valor'),
                            label: Text(rotulo),
                            selected: filtro == valor,
                            onSelected: (_) => setFolha(() => filtro = valor),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                );
              }
              if (indiceLista == visiveis.length + 1) {
                if (estado == 'carregando') {
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Column(
                      children: [
                        CircularProgressIndicator(color: corLicoesClaraEstudos),
                        SizedBox(height: 14),
                        Text(
                          'Carregando artigos do capítulo',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFFB8BCC6)),
                        ),
                      ],
                    ),
                  );
                }
                if (estado == 'erro') {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Text(
                          'Não foi possível carregar os artigos agora.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFFB8BCC6)),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          key: const Key('licoes-capitulo-tentar'),
                          onPressed: () => unawaited(carregar()),
                          child: const Text('Tentar de novo'),
                        ),
                      ],
                    ),
                  );
                }
                if (visiveis.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Nada aqui ainda neste filtro.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFFB8BCC6)),
                    ),
                  );
                }
                return const SizedBox.shrink();
              }
              final item = visiveis[indiceLista - 1];
              return _CartaoArtigoTrilhaLicoes(
                licao: item,
                progresso: _progresso[item.chave],
                esquerda: (indiceLista - 1).isEven,
                trancado: false,
                onTap: () {
                  Navigator.of(contextoFolha).pop();
                  if (contextoTrilha.mounted) {
                    Navigator.of(contextoTrilha).pop();
                  }
                  unawaited(_abrirLicao(item));
                },
              );
            },
          );
        },
      ),
    );
    buscaCtrl.dispose();
  }

  /// Etapas registradas hoje pelo ultimo acesso real da conta.
  int get _etapasHoje {
    final hoje = _hoje;
    final doBanco = _atividade
        .where(
          (a) =>
              a.dia.year == hoje.year &&
              a.dia.month == hoje.month &&
              a.dia.day == hoje.day,
        )
        .fold(0, (soma, a) => soma + a.etapas);
    if (doBanco > 0) return doBanco;
    return _progresso.values
        .where(
          (p) =>
              p.ultimoAcesso != null &&
              p.ultimoAcesso!.year == hoje.year &&
              p.ultimoAcesso!.month == hoje.month &&
              p.ultimoAcesso!.day == hoje.day,
        )
        .fold(0, (soma, p) => soma + p.etapasFeitas.length);
  }

  Future<void> _continuarDesafio() async {
    final pendente = _recentes.where((p) => !p.concluida).firstOrNull;
    if (pendente != null) {
      await _abrirLicaoPorChave(pendente.chave);
      return;
    }
    final cf = _trilhas.where((t) => t.slug == 'lei:cf').firstOrNull;
    if (cf != null) await _abrirTrilha(cf);
  }

  void _abrirTodosDesafios() {
    Navigator.of(context).push(
      RotaPaginaEstudos<void>(
        builder: (_) => _TelaDesafiosLicoes(
          atividade: _atividade,
          hoje: _hoje,
          etapasHoje: _etapasHoje,
          sequencia: sequenciaDiasLicoes(_dias, _hoje),
          onContinuar: () {
            Navigator.of(context).pop();
            unawaited(_continuarDesafio());
          },
        ),
      ),
    );
  }

  /// Conteudo dedicado dos 4 atalhos abaixo da busca em folha
  /// de baixo para cima ate 90%, fundo ofuscado e botao abaixar
  /// a direita, regra 569 de Wesley em 2026-12-23 as 23:30,
  /// emenda a regra 548: Desempenho, Favoritos, Recentes e Em
  /// Alta nunca abrem em 100%. Titulo, busca e rolagem seguem
  /// os mesmos e os dados carregam dentro da folha.
  void _abrirAtalho(String chave) {
    if (chave == 'desempenho') {
      _abrirDesempenho();
      return;
    }
    final (titulo, icone) = switch (chave) {
      'favoritos' => ('Favoritos', Icons.bookmark_border),
      'recentes' => ('Recentes', Icons.history),
      'alta' => ('Em Alta', Icons.local_fire_department_outlined),
      _ => ('Desempenho', Icons.bar_chart_outlined),
    };
    abrirFolhaAtalhoEstudos(
      context,
      builder: (_) => _TelaAtalhoLicoes(
        atalho: chave,
        titulo: titulo,
        icone: icone,
        carregar: () => _dadosAtalho(chave),
      ),
    );
  }

  /// Desempenho das Licoes com graficos, regra 561: mesmo
  /// componente de Questoes e Flashcards, dados reais da conta.
  void _abrirDesempenho() {
    final concluidas = _progresso.values.where((p) => p.concluida).length;
    final emAndamento = _progresso.values
        .where((p) => !p.concluida && p.percentual > 0)
        .length;
    final etapas = _progresso.values.fold(
      0,
      (soma, p) => soma + p.etapasFeitas.length,
    );
    final totalLicoes = _trilhas.fold(0, (soma, t) => soma + t.total);
    final hoje = DateTime(_hoje.year, _hoje.month, _hoje.day);
    final evolucao = List<int>.filled(30, 0);
    var etapasHoje = 0;
    for (final a in _atividade) {
      final dia = DateTime(a.dia.year, a.dia.month, a.dia.day);
      final atras = hoje.difference(dia).inDays;
      if (atras >= 0 && atras < 30) evolucao[29 - atras] += a.etapas;
      if (atras == 0) etapasHoje += a.etapas;
    }
    final barras = [
      for (final t in _trilhas)
        if (t.total > 0)
          BarraDesempenhoEstudos(
            t.nome,
            (_concluidasTrilha(t.slug) / t.total).clamp(0.0, 1.0),
            '${_concluidasTrilha(t.slug)} de ${t.total} lições concluídas',
          ),
    ]..sort((a, b) => b.fracao.compareTo(a.fracao));
    abrirFolhaAtalhoEstudos(
      context,
      builder: (_) => _TelaDesempenhoLicoes(
        pct: totalLicoes == 0 ? 0 : (concluidas * 100 / totalLicoes).round(),
        resumo: concluidas == 0
            ? 'Conclua uma lição para ver seu progresso aqui.'
            : '$concluidas lições concluídas de $totalLicoes no catálogo.',
        metricas: [
          MetricaDesempenhoEstudos(
            'Concluídas',
            '$concluidas',
            Icons.emoji_events_outlined,
          ),
          MetricaDesempenhoEstudos(
            'Etapas feitas',
            '$etapas',
            Icons.check_circle_outline,
          ),
          MetricaDesempenhoEstudos(
            'Sequência',
            '${sequenciaDiasLicoes(_dias, _hoje)} dias',
            Icons.local_fire_department_outlined,
          ),
          MetricaDesempenhoEstudos(
            'Em andamento',
            '$emAndamento',
            Icons.play_circle_outline,
          ),
          MetricaDesempenhoEstudos(
            'Favoritos',
            '${_progresso.values.where((p) => p.favorito).length}',
            Icons.bookmark_border,
          ),
          MetricaDesempenhoEstudos(
            'Hoje',
            '$etapasHoje etapas',
            Icons.calendar_today_outlined,
          ),
        ],
        evolucao: evolucao,
        barras: barras,
        concluidas: concluidas,
        emAndamento: emAndamento,
        etapasHoje: etapasHoje,
      ),
    );
  }

  Future<(String, List<_ItemAtalhoLicoes>, String)> _dadosAtalho(
    String chave,
  ) async {
    switch (chave) {
      case 'favoritos':
        final favoritos = _progresso.values.where((p) => p.favorito).toList();
        return (
          'Lições que você guardou.',
          [
            for (final p in favoritos)
              _ItemAtalhoLicoes(
                titulo: _nomeChave(p.chave),
                subtitulo: '${p.percentual}% feito, toque para abrir',
                icone: Icons.school_outlined,
                onTap: () => _abrirLicaoPorChave(p.chave),
              ),
          ],
          'Nenhuma lição favoritada ainda.',
        );
      case 'recentes':
        return (
          'Continue de onde parou.',
          [
            for (final p in _recentes.take(25))
              _ItemAtalhoLicoes(
                titulo: _nomeChave(p.chave),
                subtitulo: p.concluida
                    ? 'Concluída, toque para abrir'
                    : '${p.percentual}% feito, toque para continuar',
                icone: Icons.play_circle_outline,
                onTap: () => _abrirLicaoPorChave(p.chave),
              ),
          ],
          'Nenhuma lição aberta ainda.',
        );
      case 'alta':
        final alta = await _servico.emAlta();
        return (
          'Lições mais abertas por todos os alunos.',
          [
            for (final item in alta)
              _ItemAtalhoLicoes(
                titulo: '${_nomeChave(item.chave)} · ${item.titulo}',
                subtitulo:
                    '${item.aberturas} aberturas · ${item.alunos} alunos, toque para abrir',
                icone: Icons.trending_up,
                onTap: () => _abrirLicaoPorChave(item.chave),
              ),
          ],
          'Ainda sem aberturas registradas. O ranking nasce dos alunos de verdade.',
        );
      default:
        final concluidas = _progresso.values.where((p) => p.concluida).length;
        final etapas = _progresso.values.fold(
          0,
          (soma, p) => soma + p.etapasFeitas.length,
        );
        final sequencia = sequenciaDiasLicoes(_dias, _hoje);
        return (
          'Seu progresso nas lições, salvo na sua conta.',
          [
            _ItemAtalhoLicoes(
              titulo: '$concluidas lições concluídas',
              subtitulo: '$etapas etapas feitas no total',
              icone: Icons.emoji_events_outlined,
            ),
            _ItemAtalhoLicoes(
              titulo: sequencia == 1
                  ? '1 dia de sequência'
                  : '$sequencia dias de sequência',
              subtitulo: 'Dias seguidos fazendo lição',
              icone: Icons.local_fire_department_outlined,
            ),
            _ItemAtalhoLicoes(
              titulo:
                  '${_progresso.values.where((p) => p.favorito).length} favoritos',
              subtitulo: 'Lições guardadas por você, toque para abrir',
              icone: Icons.bookmark_border,
              onTap: () async => _abrirAtalho('favoritos'),
            ),
          ],
          '',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final codigos =
        _trilhas.where((t) => categoriaTrilhaLicoes(t) == 'codigos').toList()
          ..sort((a, b) {
            final ia = _principais.indexOf(a.slug);
            final ib = _principais.indexOf(b.slug);
            return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
          });
    final estatutos = _trilhas
        .where((t) => categoriaTrilhaLicoes(t) == 'estatutos')
        .toList();
    final sumulas = _trilhas
        .where((t) => categoriaTrilhaLicoes(t) == 'sumulas')
        .toList();
    final constituicao = _trilhas
        .where((t) => categoriaTrilhaLicoes(t) == 'constituicao')
        .toList();
    final penaisEspeciais = _trilhas
        .where((t) => categoriaTrilhaLicoes(t) == 'penais-especiais')
        .toList();
    final leisEspeciais = _trilhas
        .where((t) => categoriaTrilhaLicoes(t) == 'leis-especiais')
        .toList();
    final oab = _trilhas
        .where((t) => categoriaTrilhaLicoes(t) == 'oab')
        .toList();
    // Constituicoes antigas fora da lista principal, regra 580:
    // sem secao propria embaixo, busca do catalogo ainda acha.
    // Leis mais cobradas, regra 571: todas as leis que a
    // pessoa pode fazer, ordem do ranking compartilhado,
    // constituicoes antigas fora da lista, regra 580.
    final maisCobradas =
        _trilhas
            .where((t) => !t.ehSumula && categoriaTrilhaLicoes(t) != 'leis')
            .toList()
          ..sort(
            (a, b) =>
                compararLeisMaisCobradasEstudos(a.slug, a.nome, b.slug, b.nome),
          );
    final maisCobradasVisiveis = _mostrarTodasLeis
        ? maisCobradas
        : maisCobradas.take(15).toList();
    final totalLicoes = _trilhas.fold(0, (soma, t) => soma + t.total);
    final concluidas = _progresso.values.where((p) => p.concluida).length;
    final sequencia = sequenciaDiasLicoes(_dias, _hoje);
    return Scaffold(
      backgroundColor: corFundo,
      floatingActionButton: _mostrarTopo
          ? FloatingActionButton.small(
              key: const Key('licoes-voltar-topo'),
              tooltip: 'Voltar ao topo',
              backgroundColor: corLicoesEstudos,
              foregroundColor: Colors.white,
              onPressed: () => _rolagem.animateTo(
                0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              ),
              child: const Icon(Icons.arrow_upward),
            )
          : null,
      body: ListView(
        controller: _rolagem,
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          PainelAprendaAudioEstudos(
            chave: 'licoes',
            tituloPrimeiraLinha: 'Lições',
            tituloSegundaLinha: 'passo a passo',
            descricao:
                'Todas as leis e súmulas em lições, com seu progresso salvo.',
            imagem: 'assets/images/licoes-painel.webp',
            cor: corLicoesEstudos,
            corClara: corLicoesClaraEstudos,
            buscaPlaceholder: 'Buscar lição, lei ou artigo',
            buscaSubtitulo: 'Busca própria das lições',
            buscaController: _buscaCtrl,
            onBuscaChanged: _buscar,
            acoes: [
              (
                Icons.bar_chart_outlined,
                'Desempenho',
                () => _abrirAtalho('desempenho'),
                false,
              ),
              (
                Icons.bookmark_border,
                'Favoritos',
                () => _abrirAtalho('favoritos'),
                false,
              ),
              (
                Icons.history,
                'Recentes',
                () => _abrirAtalho('recentes'),
                false,
              ),
              (
                Icons.local_fire_department_outlined,
                'Em Alta',
                () => _abrirAtalho('alta'),
                false,
              ),
            ],
          ),
          if (_avisoAtlas != null)
            Padding(
              padding: EdgeInsets.fromLTRB(
                margemPaginaPraticarEstudos(context),
                12,
                margemPaginaPraticarEstudos(context),
                0,
              ),
              child: Container(
                key: const Key('licoes-atlas-vazio'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF2E3036),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  _avisoAtlas!,
                  style: const TextStyle(color: Colors.white, height: 1.4),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              margemPaginaPraticarEstudos(context),
              8,
              margemPaginaPraticarEstudos(context),
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_buscaCtrl.text.trim().isNotEmpty) ...[
                  _TituloSecaoLicoes(
                    _buscando
                        ? 'Buscando...'
                        : 'Resultados da busca (${_resultados.length})',
                  ),
                  if (_buscando)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_resultados.isEmpty)
                    const _TextoVazioLicoes(
                      'Nenhuma lição, lei, artigo ou capítulo com esse nome. Limpe a busca e tente outro termo.',
                    )
                  else
                    for (final item in _resultados) ...[
                      _LinhaLicao(
                        licao: item,
                        progresso: _progresso[item.chave],
                        mostrarTrilha: true,
                        onTap: () => _abrirLicao(item),
                      ),
                      const SizedBox(height: 10),
                    ],
                ] else ...[
                  _BarraProgressoLicao(
                    percentual: totalLicoes == 0
                        ? 0
                        : (concluidas * 100 / totalLicoes).round(),
                    rotulo:
                        '$concluidas de $totalLicoes lições concluídas · sequência de $sequencia ${sequencia == 1 ? 'dia' : 'dias'}',
                  ),
                  const SizedBox(height: respiroBlocoPraticarEstudos),
                  _CartaoDesafioDiarioLicoes(
                    etapasHoje: _etapasHoje,
                    sequencia: sequencia,
                    sequenciaDesafio: calcularSequenciaDesafioEstudos(
                      _diasDesafioFeito,
                      _hoje,
                    ),
                    hoje: _hoje,
                    onContinuar: _continuarDesafio,
                    onVerTodos: _abrirTodosDesafios,
                  ),
                  const SizedBox(height: respiroBlocoPraticarEstudos),
                  if (_carregando)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_erroCatalogo) ...[
                    const _TextoVazioLicoes(
                      'O catálogo de lições não carregou agora.',
                    ),
                    Center(
                      child: FilledButton(
                        onPressed: () {
                          setState(() => _carregando = true);
                          unawaited(_carregar());
                        },
                        child: const Text('Tentar de novo'),
                      ),
                    ),
                  ] else ...[
                    const _TituloSecaoLicoes('Decks por categoria'),
                    SizedBox(
                      height: alturaDeckPraticarEstudos(context),
                      child: ListView(
                        key: const Key('licoes-carrossel-categorias'),
                        scrollDirection: Axis.horizontal,
                        children: [
                          _deckCategoriaLicoes(
                            chave: 'constituicao',
                            titulo: 'Constituição',
                            trilhas: constituicao,
                            icone: Icons.account_balance_outlined,
                            cores: const [Color(0xFF0EA5E9), Color(0xFF0C4A6E)],
                          ),
                          _deckCategoriaLicoes(
                            chave: 'codigos',
                            titulo: 'Códigos',
                            trilhas: codigos,
                            icone: Icons.menu_book_outlined,
                            cores: const [Color(0xFF6366F1), Color(0xFF312E81)],
                          ),
                          _deckCategoriaLicoes(
                            chave: 'estatutos',
                            titulo: 'Estatutos',
                            trilhas: estatutos,
                            icone: Icons.gavel_outlined,
                            cores: const [Color(0xFF059669), Color(0xFF064E3B)],
                          ),
                          _deckCategoriaLicoes(
                            chave: 'sumulas',
                            titulo: 'Súmulas',
                            trilhas: sumulas,
                            icone: Icons.balance_outlined,
                            cores: const [Color(0xFF7C3AED), Color(0xFF4C1D95)],
                          ),
                          _deckCategoriaLicoes(
                            chave: 'penais-especiais',
                            titulo: 'Leis Penais Especiais',
                            trilhas: penaisEspeciais,
                            icone: Icons.gavel_outlined,
                            cores: const [Color(0xFFE11D48), Color(0xFF881337)],
                          ),
                          _deckCategoriaLicoes(
                            chave: 'leis-especiais',
                            titulo: 'Leis Especiais',
                            trilhas: leisEspeciais,
                            icone: Icons.description_outlined,
                            cores: const [Color(0xFFD97706), Color(0xFF78350F)],
                          ),
                          _deckCategoriaLicoes(
                            chave: 'oab',
                            titulo: 'OAB',
                            trilhas: oab,
                            icone: Icons.school_outlined,
                            cores: const [Color(0xFF0891B2), Color(0xFF164E63)],
                          ),
                        ],
                      ),
                    ),
                    const _TituloSecaoLicoes('Leis mais cobradas'),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        criterioLeisMaisCobradasEstudos,
                        maxLines: 1,
                        style: TextStyle(color: corMutedTexto, height: 1.25),
                      ),
                    ),
                    for (final trilha in maisCobradasVisiveis) ...[
                      _LinhaTrilha(
                        trilha: trilha,
                        concluidas: _concluidasTrilha(trilha.slug),
                        posicao: posicaoLeiMaisCobradaEstudos(trilha.slug),
                        compacta: true,
                        onTap: () => _abrirTrilha(trilha),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (maisCobradas.length > 15)
                      OutlinedButton(
                        key: const Key('licoes-leis-mais-cobradas-todas'),
                        onPressed: () => setState(
                          () => _mostrarTodasLeis = !_mostrarTodasLeis,
                        ),
                        child: Text(
                          _mostrarTodasLeis
                              ? 'Mostrar menos'
                              : 'Mostrar todas as ${maisCobradas.length} leis',
                        ),
                      ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Item da tela dedicada de atalho das Licoes.
class _ItemAtalhoLicoes {
  const _ItemAtalhoLicoes({
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    this.onTap,
  });
  final String titulo;
  final String subtitulo;
  final IconData icone;
  final Future<void> Function()? onTap;
}

/// Tela dedicada de cada atalho abaixo da busca das Licoes,
/// ordem de Wesley em 2026-12-23 as 22:15: Desempenho, Favoritos,
/// Recentes e Em Alta abrem tela nova com titulo proprio e
/// voltar padrao, nunca folha. Conteudo so da funcao, busca
/// propria filtrando a lista, vazio honesto, indigo das Licoes
/// e texto sem negrito, regra 542.
class _TelaAtalhoLicoes extends StatefulWidget {
  const _TelaAtalhoLicoes({
    required this.atalho,
    required this.titulo,
    required this.icone,
    required this.carregar,
  });
  final String atalho;
  final String titulo;
  final IconData icone;
  final Future<(String, List<_ItemAtalhoLicoes>, String)> Function() carregar;
  @override
  State<_TelaAtalhoLicoes> createState() => _TelaAtalhoLicoesState();
}

class _TelaAtalhoLicoesState extends State<_TelaAtalhoLicoes> {
  late Future<(String, List<_ItemAtalhoLicoes>, String)> _futuro;
  final _buscaCtrl = TextEditingController();
  String _busca = '';

  @override
  void initState() {
    super.initState();
    _futuro = widget.carregar();
  }

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  String _normalizar(String texto) {
    var saida = texto.toLowerCase();
    const trocas = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'é': 'e',
      'ê': 'e',
      'í': 'i',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ú': 'u',
      'ç': 'c',
    };
    trocas.forEach((de, para) => saida = saida.replaceAll(de, para));
    return saida.trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: Key('tela-atalho-licoes-${widget.atalho}'),
      backgroundColor: corFundo,
      appBar: AppBar(
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(
          key: Key('licoes-atalho-voltar-${widget.atalho}'),
          onPressed: () => Navigator.maybePop(context),
        ),
        backgroundColor: corFundo,
        title: Row(
          children: [
            Icon(widget.icone, color: corLicoesClaraEstudos, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder<(String, List<_ItemAtalhoLicoes>, String)>(
        future: _futuro,
        builder: (context, snap) {
          final dados = snap.data;
          if (dados == null) {
            return const Center(
              child: CircularProgressIndicator(color: corLicoesClaraEstudos),
            );
          }
          final (descricao, itens, vazio) = dados;
          final termo = _normalizar(_busca);
          final visiveis = termo.isEmpty
              ? itens
              : itens
                    .where(
                      (item) =>
                          _normalizar('${item.titulo} ${item.subtitulo}')
                              .contains(termo),
                    )
                    .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            children: [
              Text(
                descricao,
                style: const TextStyle(
                  color: Color(0xFFB8BCC6),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                key: Key('licoes-atalho-busca-${widget.atalho}'),
                controller: _buscaCtrl,
                onChanged: (v) => setState(() => _busca = v),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w400,
                ),
                decoration: InputDecoration(
                  hintText: 'Buscar em ${widget.titulo}',
                  hintStyle: const TextStyle(color: Color(0xFF8E939F)),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Color(0xFF8E939F),
                  ),
                  suffixIcon: _busca.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Limpar busca',
                          onPressed: () {
                            _buscaCtrl.clear();
                            setState(() => _busca = '');
                          },
                          icon: const Icon(Icons.clear, color: Colors.white70),
                        ),
                  filled: true,
                  fillColor: const Color(0xFF0A0A0C),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (itens.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    vazio,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFB8BCC6),
                      fontWeight: FontWeight.w400,
                      height: 1.45,
                    ),
                  ),
                )
              else if (visiveis.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    'Nenhuma lição de ${widget.titulo} com esse nome.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFB8BCC6),
                      fontWeight: FontWeight.w400,
                      height: 1.45,
                    ),
                  ),
                )
              else
                for (var i = 0; i < visiveis.length; i++) ...[
                  Material(
                    color: corSuperficieLista,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      key: Key('licoes-atalho-item-${widget.atalho}-$i'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: visiveis[i].onTap == null
                          ? null
                          : () async {
                              await visiveis[i].onTap!();
                              if (mounted) {
                                setState(() => _futuro = widget.carregar());
                              }
                            },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(
                              visiveis[i].icone,
                              color: corLicoesClaraEstudos,
                              size: 26,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    visiveis[i].titulo,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    visiveis[i].subtitulo,
                                    style: const TextStyle(
                                      color: Color(0xFFB8BCC6),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w400,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (visiveis[i].onTap != null)
                              const Icon(
                                Icons.chevron_right,
                                color: Color(0xFF8E939F),
                                size: 20,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );
        },
      ),
    );
  }
}

/// Fundo brilho indigo transparente igual ao painel das
/// Licoes, regra 554: gradiente indigo translucido com luz
/// no canto, sem caixa cinza chapada.
BoxDecoration fundoBrilhoLicoes({double raio = 20}) => BoxDecoration(
  borderRadius: BorderRadius.circular(raio),
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      corLicoesEstudos.withValues(alpha: .55),
      const Color(0xFF1E1B4B).withValues(alpha: .72),
      corSuperficieLista.withValues(alpha: .82),
    ],
  ),
  border: Border.all(color: corLicoesClaraEstudos.withValues(alpha: .35)),
  boxShadow: [
    BoxShadow(
      color: corLicoesEstudos.withValues(alpha: .35),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ],
);

class _CartaoDesafioDiarioLicoes extends StatelessWidget {
  const _CartaoDesafioDiarioLicoes({
    required this.etapasHoje,
    required this.sequencia,
    required this.sequenciaDesafio,
    required this.hoje,
    required this.onContinuar,
    required this.onVerTodos,
  });
  final int etapasHoje;
  final int sequencia;
  final SequenciaDesafioEstudos sequenciaDesafio;
  final DateTime hoje;
  final VoidCallback onContinuar;
  final VoidCallback onVerTodos;
  static const meta = 6;
  @override
  Widget build(BuildContext context) {
    final feitas = etapasHoje.clamp(0, meta);
    final completo = feitas >= meta;
    if (completo) {
      return CarrosselDesafioDiarioEstudos(
        cor: corLicoesEstudos,
        hoje: hoje,
        alturaBase: 138,
        decorationVizinho: fundoBrilhoLicoes(raio: 20),
        child: Align(
          alignment: Alignment.center,
          child: CardDesafioFeitoCompactoEstudos(
            key: const Key('licoes-desafio-diario'),
            cor: corLicoesEstudos,
            pontos: feitas * 10 + 50,
            onVerTodos: onVerTodos,
            sequencia: sequenciaDesafio,
            chaveVerTodos: const Key('licoes-desafio-ver-todos'),
            decoration: fundoBrilhoLicoes(raio: 16),
          ),
        ),
      );
    }
    return CarrosselDesafioDiarioEstudos(
      cor: corLicoesEstudos,
      hoje: hoje,
      alturaBase: 238,
      decorationVizinho: fundoBrilhoLicoes(raio: 20),
      child: Container(
        key: const Key('licoes-desafio-diario'),
        decoration: fundoBrilhoLicoes(),
        child: LayoutBuilder(
          builder: (context, limites) {
            final compacto = limites.maxWidth < 360;
            return Padding(
              padding: EdgeInsets.all(compacto ? 11 : 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Build 176 erro 2: data com largura fixa e
                  // texto que encolhe, mes e dia da semana por
                  // extenso nunca apertam a coluna da direita.
                  SizedBox(
                    width: compacto ? 56 : 66,
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${hoje.day}',
                            key: const Key('licoes-desafio-data-dia'),
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compacto ? 34 : 38,
                              height: 1,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            mesesLicoes[hoje.month - 1],
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                              color: corLicoesClaraEstudos,
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            semanasLicoes[hoje.weekday - 1],
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                              color: Color(0xFFB8BCC6),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: completo
                                ? const Color(0xFF14532D)
                                : const Color(0xFF7C2D12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              completo ? 'Feito' : 'Pendente',
                              maxLines: 1,
                              softWrap: false,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: compacto ? 9 : 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.flag_outlined,
                              color: corLicoesClaraEstudos,
                              size: 20,
                            ),
                            const SizedBox(width: 7),
                            const Expanded(
                              child: Text(
                                'Desafio diário',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            _EstrelasLicoes(estrelasLicoes(feitas / meta)),
                          ],
                        ),
                        const SizedBox(height: 3),
                        // Meta honesta e curta, feita de meta na
                        // mesma frase: frase longa quebrava em
                        // linha a mais e estourava o card em 6 px.
                        Text(
                          completo
                              ? 'Meta de hoje cumprida. Sequência de $sequencia ${sequencia == 1 ? 'dia' : 'dias'}.'
                              : 'Você fez $feitas de $meta etapas hoje.',
                          style: const TextStyle(
                            color: Color(0xFFD6DAE6),
                            fontSize: 13.5,
                            height: 1.28,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 4),
                        _BarraProgressoLicao(
                          compacta: true,
                          percentual: (feitas * 100 / meta).round(),
                          rotulo: '$feitas de $meta etapas hoje',
                        ),
                        const SizedBox(height: 5),
                        FaixaSequenciaDesafioEstudos(
                          sequencia: sequenciaDesafio,
                        ),
                        const SizedBox(height: 6),
                        // Regra 564: Continuar e Ver todos na mesma
                        // linha, Continuar grande com reflexo e a
                        // maior parte da largura, Ver todos os
                        // desafios compacto so texto ao lado.
                        Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: BotaoDesafioReflexoEstudos(
                                alturaMinima: 44,
                                chaveBotao: const Key(
                                  'licoes-desafio-continuar',
                                ),
                                rotulo: feitas == 0
                                    ? 'Fazer desafio'
                                    : 'Continuar desafio',
                                fundo: corLicoesEstudos,
                                texto: Colors.white,
                                onPressed: onContinuar,
                              ),
                            ),
                            const SizedBox(width: 4),
                            // Ver todos com largura limitada e texto
                            // que encolhe, build 176 erro 2.
                            Expanded(
                              flex: 3,
                              child: Semantics(
                                label: 'Ver todos os desafios',
                                button: true,
                                child: TextButton(
                                  key: const Key('licoes-desafio-ver-todos'),
                                  onPressed: onVerTodos,
                                  style: TextButton.styleFrom(
                                    foregroundColor: corLicoesClaraEstudos,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    minimumSize: const Size(0, 44),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Ver todos',
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Tela dedicada de todos os desafios, regra 554: calendario
/// do mes, feitos e pendentes, pontuacao total e por dia da
/// atividade real da conta. Pontos: 10 por etapa e 50 por
/// licao concluida no dia.
class _TelaDesafiosLicoes extends StatelessWidget {
  const _TelaDesafiosLicoes({
    required this.atividade,
    required this.hoje,
    required this.etapasHoje,
    required this.sequencia,
    required this.onContinuar,
  });
  final List<AtividadeDiaLicoes> atividade;
  final DateTime hoje;
  final int etapasHoje;
  final int sequencia;
  final VoidCallback onContinuar;
  @override
  Widget build(BuildContext context) {
    final ordenada = [...atividade]..sort((a, b) => b.dia.compareTo(a.dia));
    final pontosTotal = ordenada.fold(0, (s, a) => s + a.pontos);
    final feitos = ordenada.where((a) => a.desafioFeito).length;
    final porDia = {
      for (final a in ordenada) DateTime(a.dia.year, a.dia.month, a.dia.day): a,
    };
    final primeiro = DateTime(hoje.year, hoje.month, 1);
    final diasMes = DateTime(hoje.year, hoje.month + 1, 0).day;
    final vazios = primeiro.weekday - 1;
    return Scaffold(
      key: const Key('tela-desafios-licoes'),
      backgroundColor: corFundo,
      appBar: AppBar(
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(
          key: const Key('licoes-desafios-voltar'),
          onPressed: () => Navigator.maybePop(context),
        ),
        backgroundColor: corFundo,
        title: const Text(
          'Todos os desafios',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w400,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Container(
            decoration: fundoBrilhoLicoes(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$pontosTotal pontos',
                  key: const Key('licoes-desafios-pontos'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$feitos desafios feitos · sequência de $sequencia ${sequencia == 1 ? 'dia' : 'dias'} · hoje $etapasHoje de 6 etapas${etapasHoje >= 6 ? ', feito' : ', pendente'}',
                  style: const TextStyle(
                    color: Color(0xFFD6DAE6),
                    height: 1.4,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Pontuação: 10 pontos por etapa e 50 por lição concluída no dia.',
                  style: TextStyle(
                    color: Color(0xFFB8BCC6),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('licoes-desafios-continuar'),
                  style: FilledButton.styleFrom(
                    backgroundColor: corLicoesEstudos,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onContinuar,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Continuar desafio de hoje'),
                ),
              ],
            ),
          ),
          _TituloSecaoLicoes('${mesesLicoes[hoje.month - 1]} de ${hoje.year}'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: vazios + diasMes,
            itemBuilder: (_, i) {
              if (i < vazios) return const SizedBox.shrink();
              final dia = i - vazios + 1;
              final data = DateTime(hoje.year, hoje.month, dia);
              final a = porDia[data];
              final ehHoje = dia == hoje.day;
              final feito = a?.desafioFeito == true;
              return Container(
                key: Key('licoes-desafio-dia-$dia'),
                decoration: BoxDecoration(
                  color: feito
                      ? corLicoesEstudos.withValues(alpha: .65)
                      : corSuperficieLista,
                  borderRadius: BorderRadius.circular(12),
                  border: ehHoje
                      ? Border.all(color: corLicoesClaraEstudos, width: 2)
                      : null,
                ),
                // Celula quadrada do calendario: dia e pontos
                // encolhem juntos em fonte grande, nunca estouram
                // a celula, build 176 erro 4.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dia',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        if (a != null)
                          Text(
                            '${a.pontos} pts',
                            style: const TextStyle(
                              color: Color(0xFFD6DAE6),
                              fontSize: 9,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const _TituloSecaoLicoes('Dias registrados'),
          if (ordenada.isEmpty)
            const _TextoVazioLicoes(
              'Nenhum desafio registrado ainda. Faça as 6 etapas de hoje para pontuar.',
            )
          else
            for (final a in ordenada) ...[
              Material(
                color: corSuperficieLista,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(
                        a.desafioFeito
                            ? Icons.check_circle
                            : Icons.flag_outlined,
                        color: corLicoesClaraEstudos,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${a.dia.day} de ${mesesLicoes[a.dia.month - 1]} de ${a.dia.year}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            Text(
                              '${a.etapas} etapas · ${a.licoesConcluidas} lições concluídas · ${a.desafioFeito ? 'desafio feito' : 'meta não fechada'}',
                              style: const TextStyle(
                                color: Color(0xFFB8BCC6),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${a.pontos} pts',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _TituloSecaoLicoes extends StatelessWidget {
  const _TituloSecaoLicoes(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 22, 2, 12),
    child: Text(
      texto.toUpperCase(),
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        letterSpacing: .6,
      ),
    ),
  );
}

class _TextoVazioLicoes extends StatelessWidget {
  const _TextoVazioLicoes(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(
      texto,
      textAlign: TextAlign.center,
      style: const TextStyle(color: corMutedTexto, height: 1.45),
    ),
  );
}

class _BarraProgressoLicao extends StatelessWidget {
  const _BarraProgressoLicao({
    required this.percentual,
    required this.rotulo,
    this.compacta = false,
  });
  final int percentual;
  final String rotulo;
  final bool compacta;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        rotulo,
        style: TextStyle(
          color: Colors.white,
          fontSize: compacta ? 13 : null,
          fontWeight: FontWeight.w400,
        ),
      ),
      SizedBox(height: compacta ? 5 : 8),
      LinearProgressIndicator(
        value: percentual.clamp(0, 100) / 100,
        minHeight: compacta ? 6 : 8,
        borderRadius: BorderRadius.circular(99),
        backgroundColor: const Color(0xFF34373E),
        color: corLicoesClaraEstudos,
      ),
    ],
  );
}

class _LinhaTrilha extends StatelessWidget {
  const _LinhaTrilha({
    required this.trilha,
    required this.concluidas,
    required this.onTap,
    this.posicao,
    this.compacta = false,
  });
  final TrilhaLicoes trilha;
  final int concluidas;
  final VoidCallback onTap;
  final int? posicao;

  /// Linha menor de altura, regra 580, lista Leis mais cobradas.
  final bool compacta;
  @override
  Widget build(BuildContext context) {
    final percentual = trilha.total == 0
        ? 0
        : (concluidas * 100 / trilha.total).round();
    return Material(
      color: corSuperficieLista,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('licoes-trilha-linha-${trilha.slug}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: compacta
              ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
              : const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    trilha.ehSumula
                        ? Icons.balance_outlined
                        : Icons.menu_book_outlined,
                    size: compacta ? 22 : null,
                    color: corLicoesClaraEstudos,
                  ),
                  const SizedBox(width: 12),
                  if (posicao != null) ...[
                    Text(
                      '$posicao',
                      style: const TextStyle(
                        color: corLicoesClaraEstudos,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      nomeCompletoLeiEstudos(trilha.slug, trilha.nome),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Color(0xFF9E9E9E)),
                ],
              ),
              SizedBox(height: compacta ? 5 : 8),
              _BarraProgressoLicao(
                compacta: compacta,
                percentual: percentual,
                rotulo:
                    '${trilha.total} lições · $concluidas concluídas · $percentual%',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card do capitulo na trilha, regra 576: nome real do
/// capitulo, faixa de artigos do tal ao tal, contagem,
/// estrelas e progresso, tocar abre os artigos do capitulo.
class _CartaoCapituloTrilhaLicoes extends StatelessWidget {
  const _CartaoCapituloTrilhaLicoes({
    required this.capitulo,
    required this.indice,
    required this.trancado,
    required this.onTap,
  });
  final CapituloTrilhaLicoes capitulo;
  final int indice;
  final bool trancado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final percentual = (capitulo.fracao * 100).round();
    final reduzir = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduzir ? 1 : 0, end: 1),
      duration: Duration(milliseconds: reduzir ? 0 : 420),
      curve: Curves.easeOutCubic,
      builder: (_, t, filho) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 14),
          child: filho,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: corSuperficieLista,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            key: Key('licoes-capitulo-cartao-${capitulo.chave}'),
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF4338CA), Color(0xFF312E81)],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: trancado
                            ? const Icon(
                                Icons.lock_outline,
                                color: Colors.white,
                                size: 20,
                              )
                            : Text(
                                '${indice + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              capitulo.nome,
                              softWrap: true,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w400,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              capitulo.faixaArtigos,
                              style: const TextStyle(
                                color: Color(0xFFB8BCC6),
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _EstrelasLicoes(estrelasLicoes(capitulo.fracao)),
                          const SizedBox(height: 2),
                          Text(
                            '$percentual%',
                            style: const TextStyle(
                              color: Color(0xFFB8BCC6),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const Icon(Icons.chevron_right, color: Color(0xFF9E9E9E)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _BarraProgressoLicao(
                    percentual: percentual,
                    compacta: true,
                    rotulo:
                        '${capitulo.concluidas} de ${capitulo.total} concluídas',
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

/// Faixa do capitulo, regra 568: cita o capitulo de forma
/// animada, entrando deslizando com brilho indigo, estrelas e
/// porcentagem do trecho, sem descricao de quantidade.
class _FaixaCapituloLicoes extends StatelessWidget {
  const _FaixaCapituloLicoes({
    required this.nome,
    required this.fracao,
    required this.trancado,
    required this.indice,
  });
  final String nome;
  final double fracao;
  final bool trancado;
  final int indice;
  @override
  Widget build(BuildContext context) {
    final reduzir = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: Key('licoes-faixa-capitulo-$indice'),
      tween: Tween(begin: reduzir ? 1 : 0, end: 1),
      duration: Duration(milliseconds: reduzir ? 0 : 450),
      curve: Curves.easeOutCubic,
      builder: (_, t, filho) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.translate(
          offset: Offset((1 - t) * -24, 0),
          child: filho,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(top: 18, bottom: 12),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4338CA), Color(0xFF312E81)],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(
              trancado ? Icons.lock_outline : Icons.menu_book_outlined,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                nome,
                softWrap: true,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _EstrelasLicoes(estrelasLicoes(fracao)),
                const SizedBox(height: 2),
                Text(
                  '${(fracao * 100).round()}%',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Card do artigo na trilha, regra 568 e 574: todos do mesmo
/// tamanho na mesma tela, altura responsiva que cresce com a
/// fonte ampliada e em tela estreita para o titulo do artigo
/// quebrar de linha completo sem cortar, mesma largura em
/// zigzag esquerda e direita, artigo em destaque, estrelas,
/// porcentagem e progresso, sem texto de quantidade.
class _CartaoArtigoTrilhaLicoes extends StatelessWidget {
  const _CartaoArtigoTrilhaLicoes({
    required this.licao,
    required this.esquerda,
    required this.trancado,
    required this.onTap,
    this.progresso,
  });
  final LicaoCatalogo licao;
  final ProgressoLicao? progresso;
  final bool esquerda;
  final bool trancado;
  final VoidCallback onTap;

  /// Altura unica de todos os cards da tela, regra 574: base
  /// com respiro para titulo em duas linhas, tres em tela
  /// estreita, multiplicada pela escala da fonte.
  static double alturaCard(BuildContext context) {
    final escala = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    final estreita = MediaQuery.sizeOf(context).width < 380;
    return (estreita ? 132.0 : 116.0) * escala;
  }

  @override
  Widget build(BuildContext context) {
    final p = progresso ?? ProgressoLicao(chave: licao.chave);
    final largura = MediaQuery.sizeOf(context).width;
    final larguraCard = (largura - 40) * .84;
    final linhasTitulo = largura < 380 ? 3 : 2;
    return Align(
      alignment: esquerda ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        width: larguraCard,
        height: alturaCard(context),
        margin: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: corSuperficieLista,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: Key('licoes-linha-${licao.chave}'),
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        p.concluida
                            ? Icons.check_circle
                            : trancado
                            ? Icons.lock_outline
                            : Icons.school_outlined,
                        color: corLicoesClaraEstudos,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          licao.titulo,
                          maxLines: 2,
                          softWrap: true,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      _EstrelasLicoes(estrelasLicoes(p.percentual / 100)),
                      if (p.favorito)
                        const Icon(
                          Icons.bookmark,
                          color: corLicoesClaraEstudos,
                          size: 18,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Text(
                      licao.subtitulo,
                      maxLines: linhasTitulo,
                      softWrap: true,
                      style: const TextStyle(
                        color: Color(0xFFB8BCC6),
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ),
                  _BarraProgressoLicao(
                    percentual: p.percentual,
                    rotulo: '${p.percentual}%',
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

class _LinhaLicao extends StatelessWidget {
  const _LinhaLicao({
    required this.licao,
    required this.onTap,
    this.progresso,
    this.mostrarTrilha = false,
  });
  final LicaoCatalogo licao;
  final ProgressoLicao? progresso;
  final bool mostrarTrilha;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = progresso ?? ProgressoLicao(chave: licao.chave);
    return Material(
      color: corSuperficieLista,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('licoes-linha-${licao.chave}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    p.concluida ? Icons.check_circle : Icons.school_outlined,
                    color: corLicoesClaraEstudos,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mostrarTrilha
                              ? '${licao.trilhaNome} · ${licao.titulo}'
                              : licao.titulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          licao.subtitulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFB8BCC6),
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _EstrelasLicoes(estrelasLicoes(p.percentual / 100)),
                  if (p.favorito)
                    const Icon(
                      Icons.bookmark,
                      color: corLicoesClaraEstudos,
                      size: 20,
                    ),
                  const Icon(Icons.chevron_right, color: Color(0xFF9E9E9E)),
                ],
              ),
              const SizedBox(height: 10),
              _BarraProgressoLicao(
                percentual: p.percentual,
                rotulo:
                    '${p.etapasFeitas.length} de 6 etapas · ${p.percentual}%${licao.publicada ? '' : ' · conteúdo em produção'}',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinhaEtapa extends StatelessWidget {
  const _LinhaEtapa({
    required this.rotulo,
    required this.icone,
    required this.pronta,
    required this.feita,
    this.onMarcar,
  });
  final String rotulo;
  final IconData icone;
  final bool pronta;
  final bool feita;
  final VoidCallback? onMarcar;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: corSuperficieLista,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              feita ? Icons.check_circle : icone,
              color: feita ? corLicoesClaraEstudos : corLicoesClaraEstudos,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rotulo,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  Text(
                    feita
                        ? 'Feita'
                        : pronta
                        ? 'Pronta para fazer'
                        : 'Aguardando conteúdo',
                    style: const TextStyle(
                      color: Color(0xFFB8BCC6),
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            if (onMarcar != null)
              FilledButton(
                onPressed: onMarcar,
                child: const Text('Marcar feita'),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Tela de Desempenho das Licoes, regra 561, com busca propria
/// filtrando as barras por trilha.
class _TelaDesempenhoLicoes extends StatefulWidget {
  const _TelaDesempenhoLicoes({
    required this.pct,
    required this.resumo,
    required this.metricas,
    required this.evolucao,
    required this.barras,
    required this.concluidas,
    required this.emAndamento,
    required this.etapasHoje,
  });
  final int pct;
  final String resumo;
  final List<MetricaDesempenhoEstudos> metricas;
  final List<int> evolucao;
  final List<BarraDesempenhoEstudos> barras;
  final int concluidas;
  final int emAndamento;
  final int etapasHoje;
  @override
  State<_TelaDesempenhoLicoes> createState() => _TelaDesempenhoLicoesState();
}

class _TelaDesempenhoLicoesState extends State<_TelaDesempenhoLicoes> {
  final _buscaCtrl = TextEditingController();
  String _busca = '';
  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final termo = _busca.toLowerCase().trim();
    final barras = termo.isEmpty
        ? widget.barras
        : widget.barras
              .where((b) => b.rotulo.toLowerCase().contains(termo))
              .toList();
    return Scaffold(
      key: const Key('tela-atalho-licoes-desempenho'),
      backgroundColor: corFundo,
      appBar: AppBar(
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(
          key: const Key('licoes-atalho-voltar-desempenho'),
          onPressed: () => Navigator.maybePop(context),
        ),
        backgroundColor: corFundo,
        title: const Row(
          children: [
            Icon(
              Icons.bar_chart_outlined,
              color: corLicoesClaraEstudos,
              size: 24,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Desempenho',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          const Text(
            'Seu progresso nas lições, salvo na sua conta.',
            style: TextStyle(
              color: Color(0xFFB8BCC6),
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('licoes-atalho-busca-desempenho'),
            controller: _buscaCtrl,
            onChanged: (v) => setState(() => _busca = v),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w400,
            ),
            decoration: InputDecoration(
              hintText: 'Buscar trilha ou lei',
              hintStyle: const TextStyle(color: Color(0xFF8E939F)),
              prefixIcon: const Icon(Icons.search, color: Color(0xFF8E939F)),
              filled: true,
              fillColor: const Color(0xFF0A0A0C),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          DesempenhoGraficosEstudos(
            cor: corLicoesEstudos,
            pct: widget.pct,
            resumo: widget.resumo,
            metricas: widget.metricas,
            evolucao: widget.evolucao,
            rotuloEvolucao: 'Etapas por dia',
            tituloBarras: 'Por trilha, do maior progresso ao menor',
            barras: barras,
            vazioBarras: widget.barras.isEmpty
                ? 'Nenhuma trilha carregada ainda.'
                : 'Nenhuma trilha encontrada para essa busca.',
            certoRotulo: 'Concluídas',
            certo: widget.concluidas,
            erradoRotulo: 'Em andamento',
            errado: widget.emAndamento,
            metaHojeFeito: widget.etapasHoje,
            metaHojeTotal: 6,
            metaHojeRotulo: 'Desafio de hoje, etapas',
          ),
        ],
      ),
    );
  }
}
