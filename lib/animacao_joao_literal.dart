import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'tema_estudos.dart' show BotaoVoltarEstudos;
import 'package:webview_flutter/webview_flutter.dart';

import 'animacao_joao_web_stub.dart'
    if (dart.library.js_interop) 'animacao_joao_web.dart';
import 'r2_compartilhado.dart';
import 'registro_erros.dart';

/// Piloto João literal, ordem de Mason em 2026-12-21.
///
/// O código aprovado da animação foi copiado sem alteração para
/// assets/animacoes/joao/index.html, com os áudios na mesma estrutura
/// relativa. Esta tela só abre esse código em tela cheia e oferece
/// voltar. Cena, personagem, tempo, destaque, som, pergunta e revisão
/// são os do código aprovado, sem redesenho em Flutter.
class TelaAnimacaoJoaoLiteral extends StatefulWidget {
  const TelaAnimacaoJoaoLiteral({super.key});

  static const assetHtml = 'assets/animacoes/joao/index.html';

  @override
  State<TelaAnimacaoJoaoLiteral> createState() =>
      _TelaAnimacaoJoaoLiteralState();
}

class _TelaAnimacaoJoaoLiteralState extends State<TelaAnimacaoJoaoLiteral> {
  // loadFlutterAsset não existe no web e derrubava a tela com
  // UnimplementedError. No web o HTML aprovado abre em iframe pelo
  // asset servido, no Android continua a WebView nativa.
  late final WebViewController? _controle = kIsWeb
      ? null
      : () {
          final c = WebViewController()
            ..setJavaScriptMode(JavaScriptMode.unrestricted)
            ..setBackgroundColor(const Color(0xFF181819));
          c.loadFlutterAsset(TelaAnimacaoJoaoLiteral.assetHtml).catchError(
            (Object erro, StackTrace stack) {
              registrarErroEstudos(erro, stack, 'animacao_joao_r2_fallback');
              return c.loadRequest(
                Uri.parse(
                  '$r2BaseCompartilhado/animacoes/joao-e-a-bicicleta-identica/index.html',
                ),
              );
            },
          );
          return c;
        }();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF181819),
      body: Stack(
        children: [
          Positioned.fill(
            child: kIsWeb
                ? joaoLiteralWeb(TelaAnimacaoJoaoLiteral.assetHtml)
                : WebViewWidget(controller: _controle!),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            left: 8,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: BotaoVoltarEstudos(key: const ValueKey('voltar-animacao-joao'), onPressed: () => Navigator.of(context).maybePop()),
            ),
          ),
        ],
      ),
    );
  }
}
