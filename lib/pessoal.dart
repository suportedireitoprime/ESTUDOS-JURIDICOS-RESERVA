import 'meu_espaco.dart';
import 'motion_conta_estudos.dart';
import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'fase2_conta_local.dart';
import 'inicializacao.dart';
import 'tema_estudos.dart';
import 'biblioteca_modelo.dart';
import 'modelos_lei.dart';
import 'splash.dart';
import 'transicoes_pagina.dart';
import 'rolagem_fluida.dart';
import 'artigo_texto_vacatio.dart';
import 'formula_artefato.dart';
import 'formula_cp1a5.dart';
import 'offline_downloads.dart'
    show ServicoDownloadsOfflineVacatio;
import 'constituicoes_antigas.dart';
import 'artigo_lista_animacao_vacatio.dart';
import 'artigo_micro_animacao.dart';
import 'catalogo_rotas.dart';
import 'google_servicos.dart';
import 'google_leitura.dart';
import 'google_lugares.dart';
import 'videoaula_artigo.dart';
import 'busca_buraco_negro.dart';
import 'busca_universal.dart';
import 'conteudo_remoto.dart';
import 'paginacao_postgrest.dart';
import 'deep_links.dart';
import 'compartilhado.dart';
import 'inicio.dart';
import 'pdf_abertura_progressiva.dart';
import 'player_global.dart';
import 'player_notificacao.dart';
import 'numero_artigo_helper.dart';
import 'conta_servicos.dart';
import 'desktop_promo.dart';
import 'desktop_vacatio.dart';
import 'ferramentas_carrossel.dart';
import 'design_vacatio.dart';
import 'login.dart';
import 'onboarding.dart';
import 'player_audio.dart';
import 'notificacoes_central.dart';
import 'r2_compartilhado.dart';
import 'url_estrategia.dart';
import 'rotas_deferred.dart';
import 'filmes_capas.dart';
import 'icones_lei_pilulas.dart';
import 'versao_app.dart';
import 'captura_audio.dart';
import 'voz_vacatio.dart';
import 'main.dart';
import 'rotas_deferred.dart';


/// Subpaginas /pessoal/* restantes, convertidas das paginas reais
/// Avisos, Artigos, Leis, Livros, Filmes, Jurisprudencias e Tematicas,
/// com PessoalListLayout, PageHeader, LeiFavoritaArtigosSheet e
/// OrganizarMinhasLeisSheet. Favoritos, grifos e anotacoes ja vivem em
/// meu_espaco.dart e anotacoes.dart.
///
/// Mesmo Supabase do real: avisos, artigos_favoritos,
/// biblioteca_favoritos, biblioteca_leitura_progresso,
/// tematica_favoritos, tematica_juridica_obras e
/// jurisprudencia_favoritos, sempre da conta logada. O espelho do
/// aparelho entra junto onde o Flutter ja guarda local, biblioteca e
/// tematica, sem duplicar o que ja esta na conta.

const corRosaPessoal = Color(0xFFF43F5E);
const corAmbarPessoal = Color(0xFFF59E0B);
const corVerdePessoal = Color(0xFF10B981);
const corAzulPessoal = Color(0xFF3B82F6);

String rotuloTipoLeiVacatio(String tipo) => switch (tipo) {
      'constituicao' => 'Constituição',
      'codigo' => 'Códigos',
      'estatuto' => 'Estatutos',
      'lei' || 'lei-especial' => 'Leis Especiais',
      'sumula' => 'Súmulas',
      'decreto' => 'Decretos',
      'oab' => 'OAB',
      'previdenciario' => 'Previdenciário',
      _ => tipo,
    };

/// nice() de Livros.tsx: chave vira titulo legivel.
String nomeBonitoLivroVacatio(String chave) => chave
    .replaceAll(RegExp(r'[-_]+'), ' ')
    .replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '')
    .trim();

const _mesesCurtosVacatio = [
  'jan.',
  'fev.',
  'mar.',
  'abr.',
  'mai.',
  'jun.',
  'jul.',
  'ago.',
  'set.',
  'out.',
  'nov.',
  'dez.',
];

/// Data curta pt-BR do real, dia de dois digitos e mes abreviado.
String dataCurtaVacatio(DateTime data) =>
    '${data.day.toString().padLeft(2, '0')} de '
    '${_mesesCurtosVacatio[data.month - 1]}';

String horaCurtaVacatio(DateTime data) =>
    '${data.hour.toString().padLeft(2, '0')}:'
    '${data.minute.toString().padLeft(2, '0')}';

class AvisoVacatio {
  const AvisoVacatio({
    required this.id,
    required this.titulo,
    required this.avisarEm,
    this.mensagem = '',
    this.recorrencia = 'unica',
    this.ativo = true,
  });
  final String id;
  final String titulo;
  final String mensagem;
  final DateTime avisarEm;
  final String recorrencia;
  final bool ativo;

  factory AvisoVacatio.deMapa(Map<String, dynamic> m) => AvisoVacatio(
        id: '${m['id'] ?? ''}',
        titulo: '${m['titulo'] ?? ''}',
        mensagem: '${m['mensagem'] ?? ''}',
        avisarEm: DateTime.tryParse('${m['avisar_em'] ?? ''}')?.toLocal() ??
            DateTime.now(),
        recorrencia: '${m['recorrencia'] ?? 'unica'}',
        ativo: m['ativo'] != false,
      );

  AvisoVacatio copiar({bool? ativo}) => AvisoVacatio(
        id: id,
        titulo: titulo,
        mensagem: mensagem,
        avisarEm: avisarEm,
        recorrencia: recorrencia,
        ativo: ativo ?? this.ativo,
      );
}

class LivroPessoalVacatio {
  const LivroPessoalVacatio({
    required this.chave,
    this.categoria,
    this.titulo,
  });
  final String chave;
  final String? categoria;
  final String? titulo;
  String get nome => (titulo != null && titulo!.isNotEmpty)
      ? titulo!
      : nomeBonitoLivroVacatio(chave);
}

class ProgressoLivroVacatio {
  const ProgressoLivroVacatio({
    required this.chave,
    required this.percentual,
    this.titulo,
  });
  final String chave;
  final double percentual;
  final String? titulo;
}

/// Secoes de Livros.tsx: lendo agora, favoritos e concluidos.
({
  List<(LivroPessoalVacatio, int?)> lendo,
  List<(LivroPessoalVacatio, int?)> favoritos,
  List<(LivroPessoalVacatio, int?)> concluidos
}) secoesLivrosPessoaisVacatio(
  List<LivroPessoalVacatio> favs,
  List<ProgressoLivroVacatio> prog,
) {
  final progPorChave = <String, ProgressoLivroVacatio>{};
  for (final p in prog) {
    progPorChave.putIfAbsent(p.chave, () => p);
  }
  LivroPessoalVacatio livroDe(String chave, String? titulo) {
    for (final f in favs) {
      if (f.chave == chave) return f;
    }
    return LivroPessoalVacatio(chave: chave, titulo: titulo);
  }

  final lendo = <(LivroPessoalVacatio, int?)>[];
  final concluidos = <(LivroPessoalVacatio, int?)>[];
  final vistos = <String>{};
  for (final p in prog) {
    if (!vistos.add(p.chave)) continue;
    final pct = p.percentual.round();
    if (pct >= 95) {
      concluidos.add((livroDe(p.chave, p.titulo), null));
    } else if (pct > 0) {
      lendo.add((livroDe(p.chave, p.titulo), pct));
    }
  }
  final favoritos = <(LivroPessoalVacatio, int?)>[
    for (final f in favs)
      if (!progPorChave.containsKey(f.chave) ||
          progPorChave[f.chave]!.percentual == 0)
        (f, null),
  ];
  return (lendo: lendo, favoritos: favoritos, concluidos: concluidos);
}

class ObraPessoalVacatio {
  const ObraPessoalVacatio({
    required this.id,
    required this.titulo,
    this.poster = '',
    this.categoria = '',
    this.categorias = const [],
    this.tipo = '',
    this.ano = '',
  });
  final String id;
  final String titulo;
  final String poster;
  final String categoria;
  final List<String> categorias;
  final String tipo;
  final String ano;

  factory ObraPessoalVacatio.deMapa(Map<String, dynamic> m) =>
      ObraPessoalVacatio(
        id: '${m['id'] ?? ''}',
        titulo: '${m['titulo'] ?? ''}',
        poster: '${m['poster_url'] ?? ''}',
        categoria: '${m['categoria_juridica'] ?? ''}',
        categorias: m['categorias_juridicas'] is List
            ? (m['categorias_juridicas'] as List).map((e) => '$e').toList()
            : const [],
        tipo: '${m['tipo'] ?? ''}',
        ano: '${m['ano'] ?? ''}',
      );

  String get categoriaPrincipal => categoria.isNotEmpty
      ? categoria
      : (categorias.isNotEmpty ? categorias.first : 'Sem categoria');
}

