import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';

/// URL por caminho, sem #, para /biblioteca abrir a Biblioteca,
/// atualizar manter a tela e o link poder ser compartilhado.
/// O servidor precisa devolver index.html nas rotas internas.
void configurarUrlEstudos() => usePathUrlStrategy();

/// Troca interna de aba ou menu atualiza a barra de endereco sem
/// empilhar historico falso. Rota empurrada com nome tambem passa
/// por aqui pelo observador do navegador raiz.
void sincronizarUrlEstudos(String caminho) {
  final limpo = caminho.trim().isEmpty ? '/' : caminho.trim();
  SystemNavigator.routeInformationUpdated(
    uri: Uri.parse(limpo.startsWith('/') ? limpo : '/$limpo'),
    replace: true,
  );
}
