// Audiobooks salvos na conta, ordem de Wesley em 2026-12-23.
//
// Favorito, recente, progresso, plays e segundos ouvidos moram
// na tabela audiobooks_progresso do Supabase Estudos, uma linha
// por pessoa e obra, RLS so do dono. O aparelho continua como
// reserva offline, nunca como verdade unica. Em Alta vem da
// funcao audiobooks_em_alta, soma de todos os usuarios so com
// agregado por obra, sem expor quem ouviu.
import 'package:supabase_flutter/supabase_flutter.dart';

import 'registro_erros.dart' show registrarErroEstudos;

/// Estado da conta para a tela de Audiobooks.
class EstadoAudiobooksConta {
  const EstadoAudiobooksConta({
    this.favoritos = const {},
    this.recentes = const [],
    this.progressos = const {},
    this.plays = const {},
    this.segundosOuvidos = const {},
    this.emAlta = const [],
    this.logado = false,
  });

  final Set<String> favoritos;

  /// Slugs do mais recente para o mais antigo, pelo ultimo play.
  final List<String> recentes;
  final Map<String, double> progressos;
  final Map<String, int> plays;
  final Map<String, double> segundosOuvidos;

  /// Em Alta de todos os usuarios: slug, ouvintes, plays e
  /// segundos somados, ja na ordem do banco.
  final List<({String slug, int ouvintes, int plays, double segundos})>
  emAlta;
  final bool logado;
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

/// Slug da obra a partir do id da faixa do player global.
/// audiobook:<slug> e audiobook:dos-delitos-e-das-penas:<item>
/// viram o slug da obra. Outra faixa devolve null.
String? slugAudiobookDaFaixa(String faixaId) {
  if (!faixaId.startsWith('audiobook:')) return null;
  final resto = faixaId.substring('audiobook:'.length);
  if (resto.isEmpty) return null;
  return resto.split(':').first;
}

/// Le favoritos, recentes, progresso e desempenho da conta e o
/// Em Alta agregado. Sem sessao ou sem rede devolve estado vazio
/// honesto e a tela usa a reserva do aparelho.
Future<EstadoAudiobooksConta> carregarAudiobooksConta() async {
  final cliente = _cliente();
  final uid = _uid();
  if (cliente == null || uid == null) return const EstadoAudiobooksConta();
  try {
    final linhas = await cliente
        .from('audiobooks_progresso')
        .select(
          'slug,favorito,percentual,plays,segundos_ouvidos,ultimo_play_em',
        )
        .eq('user_id', uid)
        .order('ultimo_play_em', ascending: false, nullsFirst: false)
        .limit(100);
    final favoritos = <String>{};
    final recentes = <String>[];
    final progressos = <String, double>{};
    final plays = <String, int>{};
    final segundos = <String, double>{};
    for (final linha in linhas as List) {
      final mapa = Map<String, dynamic>.from(linha as Map);
      final slug = '${mapa['slug']}';
      if (mapa['favorito'] == true) favoritos.add(slug);
      if (mapa['ultimo_play_em'] != null) recentes.add(slug);
      final percentual = (mapa['percentual'] as num?)?.toDouble() ?? 0;
      if (percentual > 0) progressos[slug] = percentual.clamp(0.0, 1.0);
      plays[slug] = (mapa['plays'] as num?)?.toInt() ?? 0;
      segundos[slug] = (mapa['segundos_ouvidos'] as num?)?.toDouble() ?? 0;
    }
    var emAlta =
        const <({String slug, int ouvintes, int plays, double segundos})>[];
    try {
      final alta = await cliente.rpc(
        'audiobooks_em_alta',
        params: {'p_limite': 25},
      );
      emAlta = [
        for (final linha in alta as List)
          (
            slug: '${(linha as Map)['slug']}',
            ouvintes: (linha['ouvintes'] as num?)?.toInt() ?? 0,
            plays: (linha['plays'] as num?)?.toInt() ?? 0,
            segundos: (linha['segundos_ouvidos'] as num?)?.toDouble() ?? 0,
          ),
      ];
    } catch (erro, pilha) {
      registrarErroEstudos(erro, pilha, 'audiobooks-em-alta-conta');
    }
    return EstadoAudiobooksConta(
      favoritos: favoritos,
      recentes: recentes,
      progressos: progressos,
      plays: plays,
      segundosOuvidos: segundos,
      emAlta: emAlta,
      logado: true,
    );
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'audiobooks-carregar-conta');
    return const EstadoAudiobooksConta(logado: true);
  }
}

