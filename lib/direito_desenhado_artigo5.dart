import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'tema_estudos.dart' show BotaoVoltarEstudos;
import 'package:webview_flutter/webview_flutter.dart';

import 'direito_desenhado_web_stub.dart'
    if (dart.library.js_interop) 'direito_desenhado_web.dart';

/// Direito Desenhado, artigo 5 do Codigo Penal, ordem de Mason
/// em 2026-12-23 depois do coracao no artefato
/// lousa-artigo-5-imagens-piloto: passar para o aplicativo
/// nesse estilo.
///
/// O codigo aprovado da lousa foi copiado sem alteracao para
/// assets/direito-desenhado/artigo-5-cp/index.html, com as 16
/// imagens vazadas na mesma estrutura relativa e o audio
/// Droll Barge no R2. Esta tela so abre esse codigo em tela
/// cheia e oferece voltar. Lousa azul quadriculada, lapis com
/// ponta colada, imagens reveladas atras da ponta, capitulos,
/// grifos, menu Partes e player sao os do codigo aprovado,
/// sem redesenho em Flutter.
class TelaDireitoDesenhadoArtigo5Cp extends StatefulWidget {
  const TelaDireitoDesenhadoArtigo5Cp({super.key});

  static const assetHtml =
      'assets/direito-desenhado/artigo-5-cp/index.html';
  static const rota = '/direito-desenhado/artigo-5-cp';

  @override
  State<TelaDireitoDesenhadoArtigo5Cp> createState() =>
      _TelaDireitoDesenhadoArtigo5CpState();
}

class _TelaDireitoDesenhadoArtigo5CpState
    extends State<TelaDireitoDesenhadoArtigo5Cp> {
  // loadFlutterAsset nao existe no web. No web o HTML aprovado
  // abre em iframe pelo asset servido, no Android e no iOS
  // continua a WebView nativa, mesmo padrao do Joao literal.
  late final WebViewController? _controle = kIsWeb
      ? null
      : (WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(const Color(0xFF10161F))
          ..loadFlutterAsset(TelaDireitoDesenhadoArtigo5Cp.assetHtml));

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
              BotaoVoltarEstudos(key: const ValueKey('voltar-direito-desenhado-artigo-5'), onPressed: () => Navigator.of(context).maybePop()),
              const Text('Voltar',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w400)),
            ]),
          ),
        ),
        Expanded(
          child: kIsWeb
              ? direitoDesenhadoWeb(
                  TelaDireitoDesenhadoArtigo5Cp.assetHtml)
              : WebViewWidget(controller: _controle!),
        ),
      ]),
    );
  }
}
