// Modelo leve dos posts resumidos usado no deep link, separado
// de feed_desktop.dart na leva deferred de 2026-12-23.
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';

String _txt(Object? v) => v?.toString().trim() ?? '';

/// Post da tabela posts_resumidos, mesmo formato do
/// PostsResumidosViewer.tsx.
class PostResumidoFeed {
  const PostResumidoFeed({
    required this.id,
    required this.titulo,
    this.subtitulo = '',
    this.capaUrl = '',
    this.slides = const [],
    this.totalSlides = 0,
  });
  final String id;
  final String titulo;
  final String subtitulo;
  final String capaUrl;
  final List<String> slides;
  final int totalSlides;

  int get totalEfetivo =>
      slides.isNotEmpty ? slides.length : (totalSlides > 0 ? totalSlides : 1);

  factory PostResumidoFeed.deLinha(Map<String, dynamic> r) {
    final slides = <String>[];
    final bruto = r['slides'];
    if (bruto is List) {
      slides.addAll(bruto.map(_txt).where((e) => e.isNotEmpty));
    }
    return PostResumidoFeed(
      id: _txt(r['id']),
      titulo: _txt(r['titulo']),
      subtitulo: _txt(r['subtitulo']),
      capaUrl: _txt(r['capa_url']),
      slides: slides,
      totalSlides: r['total_slides'] is num
          ? (r['total_slides'] as num).toInt()
          : int.tryParse(_txt(r['total_slides'])) ?? 0,
    );
  }
}

/// Posts resumidos da tabela, mesma consulta do carrossel real.
/// Tabela ausente ou erro devolve lista vazia e a secao some.
Future<List<PostResumidoFeed>> carregarPostsResumidosFeed() async {
  if (supabaseAnonKeyVacatio.isEmpty) return const [];
  try {
    final data = await Supabase.instance.client
        .from('posts_resumidos')
        .select('id, drive_folder_id, titulo, subtitulo, capa_url, slides, total_slides')
        .order('ordem', ascending: true)
        .limit(200)
        .timeout(const Duration(seconds: 12));
    return (data as List)
        .cast<Map<String, dynamic>>()
        .map(PostResumidoFeed.deLinha)
        .where((p) => p.id.isNotEmpty && p.titulo.isNotEmpty)
        .toList();
  } catch (_) {
    return const [];
  }
}

