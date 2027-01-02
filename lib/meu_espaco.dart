import 'registro_erros.dart';
import 'motion_conta_estudos.dart';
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
import 'carregamento_honesto.dart';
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
import 'meu_espaco_modelos.dart';
export 'meu_espaco_modelos.dart';
import 'rotas_deferred.dart';
import 'filmes_capas.dart';
import 'icones_lei_pilulas.dart';
import 'versao_app.dart';
import 'captura_audio.dart';
import 'voz_vacatio.dart';
import 'main.dart';


/// Meu Espaco sincronizado com a conta, convertido de src/pages/pessoal,
/// PessoalSheet, meuEspacoFeed.ts, artigosFavoritos.ts, artigosGrifos.ts
/// e leisRecentes.ts do Vacatio real, no mesmo padrao de anotacoes.dart.
///
/// Tabelas reais: artigos_favoritos, artigos_grifos e
/// artigos_visualizacoes, sempre filtradas por user_id. Sem login vale o
/// espelho do aparelho nas chaves que o Flutter ja usava, favoritos,
/// grifo_<tabela>_<numero> e recentes_<leiId>. Logado, o que so existe no
/// aparelho sobe para a conta e as duas listas se juntam sem duplicar.

class ItemContaVacatio {
  const ItemContaVacatio({
    required this.tipo,
    required this.tabela,
    required this.numeroArtigo,
    required this.data,
    this.id = '',
    this.preview = '',
    this.corGrifo = '',
    this.highlights = const [],
  });

  final TipoItemMeuEspaco tipo;
  final String id;

  /// tabela_codigo da conta. No historico o real tambem grava o leiId
  /// aqui, por isso a resolucao da lei aceita tabela, id e sigla.
  final String tabela;
  final String numeroArtigo;
  final String preview;
  final String corGrifo;
  final List<dynamic> highlights;
  final DateTime data;

  String get chave => '${tipo.name}::$tabela::$numeroArtigo';
  bool get ehCapa =>
      numeroArtigo.isEmpty || numeroArtigo.toUpperCase() == 'CAPA';

  factory ItemContaVacatio.deFavorito(Map<String, dynamic> m) =>
      ItemContaVacatio(
        tipo: TipoItemMeuEspaco.favorito,
        id: '${m['id'] ?? ''}',
        tabela: '${m['tabela_codigo'] ?? ''}',
        numeroArtigo: '${m['numero_artigo'] ?? ''}',
        preview: '${m['conteudo_preview'] ?? ''}',
        data: DateTime.tryParse('${m['created_at'] ?? ''}') ?? DateTime.now(),
      );

  factory ItemContaVacatio.deGrifo(Map<String, dynamic> m) {
    final destaques = m['highlights'] is List
        ? List<dynamic>.from(m['highlights'] as List)
        : const <dynamic>[];
    var preview = '';
    var cor = '';
    for (final d in destaques) {
      if (d is Map &&
          ('${d['text'] ?? ''}'.isNotEmpty ||
          '${d['trechoExato'] ?? ''}'.isNotEmpty)) {
        final anotacao =
            '${d['anotacao'] ?? d['annotation'] ?? d['note'] ?? ''}'.trim();
        final tags = d['tags'] is List
            ? (d['tags'] as List).map((t) => '#$t').join(' ')
            : '';
        preview = [
          '${d['text'] ?? d['trechoExato']}',
          if (anotacao.isNotEmpty) anotacao,
          if (tags.isNotEmpty) tags,
        ].join(' · ');
        cor = '${d['color'] ?? d['cor'] ?? ''}';
        break;
      }
    }
    return ItemContaVacatio(
      tipo: TipoItemMeuEspaco.grifo,
      id: '${m['id'] ?? ''}',
      tabela: '${m['tabela_codigo'] ?? ''}',
      numeroArtigo: '${m['numero_artigo'] ?? ''}',
      preview: preview,
      corGrifo: cor,
      highlights: destaques,
      data: DateTime.tryParse('${m['updated_at'] ?? ''}') ?? DateTime.now(),
    );
  }

  factory ItemContaVacatio.deRecente(Map<String, dynamic> m) =>
      ItemContaVacatio(
        tipo: TipoItemMeuEspaco.recente,
        tabela: '${m['tabela_codigo'] ?? ''}',
        numeroArtigo: '${m['numero_artigo'] ?? ''}',
        data:
            DateTime.tryParse('${m['visualizado_em'] ?? ''}') ?? DateTime.now(),
      );

  Map<String, dynamic> paraInsert(String userId) => switch (tipo) {
        TipoItemMeuEspaco.favorito => {
            if (id.isNotEmpty) 'id': id,
            'user_id': userId,
            'tabela_codigo': tabela,
            'numero_artigo': numeroArtigo,
            'conteudo_preview': preview.isEmpty ? null : preview,
            'artigo_id': '$tabela::$numeroArtigo',
          },
        TipoItemMeuEspaco.grifo => {
            if (id.isNotEmpty) 'id': id,
            'user_id': userId,
            'tabela_codigo': tabela,
            'numero_artigo': numeroArtigo,
            'artigo_id': '$tabela::$numeroArtigo',
            'highlights': highlights,
            'updated_at': data.toUtc().toIso8601String(),
          },
        TipoItemMeuEspaco.recente => {
            'user_id': userId,
            'tabela_codigo': tabela,
            'numero_artigo': ehCapa ? 'CAPA' : numeroArtigo,
            'origem': ehCapa ? 'leis_recentes' : 'artigo_recente',
            'visualizado_em': data.toUtc().toIso8601String(),
          },
      };
}

abstract class FonteMeuEspacoVacatio {
  Future<List<ItemContaVacatio>> listar(TipoItemMeuEspaco tipo);
  Future<void> excluir(ItemContaVacatio item);
  Future<void> restaurar(ItemContaVacatio item);
}

String numeroArtigoContaVacatio(Artigo artigo) =>
    artigo.numero.replaceAll('Art.', '').trim();

