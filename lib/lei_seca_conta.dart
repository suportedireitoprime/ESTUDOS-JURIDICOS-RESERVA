// Lei Seca na conta, ordem de Wesley em 2026-12-23.
//
// Favorito, recente e plays moram na tabela
// lei_seca_audio_progresso do Supabase Estudos, uma linha por
// pessoa, lei e artigo, RLS so do dono. O aparelho continua
// como reserva offline, nunca como verdade unica. Em Alta vem
// da funcao lei_seca_audio_em_alta, soma de todos os usuarios
// so com agregado por artigo, sem expor quem ouviu.
import 'package:supabase_flutter/supabase_flutter.dart';

import 'paginacao_postgrest.dart';
import 'registro_erros.dart' show registrarErroEstudos;

/// Um artigo ouvido ou favoritado na conta.
class ItemLeiSecaConta {
  const ItemLeiSecaConta({
    required this.slug,
    required this.artigo,
    this.favorito = false,
    this.plays = 0,
    this.ultimoPlayEm,
    this.posicaoSegundos = 0,
    this.duracaoSegundos = 0,
    this.concluido = false,
  });
  final String slug;
  final String artigo;
  final bool favorito;
  final int plays;
  final DateTime? ultimoPlayEm;

  /// Progresso real do audio, salvo na conta, regra 465.
  final double posicaoSegundos;
  final double duracaoSegundos;
  final bool concluido;

  double get fracao => duracaoSegundos <= 0
      ? (concluido ? 1 : 0)
      : (posicaoSegundos / duracaoSegundos).clamp(0, 1).toDouble();

  /// Mesmo id do favorito do aparelho, slug-Art. N.
  String get id => '$slug-Art. $artigo';
}

/// Estado da conta para a tela da Lei Seca.
class EstadoLeiSecaConta {
  const EstadoLeiSecaConta({
    this.itens = const [],
    this.emAlta = const [],
    this.logado = false,
  });

  /// Linhas da pessoa, recente primeiro.
  final List<ItemLeiSecaConta> itens;

  /// Em Alta de todos os usuarios: slug, artigo, ouvintes e
  /// plays somados, ja na ordem do banco.
  final List<({String slug, String artigo, int ouvintes, int plays})> emAlta;
  final bool logado;

  Set<String> get favoritos => {
    for (final item in itens)
      if (item.favorito) item.id,
  };

  List<ItemLeiSecaConta> get recentes => [
    for (final item in itens)
      if (item.ultimoPlayEm != null && item.plays > 0) item,
  ];

  int get totalPlays => itens.fold(0, (soma, item) => soma + item.plays);

  int get leisOuvidas => recentes.map((item) => item.slug).toSet().length;
}

SupabaseClient? _cliente() {
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}

String? _uid() {
  try {
    return _cliente()?.auth.currentUser?.id;
  } catch (_) {
    return null;
  }
}

