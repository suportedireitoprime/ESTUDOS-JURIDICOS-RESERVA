// Modelo leve de notificacao usado na abertura, separado de
// notificacoes_central.dart na leva deferred de 2026-12-23.
import 'package:material_ui/material_ui.dart';

/// Uma notificacao real da central.
///
/// Cada noticia que chega em `noticias_juridicas` vira um item
/// proprio, e cada boletim pronto em `boletins_juridicos` vira
/// outro item. Nada de aviso generico agrupando tudo: a pessoa ve
/// a manchete, a fonte, a hora e toca para abrir aquela noticia ou
/// aquele boletim.
class ItemNotificacaoEstudos {
  const ItemNotificacaoEstudos({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.subtitulo,
    required this.dataIso,
    this.destinoId = '',
    this.imagemUrl,
    this.fonteLabel = '',
    this.variante = '',
  });

  final String id;
  final String tipo; // 'noticia' | 'boletim' | 'push'
  final String titulo;
  final String subtitulo;
  final String dataIso;

  /// Id da noticia ou do boletim no destino real.
  final String destinoId;
  final String? imagemUrl;
  final String fonteLabel;

  /// Para boletim: 'juridico' ou 'noticias'.
  final String variante;

  DateTime? get data => DateTime.tryParse(dataIso)?.toLocal();

  Map<String, Object?> paraJson() => {
        'id': id, 'tipo': tipo, 'titulo': titulo, 'subtitulo': subtitulo,
        'dataIso': dataIso, 'destinoId': destinoId, 'imagemUrl': imagemUrl,
        'fonteLabel': fonteLabel, 'variante': variante,
      };

  factory ItemNotificacaoEstudos.deJson(Map<dynamic, dynamic> j) =>
      ItemNotificacaoEstudos(
        id: '${j['id'] ?? ''}', tipo: '${j['tipo'] ?? ''}',
        titulo: '${j['titulo'] ?? ''}', subtitulo: '${j['subtitulo'] ?? ''}',
        dataIso: '${j['dataIso'] ?? ''}', destinoId: '${j['destinoId'] ?? ''}',
        imagemUrl: j['imagemUrl']?.toString(),
        fonteLabel: '${j['fonteLabel'] ?? ''}',
        variante: '${j['variante'] ?? ''}',
      );
}

typedef CarregadorNotificacoesEstudos
    = Future<List<ItemNotificacaoEstudos>> Function();
typedef AbrirItemNotificacaoEstudos = void Function(
    BuildContext context, ItemNotificacaoEstudos item);