String _previewArtigoVacatio(Artigo artigo) {
  final texto = textoArtigoLimpoVacatio(artigo.texto);
  return texto.length <= 140 ? texto : texto.substring(0, 140);
}

/// Mapa precomputado uma vez, tabela, id e sigla em caixa baixa
/// para a lei. A insercao na ordem do catalogo com putIfAbsent
/// preserva a regra antiga, a primeira lei que casa vence, sem
/// varrer as 138 leis a cada card.
final _leiPorChaveContaVacatio = () {
  final mapa = <String, Lei>{};
  for (final lei in catalogoInicial) {
    mapa.putIfAbsent(lei.tabela.toLowerCase(), () => lei);
    mapa.putIfAbsent(lei.id.toLowerCase(), () => lei);
    mapa.putIfAbsent(lei.sigla.toLowerCase(), () => lei);
  }
  return mapa;
}();

/// Resolve a lei por tabela_codigo, leiId ou sigla, sem diferenciar caixa,
/// porque o historico do real grava os dois primeiros na mesma coluna.
Lei? leiDoItemContaVacatio(String tabela) =>
    _leiPorChaveContaVacatio[tabela.toLowerCase()];

/// Historico da conta deduplicado por lei e artigo, mais novo primeiro,
/// sem busca e sem noticia, igual a syncRecentesFromSupabase do real.
List<ItemContaVacatio> deduplicarRecentesVacatio(List<ItemContaVacatio> itens) {
  final vistos = <String>{};
  final saida = <ItemContaVacatio>[];
  final ordenados = [...itens]..sort((a, b) => b.data.compareTo(a.data));
  for (final item in ordenados) {
    if (item.tabela == 'noticia' ||
        item.numeroArtigo.toUpperCase() == 'BUSCA') {
      continue;
    }
    if (vistos.add('${item.tabela}::${item.numeroArtigo}')) saida.add(item);
  }
  return saida.take(60).toList();
}

