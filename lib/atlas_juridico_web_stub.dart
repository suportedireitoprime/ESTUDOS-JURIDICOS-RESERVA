import 'package:material_ui/material_ui.dart';

/// Fora do web, o Atlas literal abre pela WebView nativa.
Widget atlasLiteralWeb(
  String assetHtml, {
  required void Function(String mensagem) onMensagem,
}) => const SizedBox.shrink();