/// Le favorito, recente e desempenho da conta e o Em Alta
/// agregado. Sem sessao ou sem rede devolve estado vazio
/// honesto e a tela usa a reserva do aparelho.
Future<EstadoLeiSecaConta> carregarLeiSecaConta() async {
  final cliente = _cliente();
  final uid = _uid();
  if (cliente == null || uid == null) return const EstadoLeiSecaConta();
  try {
    // Completo por range: favorito, recente e desempenho
    // derivam desta lista, e o teto de 200 recentes escondia
    // favorito antigo e cortava plays e leis ouvidas.
    final linhas = await paginarPostgrest(
      (inicio, fim) => cliente
          .from('lei_seca_audio_progresso')
          .select(
            'slug,artigo,favorito,plays,ultimo_play_em,posicao_segundos,duracao_segundos,concluido',
          )
          .eq('user_id', uid)
          .order('ultimo_play_em', ascending: false, nullsFirst: false)
          .order('slug', ascending: true)
          .order('artigo', ascending: true)
          .range(inicio, fim),
    );
    final itens = <ItemLeiSecaConta>[
      for (final linha in linhas as List)
        ItemLeiSecaConta(
          slug: '${(linha as Map)['slug']}',
          artigo: '${linha['artigo']}',
          favorito: linha['favorito'] == true,
          plays: (linha['plays'] as num?)?.toInt() ?? 0,
          ultimoPlayEm: DateTime.tryParse('${linha['ultimo_play_em'] ?? ''}'),
          posicaoSegundos: (linha['posicao_segundos'] as num?)?.toDouble() ?? 0,
          duracaoSegundos: (linha['duracao_segundos'] as num?)?.toDouble() ?? 0,
          concluido: linha['concluido'] == true,
        ),
    ];
    var emAlta =
        const <({String slug, String artigo, int ouvintes, int plays})>[];
    try {
      final alta = await cliente.rpc(
        'lei_seca_audio_em_alta',
        params: {'p_limite': 25},
      );
      emAlta = [
        for (final linha in alta as List)
          (
            slug: '${(linha as Map)['slug']}',
            artigo: '${linha['artigo']}',
            ouvintes: (linha['ouvintes'] as num?)?.toInt() ?? 0,
            plays: (linha['plays'] as num?)?.toInt() ?? 0,
          ),
      ];
    } catch (erro, pilha) {
      registrarErroEstudos(erro, pilha, 'lei-seca-em-alta-conta');
    }
    return EstadoLeiSecaConta(itens: itens, emAlta: emAlta, logado: true);
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'lei-seca-carregar-conta');
    return const EstadoLeiSecaConta(logado: true);
  }
}

/// Liga ou desliga o favorito na conta. Devolve false sem
/// sessao ou sem rede, e a tela mantem a reserva do aparelho.
Future<bool> gravarFavoritoLeiSecaConta(
  String slug,
  String artigo,
  bool favorito,
) async {
  final cliente = _cliente();
  final uid = _uid();
  if (cliente == null || uid == null) return false;
  try {
    await cliente.from('lei_seca_audio_progresso').upsert({
      'user_id': uid,
      'slug': slug,
      'artigo': artigo,
      'favorito': favorito,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,slug,artigo');
    return true;
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'lei-seca-favorito-conta');
    return false;
  }
}

/// Sobe favoritos que so existiam no aparelho para a conta,
/// uma vez por abertura da folha. Nunca apaga da conta o que
/// o aparelho nao tem. Id do aparelho: slug-Art. N.
Future<void> subirFavoritosLeiSecaDoAparelho(Set<String> ids) async {
  final cliente = _cliente();
  final uid = _uid();
  if (cliente == null || uid == null || ids.isEmpty) return;
  try {
    final agora = DateTime.now().toUtc().toIso8601String();
    final linhas = <Map<String, dynamic>>[];
    for (final id in ids) {
      final corte = id.indexOf('-Art. ');
      if (corte <= 0) continue;
      linhas.add({
        'user_id': uid,
        'slug': id.substring(0, corte),
        'artigo': id.substring(corte + 6),
        'favorito': true,
        'updated_at': agora,
      });
    }
    if (linhas.isEmpty) return;
    await cliente
        .from('lei_seca_audio_progresso')
        .upsert(linhas, onConflict: 'user_id,slug,artigo');
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'lei-seca-subir-aparelho');
  }
}

/// Registra o play na conta: soma plays e marca o recente,
/// que alimenta Recentes, Desempenho e o Em Alta de todos.
Future<void> registrarPlayLeiSecaConta(String slug, String artigo) async {
  final cliente = _cliente();
  if (cliente == null || _uid() == null) return;
  try {
    await cliente.rpc(
      'lei_seca_audio_registrar_play',
      params: {'p_slug': slug, 'p_artigo': artigo},
    );
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'lei-seca-play-conta');
  }
}