/// Grupos de Filmes.tsx: Assistir depois com tudo, mais cada categoria.
Map<String, List<ObraPessoalVacatio>> gruposFilmesVacatio(
    List<ObraPessoalVacatio> obras) {
  final grupos = <String, List<ObraPessoalVacatio>>{
    'Assistir depois': [],
  };
  for (final obra in obras) {
    (grupos[obra.categoriaPrincipal] ??= []).add(obra);
    grupos['Assistir depois']!.add(obra);
  }
  if (grupos['Assistir depois']!.isEmpty) grupos.remove('Assistir depois');
  return grupos;
}

class JurisprudenciaFavoritaVacatio {
  const JurisprudenciaFavoritaVacatio({
    required this.id,
    this.titulo = '',
    this.categoria = '',
    this.slug = '',
    this.numeroArtigo = '',
  });
  final String id;
  final String titulo;
  final String categoria;
  final String slug;
  final String numeroArtigo;

  factory JurisprudenciaFavoritaVacatio.deMapa(Map<String, dynamic> m) =>
      JurisprudenciaFavoritaVacatio(
        id: '${m['id'] ?? ''}',
        titulo: '${m['titulo'] ?? ''}',
        categoria: '${m['categoria'] ?? ''}',
        slug: '${m['slug_local'] ?? ''}',
        numeroArtigo: '${m['numero_artigo'] ?? ''}',
      );
}

enum FonteMinhaLeiVacatio { favorito, artigos, recente }

class MinhaLeiVacatio {
  const MinhaLeiVacatio({
    required this.lei,
    required this.fonte,
    required this.artigos,
    required this.ts,
  });
  final Lei lei;
  final FonteMinhaLeiVacatio fonte;
  final int artigos;
  final int ts;
  String get detalhe => artigos > 0
      ? '$artigos artigo${artigos > 1 ? 's' : ''} '
          'salvo${artigos > 1 ? 's' : ''}'
      : fonte == FonteMinhaLeiVacatio.favorito
          ? 'Lei favoritada'
          : descricaoNumeroAnoLei(lei);
}

/// buildMinhasLeis de minhasLeis.ts: favoritadas, leis com artigos
/// favoritados e abertas recentemente, sem duplicar, respeitando
/// excluidas e a ordem personalizada.
List<MinhaLeiVacatio> montarMinhasLeisVacatio({
  required List<({String leiId, int ts})> favoritadas,
  required List<String> tabelasComArtigos,
  required List<({String chave, int ts})> recentes,
  List<String> ordem = const [],
  Set<String> excluidas = const {},
}) {
  final porId = <String, MinhaLeiVacatio>{};
  void juntar(Lei? lei, FonteMinhaLeiVacatio fonte, int ts, {int artigos = 0}) {
    if (lei == null || excluidas.contains(lei.id)) return;
    final anterior = porId[lei.id];
    porId[lei.id] = MinhaLeiVacatio(
      lei: lei,
      fonte: anterior?.fonte == FonteMinhaLeiVacatio.favorito
          ? FonteMinhaLeiVacatio.favorito
          : fonte,
      artigos: (anterior?.artigos ?? 0) + artigos,
      ts: anterior != null && anterior.ts > ts ? anterior.ts : ts,
    );
  }

  for (final f in favoritadas) {
    juntar(leiDoItemContaVacatio(f.leiId), FonteMinhaLeiVacatio.favorito, f.ts);
  }
  final contagem = <String, int>{};
  for (final tabela in tabelasComArtigos) {
    final chave = tabela.trim().toUpperCase();
    if (chave.isEmpty) continue;
    contagem[chave] = (contagem[chave] ?? 0) + 1;
  }
  contagem.forEach((tabela, qtd) => juntar(
      leiDoItemContaVacatio(tabela), FonteMinhaLeiVacatio.artigos, 0,
      artigos: qtd));
  for (final r in recentes) {
    juntar(leiDoItemContaVacatio(r.chave), FonteMinhaLeiVacatio.recente, r.ts);
  }

  final posicao = <String, int>{
    for (var i = 0; i < ordem.length; i++) ordem[i]: i,
  };
  int grau(FonteMinhaLeiVacatio f) => switch (f) {
        FonteMinhaLeiVacatio.favorito => 0,
        FonteMinhaLeiVacatio.artigos => 1,
        FonteMinhaLeiVacatio.recente => 2,
      };
  return porId.values.toList()
    ..sort((a, b) {
      final pa = posicao[a.lei.id];
      final pb = posicao[b.lei.id];
      if (pa != null && pb != null) return pa.compareTo(pb);
      if (pa != null) return -1;
      if (pb != null) return 1;
      final porFonte = grau(a.fonte).compareTo(grau(b.fonte));
      if (porFonte != 0) return porFonte;
      final porArtigos = b.artigos.compareTo(a.artigos);
      if (porArtigos != 0) return porArtigos;
      return b.ts.compareTo(a.ts);
    });
}

abstract class FontePessoalVacatio {
  Future<List<AvisoVacatio>> avisos();
  Future<void> criarAviso({
    required String titulo,
    required String mensagem,
    required DateTime avisarEm,
    required String recorrencia,
  });
  Future<void> alternarAviso(AvisoVacatio aviso);
  Future<void> excluirAviso(AvisoVacatio aviso);
  Future<({List<LivroPessoalVacatio> favs, List<ProgressoLivroVacatio> prog})>
      livros();
  Future<List<ObraPessoalVacatio>> obrasFavoritas();
  Future<List<JurisprudenciaFavoritaVacatio>> jurisprudencias();
  Future<List<MinhaLeiVacatio>> minhasLeis();
  Future<List<ItemContaVacatio>> artigosDaLei(String tabela);
  Future<void> salvarOrdemLeis(List<String> ids);
  Future<void> adicionarLei(String leiId);
  Future<void> removerLei(String leiId);
}

class FontePessoalSupabase implements FontePessoalVacatio {
  SupabaseClient? get _db => clienteContaVacatio();
  String? get _uid => _db?.auth.currentUser?.id;

  @override
  Future<List<AvisoVacatio>> avisos() async {
    final db = _db;
    if (db == null) return const [];
    final dados =
        await db
            .from('avisos')
            .select('id, titulo, mensagem, avisar_em, recorrencia, ativo')
            .order('avisar_em', ascending: true)
            .limit(200);
    return [
      for (final linha in dados as List)
        AvisoVacatio.deMapa(Map<String, dynamic>.from(linha as Map)),
    ];
  }

  @override
  Future<void> criarAviso({
    required String titulo,
    required String mensagem,
    required DateTime avisarEm,
    required String recorrencia,
  }) async {
    final db = _db;
    final uid = _uid;
    if (db == null || uid == null) throw StateError('sem-login');
    await db.from('avisos').insert({
      'user_id': uid,
      'titulo': titulo,
      'mensagem': mensagem.isEmpty ? null : mensagem,
      'avisar_em': avisarEm.toUtc().toIso8601String(),
      'recorrencia': recorrencia,
    });
  }

  @override
  Future<void> alternarAviso(AvisoVacatio aviso) async {
    final db = _db;
    if (db == null) return;
    await db.from('avisos').update({'ativo': !aviso.ativo}).eq('id', aviso.id);
  }

  @override
  Future<void> excluirAviso(AvisoVacatio aviso) async {
    final db = _db;
    if (db == null) return;
    await db.from('avisos').delete().eq('id', aviso.id);
  }

  @override
  Future<({List<LivroPessoalVacatio> favs, List<ProgressoLivroVacatio> prog})>
      livros() async {
    final favs = <LivroPessoalVacatio>[];
    final prog = <ProgressoLivroVacatio>[];
    final db = _db;
    final uid = _uid;
    if (db != null && uid != null) {
      try {
        final dadosFav = await paginarPostgrest(
          (inicio, fim) => db
              .from('biblioteca_favoritos')
              .select('id, livro_key, categoria, created_at')
              .eq('user_id', uid)
              .order('created_at', ascending: false)
              .order('id', ascending: false)
              .range(inicio, fim),
        );
        for (final linha in dadosFav as List) {
          final m = Map<String, dynamic>.from(linha as Map);
          favs.add(LivroPessoalVacatio(
            chave: '${m['livro_key'] ?? ''}',
            categoria: m['categoria']?.toString(),
          ));
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'pessoal'); }
      try {
        // O real pede livro_key e percentual, mas a tabela guarda
        // livro_tabela, livro_id, pagina_atual e total_paginas.
        // Ler a linha inteira e aceitar os dois formatos.
        final dadosProg = await paginarPostgrest(
          (inicio, fim) => db
              .from('biblioteca_leitura_progresso')
              .select('*')
              .eq('user_id', uid)
              .order('updated_at', ascending: false)
              .order('livro_tabela', ascending: true)
              .order('livro_id', ascending: true)
              .range(inicio, fim),
        );
        for (final linha in dadosProg as List) {
          final m = Map<String, dynamic>.from(linha as Map);
          final chave = (m['livro_key'] ??
                  '${m['livro_tabela'] ?? ''}:${m['livro_id'] ?? ''}')
              .toString();
          double percentual;
          if (m['percentual'] is num) {
            percentual = (m['percentual'] as num).toDouble();
          } else {
            final pagina = (m['pagina_atual'] as num?)?.toDouble() ?? 0;
            final total = (m['total_paginas'] as num?)?.toDouble() ?? 0;
            percentual = total > 0 ? pagina / total * 100 : 0;
          }
          prog.add(ProgressoLivroVacatio(
            chave: chave,
            percentual: percentual,
            titulo: m['titulo']?.toString(),
          ));
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'pessoal'); }
    }
    // Espelho do aparelho, favoritos da Biblioteca do Flutter.
    try {
      final locais = await BibliotecaLocal.favoritos();
      final chaves = favs.map((f) => f.chave).toSet();
      for (final livro in locais) {
        if (chaves.add(livro.titulo)) {
          favs.add(LivroPessoalVacatio(
            chave: livro.titulo,
            categoria: livro.colecaoNome,
            titulo: livro.titulo,
          ));
        }
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'pessoal'); }
    return (favs: favs, prog: prog);
  }