class FonteMeuEspacoSupabase implements FonteMeuEspacoVacatio {
  SupabaseClient? get _db {
    if (supabaseAnonKey.isEmpty) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String? get _userId => _db?.auth.currentUser?.id;

  static String _tabelaDe(TipoItemMeuEspaco tipo) => switch (tipo) {
        TipoItemMeuEspaco.favorito => 'artigos_favoritos',
        TipoItemMeuEspaco.grifo => 'artigos_grifos',
        TipoItemMeuEspaco.recente => 'artigos_visualizacoes',
      };

  Future<List<ItemContaVacatio>> _locais(TipoItemMeuEspaco tipo) async {
    final prefs = await SharedPreferences.getInstance();
    final agora = DateTime.now();
    switch (tipo) {
      case TipoItemMeuEspaco.favorito:
        final itens = <ItemContaVacatio>[];
        for (final bruto in await lerListaComDono('favoritos', prefs: prefs)) {
          for (final lei in catalogoInicial) {
            final prefixo = '${lei.nome}-';
            if (bruto.startsWith(prefixo)) {
              itens.add(ItemContaVacatio(
                tipo: tipo,
                tabela: lei.tabela,
                numeroArtigo: bruto
                    .substring(prefixo.length)
                    .replaceAll('Art.', '')
                    .trim(),
                data: agora,
              ));
              break;
            }
          }
        }
        return itens;
      case TipoItemMeuEspaco.grifo:
        final itens = <ItemContaVacatio>[];
        for (final chave in prefs.getKeys()) {
          if (!chave.startsWith('grifo_') || prefs.getBool(chave) != true) {
            continue;
          }
          final resto = chave.substring('grifo_'.length);
          final corte = resto.lastIndexOf('_Art.');
          if (corte <= 0) continue;
          var highlights = <dynamic>[
            {
              'id': 'flutter-local',
              'lineIndex': 0,
              'startOffset': 0,
              'endOffset': 0,
              'text': 'Trecho destacado',
              'color': 'rgba(253, 230, 138, 0.30)',
              'origem': 'manual',
            }
          ];
          var preview = 'Trecho destacado';
          final trechosBrutos = prefs.getString('grifos_trechos_$resto');
          if (trechosBrutos != null && trechosBrutos.isNotEmpty) {
            try {
              final decodificado = jsonDecode(trechosBrutos);
              if (decodificado is List && decodificado.isNotEmpty) {
                highlights = List<dynamic>.from(decodificado);
                final primeiro = highlights.first;
                if (primeiro is Map) {
                  final anotacao =
                      '${primeiro['anotacao'] ?? primeiro['annotation'] ?? ''}'
                          .trim();
                  final tags = primeiro['tags'] is List
                      ? (primeiro['tags'] as List)
                          .map((t) => '#$t')
                          .join(' ')
                      : '';
                  preview = [
                    '${primeiro['text'] ?? 'Trecho destacado'}',
                    if (anotacao.isNotEmpty) anotacao,
                    if (tags.isNotEmpty) tags,
                  ].join(' · ');
                }
              }
            } catch (erro, stack) { registrarErroEstudos(erro, stack, 'meu_espaco'); }
          }
          itens.add(ItemContaVacatio(
            tipo: tipo,
            tabela: resto.substring(0, corte),
            numeroArtigo: resto.substring(corte + 5).trim(),
            preview: preview,
            highlights: highlights,
            data: agora,
          ));
        }
        return itens;
      case TipoItemMeuEspaco.recente:
        final itens = <ItemContaVacatio>[];
        for (final lei in catalogoInicial) {
          final numeros =
              await lerListaComDono('recentes_${lei.id}', prefs: prefs);
          for (var i = 0; i < numeros.length; i++) {
            itens.add(ItemContaVacatio(
              tipo: tipo,
              tabela: lei.tabela,
              numeroArtigo: numeros[i].replaceAll('Art.', '').trim(),
              data: agora.subtract(Duration(minutes: i)),
            ));
          }
        }
        return deduplicarRecentesVacatio(itens);
    }
  }

  @override
  Future<List<ItemContaVacatio>> listar(TipoItemMeuEspaco tipo) async {
    final locais = await _locais(tipo);
    final db = _db;
    final uid = _userId;
    if (db == null || uid == null) return locais;
    try {
      // Favorito e grifo completos por range, sem corte em
      // 1000. Recente e historico assumido de 150, a tela e
      // de recentes.
      final List<Map<String, dynamic>> dados;
      if (tipo == TipoItemMeuEspaco.favorito) {
        dados = await paginarPostgrest(
          (inicio, fim) => db
              .from('artigos_favoritos')
              .select(
                  'id, tabela_codigo, numero_artigo, conteudo_preview, created_at')
              .eq('user_id', uid)
              .order('created_at', ascending: false)
              .order('id', ascending: false)
              .range(inicio, fim),
        );
      } else if (tipo == TipoItemMeuEspaco.grifo) {
        dados = await paginarPostgrest(
          (inicio, fim) => db
              .from('artigos_grifos')
              .select(
                  'id, tabela_codigo, numero_artigo, artigo_id, highlights, updated_at')
              .eq('user_id', uid)
              .order('updated_at', ascending: false)
              .order('id', ascending: false)
              .range(inicio, fim),
        );
      } else {
        dados = await paginarPostgrest(
          (inicio, fim) => db
              .from('artigos_visualizacoes')
              .select('tabela_codigo, numero_artigo, visualizado_em')
              .eq('user_id', uid)
              .neq('tabela_codigo', 'noticia')
              .order('visualizado_em', ascending: false)
              .range(inicio, fim),
          limiteTotal: 150,
        );
      }
      final remotos = <ItemContaVacatio>[
        for (final linha in dados)
          switch (tipo) {
            TipoItemMeuEspaco.favorito => ItemContaVacatio.deFavorito(
                Map<String, dynamic>.from(linha as Map)),
            TipoItemMeuEspaco.grifo =>
              ItemContaVacatio.deGrifo(Map<String, dynamic>.from(linha as Map)),
            TipoItemMeuEspaco.recente => ItemContaVacatio.deRecente(
                Map<String, dynamic>.from(linha as Map)),
          },
      ]
          .where(
              (i) => tipo != TipoItemMeuEspaco.grifo || i.highlights.isNotEmpty)
          .toList();

      final chavesRemotas = remotos.map((i) => i.chave).toSet();
      final soLocais =
          locais.where((i) => !chavesRemotas.contains(i.chave)).toList();
      // Backfill igual a syncLocalToRemote do real. Recente nao sobe aqui,
      // senao cada abertura criaria uma visualizacao nova no historico.
      if (tipo != TipoItemMeuEspaco.recente && soLocais.isNotEmpty) {
        // Backfill em lote, nao uma ida a rede por item local
        // na abertura da tela.
        await db.from(_tabelaDe(tipo)).upsert(
              [for (final item in soLocais) item.paraInsert(uid)],
              onConflict: 'user_id,tabela_codigo,numero_artigo',
              ignoreDuplicates: true,
            );
      }
      final juntos = [...remotos, ...soLocais]
        ..sort((a, b) => b.data.compareTo(a.data));
      return tipo == TipoItemMeuEspaco.recente
          ? deduplicarRecentesVacatio(juntos)
          : juntos;
    } catch (_) {
      return locais;
    }
  }

  Future<void> _espelhoLocal(ItemContaVacatio item, bool presente) async {
    final prefs = await SharedPreferences.getInstance();
    final lei = leiDoItemContaVacatio(item.tabela);
    switch (item.tipo) {
      case TipoItemMeuEspaco.favorito:
        if (lei == null) return;
        final id = '${lei.nome}-Art. ${item.numeroArtigo}';
        final atual =
            (await lerListaComDono('favoritos', prefs: prefs)).toSet();
        presente ? atual.add(id) : atual.remove(id);
        await gravarListaComDono('favoritos', atual.toList(), prefs: prefs);
        await registrarExclusaoFavorito('favoritos_excluidos_v1', id,
            excluido: !presente);
      case TipoItemMeuEspaco.grifo:
        final chave = 'grifo_${item.tabela}_Art. ${item.numeroArtigo}';
        presente ? await prefs.setBool(chave, true) : await prefs.remove(chave);
      case TipoItemMeuEspaco.recente:
        if (lei == null || item.ehCapa) return;
        final chave = 'recentes_${lei.id}';
        final atual = await lerListaComDono(chave, prefs: prefs);
        final numero = 'Art. ${item.numeroArtigo}';
        final proxima = presente
            ? [numero, ...atual.where((n) => n != numero)].take(10).toList()
            : atual.where((n) => n != numero).toList();
        await gravarListaComDono(chave, proxima, prefs: prefs);
    }
  }

  @override
  Future<void> excluir(ItemContaVacatio item) async {
    await _espelhoLocal(item, false);
    final db = _db;
    final uid = _userId;
    if (db == null || uid == null) return;
    if (item.id.isNotEmpty && item.tipo != TipoItemMeuEspaco.recente) {
      await db
          .from(_tabelaDe(item.tipo))
          .delete()
          .eq('user_id', uid)
          .eq('id', item.id);
    } else {
      await db
          .from(_tabelaDe(item.tipo))
          .delete()
          .eq('user_id', uid)
          .eq('tabela_codigo', item.tabela)
          .eq('numero_artigo', item.ehCapa ? 'CAPA' : item.numeroArtigo);
    }
  }

  @override
  Future<void> restaurar(ItemContaVacatio item) async {
    await _espelhoLocal(item, true);
    final db = _db;
    final uid = _userId;
    if (db == null || uid == null) return;
    if (item.tipo == TipoItemMeuEspaco.recente) {
      await db.from('artigos_visualizacoes').insert(item.paraInsert(uid));
    } else {
      await db.from(_tabelaDe(item.tipo)).upsert(item.paraInsert(uid),
          onConflict: 'user_id,tabela_codigo,numero_artigo');
    }
  }
}

SupabaseClient? clienteContaVacatio() {
  if (supabaseAnonKey.isEmpty) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}

/// Grava ou apaga o favorito do artigo aberto em artigos_favoritos.
/// Sem login devolve false e vale o espelho do aparelho.
Future<bool> sincronizarFavoritoArtigoVacatio(
    Lei lei, Artigo artigo, bool favorito) async {
  final db = clienteContaVacatio();
  final uid = db?.auth.currentUser?.id;
  if (db == null || uid == null) return false;
  final numero = numeroArtigoContaVacatio(artigo);
  try {
    if (favorito) {
      await db.from('artigos_favoritos').upsert({
        'user_id': uid,
        'tabela_codigo': lei.tabela,
        'numero_artigo': numero,
        'conteudo_preview': _previewArtigoVacatio(artigo),
        'artigo_id': '${lei.tabela}::$numero',
      }, onConflict: 'user_id,tabela_codigo,numero_artigo');
    } else {
      await db
          .from('artigos_favoritos')
          .delete()
          .eq('user_id', uid)
          .eq('tabela_codigo', lei.tabela)
          .eq('numero_artigo', numero);
    }
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool?> artigoFavoritadoNaContaVacatio(Lei lei, Artigo artigo) async {
  final db = clienteContaVacatio();
  final uid = db?.auth.currentUser?.id;
  if (db == null || uid == null) return null;
  try {
    final dados = await db
        .from('artigos_favoritos')
        .select('id')
        .eq('user_id', uid)
        .eq('tabela_codigo', lei.tabela)
        .eq('numero_artigo', numeroArtigoContaVacatio(artigo))
        .maybeSingle();
    return dados != null;
  } catch (_) {
    return null;
  }
}

/// Grifo do artigo inteiro em artigos_grifos, no formato highlights do
/// real, para a lista de grifos e o site lerem o mesmo registro.
Future<bool> sincronizarGrifoArtigoVacatio(
    Lei lei, Artigo artigo, bool grifado) async {
  final db = clienteContaVacatio();
  final uid = db?.auth.currentUser?.id;
  if (db == null || uid == null) return false;
  final numero = numeroArtigoContaVacatio(artigo);
  try {
    if (grifado) {
      await db.from('artigos_grifos').upsert({
        'user_id': uid,
        'tabela_codigo': lei.tabela,
        'numero_artigo': numero,
        'artigo_id': '${lei.tabela}::$numero',
        'highlights': [
          {
            'id': 'flutter-${lei.tabela}::$numero',
            'lineIndex': 0,
            'startOffset': 0,
            'endOffset': 0,
            'text': _previewArtigoVacatio(artigo),
            'color': 'rgba(253, 230, 138, 0.30)',
            'origem': 'manual',
          }
        ],
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,tabela_codigo,numero_artigo');
    } else {
      await db
          .from('artigos_grifos')
          .delete()
          .eq('user_id', uid)
          .eq('tabela_codigo', lei.tabela)
          .eq('numero_artigo', numero);
    }
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool?> artigoGrifadoNaContaVacatio(Lei lei, Artigo artigo) async {
  final db = clienteContaVacatio();
  final uid = db?.auth.currentUser?.id;
  if (db == null || uid == null) return null;
  try {
    final dados = await db
        .from('artigos_grifos')
        .select('highlights')
        .eq('user_id', uid)
        .eq('tabela_codigo', lei.tabela)
        .eq('numero_artigo', numeroArtigoContaVacatio(artigo))
        .maybeSingle();
    final destaques = dados?['highlights'];
    return destaques is List && destaques.isNotEmpty;
  } catch (_) {
    return null;
  }
}

/// Grifos de trecho em artigos_grifos, highlights com linha, inicio,
/// fim, texto e cor, mesmo formato do Vacatio real.
Future<bool> sincronizarTrechosGrifoVacatio(
    Lei lei, Artigo artigo, List<GrifoTrechoVacatio> trechos) async {
  final db = clienteContaVacatio();
  final uid = db?.auth.currentUser?.id;
  if (db == null || uid == null) return false;
  final numero = numeroArtigoContaVacatio(artigo);
  try {
    // Preserva grifos IA ja gravados no mesmo registro: apagar ou
    // trocar grifo manual e por voz nao pode apagar o grifo magico.
    final atual = await db
        .from('artigos_grifos')
        .select('highlights')
        .eq('user_id', uid)
        .eq('tabela_codigo', lei.tabela)
        .eq('numero_artigo', numero)
        .maybeSingle();
    final existentes = atual?['highlights'];
    final preservados = <dynamic>[
      if (existentes is List)
        for (final h in existentes)
          if (h is Map && '${h['origem'] ?? ''}' == 'ia') h,
    ];
    final novos = <dynamic>[
      for (var i = 0; i < trechos.length; i++)
        {
          'id': 'flutter-${lei.tabela}::$numero::$i',
          ...trechos[i].paraJson(),
        },
      ...preservados,
    ];
    if (novos.isEmpty) {
      await db
          .from('artigos_grifos')
          .delete()
          .eq('user_id', uid)
          .eq('tabela_codigo', lei.tabela)
          .eq('numero_artigo', numero);
    } else {
      await db.from('artigos_grifos').upsert({
        'user_id': uid,
        'tabela_codigo': lei.tabela,
        'numero_artigo': numero,
        'artigo_id': '${lei.tabela}::$numero',
        'highlights': novos,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,tabela_codigo,numero_artigo');
    }
    return true;
  } catch (_) {
    return false;
  }
}

Future<List<GrifoTrechoVacatio>?> lerTrechosGrifoContaVacatio(
    Lei lei, Artigo artigo) async {
  final db = clienteContaVacatio();
  final uid = db?.auth.currentUser?.id;
  if (db == null || uid == null) return null;
  try {
    final dados = await db
        .from('artigos_grifos')
        .select('highlights')
        .eq('user_id', uid)
        .eq('tabela_codigo', lei.tabela)
        .eq('numero_artigo', numeroArtigoContaVacatio(artigo))
        .maybeSingle();
    final destaques = dados?['highlights'];
    if (destaques is! List) return const [];
    return [
      for (final d in destaques)
        if (d is Map)
          GrifoTrechoVacatio.deJson(Map<String, dynamic>.from(d))
    ].where((g) => g.fim > g.inicio && g.origem != 'ia').toList();
  } catch (_) {
    return null;
  }
}

/// Historico em artigos_visualizacoes, igual a registrarArtigoRecente e
/// pushRecente do real. Sem login nao grava nada na conta.
Future<bool> registrarRecenteVacatio(Lei lei, [Artigo? artigo]) async {
  final db = clienteContaVacatio();
  final uid = db?.auth.currentUser?.id;
  if (db == null || uid == null) return false;
  try {
    await db.from('artigos_visualizacoes').insert({
      'user_id': uid,
      'tabela_codigo': lei.tabela,
      'numero_artigo':
          artigo == null ? 'CAPA' : numeroArtigoContaVacatio(artigo),
      'origem': artigo == null ? 'leis_recentes' : 'artigo_recente',
      'visualizado_em': DateTime.now().toUtc().toIso8601String(),
    });
    return true;
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'meu_espaco');
    return false;
  }
}

/// Busca os últimos artigos visualizados desta lei na conta do Supabase
/// (`artigos_visualizacoes`), deduplicados e ordenados do mais recente ao mais antigo.
Future<List<String>?> carregarRecentesLeiSupabase(Lei lei,
    {int limite = 15}) async {
  final db = clienteContaVacatio();
  final uid = db?.auth.currentUser?.id;
  if (db == null || uid == null) return null;
  try {
    final linhas = await db
        .from('artigos_visualizacoes')
        .select('numero_artigo')
        .eq('user_id', uid)
        .eq('tabela_codigo', lei.tabela)
        .neq('numero_artigo', 'CAPA')
        .order('visualizado_em', ascending: false)
        .limit(limite * 4);
    final resultado = <String>[];
    for (final l in (linhas as List)) {
      final num = (l as Map)['numero_artigo']?.toString().trim() ?? '';
      if (num.isEmpty || resultado.contains(num)) continue;
      resultado.add(num);
      if (resultado.length >= limite) break;
    }
    return resultado;
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'meu_espaco');
    return null;
  }
}

Future<void> abrirItemContaVacatio(
    BuildContext context, ItemContaVacatio item) async {
  final lei = leiDoItemContaVacatio(item.tabela);
  if (lei == null) return;
  if (item.ehCapa) {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => TelaLeiAberta(lei: lei)));
    return;
  }
  final artigos = await LeisEmbutidas.carregar(lei);
  if (!context.mounted) return;
  String limpar(String numero) =>
      normalizarBuscaLei(numero.replaceAll('Art.', ''))
      .replaceAll('º', '')
      .replaceAll('.', '')
      .trim();
  final alvo = limpar(item.numeroArtigo);
  Artigo? artigo;
  for (final a in artigos) {
    if (limpar(a.numero) == alvo) {
      artigo = a;
      break;
    }
  }
  if (artigo == null) {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => TelaLeiAberta(lei: lei)));
    return;
  }
  unawaited(registrarRecenteVacatio(lei, artigo));
  abrirArtigoFolhaVacatio(context, lei, artigo, artigos);
}

Color corDoGrifoVacatio(String bruta) {
  final rgba = RegExp(r'rgba?\((\d+),\s*(\d+),\s*(\d+)').firstMatch(bruta);
  if (rgba != null) {
    return Color.fromARGB(255, int.parse(rgba.group(1)!),
        int.parse(rgba.group(2)!), int.parse(rgba.group(3)!));
  }
  final hex = bruta.replaceAll('#', '');
  if (hex.length == 6) {
    final valor = int.tryParse(hex, radix: 16);
    if (valor != null) return Color(0xFF000000 | valor);
  }
  return const Color(0xFFEAB308);
}

String tempoRelativoVacatio(DateTime data) {
  final diff = DateTime.now().difference(data);
  if (diff.inMinutes < 1) return 'agora';
  if (diff.inMinutes < 60) return 'há ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'há ${diff.inHours}h';
  if (diff.inDays < 7) return 'há ${diff.inDays}d';
  return '${data.day.toString().padLeft(2, '0')}/'
      '${data.month.toString().padLeft(2, '0')}/${data.year}';
}

({
  String titulo,
  IconData icone,
  Color cor,
  String vazio,
  String dica
}) _visualTipoMeuEspaco(TipoItemMeuEspaco tipo) => switch (tipo) {
          TipoItemMeuEspaco.favorito => (
              titulo: 'Meus Favoritos',
              icone: Icons.bookmark_border,
              cor: corPrincipal,
              vazio: 'Você ainda não favoritou nada.',
          dica: 'Ao ler um artigo, toque no coração para adicioná-lo aqui.',
            ),
          TipoItemMeuEspaco.grifo => (
              titulo: 'Meus grifos',
              icone: Icons.highlight_outlined,
              cor: corPrincipal,
              vazio: 'Você ainda não grifou nada.',
              dica: 'Ao ler um artigo, selecione o texto para destacar.',
            ),
          TipoItemMeuEspaco.recente => (
              titulo: 'Recentes',
              icone: Icons.schedule,
              cor: corPrincipal,
              vazio: 'Sem leis recentes',
              dica: 'Abra qualquer lei e ela aparecerá aqui para acesso rápido.',
            ),
        };

/// Lista de um tipo do Meu Espaco, agrupada por lei, com filtro, excluir
/// com desfazer e clique abrindo o artigo, igual a Favoritos.tsx,
/// Grifos.tsx e RecentesOverlay do real.
class TelaItensContaVacatio extends StatefulWidget {
  const TelaItensContaVacatio(
      {super.key, required this.tipo, this.fonte, this.iniciais});
  final TipoItemMeuEspaco tipo;
  final FonteMeuEspacoVacatio? fonte;
  final List<ItemContaVacatio>? iniciais;
  @override
  State<TelaItensContaVacatio> createState() => _TelaItensContaVacatioState();
}

class _TelaItensContaVacatioState extends State<TelaItensContaVacatio> {
  late final FonteMeuEspacoVacatio _fonte =
      widget.fonte ?? FonteMeuEspacoSupabase();
  List<ItemContaVacatio> _itens = const [];
  bool _carregando = true;
  bool _erro = false;
  String _filtro = '';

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
    setState(() {
      _carregando = true;
      _erro = false;
    });
    try {
      final lista = await _fonte.listar(widget.tipo).comPrazoHonesto();
      if (mounted) {
        setState(() {
          _itens = lista;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _carregando = false;
          _erro = true;
        });
      }
    }
  }

  List<ItemContaVacatio> get _filtrados {
    final termo = normalizarBuscaLei(_filtro);
    if (termo.isEmpty) return _itens;
    return _itens.where((item) {
      final lei = leiDoItemContaVacatio(item.tabela);
      return normalizarBuscaLei(
              '${lei?.nome ?? item.tabela} ${lei?.sigla ?? ''} ${item.numeroArtigo} ${item.preview}')
          .contains(termo);
    }).toList();
  }

  Future<void> _excluir(ItemContaVacatio item) async {
    final indice = _itens.indexOf(item);
    setState(() => _itens = [..._itens]..remove(item));
    try {
      await _fonte.excluir(item);
    } catch (_) {
      if (mounted) {
        setState(() => _itens = [..._itens]..insert(indice, item));
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Não foi possível excluir.')));
      }
      return;
    }
    if (!mounted) return;
    final rotulo = switch (widget.tipo) {
      TipoItemMeuEspaco.favorito => 'Favorito removido.',
      TipoItemMeuEspaco.grifo => 'Grifo removido.',
      TipoItemMeuEspaco.recente => 'Removido do histórico.',
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(rotulo),
      action: SnackBarAction(
        label: 'Desfazer',
        onPressed: () async {
          await _fonte.restaurar(item);
          if (mounted) {
            setState(() => _itens = [..._itens]
              ..insert(indice.clamp(0, _itens.length), item));
          }
        },
      ),
    ));
  }

  Widget _cartao(ItemContaVacatio item) {
    final lei = leiDoItemContaVacatio(item.tabela);
    final corSelo = switch (widget.tipo) {
      TipoItemMeuEspaco.favorito => const Color(0xFFEAB308),
      TipoItemMeuEspaco.grifo => corDoGrifoVacatio(item.corGrifo),
      TipoItemMeuEspaco.recente => const Color(0xFFE8B93A),
    };
    final titulo =
        item.ehCapa ? (lei?.nome ?? item.tabela) : 'Art. ${item.numeroArtigo}';
    final subtitulo = switch (widget.tipo) {
      TipoItemMeuEspaco.favorito => item.preview,
      TipoItemMeuEspaco.grifo =>
        item.preview.isEmpty ? 'Grifo salvo' : '"${item.preview}"',
      TipoItemMeuEspaco.recente =>
        '${lei == null ? 'Norma completa' : descricaoNumeroAnoLei(lei)} · ${tempoRelativoVacatio(item.data)}',
    };
    return LinhaDeslizarMotionEstudos(
      key: ValueKey(item.chave),
      corSuperficie: Colors.transparent,
      acaoFim: AcaoDeslizarMotion(
        icone: Icons.delete_outline,
        rotulo: 'Excluir',
        cor: corPrincipal,
        removeItem: true,
        aoAcionar: () => _excluir(item),
      ),
      filho: Card(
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
                  color: widget.tipo == TipoItemMeuEspaco.grifo
                      ? corSelo
                      : corSelo.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: widget.tipo == TipoItemMeuEspaco.recente
                    ? Icon(Icons.description_outlined, color: corSelo, size: 20)
                    : Text('Art.',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: widget.tipo == TipoItemMeuEspaco.grifo
                                ? Colors.white
                                : corSelo)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w400)),
                      if (subtitulo.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(subtitulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, color: corMutedTexto)),
                        ),
                    ]),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    size: 20, color: corMutedTexto),
                tooltip: 'Excluir',
                onPressed: () => _excluir(item),
              ),
              const Icon(Icons.chevron_right, size: 16, color: corMutedTexto),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visual = _visualTipoMeuEspaco(widget.tipo);
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final filtrados = _filtrados;
    final grupos = <String, List<ItemContaVacatio>>{};
    for (final item in filtrados) {
      (grupos[item.tabela] ??= []).add(item);
    }
    return Scaffold(
      appBar: AppBar(
        leadingWidth: desktop ? null : larguraLeadingBotaoVoltarEstudos,
        leading: desktop
            ? null
            : leadingBotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
        title: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: visual.cor.withValues(alpha: .15),
                shape: BoxShape.circle),
            child: Icon(visual.icone, color: visual.cor, size: 20),
          ),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(visual.titulo,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            Row(mainAxisSize: MainAxisSize.min, children: [
              ContadorRolanteMotionEstudos(
                valor: _itens.length,
                estilo: const TextStyle(fontSize: 12, color: corMutedTexto),
              ),
              Text(' ${_itens.length == 1 ? 'item' : 'itens'}',
                  style: const TextStyle(fontSize: 12, color: corMutedTexto)),
            ]),
          ]),
        ]),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: desktop ? 1024 : 672),
          child: _carregando
              ? const Center(child: CircularProgressIndicator())
              : _erro
                  ? ErroCarregamentoHonestoEstudos(
                      mensagem:
                          'Não consegui ler seu espaço agora. Confira a conexão.',
                      aoTentarDeNovo: _carregar,
                    )
              : Builder(builder: (context) {
                  // Linhas achatadas, busca, vazio, cabecalho de
                  // grupo e cards, para o builder montar so o
                  // perto da tela. Grupo e desenho iguais.
                  final linhas = <Widget Function()>[
                    () => TextField(
                          onChanged: (v) => setState(() => _filtro = v),
                          decoration: InputDecoration(
                            hintText:
                                'Filtrar ${visual.titulo.toLowerCase()}',
                            prefixIcon: const Icon(Icons.search, size: 20),
                            isDense: true,
                          ),
                        ),
                    () => const SizedBox(height: 16),
                    if (filtrados.isEmpty)
                      () => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: EstadoVazioMotionEstudos(
                              titulo: visual.vazio,
                              mensagem: visual.dica,
                              corDestaque: visual.cor,
                              tamanhoIlustracao: 110,
                            ),
                          ),
                    for (final entrada in grupos.entries) ...[
                      () => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(children: [
                              Text(
                                (leiDoItemContaVacatio(entrada.key)?.sigla ??
                                        entrada.key)
                                    .toUpperCase(),
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: .8,
                                    color: corMutedTexto),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                    color: corMuted,
                                    borderRadius: BorderRadius.circular(999)),
                                child: Text('${entrada.value.length}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w400,
                                        color: corMutedTexto)),
                              ),
                            ]),
                          ),
                      for (final item in entrada.value)
                        () => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _cartao(item),
                            ),
                      () => const SizedBox(height: 12),
                    ],
                  ];
                  return ListView.builder(
                    cacheExtent: 900,
                    padding: EdgeInsets.fromLTRB(
                        desktop ? 24 : 16, 16, desktop ? 24 : 16, 48),
                    itemCount: linhas.length,
                    itemBuilder: (context, indice) => linhas[indice](),
                  );
                }),
        ),
      ),
    );
  }
}

