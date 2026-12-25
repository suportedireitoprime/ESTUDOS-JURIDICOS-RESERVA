import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

/// No web, carregar asset pela WebView não existe. O HTML aprovado é servido como
/// asset do Flutter Web e aberto em iframe, sem alterar uma linha dele.
/// Os áudios relativos assets/audio/... resolvem a partir da pasta do
/// próprio HTML, igual ao código aprovado.
Widget joaoLiteralWeb(String assetHtml) {
  final src = Uri.base.resolve('assets/$assetHtml').toString();
  final viewType = 'joao-literal-${src.hashCode}';
  ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
    final iframe = web.HTMLIFrameElement()
      ..src = src
      ..style.border = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..allow = 'autoplay';
    return iframe;
  });
  return HtmlElementView(viewType: viewType);
}
