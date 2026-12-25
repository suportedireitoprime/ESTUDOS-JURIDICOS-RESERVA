import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

/// No web, o Atlas Three.js literal abre em iframe pelo asset
/// servido. O clique num nó volta por postMessage e o Flutter
/// abre direto a função filtrada, regra 588.
Widget atlasLiteralWeb(
  String assetHtml, {
  required void Function(String mensagem) onMensagem,
}) {
  return _AtlasLiteralWeb(assetHtml: assetHtml, onMensagem: onMensagem);
}

class _AtlasLiteralWeb extends StatefulWidget {
  const _AtlasLiteralWeb({required this.assetHtml, required this.onMensagem});

  final String assetHtml;
  final void Function(String mensagem) onMensagem;

  @override
  State<_AtlasLiteralWeb> createState() => _AtlasLiteralWebState();
}

class _AtlasLiteralWebState extends State<_AtlasLiteralWeb> {
  late final String _viewType;
  late final JSFunction _ouvinte;

  @override
  void initState() {
    super.initState();
    final src = Uri.base.resolve('assets/${widget.assetHtml}').toString();
    _viewType = 'atlas-literal-${src.hashCode}';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final iframe = web.HTMLIFrameElement()
        ..src = src
        ..style.border = '0'
        ..style.width = '100%'
        ..style.height = '100%'
        ..allow = 'autoplay';
      return iframe;
    });
    _ouvinte = ((web.MessageEvent evento) {
      final dado = evento.data;
      if (dado != null && dado.isA<JSString>()) {
        widget.onMensagem((dado as JSString).toDart);
      }
    }).toJS;
    web.window.addEventListener('message', _ouvinte);
  }

  @override
  void dispose() {
    web.window.removeEventListener('message', _ouvinte);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HtmlElementView(viewType: _viewType);
}
