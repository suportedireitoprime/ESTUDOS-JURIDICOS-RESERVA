import 'package:flutter/foundation.dart';

/// Registro centralizado para erros capturados em blocos `catch`.
///
/// Mantém o log visível em debug sem expor detalhes técnicos ao usuário final
/// e sem quebrar em testes ou Flutter Web.
void registrarErroEstudos(
  Object erro, [
  StackTrace? stack,
  String contexto = 'app',
]) {
  if (kDebugMode) {
    debugPrint('[$contexto] $erro');
    if (stack != null) {
      debugPrintStack(stackTrace: stack, maxFrames: 5);
    }
  }
}