  @override
  Future<List<ObraPessoalVacatio>> obrasFavoritas() async {
    final ids = <String>[];
    final db = _db;
    final uid = _uid;
    if (db != null && uid != null) {
      try {
        final dados = await paginarPostgrest(
          (inicio, fim) => db
              .from('tematica_favoritos')
              .select('obra_id, created_at')
              .eq('user_id', uid)
              .order('created_at', ascending: false)
              .order('obra_id', ascending: true)
              .range(inicio, fim),
        );
        for (final linha in dados as List) {
          ids.add('${(linha as Map)['obra_id']}');
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'pessoal'); }
    }
    // Espelho do aparelho, favoritos da Tematica do Flutter.
    final prefs = await SharedPreferences.getInstance();
    for (final id in prefs.getStringList('tematica_favoritos_local_v1') ??
        const <String>[]) {
      if (!ids.contains(id)) ids.add(id);
    }
    if (ids.isEmpty) return const [];

    final porId = <String, ObraPessoalVacatio>{};
    if (db != null) {
      try {
        // Ids em lotes no servidor, sem estourar URL nem
        // cortar favorito alem de 1000 obras.
        final dados = <Map<String, dynamic>>[];
        for (var i = 0; i < ids.length; i += 200) {
          final lote = ids.sublist(
              i, i + 200 > ids.length ? ids.length : i + 200);
          dados.addAll(await paginarPostgrest(
            (inicio, fim) => db
                .from('tematica_juridica_obras')
                .select(
                    'id, titulo, poster_url, categoria_juridica, categorias_juridicas, tipo, ano')
                .inFilter('id', lote)
                .order('id', ascending: true)
                .range(inicio, fim),
          ));
        }
        for (final linha in dados as List) {
          final obra = ObraPessoalVacatio.deMapa(
              Map<String, dynamic>.from(linha as Map));
          porId[obra.id] = obra;
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'pessoal'); }
    }
    if (porId.length < ids.length) {
      try {
        final bruto = prefs.getString('tematica_obras_cache_v3');
        if (bruto != null && bruto.isNotEmpty) {
          for (final linha in jsonDecode(bruto) as List) {
            final obra = ObraPessoalVacatio.deMapa(
                Map<String, dynamic>.from(linha as Map));
            porId.putIfAbsent(obra.id, () => obra);
          }
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'pessoal'); }
    }
    return [
      for (final id in ids)
        if (porId[id] != null) porId[id]!,
    ];
  }

  @override
  Future<List<JurisprudenciaFavoritaVacatio>> jurisprudencias() async {
    final db = _db;
    final uid = _uid;
    if (db == null || uid == null) return const [];
    final dados = await paginarPostgrest(
      (inicio, fim) => db
          .from('jurisprudencia_favoritos')
          .select(
              'id, titulo, categoria, slug_local, numero_artigo, created_at')
          .eq('user_id', uid)
          .order('created_at', ascending: false)
          .order('id', ascending: false)
          .range(inicio, fim),
    );
    return [
      for (final linha in dados as List)
        JurisprudenciaFavoritaVacatio.deMapa(
            Map<String, dynamic>.from(linha as Map)),
    ];
  }

  Future<List<dynamic>> _listaPrefs(String chave) async {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(chave);
    if (bruto == null || bruto.isEmpty) return const [];
    try {
      final dados = jsonDecode(bruto);
      return dados is List ? dados : const [];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<MinhaLeiVacatio>> minhasLeis() async {
    final favoritadas = <({String leiId, int ts})>[
      for (final linha in await _listaPrefs('leis_favoritas_v1'))
        if (linha is Map)
          (
            leiId: '${linha['leiId'] ?? ''}',
            ts: (linha['favoritedAt'] as num?)?.toInt() ?? 0,
          ),
    ];
    final ordem = <String>[
      for (final id in await _listaPrefs('minhas_leis_custom_order_v1')) '$id',
    ];
    final excluidas = <String>{
      for (final id in await _listaPrefs('minhas_leis_excluded_v1')) '$id',
    };
    final fonte = FonteMeuEspacoSupabase();
    final artigos = await fonte.listar(TipoItemMeuEspaco.favorito);
    final recentesConta = await fonte.listar(TipoItemMeuEspaco.recente);
    final recentes = <({String chave, int ts})>[
      for (final item in recentesConta)
        if (item.ehCapa)
          (chave: item.tabela, ts: item.data.millisecondsSinceEpoch),
      for (final linha in await _listaPrefs('leis_recentes_v1'))
        if (linha is Map)
          (
            chave: '${linha['leiId'] ?? linha['tabela_nome'] ?? ''}',
            ts: (linha['openedAt'] as num?)?.toInt() ?? 0,
          ),
    ];
    return montarMinhasLeisVacatio(
      favoritadas: favoritadas,
      tabelasComArtigos: [for (final a in artigos) a.tabela],
      recentes: recentes,
      ordem: ordem,
      excluidas: excluidas,
    );
  }

  @override
  Future<List<ItemContaVacatio>> artigosDaLei(String tabela) async {
    final artigos =
        await FonteMeuEspacoSupabase().listar(TipoItemMeuEspaco.favorito);
    return [
      for (final artigo in artigos)
        if (artigo.tabela.toUpperCase() == tabela.toUpperCase()) artigo,
    ];
  }

  @override
  Future<void> salvarOrdemLeis(List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('minhas_leis_custom_order_v1', jsonEncode(ids));
  }

  @override
  Future<void> adicionarLei(String leiId) async {
    final lei = leiDoItemContaVacatio(leiId);
    if (lei == null) return;
    final prefs = await SharedPreferences.getInstance();
    final excluidas = <String>{
      for (final id in await _listaPrefs('minhas_leis_excluded_v1')) '$id',
    }..remove(lei.id);
    await prefs.setString(
        'minhas_leis_excluded_v1', jsonEncode(excluidas.toList()));
    final favoritadas = <Map<String, dynamic>>[
      for (final linha in await _listaPrefs('leis_favoritas_v1'))
        if (linha is Map && '${linha['leiId']}' != lei.id)
          Map<String, dynamic>.from(linha),
    ];
    favoritadas.insert(0, {
      'tipo': lei.tipo,
      'leiId': lei.id,
      'nome': lei.nome,
      'descricao': lei.descricao,
      'tabela_nome': lei.tabela,
      'favoritedAt': DateTime.now().millisecondsSinceEpoch,
    });
    await prefs.setString('leis_favoritas_v1', jsonEncode(favoritadas));
    final ordem = <String>[
      for (final id in await _listaPrefs('minhas_leis_custom_order_v1')) '$id',
    ];
    if (!ordem.contains(lei.id)) {
      ordem.add(lei.id);
      await salvarOrdemLeis(ordem);
    }
  }

  @override
  Future<void> removerLei(String leiId) async {
    final prefs = await SharedPreferences.getInstance();
    final favoritadas = <Map<String, dynamic>>[
      for (final linha in await _listaPrefs('leis_favoritas_v1'))
        if (linha is Map && '${linha['leiId']}' != leiId)
          Map<String, dynamic>.from(linha),
    ];
    await prefs.setString('leis_favoritas_v1', jsonEncode(favoritadas));
    final excluidas = <String>{
      for (final id in await _listaPrefs('minhas_leis_excluded_v1')) '$id',
      leiId,
    };
    await prefs.setString(
        'minhas_leis_excluded_v1', jsonEncode(excluidas.toList()));
    final ordem = <String>[
      for (final id in await _listaPrefs('minhas_leis_custom_order_v1'))
        if ('$id' != leiId) '$id',
    ];
    await salvarOrdemLeis(ordem);
  }
}

/// PessoalListLayout e PageHeader do real: voltar circular, icone em
/// circulo colorido, titulo centralizado com contagem de itens, coluna
/// de 672 no celular e 1024 no desktop, esqueleto de quatro cartoes.
class LayoutPessoalVacatio extends StatelessWidget {
  const LayoutPessoalVacatio({
    super.key,
    required this.titulo,
    this.contagem,
    this.icone,
    this.corIcone = corPrincipal,
    this.acaoDireita,
    this.fab,
    this.carregando = false,
    this.corpo,
    this.filhos = const [],
  });
  final String titulo;
  final int? contagem;
  final IconData? icone;
  final Color corIcone;
  final Widget? acaoDireita;
  final Widget? fab;
  final bool carregando;
  final Widget? corpo;
  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 24.0 : 16.0;
    return Scaffold(
      floatingActionButton: fab,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Container(
            constraints: const BoxConstraints(
                minHeight: alturaCabecalhoFixoEstudos),
            padding: EdgeInsets.symmetric(horizontal: margem),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: corBorda)),
            ),
            child: Row(children: [
              Expanded(
                child: Row(children: [
                  BotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
                  if (icone != null) ...[
                    const SizedBox(width: 8),
                    SeloContagemMotionEstudos(
                      quantidade: contagem ?? 0,
                      cor: corPrincipal,
                      filho: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: corIcone.withValues(alpha: .15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icone, size: 20, color: corIcone),
                      ),
                    ),
                  ],
                ]),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .4)),
                  if (contagem != null)
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      ContadorRolanteMotionEstudos(
                        valor: contagem!,
                        estilo: const TextStyle(
                            fontSize: 12, color: corMutedTexto),
                      ),
                      Text(' ${contagem == 1 ? 'item' : 'itens'}',
                          style: const TextStyle(
                              fontSize: 12, color: corMutedTexto)),
                    ]),
                ],
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: acaoDireita ?? const SizedBox(width: 48),
                ),
              ),
            ]),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: desktop ? 1024 : 672),
                child: corpo ??
                    ListView(
                      padding: EdgeInsets.fromLTRB(margem, 16, margem, 96),
                      children: carregando
                          ? [
                              _EsqueletoPessoalVacatio(desktop: desktop),
                            ]
                          : [
                              EntradaEscalonadaMotionEstudos(filhos: filhos),
                            ],
                    ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _EsqueletoPessoalVacatio extends StatelessWidget {
  const _EsqueletoPessoalVacatio({required this.desktop});
  final bool desktop;
  @override
  Widget build(BuildContext context) {
    final cartoes = [
      for (var i = 0; i < 4; i++)
        Container(
          height: 80,
          decoration: BoxDecoration(
            color: corMuted.withValues(alpha: .4),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
    ];
    if (!desktop) {
      return Column(children: [
        for (final cartao in cartoes)
          Padding(padding: const EdgeInsets.only(bottom: 12), child: cartao),
      ]);
    }
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 5.5,
      children: cartoes,
    );
  }
}

/// Estado vazio das paginas pessoais: icone grande apagado, frase e dica.
class VazioPessoalVacatio extends StatelessWidget {
  const VazioPessoalVacatio({
    super.key,
    required this.icone,
    required this.texto,
    this.dica,
    this.molduraTracejada = false,
  });
  final IconData icone;
  final String texto;
  final String? dica;
  final bool molduraTracejada;

  @override
  Widget build(BuildContext context) {
    final conteudo = molduraTracejada
        ? Column(children: [
            Text(texto,
                textAlign: TextAlign.center,
                style: const TextStyle(color: corMutedTexto, fontSize: 14)),
            if (dica != null) ...[
              const SizedBox(height: 4),
              Text(dica!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: corMutedTexto)),
            ],
          ])
        : EstadoVazioMotionEstudos(
            titulo: texto,
            mensagem: dica,
            corDestaque: corPrincipal,
            tamanhoIlustracao: 110,
          );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: molduraTracejada ? 0 : 40),
      child: molduraTracejada
          ? Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                border: Border.all(color: corBorda),
                borderRadius: BorderRadius.circular(16),
              ),
              child: conteudo,
            )
          : conteudo,
    );
  }
}

