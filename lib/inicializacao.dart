import 'dart:async';

/// Sinal unico da inicializacao de Supabase e Firebase.
///
/// O primeiro quadro nao espera rede nem servico: main dispara a
/// inicializacao, chama runApp na hora e a splash Flutter pinta a
/// logo redonda completa. Quem acessa Supabase.instance ou
/// FirebaseMessaging no initState espera este futuro, porque antes
/// de concluir o Supabase ainda nao existe e o acesso quebra.
///
/// Fora do main, como nos testes que montam a arvore direto, o
/// sinal ja nasce concluido. O main chama comecar antes do runApp
/// e concluir quando as duas tentativas terminam, com sucesso ou
/// com o teto de espera vencido. Nunca conclui com erro: tela que
/// espera o sinal sempre acorda e trata a falta de sessao ou de
/// rede no estado proprio, igual ao comportamento anterior.
class InicializacaoEstudos {
  InicializacaoEstudos._();

  static Completer<void>? _pendente;

  /// Verdadeiro quando Supabase e Firebase ja foram tentados.
  static bool get concluida => _pendente == null;

  /// Completa quando a inicializacao termina. Ja concluido fora
  /// do main e depois de concluir.
  static Future<void> get pronta => _pendente?.future ?? Future<void>.value();

  /// Marca a inicializacao como pendente. Chamado pelo main
  /// antes do runApp, tambem no hot restart.
  static void comecar() {
    _pendente = Completer<void>();
  }

  /// Libera quem esperava: splash monta a tela de baixo, portao
  /// de autenticacao le a sessao e os servicos sobem.
  static void concluir() {
    final pendente = _pendente;
    _pendente = null;
    if (pendente != null && !pendente.isCompleted) pendente.complete();
  }
}