/// Progresso de uma lei inteira na conta, sem o teto de 200
/// recentes: a folha da Constituicao tem 434 artigos e a
/// barra precisa de todos, regra 465.
Future<List<ItemLeiSecaConta>> carregarProgressoLeiSecaConta(
  String slug,
) async {
  final cliente = _cliente();
  final uid = _uid();
  if (cliente == null || uid == null) return const [];
  try {
    final linhas = await paginarPostgrest(
      (inicio, fim) => cliente
          .from('lei_seca_audio_progresso')
          .select(
            'slug,artigo,favorito,plays,ultimo_play_em,'
            'posicao_segundos,duracao_segundos,concluido',
          )
          .eq('user_id', uid)
          .eq('slug', slug)
          .order('artigo', ascending: true)
          .range(inicio, fim),
    );
    return [
      for (final linha in linhas as List)
        ItemLeiSecaConta(
          slug: '${(linha as Map)['slug']}',
          artigo: '${linha['artigo']}',
          favorito: linha['favorito'] == true,
          plays: (linha['plays'] as num?)?.toInt() ?? 0,
          ultimoPlayEm: DateTime.tryParse('${linha['ultimo_play_em'] ?? ''}'),
          posicaoSegundos: (linha['posicao_segundos'] as num?)?.toDouble() ?? 0,
          duracaoSegundos: (linha['duracao_segundos'] as num?)?.toDouble() ?? 0,
          concluido: linha['concluido'] == true,
        ),
    ];
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'lei-seca-progresso-lei-conta');
    return const [];
  }
}

/// Grava posicao e duracao reais do player na conta. O banco
/// marca concluido aos 95 por cento ou faltando 5 segundos,
/// sem apagar conclusao anterior, regra 465.
Future<void> registrarProgressoLeiSecaConta({
  required String slug,
  required String artigo,
  required double posicaoSegundos,
  required double duracaoSegundos,
}) async {
  final cliente = _cliente();
  if (cliente == null || _uid() == null || duracaoSegundos <= 0) return;
  try {
    await cliente.rpc(
      'lei_seca_audio_registrar_progresso',
      params: {
        'p_slug': slug,
        'p_artigo': artigo,
        'p_posicao_segundos': posicaoSegundos,
        'p_duracao_segundos': duracaoSegundos,
      },
    );
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'lei-seca-progresso-conta');
  }
}

/// Busca propria da Lei Seca: so artigos com audioaula pronta,
/// por numero, epigrafe ou texto, sem misturar outra funcao.
/// Resultado tocado toca play direto, regra 465.
Future<List<Map<String, dynamic>>> buscarArtigosLeiSecaAudio(
  String termo,
) async {
  final cliente = _cliente();
  final limpo = termo.trim().replaceAll(RegExp(r'[%(),*]'), ' ').trim();
  if (cliente == null || limpo.length < 2) return const [];
  try {
    var consulta = cliente
        .from('vade_mecum_artigos')
        // Busca leve, regra 484: resultado so mostra numero,
        // epigrafe e play. Transcricao e estudo descem so do
        // artigo clicado, nao dos 30 resultados.
        .select(
          'numero,epigrafe,texto,audio_url,lei_id,'
          'vade_mecum_leis!inner(slug,nome,categoria)',
        )
        .not('audio_url', 'is', null)
        .neq('audio_url', '');
    final numero = int.tryParse(limpo);
    consulta = numero != null
        ? consulta.eq('numero', '$numero')
        : consulta.or('epigrafe.ilike.%$limpo%,texto.ilike.%$limpo%');
    final linhas = await consulta
        .limit(30)
        .timeout(const Duration(seconds: 12));
    return [
      for (final linha in linhas as List)
        Map<String, dynamic>.from(linha as Map),
    ];
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'lei-seca-busca-artigos-audio');
    return const [];
  }
}

/// Colunas leves da lista de artigos: numero, epigrafe, texto
/// e audio. Transcricao, roteiro e estudo de todos os artigos
/// nao descem para montar a lista, regra 484: abrir a lei
/// baixava o estudo inteiro de centenas de artigos e pesava.
const colunasLevesArtigosLeiSeca =
    'numero,epigrafe,texto,ordem,audio_url,'
    'audio_duracao_segundos';

