import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'tema_estudos.dart' show BotaoVoltarEstudos;
import 'package:webview_flutter/webview_flutter.dart';

import 'direito_desenhado_web_stub.dart'
    if (dart.library.js_interop) 'direito_desenhado_web.dart';

/// Direito Desenhado, artigos 1 e 2 do Codigo Penal, ordem
/// de Mason em 2026-12-23: mesmo estilo e mesma mecanica da
/// lousa com imagens do artigo 5 que ele aprovou com
/// coracao. Lousa azul quadriculada, lapis com ponta colada,
/// imagens vazadas reveladas atras da ponta no mesmo tamanho
/// padrao, capitulos coloridos, grifos com cor propria e
/// negrito, camera no meio descendo fluida, menu Partes e
/// player minimalista. Audio Droll Barge no R2, 20 cenas
/// cada, tempos medidos por cena.
class TelaDireitoDesenhadoArtigo1Cp extends StatelessWidget {
  const TelaDireitoDesenhadoArtigo1Cp({super.key});

  static const assetHtml =
      'assets/direito-desenhado/artigo-1-cp/index.html';
  static const rota = '/direito-desenhado/artigo-1-cp';

  @override
  Widget build(BuildContext context) => const _TelaLousaDireitoDesenhado(
        assetHtml: assetHtml,
        chaveVoltar: 'voltar-direito-desenhado-artigo-1',
      );
}

class TelaDireitoDesenhadoArtigo2Cp extends StatelessWidget {
  const TelaDireitoDesenhadoArtigo2Cp({super.key});

  static const assetHtml =
      'assets/direito-desenhado/artigo-2-cp/index.html';
  static const rota = '/direito-desenhado/artigo-2-cp';

  @override
  Widget build(BuildContext context) => const _TelaLousaDireitoDesenhado(
        assetHtml: assetHtml,
        chaveVoltar: 'voltar-direito-desenhado-artigo-2',
      );
}

class _TelaLousaDireitoDesenhado extends StatefulWidget {
  const _TelaLousaDireitoDesenhado({
    required this.assetHtml,
    required this.chaveVoltar,
  });

  final String assetHtml;
  final String chaveVoltar;

  @override
  State<_TelaLousaDireitoDesenhado> createState() =>
      _TelaLousaDireitoDesenhadoState();
}

class _TelaLousaDireitoDesenhadoState
    extends State<_TelaLousaDireitoDesenhado> {
  late final WebViewController? _controle = kIsWeb
      ? null
      : (WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(const Color(0xFF10161F))
          ..loadFlutterAsset(widget.assetHtml));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF10161F),
      body: Column(children: [
        SafeArea(
          bottom: false,
          child: SizedBox(
            height: 52,
            child: Row(children: [
              BotaoVoltarEstudos(key: ValueKey(widget.chaveVoltar), onPressed: () => Navigator.of(context).maybePop()),
              const Text('Voltar',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w400)),
            ]),
          ),
        ),
        Expanded(
          child: kIsWeb
              ? direitoDesenhadoWeb(widget.assetHtml)
              : WebViewWidget(controller: _controle!),
        ),
      ]),
    );
  }
}