/// Liga ou desliga o favorito na conta. Devolve false sem sessao
/// ou sem rede, e a tela mantem a reserva do aparelho.
Future<bool> gravarFavoritoAudiobookConta(String slug, bool favorito) async {
  final cliente = _cliente();
  final uid = _uid();
  if (cliente == null || uid == null) return false;
  try {
    await cliente.from('audiobooks_progresso').upsert({
      'user_id': uid,
      'slug': slug,
      'favorito': favorito,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,slug');
    return true;
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'audiobooks-favorito-conta');
    return false;
  }
}

/// Sobe favoritos e recentes que so existiam no aparelho para a
/// conta, uma vez por abertura da tela. Nunca apaga da conta o
/// que o aparelho nao tem.
Future<void> subirAudiobooksDoAparelho({
  required Set<String> favoritosAparelho,
  required List<String> recentesAparelho,
}) async {
  final cliente = _cliente();
  final uid = _uid();
  if (cliente == null || uid == null) return;
  try {
    final agora = DateTime.now().toUtc();
    final linhas = <Map<String, dynamic>>[
      for (final slug in favoritosAparelho)
        {
          'user_id': uid,
          'slug': slug,
          'favorito': true,
          'updated_at': agora.toIso8601String(),
        },
      for (var i = 0; i < recentesAparelho.length; i++)
        {
          'user_id': uid,
          'slug': recentesAparelho[i],
          'ultimo_play_em': agora
              .subtract(Duration(minutes: recentesAparelho.length - i))
              .toIso8601String(),
          'updated_at': agora.toIso8601String(),
        },
    ];
    if (linhas.isEmpty) return;
    // Recente do aparelho nao pode sobrescrever favorito da
    // conta nem play real mais novo: sobe so o que falta, com
    // insert ignorando conflito, e favorito em upsert proprio.
    final favoritos = linhas.where((l) => l.containsKey('favorito')).toList();
    final recentes = linhas.where((l) => !l.containsKey('favorito')).toList();
    if (favoritos.isNotEmpty) {
      await cliente
          .from('audiobooks_progresso')
          .upsert(favoritos, onConflict: 'user_id,slug');
    }
    if (recentes.isNotEmpty) {
      await cliente
          .from('audiobooks_progresso')
          .upsert(
            recentes,
            onConflict: 'user_id,slug',
            ignoreDuplicates: true,
          );
    }
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'audiobooks-subir-aparelho');
  }
}

/// Registra o play na conta: soma plays e marca o recente, que
/// alimenta Recentes, Desempenho e o Em Alta de todos.
Future<void> registrarPlayAudiobookConta(String slug) async {
  final cliente = _cliente();
  if (cliente == null || _uid() == null) return;
  try {
    await cliente.rpc('audiobooks_registrar_play', params: {'p_slug': slug});
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'audiobooks-play-conta');
  }
}

/// Registra progresso e segundos ouvidos desde o ultimo registro.
Future<void> registrarProgressoAudiobookConta({
  required String slug,
  required Duration posicao,
  required Duration duracao,
  required Duration ouvidosDesdeUltimo,
}) async {
  final cliente = _cliente();
  if (cliente == null || _uid() == null || duracao.inMilliseconds <= 0) {
    return;
  }
  try {
    await cliente.rpc(
      'audiobooks_registrar_progresso',
      params: {
        'p_slug': slug,
        'p_posicao_segundos': posicao.inMilliseconds / 1000,
        'p_duracao_segundos': duracao.inMilliseconds / 1000,
        'p_segundos_ouvidos': ouvidosDesdeUltimo.inMilliseconds / 1000,
      },
    );
  } catch (erro, pilha) {
    registrarErroEstudos(erro, pilha, 'audiobooks-progresso-conta');
  }
}