/// Titulo de secao grudado das listas pessoais, caixa alta apagada.
class TituloSecaoPessoalVacatio extends StatelessWidget {
  const TituloSecaoPessoalVacatio(this.texto,
      {super.key, this.icone, this.corIcone});
  final String texto;
  final IconData? icone;
  final Color? corIcone;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        child: Row(children: [
          if (icone != null) ...[
            Icon(icone, size: 14, color: corIcone ?? corMutedTexto),
            const SizedBox(width: 8),
          ],
          Text(texto.toUpperCase(),
              style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .8,
                  color: corMutedTexto)),
        ]),
      );
}

void avisoSnackVacatio(BuildContext context, String texto) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
}

Future<bool> confirmarVacatio(
  BuildContext context, {
  required String titulo,
  String confirmar = 'Excluir',
  String? descricao,
}) async {
  final resposta = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: descricao == null ? null : Text(descricao),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar')),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(backgroundColor: corPrincipal),
          child: Text(confirmar),
        ),
      ],
    ),
  );
  return resposta ?? false;
}

/// /pessoal/artigos, Artigos.tsx: artigos favoritados agrupados por
/// lei, coracao rosa, previa do conteudo, clique abre o artigo.
class TelaMeusArtigosVacatio extends StatefulWidget {
  const TelaMeusArtigosVacatio({super.key, this.fonte, this.iniciais});
  final FonteMeuEspacoVacatio? fonte;
  final List<ItemContaVacatio>? iniciais;
  @override
  State<TelaMeusArtigosVacatio> createState() => _TelaMeusArtigosVacatioState();
}

class _TelaMeusArtigosVacatioState extends State<TelaMeusArtigosVacatio> {
  late final FonteMeuEspacoVacatio _fonte =
      widget.fonte ?? FonteMeuEspacoSupabase();
  List<ItemContaVacatio> _itens = const [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    if (widget.iniciais != null) {
      _itens = widget.iniciais!;
      _carregando = false;
    } else {
      _carregar();
    }
  }

  Future<void> _carregar() async {
    try {
      final lista = await _fonte.listar(TipoItemMeuEspaco.favorito);
      if (mounted) {
        setState(() {
          _itens = lista;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Widget _cartao(ItemContaVacatio item) => Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => abrirItemContaVacatio(context, item),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: corRosaPessoal.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.favorite,
                    size: 20, color: Color(0xFFFB7185)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Art. ${item.numeroArtigo}',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w400)),
                      if (item.preview.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(item.preview,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, color: corMutedTexto)),
                        ),
                    ]),
              ),
              const Icon(Icons.chevron_right, size: 16, color: corMutedTexto),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final grupos = <String, List<ItemContaVacatio>>{};
    for (final item in _itens) {
      (grupos[item.tabela] ??= []).add(item);
    }
    return LayoutPessoalVacatio(
      titulo: 'Meus artigos',
      icone: Icons.favorite,
      corIcone: corRosaPessoal,
      corpo:
          _carregando ? const Center(child: CircularProgressIndicator()) : null,
      filhos: [
        if (_itens.isEmpty)
          const VazioPessoalVacatio(
            icone: Icons.favorite_border,
            texto: 'Você ainda não favoritou nenhum artigo.',
            dica: 'Toque no coração em qualquer artigo para salvá-lo aqui.',
          ),
        for (final entrada in grupos.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
            child: Row(children: [
              Text(
                (leiDoItemContaVacatio(entrada.key)?.sigla ?? entrada.key)
                    .toUpperCase(),
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .8,
                    color: corMutedTexto),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                    color: corMuted, borderRadius: BorderRadius.circular(999)),
                child: Text('${entrada.value.length}',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: corMutedTexto)),
              ),
            ]),
          ),
          if (desktop)
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 6.5,
              children: [for (final item in entrada.value) _cartao(item)],
            )
          else
            for (final item in entrada.value)
              Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _cartao(item)),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// /pessoal/avisos, Avisos.tsx: avisos agendados da conta com ligar e
/// desligar, excluir com confirmacao e folha de novo aviso.
class TelaMeusAvisosVacatio extends StatefulWidget {
  const TelaMeusAvisosVacatio({super.key, this.fonte, this.iniciais});
  final FontePessoalVacatio? fonte;
  final List<AvisoVacatio>? iniciais;
  @override
  State<TelaMeusAvisosVacatio> createState() => _TelaMeusAvisosVacatioState();
}

class _TelaMeusAvisosVacatioState extends State<TelaMeusAvisosVacatio> {
  late final FontePessoalVacatio _fonte =
      widget.fonte ?? FontePessoalSupabase();
  List<AvisoVacatio> _avisos = const [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    if (widget.iniciais != null) {
      _avisos = widget.iniciais!;
      _carregando = false;
    } else {
      _carregar();
    }
  }