/// Colunas pesadas de um artigo so, buscadas ao clicar nele.
const colunasEstudoArtigoLeiSeca =
    'numero,epigrafe,texto,audio_url,audio_roteiro,'
    'audio_transcricao,audio_ideia_titulo,audio_ideia_central,'
    'audio_ideia_complemento,audio_resumo_cornell,audio_formula,'
    'audio_termos,audio_exemplo';

Future<String> _leiIdLeiSeca(String slug, String nome) async {
  final cliente = _cliente();
  if (cliente == null) return '';
  // Slug direto, select enxuto so id: vade_mecum_leis real tem
  // slug e nome, sondar tabela_nome e id so gerava erro 400.
  try {
    final linha = await cliente
        .from('vade_mecum_leis')
        .select('id')
        .eq('slug', slug)
        .limit(1)
        .maybeSingle()
        .timeout(const Duration(seconds: 8));
    final id = '${linha?['id'] ?? ''}'.trim();
    if (id.isNotEmpty) return id;
  } catch (_) {
    // Cai para o nome abaixo, sem derrubar a lista.
  }
  if (nome.trim().isNotEmpty) {
    try {
      final linha = await cliente
          .from('vade_mecum_leis')
          .select('id')
          .ilike('nome', nome.trim())
          .limit(1)
          .maybeSingle()
          .timeout(const Duration(seconds: 8));
      return '${linha?['id'] ?? ''}'.trim();
    } catch (_) {
      return '';
    }
  }
  return '';
}

/// Lista leve dos artigos da lei, so o que a lista mostra e o
/// play precisa. Vazio sem rede, quem chamou cai para a busca
/// completa com cache do aparelho.
Future<List<Map<String, dynamic>>> buscarArtigosLeiSecaLeve({
  required String slug,
  String nome = '',
  void Function(List<Map<String, dynamic>> pagina)? aoChegarPagina,
}) async {
  final cliente = _cliente();
  if (cliente == null) return const [];
  try {
    final leiId = await _leiIdLeiSeca(slug, nome);
    if (leiId.isEmpty) return const [];
    // Lei grande passa de 1000 artigos: 400 em 400 com range.
    // A primeira pagina ja entra na tela, o resto chega em
    // segundo plano sem segurar a abertura da folha.
    final linhas = <Map<String, dynamic>>[];
    for (var inicio = 0; ; inicio += 400) {
      final pagina = await cliente
          .from('vade_mecum_artigos')
          .select(colunasLevesArtigosLeiSeca)
          .eq('lei_id', leiId)
          .order('ordem', ascending: true)
          .order('numero', ascending: true)
          .range(inicio, inicio + 399)
          .timeout(const Duration(seconds: 15));
      final lote = [
        for (final linha in pagina as List)
          Map<String, dynamic>.from(linha as Map),
      ];
      linhas.addAll(lote);
      aoChegarPagina?.call(lote);
      if (lote.length < 400) break;
    }
    return linhas;
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'lei-seca-artigos-leve');
    return const [];
  }
}

/// Transcricao e estudo de um artigo so, o clicado, regra 484.
/// Null sem rede ou sem linha: o audio toca do mesmo jeito e a
/// folha mostra o texto do artigo, sem inventar estudo.
Future<Map<String, dynamic>?> buscarEstudoArtigoLeiSeca({
  required String slug,
  required String numero,
}) async {
  final cliente = _cliente();
  if (cliente == null) return null;
  try {
    final leiId = await _leiIdLeiSeca(slug, '');
    if (leiId.isEmpty) return null;
    final linha = await cliente
        .from('vade_mecum_artigos')
        .select(colunasEstudoArtigoLeiSeca)
        .eq('lei_id', leiId)
        .eq('numero', numero)
        .limit(1)
        .maybeSingle()
        .timeout(const Duration(seconds: 12));
    return linha == null ? null : Map<String, dynamic>.from(linha);
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'lei-seca-estudo-artigo');
    return null;
  }
}
