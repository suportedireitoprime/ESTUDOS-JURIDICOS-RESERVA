import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

/// No web, carregar asset pela WebView nao existe. O HTML
/// aprovado do Direito Desenhado e servido como asset do
/// Flutter Web e aberto em iframe, sem alterar uma linha
/// dele. As imagens relativas assets/... resolvem a partir
/// da pasta do proprio HTML, igual ao codigo aprovado.
Widget direitoDesenhadoWeb(String assetHtml) {
  final src = Uri.base.resolve('assets/$assetHtml').toString();
  final viewType = 'direito-desenhado-${src.hashCode}';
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