/// Meu Espaco do PessoalSheet real: acesso rapido e minha atividade com
/// favoritos, grifos e recentes da conta juntos, mais novo primeiro.
class TelaMeuEspacoVacatio extends StatefulWidget {
  const TelaMeuEspacoVacatio({super.key, this.fonte, this.iniciais});
  final FonteMeuEspacoVacatio? fonte;
  final List<ItemContaVacatio>? iniciais;
  @override
  State<TelaMeuEspacoVacatio> createState() => _TelaMeuEspacoVacatioState();
}

class _TelaMeuEspacoVacatioState extends State<TelaMeuEspacoVacatio> {
  late final FonteMeuEspacoVacatio _fonte =
      widget.fonte ?? FonteMeuEspacoSupabase();
  List<ItemContaVacatio> _itens = const [];
  bool _carregando = true;
  bool _erro = false;
  bool _parcial = false;
  String _filtro = '';
  // Limite visual da atividade: monta 30 itens por vez, com
  // Mostrar mais para o resto, em vez da coluna inteira.
  static const _passoAtividade = 30;
  int _limiteAtividade = _passoAtividade;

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
    setState(() {
      _carregando = true;
      _erro = false;
      _parcial = false;
    });
    // Cada tipo com prazo proprio: um tipo travado nao apaga os
    // outros, e falha total vira erro honesto, nunca zero falso.
    var falhas = 0;
    final listas = await Future.wait([
      for (final tipo in TipoItemMeuEspaco.values)
        _fonte.listar(tipo).comPrazoHonesto().catchError((_) {
          falhas++;
          return <ItemContaVacatio>[];
        }),
    ]);
    if (!mounted) return;
    setState(() {
      _itens = [for (final lista in listas) ...lista]
        ..sort((a, b) => b.data.compareTo(a.data));
      _carregando = false;
      _erro = falhas == TipoItemMeuEspaco.values.length;
      _parcial = falhas > 0 && !_erro;
    });
  }

  List<ItemContaVacatio> get _filtrados {
    final termo = normalizarBuscaLei(_filtro);
    if (termo.isEmpty) return _itens;
    return _itens.where((item) {
      final lei = leiDoItemContaVacatio(item.tabela);
      return normalizarBuscaLei(
              '${lei?.nome ?? item.tabela} ${lei?.sigla ?? ''} ${item.numeroArtigo} ${item.preview}')
          .contains(termo);
    }).toList();
  }

  void _abrirTipo(TipoItemMeuEspaco tipo) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TelaItensContaVacatio(
          tipo: tipo,
          fonte: _fonte,
          iniciais: widget.iniciais?.where((i) => i.tipo == tipo).toList(),
        ),
      ),
    ).then((_) {
      if (widget.iniciais == null) _carregar();
    });
  }

  Widget _atalho(String rotulo, IconData icone, String detalhe,
          VoidCallback aoTocar) =>
      Card(
        margin: EdgeInsets.zero,
        child: ToqueMolaMotionEstudos(
          aoTocar: aoTocar,
          rotulo: rotulo,
          filho: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icone, color: corPrincipal, size: 20),
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rotulo,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w400)),
                        Text(detalhe,
                            style: const TextStyle(
                                fontSize: 11, color: corMutedTexto)),
                      ]),
                ]),
          ),
        ),
      );

  Widget _linhaAtividade(ItemContaVacatio item, int indice, int total) {
    final lei = leiDoItemContaVacatio(item.tabela);
    final rotulo = switch (item.tipo) {
      TipoItemMeuEspaco.favorito => 'Artigo favorito',
      TipoItemMeuEspaco.grifo => 'Grifo',
      TipoItemMeuEspaco.recente => 'Lei acessada',
    };
    final icone = switch (item.tipo) {
      TipoItemMeuEspaco.favorito => Icons.star_border,
      TipoItemMeuEspaco.grifo => Icons.highlight_outlined,
      TipoItemMeuEspaco.recente => Icons.balance_outlined,
    };
    final primeiro = indice == 0;
    final ultimo = indice == total - 1;
    final raio = BorderRadius.vertical(
      top: primeiro ? const Radius.circular(16) : Radius.zero,
      bottom: ultimo ? const Radius.circular(16) : Radius.zero,
    );
    // Segmento do card unico de antes: mesma superficie, mesmo
    // contorno externo e mesmo divisor, montado pelo builder so
    // perto da tela em vez da coluna inteira de filtrados.
    return Container(
      decoration: BoxDecoration(
        color: corCard,
        borderRadius: raio,
        border: Border(
          left: const BorderSide(color: corBorda),
          right: const BorderSide(color: corBorda),
          top: primeiro
              ? const BorderSide(color: corBorda)
              : BorderSide.none,
          bottom:
              ultimo ? const BorderSide(color: corBorda) : BorderSide.none,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: raio,
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          if (!primeiro) const Divider(height: 1),
          ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: corMuted, borderRadius: BorderRadius.circular(12)),
              child: Icon(icone, color: corPrincipal, size: 20),
            ),
            title: Text(
              item.ehCapa
                  ? (lei?.nome ?? item.tabela)
                  : 'Art. ${item.numeroArtigo}, ${lei?.sigla ?? item.tabela}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
            ),
            subtitle: Text(
              '$rotulo · ${tempoRelativoVacatio(item.data)}'
              '${item.preview.isEmpty ? '' : '\n${item.preview}'}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right,
                size: 16, color: corMutedTexto),
            onTap: () => abrirItemContaVacatio(context, item),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 24.0 : 16.0;
    final filtrados = _filtrados;
    // Contagens dos atalhos numa passagem so, nao uma varredura
    // por atalho a cada build.
    var totalFavoritos = 0;
    var totalGrifos = 0;
    var totalRecentes = 0;
    for (final item in _itens) {
      switch (item.tipo) {
        case TipoItemMeuEspaco.favorito:
          totalFavoritos++;
        case TipoItemMeuEspaco.grifo:
          totalGrifos++;
        case TipoItemMeuEspaco.recente:
          totalRecentes++;
      }
    }
    final atalhos = <Widget>[
                _atalho(
                    'Meus artigos',
                    Icons.description_outlined,
                    '$totalFavoritos favoritos',
                    () => _abrirTipo(TipoItemMeuEspaco.favorito)),
                _atalho(
                    'Meus grifos',
                    Icons.highlight_outlined,
                    '$totalGrifos grifos',
                    () => _abrirTipo(TipoItemMeuEspaco.grifo)),
                _atalho(
                    'Recentes',
                    Icons.schedule,
                    '$totalRecentes no histórico',
                    () => _abrirTipo(TipoItemMeuEspaco.recente)),
                _atalho('Minhas anotações',
                    Icons.sticky_note_2_outlined, 'Da sua conta', () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const TelaAnotacoesVacatio()));
                }),
                _atalho('Minhas leis', Icons.balance_outlined,
                    'Favoritas e recentes', () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const TelaMinhasLeisVacatio()));
                }),
                _atalho('Meus livros', Icons.menu_book_outlined,
                    'Da Biblioteca', () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const TelaMeusLivrosVacatio()));
                }),
                _atalho(
                    'Meus filmes', Icons.movie_outlined, 'Filmes Jurídicos',
                    () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const TelaMeusFilmesVacatio()));
                }),
                _atalho(
                    'Meus avisos',
                    Icons.notifications_active_outlined,
                    'Agendados', () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const TelaMeusAvisosVacatio()));
                }),
                _atalho('Minhas jurisprudências', Icons.gavel_outlined,
                    'Favoritas', () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const TelaMinhasJurisprudenciasVacatio()));
                }),
                _atalho('Filmes favoritos', Icons.local_movies_outlined,
                    'Quero ver, assistindo e já vi', () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const TelaFilmesJuridicosDeferred(abaInicial: 'favoritos')));
                }),
                _atalho('Meus Lembretes', Icons.alarm_outlined,
                    'De leitura e estudo', () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const TelaMeusLembretesVacatio()));
                }),
    ];
    return Scaffold(
      appBar: AppBar(
        leadingWidth: desktop ? null : larguraLeadingBotaoVoltarEstudos,
        leading: desktop
            ? null
            : leadingBotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
        title: const Text('Meu Espaço'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: desktop ? 1024 : 672),
          child: _carregando
              ? const Center(child: CircularProgressIndicator())
              : _erro
                  ? ErroCarregamentoHonestoEstudos(
                      mensagem:
                          'Não consegui ler seu espaço agora. Confira a conexão.',
                      aoTentarDeNovo: _carregar,
                    )
                  : ListView(
                      padding:
                          EdgeInsets.fromLTRB(margem, 16, margem, 48),
                      children: [
                        if (_parcial) ...[
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Parte do seu espaço não carregou agora. O que aparece abaixo pode estar incompleto.',
                                  style: TextStyle(color: corMutedTexto),
                                ),
                              ),
                              TextButton(
                                onPressed: _carregar,
                                child: const Text('Tentar de novo'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                        const Text('ACESSO RÁPIDO',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: .8,
                                color: corMutedTexto)),
                        const SizedBox(height: 8),
                        // Grade fixa de 11 atalhos, o unico
                        // shrinkWrap que ja existia nesta tela.
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.05,
                          children: atalhos,
                        ),
                        const SizedBox(height: 24),
                        const Text('MINHA ATIVIDADE',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: .8,
                                color: corMutedTexto)),
                        const SizedBox(height: 8),
                        TextField(
                          onChanged: (v) => setState(() {
                            _filtro = v;
                            _limiteAtividade = _passoAtividade;
                          }),
                          decoration: const InputDecoration(
                            hintText: 'Filtrar minha atividade',
                            prefixIcon: Icon(Icons.search, size: 20),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (filtrados.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              border: Border.all(color: corBorda),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const EstadoVazioMotionEstudos(
                              titulo: 'Ainda não há atividade.',
                              mensagem:
                                  'Favorite artigos, faça anotações e grifos, tudo aparece aqui.',
                              corDestaque: corPrincipal,
                              tamanhoIlustracao: 100,
                            ),
                          )
                        else ...[
                          Column(children: [
                            for (var i = 0;
                                i < filtrados.length &&
                                    i < _limiteAtividade;
                                i++)
                              _linhaAtividade(
                                  filtrados[i], i, filtrados.length),
                          ]),
                          if (filtrados.length > _limiteAtividade)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Center(
                                child: TextButton(
                                  key: const Key(
                                      'meu-espaco-mostrar-mais'),
                                  onPressed: () => setState(() =>
                                      _limiteAtividade +=
                                          _passoAtividade),
                                  child: Text(
                                      'Mostrar mais (${filtrados.length - _limiteAtividade} restantes)'),
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
        ),
      ),
    );
  }
}