  Future<void> _carregar() async {
    try {
      final lista = await _fonte.avisos();
      if (mounted) {
        setState(() {
          _avisos = lista;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _alternar(AvisoVacatio aviso) async {
    setState(() {
      _avisos = [
        for (final a in _avisos)
          a.id == aviso.id ? a.copiar(ativo: !a.ativo) : a,
      ];
    });
    try {
      await _fonte.alternarAviso(aviso);
    } catch (_) {
      if (mounted) _carregar();
    }
  }

  Future<void> _excluir(AvisoVacatio aviso) async {
    final ok = await confirmarVacatio(context, titulo: 'Excluir este aviso?');
    if (!ok || !mounted) return;
    setState(() => _avisos = _avisos.where((a) => a.id != aviso.id).toList());
    try {
      await _fonte.excluirAviso(aviso);
    } catch (_) {
      if (mounted) _carregar();
    }
  }

  Future<void> _novo() async {
    final criado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _FolhaNovoAvisoVacatio(fonte: _fonte),
    );
    if (criado == true && mounted) _carregar();
  }

  Widget _cartao(AvisoVacatio aviso) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: InterruptorMotionEstudos(
                ligado: aviso.ativo,
                aoMudar: (_) => _alternar(aviso),
                corLigado: corPrincipal,
                largura: 48,
                altura: 28,
                rotulo: aviso.ativo ? 'Desligar aviso' : 'Ligar aviso',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(aviso.titulo,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: aviso.ativo ? corTexto : corMutedTexto,
                          decoration:
                              aviso.ativo ? null : TextDecoration.lineThrough,
                        )),
                    if (aviso.mensagem.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(aviso.mensagem,
                            style: const TextStyle(
                                fontSize: 12, color: corMutedTexto)),
                      ),
                    const SizedBox(height: 6),
                    Row(children: [
                      Text(
                          '${dataCurtaVacatio(aviso.avisarEm)} · '
                          '${horaCurtaVacatio(aviso.avisarEm)}',
                          style: const TextStyle(
                              fontSize: 11, color: corMutedTexto)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                            color: corMuted,
                            borderRadius: BorderRadius.circular(4)),
                        child: Text(aviso.recorrencia.toUpperCase(),
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w400,
                                color: corMutedTexto)),
                      ),
                    ]),
                  ]),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline,
                  size: 16, color: corMutedTexto),
              tooltip: 'Excluir',
              onPressed: () => _excluir(aviso),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    return LayoutPessoalVacatio(
      titulo: 'Meus avisos',
      icone: Icons.notifications_active_outlined,
      fab: FloatingActionButton(
        onPressed: _novo,
        backgroundColor: corPrincipal,
        foregroundColor: Colors.white,
        tooltip: 'Novo aviso',
        child: const Icon(Icons.add, size: 24),
      ),
      corpo:
          _carregando ? const Center(child: CircularProgressIndicator()) : null,
      filhos: [
        if (_avisos.isEmpty)
          const VazioPessoalVacatio(
            icone: Icons.notifications_active_outlined,
            texto: 'Nenhum aviso agendado.',
            dica: 'Crie lembretes para provas, tarefas e prazos.',
          )
        else if (desktop)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 5.2,
            children: [for (final aviso in _avisos) _cartao(aviso)],
          )
        else
          for (final aviso in _avisos)
            Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _cartao(aviso)),
      ],
    );
  }
}

class _FolhaNovoAvisoVacatio extends StatefulWidget {
  const _FolhaNovoAvisoVacatio({required this.fonte});
  final FontePessoalVacatio fonte;
  @override
  State<_FolhaNovoAvisoVacatio> createState() => _FolhaNovoAvisoVacatioState();
}

class _FolhaNovoAvisoVacatioState extends State<_FolhaNovoAvisoVacatio> {
  final _titulo = TextEditingController();
  final _mensagem = TextEditingController();
  DateTime? _data;
  TimeOfDay _hora = const TimeOfDay(hour: 9, minute: 0);
  String _recorrencia = 'unica';
  bool _salvando = false;

  static const _recorrencias = [
    ('unica', 'Única'),
    ('diaria', 'Diária'),
    ('semanal', 'Semanal'),
    ('mensal', 'Mensal'),
  ];

  @override
  void dispose() {
    _titulo.dispose();
    _mensagem.dispose();
    super.dispose();
  }

  Future<void> _criar() async {
    if (_titulo.text.trim().isEmpty || _data == null) {
      avisoSnackVacatio(context, 'Preencha título e data');
      return;
    }
    setState(() => _salvando = true);
    try {
      await widget.fonte.criarAviso(
        titulo: _titulo.text.trim(),
        mensagem: _mensagem.text.trim(),
        avisarEm: DateTime(
            _data!.year, _data!.month, _data!.day, _hora.hour, _hora.minute),
        recorrencia: _recorrencia,
      );
      if (!mounted) return;
      avisoSnackVacatio(context, 'Aviso criado');
      Navigator.pop(context, true);
    } on StateError {
      if (mounted) avisoSnackVacatio(context, 'Faça login');
    } catch (e) {
      if (mounted) avisoSnackVacatio(context, '$e');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final margemInferior = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + margemInferior),
      child: SingleChildScrollView(
        child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Novo aviso',
              style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          CampoContornoMotionEstudos(
            rotulo: 'Título',
            controlador: _titulo,
            corDestaque: corPrincipal,
            prefixo: const Icon(Icons.notifications_active_outlined),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _mensagem,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(hintText: 'Mensagem (opcional)'),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.calendar_month_outlined, size: 18),
                label: Text(_data == null
                    ? 'Data'
                    : '${_data!.day.toString().padLeft(2, '0')}/'
                        '${_data!.month.toString().padLeft(2, '0')}/'
                        '${_data!.year}'),
                onPressed: () async {
                  final escolhida = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate:
                        DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                  );
                  if (escolhida != null) {
                    setState(() => _data = escolhida);
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.schedule_outlined, size: 18),
                label: Text(_hora.format(context)),
                onPressed: () async {
                  final escolhida = await showTimePicker(
                      context: context, initialTime: _hora);
                  if (escolhida != null) {
                    setState(() => _hora = escolhida);
                  }
                },
              ),
            ),
          ]),
          const SizedBox(height: 12),
          EscolhaUnicaMotionEstudos<String>(
            opcoes: [
              for (final (id, rotulo) in _recorrencias)
                OpcaoEscolhaMotion<String>(valor: id, rotulo: rotulo),
            ],
            valor: _recorrencia,
            aoMudar: (id) => setState(() => _recorrencia = id),
            alturaLinha: 44,
            cor: corPrincipal,
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.pop(context, false),
                style: FilledButton.styleFrom(
                    backgroundColor: corMuted, foregroundColor: corTexto),
                child: const Text('Cancelar'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: LayoutBuilder(
                builder: (context, limites) => BotaoEstadoMotionEstudos(
                  fase: _salvando
                      ? FaseBotaoMotion.carregando
                      : FaseBotaoMotion.pronto,
                  rotulo: 'Criar',
                  aoTocar: _salvando ? null : _criar,
                  largura: limites.maxWidth,
                  altura: 48,
                  cor: corPrincipal,
                ),
              ),
            ),
          ]),
        ],
        ),
      ),
    );
  }
}

/// /pessoal/leis, Leis.tsx: minhas leis agrupadas por tipo, botao
/// Organizar, folha de artigos favoritados da lei e folha organizar.
class TelaMinhasLeisVacatio extends StatefulWidget {
  const TelaMinhasLeisVacatio({super.key, this.fonte, this.iniciais});
  final FontePessoalVacatio? fonte;
  final List<MinhaLeiVacatio>? iniciais;
  @override
  State<TelaMinhasLeisVacatio> createState() => _TelaMinhasLeisVacatioState();
}

class _TelaMinhasLeisVacatioState extends State<TelaMinhasLeisVacatio> {
  late final FontePessoalVacatio _fonte =
      widget.fonte ?? FontePessoalSupabase();
  List<MinhaLeiVacatio> _leis = const [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    if (widget.iniciais != null) {
      _leis = widget.iniciais!;
      _carregando = false;
    } else {
      _carregar();
    }
  }

  Future<void> _carregar() async {
    try {
      final lista = await _fonte.minhasLeis();
      if (mounted) {
        setState(() {
          _leis = lista;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  void _abrirLei(MinhaLeiVacatio minha) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corFundo,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _FolhaArtigosLeiVacatio(minha: minha, fonte: _fonte),
    );
  }

  Future<void> _organizar() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2E3036),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _FolhaOrganizarLeisVacatio(leis: _leis, fonte: _fonte),
    );
    if (mounted && widget.iniciais == null) _carregar();
  }

