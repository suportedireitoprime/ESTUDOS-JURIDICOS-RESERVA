// Multi-janela desktop estavel para o Estudos Juridicos.
//
// A API nativa de windowing do Flutter ainda estava experimental e
// restrita ao canal main na auditoria de 2026-12-18. O projeto nao
// tem pastas windows, macos ou linux, o desktop atual e Flutter Web.
// Por isso a rota segura e abrir uma segunda janela ou aba do
// navegador com rota propria do aplicativo. A conta e o estado vem
// do login e da URL, sem engine experimental e sem canal main.
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Rotas que podem abrir em segunda janela desktop. Lista fechada
/// para nao transformar qualquer texto em URL aberta pelo aplicativo.
const rotasJanelaDesktopEstudos = <String>{
  '/me-explique',
  '/estudos/questoes',
  '/estudos/flashcards',
  '/vade-mecum',
  '/biblioteca',
  '/videoaulas',
  '/resumos-juridicos',
  '/mapas-mentais',
  '/chat-juridico',
};

/// Monta a URL da segunda janela a partir da URL atual. Devolve null
/// para rota fora da lista fechada.
Uri? urlJanelaDesktopEstudos(Uri base, String rota) {
  final uriRota = Uri.tryParse(rota);
  final caminho = uriRota?.path ?? rota.split('?').first;
  if (!rotasJanelaDesktopEstudos.contains(caminho)) return null;
  return base.resolve(caminho).replace(queryParameters: {
    ...?uriRota?.queryParameters,
    'janela': '1',
  });
}

/// Abre a segunda janela no navegador desktop. No aplicativo movel
/// devolve false, porque multi-janela aqui e recurso do site desktop.
Future<bool> abrirJanelaDesktopEstudos(String rota) async {
  if (!kIsWeb) return false;
  final destino = urlJanelaDesktopEstudos(Uri.base, rota);
  if (destino == null) return false;
  return launchUrl(destino, mode: LaunchMode.externalApplication);
}