  @override
  Widget build(BuildContext context) {
    final grupos = <String, List<MinhaLeiVacatio>>{};
    for (final minha in _leis) {
      (grupos[minha.lei.tipo] ??= []).add(minha);
    }
    return LayoutPessoalVacatio(
      titulo: 'Minhas leis',
      contagem: _carregando ? null : _leis.length,
      carregando: _carregando,
      acaoDireita: ToqueMolaMotionEstudos(
        aoTocar: _organizar,
        rotulo: 'Organizar',
        filho: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: .1)),
          ),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.tune, size: 14, color: corPrincipal),
            SizedBox(width: 6),
            Text('Organizar',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400)),
          ]),
        ),
      ),
      filhos: [
        if (_leis.isEmpty)
          const VazioPessoalVacatio(
            icone: Icons.favorite_border,
            texto: 'Você ainda não salvou nenhuma lei.',
            dica: 'Toque no coração em qualquer lei para salvá-la aqui.',
          ),
        for (final entrada in grupos.entries) ...[
          TituloSecaoPessoalVacatio('${rotuloTipoLeiVacatio(entrada.key)} · '
              '${entrada.value.length}'),
          for (var i = 0; i < entrada.value.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: corBorda),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _abrirLei(entrada.value[i]),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 64),
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: entrada.value[i].lei.cor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          entrada.value[i].lei.sigla.isNotEmpty
                              ? entrada.value[i].lei.sigla
                              : entrada.value[i].lei.nome
                                  .substring(0, 3)
                                  .toUpperCase(),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              height: 1,
                              color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(entrada.value[i].lei.nome,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w400)),
                              const SizedBox(height: 2),
                              Text(entrada.value[i].detalhe,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12, color: corMutedTexto)),
                            ]),
                      ),
                      const Icon(Icons.chevron_right,
                          size: 16, color: corMutedTexto),
                    ]),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

/// LeiFavoritaArtigosSheet do real: artigos favoritados da lei, abrir
/// lei completa e clique no artigo.
class _FolhaArtigosLeiVacatio extends StatefulWidget {
  const _FolhaArtigosLeiVacatio({required this.minha, required this.fonte});
  final MinhaLeiVacatio minha;
  final FontePessoalVacatio fonte;
  @override
  State<_FolhaArtigosLeiVacatio> createState() =>
      _FolhaArtigosLeiVacatioState();
}

class _FolhaArtigosLeiVacatioState extends State<_FolhaArtigosLeiVacatio> {
  List<ItemContaVacatio> _artigos = const [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    widget.fonte.artigosDaLei(widget.minha.lei.tabela).then((lista) {
      if (mounted) {
        setState(() {
          _artigos = lista;
          _carregando = false;
        });
      }
    }).catchError((_) {
      if (mounted) setState(() => _carregando = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final lei = widget.minha.lei;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .9,
      child: Column(children: [
        Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.only(top: 12, bottom: 4),
          decoration: BoxDecoration(
              color: corMutedTexto.withValues(alpha: .3),
              borderRadius: BorderRadius.circular(999)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ARTIGOS FAVORITADOS',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 2.8,
                            color: Colors.white.withValues(alpha: .5))),
                    const SizedBox(height: 4),
                    Text(lei.nome.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .4)),
                    if (lei.descricao.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(descricaoNumeroAnoLei(lei),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: corMutedTexto)),
                      ),
                  ]),
            ),
            const SizedBox(width: 12),
            InkWell(
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => TelaLeiAberta(lei: lei)));
              },
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withValues(alpha: .1)),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.north_east, size: 14, color: Colors.white70),
                  SizedBox(width: 6),
                  Text('Abrir lei completa',
                      style:
                          TextStyle(fontSize: 11, fontWeight: FontWeight.w400)),
                ]),
              ),
            ),
          ]),
        ),
        const Divider(height: 1, color: corBorda),
        Expanded(
          child: _carregando
              ? const Center(child: CircularProgressIndicator())
              : _artigos.isEmpty
                  ? const VazioPessoalVacatio(
                      icone: Icons.favorite_border,
                      texto: 'Você ainda não favoritou artigos desta lei.',
                      dica: 'Abra a lei e toque no coração dentro do artigo.',
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        for (final artigo in _artigos)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              margin: EdgeInsets.zero,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  Navigator.pop(context);
                                  abrirItemContaVacatio(context, artigo);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: corRosaPessoal.withValues(
                                            alpha: .15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.favorite,
                                          size: 20, color: Color(0xFFFB7185)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text('Art. ${artigo.numeroArtigo}',
                                                style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight:
                                                        FontWeight.w400)),
                                            if (artigo.preview.isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                    top: 2),
                                                child: Text(artigo.preview,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                        fontSize: 12,
                                                        color: corMutedTexto)),
                                              ),
                                          ]),
                                    ),
                                    const Icon(Icons.chevron_right,
                                        size: 16, color: corMutedTexto),
                                  ]),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
        ),
      ]),
    );
  }
}

/// OrganizarMinhasLeisSheet do real: aba Ordem com subir, descer e
/// remover, aba Acrescentar com busca, filtro por tipo e catalogo.
class _FolhaOrganizarLeisVacatio extends StatefulWidget {
  const _FolhaOrganizarLeisVacatio({required this.leis, required this.fonte});
  final List<MinhaLeiVacatio> leis;
  final FontePessoalVacatio fonte;
  @override
  State<_FolhaOrganizarLeisVacatio> createState() =>
      _FolhaOrganizarLeisVacatioState();
}

class _FolhaOrganizarLeisVacatioState
    extends State<_FolhaOrganizarLeisVacatio> {
  bool _abaAdicionar = false;
  String _busca = '';
  String _tipo = 'todos';
  late List<MinhaLeiVacatio> _atuais = [...widget.leis];

  static const _filtros = [
    ('todos', 'Todas'),
    ('constituicao', 'Constituição'),
    ('codigo', 'Códigos'),
    ('estatuto', 'Estatutos'),
    ('lei', 'Leis Especiais'),
  ];

  Set<String> get _adicionadas => {for (final m in _atuais) m.lei.id};

  Future<void> _mover(int indice, int direcao) async {
    final destino = indice + direcao;
    if (destino < 0 || destino >= _atuais.length) return;
    setState(() {
      final item = _atuais.removeAt(indice);
      _atuais.insert(destino, item);
    });
    await widget.fonte.salvarOrdemLeis([for (final m in _atuais) m.lei.id]);
  }

  Future<void> _remover(MinhaLeiVacatio minha) async {
    setState(() =>
        _atuais = _atuais.where((m) => m.lei.id != minha.lei.id).toList());
    await widget.fonte.removerLei(minha.lei.id);
  }

  Future<void> _alternarCatalogo(Lei lei) async {
    if (_adicionadas.contains(lei.id)) {
      await _remover(_atuais.firstWhere((m) => m.lei.id == lei.id));
    } else {
      setState(() => _atuais = [
            ..._atuais,
            MinhaLeiVacatio(
                lei: lei,
                fonte: FonteMinhaLeiVacatio.favorito,
                artigos: 0,
                ts: DateTime.now().millisecondsSinceEpoch),
          ]);
      await widget.fonte.adicionarLei(lei.id);
    }
  }

  List<Lei> get _catalogoFiltrado {
    final termo = normalizarBuscaLei(_busca);
    return catalogoInicial.where((lei) {
      if (_tipo == 'lei') {
        if (['constituicao', 'codigo', 'estatuto'].contains(lei.tipo)) {
          return false;
        }
      } else if (_tipo != 'todos' && lei.tipo != _tipo) {
        return false;
      }
      if (termo.isEmpty) return true;
      return normalizarBuscaLei('${lei.nome} ${lei.sigla} ${lei.descricao} '
              '${lei.tags.join(' ')}')
          .contains(termo);
    }).toList();
  }

  Widget _seloLei(Lei lei) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
            color: lei.cor, borderRadius: BorderRadius.circular(12)),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          lei.sigla.isNotEmpty
              ? lei.sigla
              : lei.nome.substring(0, 3).toUpperCase(),
          textAlign: TextAlign.center,
          maxLines: 2,
          style: const TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 12,
              fontWeight: FontWeight.w400,
              height: 1,
              color: Colors.white),
        ),
      );

  Widget _botaoMini(IconData icone, VoidCallback? aoTocar,
          {Color? cor, String? rotulo}) =>
      IconButton(
        icon: Icon(icone, size: 16, color: cor ?? Colors.white),
        tooltip: rotulo,
        onPressed: aoTocar,
        style: IconButton.styleFrom(
          backgroundColor: Colors.white.withValues(alpha: .06),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          minimumSize: const Size(32, 32),
          padding: EdgeInsets.zero,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .9,
      child: Column(children: [
        Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.only(top: 12, bottom: 4),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .2),
              borderRadius: BorderRadius.circular(999)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(children: [
            const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Organizar Minhas Leis',
                        style: TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                    SizedBox(height: 2),
                    Text('Reordene suas leis ou acrescente novas à sua lista',
                        style: TextStyle(fontSize: 12, color: corMutedTexto)),
                  ]),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 16),
              tooltip: 'Fechar',
              onPressed: () => Navigator.pop(context),
              style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: .06)),
            ),
          ]),
        ),
        const Divider(height: 1, color: corBorda),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: .05)),
            ),
            child: Row(children: [
              for (final (adicionar, rotulo, icone) in [
                (false, 'Ordem (${_atuais.length})', Icons.swap_vert),
                (true, 'Acrescentar', Icons.add_circle_outline),
              ])
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _abaAdicionar = adicionar),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _abaAdicionar == adicionar
                            ? corPrincipal
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(icone,
                                size: 14,
                                color: _abaAdicionar == adicionar
                                    ? Colors.white
                                    : corMutedTexto),
                            const SizedBox(width: 6),
                            Text(rotulo,
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                    color: _abaAdicionar == adicionar
                                        ? Colors.white
                                        : corMutedTexto)),
                          ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        Expanded(child: _abaAdicionar ? _abaAcrescentar() : _abaOrdem()),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: corBorda))),
          child: SizedBox(
            width: double.infinity,
            height: 44,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              style: FilledButton.styleFrom(
                  backgroundColor: corPrincipal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16))),
              child: const Text('Concluir',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _abaOrdem() {
    if (_atuais.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.menu_book_outlined,
              size: 40, color: Colors.white.withValues(alpha: .3)),
          const SizedBox(height: 8),
          const Text('Nenhuma lei na sua lista ainda.',
              style: TextStyle(fontSize: 14, color: corMutedTexto)),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => setState(() => _abaAdicionar = true),
            icon: const Icon(Icons.add, size: 14),
            label: const Text('Acrescentar leis'),
            style: FilledButton.styleFrom(
                backgroundColor: corPrincipal.withValues(alpha: .2),
                foregroundColor: corPrincipalClara),
          ),
        ]),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      children: [
        for (var i = 0; i < _atuais.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: .05)),
              ),
              child: Row(children: [
                SizedBox(
                  width: 20,
                  child: Text('${i + 1}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: Colors.white.withValues(alpha: .4))),
                ),
                const SizedBox(width: 10),
                _seloLei(_atuais[i].lei),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_atuais[i].lei.nome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w400)),
                        const SizedBox(height: 2),
                        Text(
                            '${_atuais[i].lei.sigla.isNotEmpty ? '${_atuais[i].lei.sigla} · ' : ''}'
                            + descricaoNumeroAnoLei(_atuais[i].lei),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 11, color: corMutedTexto)),
                      ]),
                ),
                _botaoMini(Icons.keyboard_arrow_up,
                    i == 0 ? null : () => _mover(i, -1),
                    rotulo: 'Mover para cima'),
                const SizedBox(width: 4),
                _botaoMini(Icons.keyboard_arrow_down,
                    i == _atuais.length - 1 ? null : () => _mover(i, 1),
                    rotulo: 'Mover para baixo'),
                const SizedBox(width: 4),
                _botaoMini(Icons.delete_outline, () => _remover(_atuais[i]),
                    cor: const Color(0xFFF87171), rotulo: 'Remover lei'),
              ]),
            ),
          ),
      ],
    );
  }

  Widget _abaAcrescentar() {
    final catalogo = _catalogoFiltrado;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Column(children: [
          TextField(
            onChanged: (v) => setState(() => _busca = v),
            decoration: const InputDecoration(
              hintText: 'Pesquisar lei, código, estatuto...',
              prefixIcon: Icon(Icons.search, size: 18),
              isDense: true,
            ),
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final (id, rotulo) in _filtros)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(rotulo),
                    selected: _tipo == id,
                    selectedColor: corPrincipal,
                    backgroundColor: Colors.white.withValues(alpha: .05),
                    labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: _tipo == id ? Colors.white : corMutedTexto),
                    onSelected: (_) => setState(() => _tipo = id),
                  ),
                ),
            ]),
          ),
        ]),
      ),
      Expanded(
        child: catalogo.isEmpty
            ? Center(
                child: Text('Nenhuma lei encontrada para "$_busca".',
                    style: const TextStyle(fontSize: 12, color: corMutedTexto)))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                children: [
                  for (final lei in catalogo)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .03),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: .05)),
                        ),
                        child: Row(children: [
                          _seloLei(lei),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(lei.nome,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w400)),
                                  const SizedBox(height: 2),
                                  Text(
                                      '${lei.sigla.isNotEmpty ? '${lei.sigla} · ' : ''}'
                                      + descricaoNumeroAnoLei(lei),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 11, color: corMutedTexto)),
                                ]),
                          ),
                          const SizedBox(width: 8),
                          Builder(builder: (context) {
                            final adicionada = _adicionadas.contains(lei.id);
                            return InkWell(
                              onTap: () => _alternarCatalogo(lei),
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                height: 32,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: adicionada
                                      ? corVerdePessoal.withValues(alpha: .2)
                                      : Colors.white.withValues(alpha: .08),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                      color: adicionada
                                          ? corVerdePessoal.withValues(
                                              alpha: .3)
                                          : Colors.white.withValues(alpha: .1)),
                                ),
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(adicionada ? Icons.check : Icons.add,
                                          size: 14,
                                          color: adicionada
                                              ? const Color(0xFF34D399)
                                              : Colors.white),
                                      const SizedBox(width: 6),
                                      Text(
                                          adicionada
                                              ? 'Adicionada'
                                              : 'Adicionar',
                                          style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w400,
                                              color: adicionada
                                                  ? const Color(0xFF34D399)
                                                  : Colors.white)),
                                    ]),
                              ),
                            );
                          }),
                        ]),
                      ),
                    ),
                ],
              ),
      ),
    ]);
  }
}

/// /pessoal/livros, Livros.tsx: lendo agora com barra de progresso,
/// favoritos e concluidos, clique abre a Biblioteca.
class TelaMeusLivrosVacatio extends StatefulWidget {
  const TelaMeusLivrosVacatio({super.key, this.fonte, this.iniciais});
  final FontePessoalVacatio? fonte;
  final ({
    List<LivroPessoalVacatio> favs,
    List<ProgressoLivroVacatio> prog
  })? iniciais;
  @override
  State<TelaMeusLivrosVacatio> createState() => _TelaMeusLivrosVacatioState();
}

class _TelaMeusLivrosVacatioState extends State<TelaMeusLivrosVacatio> {
  late final FontePessoalVacatio _fonte =
      widget.fonte ?? FontePessoalSupabase();
  List<LivroPessoalVacatio> _favs = const [];
  List<ProgressoLivroVacatio> _prog = const [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    if (widget.iniciais != null) {
      _favs = widget.iniciais!.favs;
      _prog = widget.iniciais!.prog;
      _carregando = false;
    } else {
      _carregar();
    }
  }

  Future<void> _carregar() async {
    try {
      final dados = await _fonte.livros();
      if (mounted) {
        setState(() {
          _favs = dados.favs;
          _prog = dados.prog;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  void _abrirBiblioteca() {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => TelaBiblioteca(
                  onVoltar: () => Navigator.pop(context),
                  abrirPdf: (titulo, url) => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => TelaPdf(titulo: titulo, url: url))),
                  abrirPdfLivro: abrirPdfLivroBiblioteca(context),
                )));
  }

  Widget _secao(String titulo, IconData icone, Color cor,
      List<(LivroPessoalVacatio, int?)> itens) {
    if (itens.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TituloSecaoPessoalVacatio('$titulo · ${itens.length}',
          icone: icone, corIcone: cor),
      for (final (livro, pct) in itens)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: corBorda),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _abrirBiblioteca,
              child: Container(
                constraints: const BoxConstraints(minHeight: 68),
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Container(
                    width: 44,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          corPrincipal.withValues(alpha: .8),
                          corPrincipal,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.menu_book_outlined,
                        size: 20, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              livro.nome.isEmpty
                                  ? livro.nome
                                  : '${livro.nome[0].toUpperCase()}'
                                      '${livro.nome.substring(1)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w400)),
                          if (livro.categoria != null &&
                              livro.categoria!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(livro.categoria!.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      letterSpacing: .8,
                                      color: corMutedTexto)),
                            ),
                          if (pct != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Row(children: [
                                AnelProgressoMotionEstudos(
                                  valor: pct / 100,
                                  tamanho: 40,
                                  espessura: 5,
                                  cores: const [corPrincipal, corPrincipal],
                                  corTrilha: corMuted,
                                  rotulo: 'Progresso de leitura',
                                  conteudo: (context, valor) => Text(
                                    '${(valor * 100).round()}%',
                                    style: const TextStyle(
                                        fontSize: 9, color: corMutedTexto),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('$pct% lido',
                                    style: const TextStyle(
                                        fontSize: 11, color: corMutedTexto)),
                              ]),
                            ),
                        ]),
                  ),
                  const Icon(Icons.chevron_right,
                      size: 16, color: corMutedTexto),
                ]),
              ),
            ),
          ),
        ),
      const SizedBox(height: 16),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final secoes = secoesLivrosPessoaisVacatio(_favs, _prog);
    final total = secoes.lendo.length +
        secoes.favoritos.length +
        secoes.concluidos.length;
    return LayoutPessoalVacatio(
      titulo: 'Meus livros',
      contagem: _carregando ? null : total,
      icone: Icons.menu_book_outlined,
      carregando: _carregando,
      filhos: [
        if (total == 0)
          const VazioPessoalVacatio(
            icone: Icons.bookmark_border,
            texto: 'Nenhum livro salvo ainda.',
            dica: 'Favorite ou comece a ler para acompanhar aqui.',
          ),
        _secao('Lendo agora', Icons.menu_book_outlined, corPrincipal,
            secoes.lendo),
        _secao('Favoritos', Icons.auto_awesome_outlined, corAmbarPessoal,
            secoes.favoritos),
        _secao('Concluídos', Icons.check_circle_outline, corVerdePessoal,
            secoes.concluidos),
      ],
    );
  }
}

/// Cartao de obra de Filmes.tsx, poster a esquerda.
Widget _cartaoObraPessoalVacatio(
    BuildContext context, ObraPessoalVacatio obra) {
  return Card(
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: corBorda),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => TelaFilmesJuridicosDeferred(obraIdInicial: obra.id))),
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 56,
              height: 80,
              child: obra.poster.startsWith('http')
                  ? Image(
                      image: providerCapaFilmeJuridico(obra.poster,
                          largura: 168),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                          color: corMuted,
                          child: const Icon(Icons.movie_outlined,
                              size: 20, color: corMutedTexto)))
                  : Container(
                      color: corMuted,
                      child: const Icon(Icons.movie_outlined,
                          size: 20, color: corMutedTexto)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(obra.titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w400)),
              const SizedBox(height: 2),
              Text(
                  [obra.tipo, obra.ano]
                      .where((v) => v.isNotEmpty)
                      .join(' · ')
                      .toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11, letterSpacing: .8, color: corMutedTexto)),
            ]),
          ),
          const Icon(Icons.chevron_right, size: 16, color: corMutedTexto),
        ]),
      ),
    ),
  );
}

/// /pessoal/filmes, Filmes.tsx: playlist agrupada por categoria, com
/// Assistir depois primeiro.
class TelaMeusFilmesVacatio extends StatefulWidget {
  const TelaMeusFilmesVacatio({super.key, this.fonte, this.iniciais});
  final FontePessoalVacatio? fonte;
  final List<ObraPessoalVacatio>? iniciais;
  @override
  State<TelaMeusFilmesVacatio> createState() => _TelaMeusFilmesVacatioState();
}

class _TelaMeusFilmesVacatioState extends State<TelaMeusFilmesVacatio> {
  late final FontePessoalVacatio _fonte =
      widget.fonte ?? FontePessoalSupabase();
  List<ObraPessoalVacatio> _obras = const [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    if (widget.iniciais != null) {
      _obras = widget.iniciais!;
      _carregando = false;
    } else {
      _carregar();
    }
  }

  Future<void> _carregar() async {
    try {
      final lista = await _fonte.obrasFavoritas();
      if (mounted) {
        setState(() {
          _obras = lista;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final grupos = gruposFilmesVacatio(_obras);
    return LayoutPessoalVacatio(
      titulo: 'Meus filmes',
      contagem: _carregando ? null : _obras.length,
      icone: Icons.movie_outlined,
      corIcone: corRosaPessoal,
      carregando: _carregando,
      filhos: [
        if (_obras.isEmpty)
          const VazioPessoalVacatio(
            icone: Icons.movie_outlined,
            texto: 'Sua playlist de obras temáticas está vazia.',
            dica: 'Adicione filmes e séries na temática jurídica.',
          ),
        for (final entrada in grupos.entries) ...[
          TituloSecaoPessoalVacatio('${entrada.key} · ${entrada.value.length}',
              icone: entrada.key == 'Assistir depois' ? Icons.play_arrow : null,
              corIcone: corRosaPessoal),
          for (final obra in entrada.value)
            Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _cartaoObraPessoalVacatio(context, obra)),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

/// /pessoal/jurisprudencias, Jurisprudencias.tsx: lista unica com
/// divisorias, clique abre a Jurisprudencia.
class TelaMinhasJurisprudenciasVacatio extends StatefulWidget {
  const TelaMinhasJurisprudenciasVacatio(
      {super.key, this.fonte, this.iniciais});
  final FontePessoalVacatio? fonte;
  final List<JurisprudenciaFavoritaVacatio>? iniciais;
  @override
  State<TelaMinhasJurisprudenciasVacatio> createState() =>
      _TelaMinhasJurisprudenciasVacatioState();
}

class _TelaMinhasJurisprudenciasVacatioState
    extends State<TelaMinhasJurisprudenciasVacatio> {
  late final FontePessoalVacatio _fonte =
      widget.fonte ?? FontePessoalSupabase();
  List<JurisprudenciaFavoritaVacatio> _favs = const [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    if (widget.iniciais != null) {
      _favs = widget.iniciais!;
      _carregando = false;
    } else {
      _carregar();
    }
  }

  Future<void> _carregar() async {
    try {
      final lista = await _fonte.jurisprudencias();
      if (mounted) {
        setState(() {
          _favs = lista;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutPessoalVacatio(
      titulo: 'Minhas jurisprudências',
      contagem: _carregando ? null : _favs.length,
      icone: Icons.gavel_outlined,
      carregando: _carregando,
      filhos: [
        if (_favs.isEmpty)
          const VazioPessoalVacatio(
            icone: Icons.gavel_outlined,
            molduraTracejada: true,
            texto: 'Você ainda não favoritou nenhuma jurisprudência. '
                'Toque no coração dentro de uma decisão para salvá-la aqui.',
          )
        else
          Container(
            decoration: BoxDecoration(
              color: corMuted.withValues(alpha: .3),
              border: Border.all(color: corBorda),
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              for (var i = 0; i < _favs.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                InkWell(
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => TelaJurisprudenciaDeferred())),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 64),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: corPrincipal.withValues(alpha: .15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.gavel_outlined,
                            size: 20, color: corPrincipal),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  _favs[i].titulo.isEmpty
                                      ? 'Jurisprudência'
                                      : _favs[i].titulo,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400)),
                              if (_favs[i].categoria.isNotEmpty ||
                                  _favs[i].numeroArtigo.isNotEmpty)
                                Text(
                                    [
                                      _favs[i].categoria,
                                      if (_favs[i].numeroArtigo.isNotEmpty)
                                        'Art. ${_favs[i].numeroArtigo}',
                                    ].where((v) => v.isNotEmpty).join(' · '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12, color: corMutedTexto)),
                            ]),
                      ),
                      const Icon(Icons.chevron_right,
                          size: 16, color: corMutedTexto),
                    ]),
                  ),
                ),
              ],
            ]),
          ),
      ],
    );
  }
}

/// /pessoal/tematicas virou Filmes favoritos: grade de posters em duas colunas.
class TelaMinhasTematicasVacatio extends StatefulWidget {
  const TelaMinhasTematicasVacatio({super.key, this.fonte, this.iniciais});
  final FontePessoalVacatio? fonte;
  final List<ObraPessoalVacatio>? iniciais;
  @override
  State<TelaMinhasTematicasVacatio> createState() =>
      _TelaMinhasTematicasVacatioState();
}

class _TelaMinhasTematicasVacatioState
    extends State<TelaMinhasTematicasVacatio> {
  late final FontePessoalVacatio _fonte =
      widget.fonte ?? FontePessoalSupabase();
  List<ObraPessoalVacatio> _obras = const [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    if (widget.iniciais != null) {
      _obras = widget.iniciais!;
      _carregando = false;
    } else {
      _carregar();
    }
  }

  Future<void> _carregar() async {
    try {
      final lista = await _fonte.obrasFavoritas();
      if (mounted) {
        setState(() {
          _obras = lista;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutPessoalVacatio(
      titulo: 'Filmes favoritos',
      contagem: _carregando ? null : _obras.length,
      icone: Icons.movie_outlined,
      carregando: _carregando,
      filhos: [
        if (_obras.isEmpty)
          const VazioPessoalVacatio(
            icone: Icons.movie_outlined,
            molduraTracejada: true,
            texto: 'Nenhum filme jurídico favoritado ainda. '
                'Toque no coração dentro de um filme ou série jurídica '
                'para salvar aqui.',
          )
        else
          LayoutBuilder(builder: (context, limites) {
            final larguraCelula = (limites.maxWidth - 12) / 2;
            final alturaCelula = larguraCelula * 1.5 + 64;
            return GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: larguraCelula / alturaCelula,
              children: [
                for (final obra in _obras)
                  InkWell(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                TelaFilmesJuridicosDeferred(obraIdInicial: obra.id))),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: corMuted.withValues(alpha: .3),
                        border: Border.all(color: corBorda),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AspectRatio(
                              aspectRatio: 2 / 3,
                              child: obra.poster.startsWith('http')
                                  ? Image(
                                      image: providerCapaFilmeJuridico(
                                          obra.poster,
                                          largura: 500),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                          color: corMuted,
                                          child: const Icon(
                                              Icons.movie_outlined,
                                              size: 40,
                                              color: corMutedTexto)))
                                  : Container(
                                      color: corMuted,
                                      child: const Icon(Icons.movie_outlined,
                                          size: 40, color: corMutedTexto)),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(obra.titulo,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w400)),
                                    Text(
                                        [obra.tipo, obra.ano]
                                            .where((v) => v.isNotEmpty)
                                            .join(' · '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: corMutedTexto)),
                                  ]),
                            ),
                          ]),
                    ),
                  ),
              ],
            );
          }),
      ],
    );
  }
}
