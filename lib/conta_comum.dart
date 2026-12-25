// Pecas leves da conta usadas na abertura, separadas de
// conta_planos.dart na leva deferred de 2026-12-23: quem so
// precisa saber se o e-mail e admin ou Premium nao arrasta
// Perfil, Planos e Checkout para o pacote inicial.

/// Mesma lista do lib/adminEmails.ts do Vacatio real.
const emailsAdminVacatio = <String>{
  'wn7corporation@gmail.com',
  'wn7juridico@gmail.com',
};

bool ehEmailAdminVacatio(String? email) =>
    email != null && emailsAdminVacatio.contains(email.trim().toLowerCase());

/// E-mail da conta sempre normalizado para casar login, perfil e Asaas.
String normalizarEmailVacatio(String? email) =>
    (email ?? '').trim().toLowerCase();

/// `is_premium` importado pode vir booleano, numero ou texto.
bool valorPremiumVacatio(Object? valor) =>
    valor == true ||
    valor == 1 ||
    const {'true', 't', '1', 'sim', 'yes'}
        .contains(valor?.toString().trim().toLowerCase());

/// Plano gravado no perfil que ja prova Premium, mesmo sem linha em
/// assinaturas. Gratuito, free e basico nunca entram.
bool planoPerfilPremiumVacatio(String? plano) {
  final p = (plano ?? '').trim().toLowerCase();
  if (p.isEmpty ||
      p.contains('gratu') ||
      p.contains('free') ||
      p.contains('basic') ||
      p.contains('básic') ||
      p.contains('cancel') ||
      p.contains('expir') ||
      p.contains('vencid') ||
      p.startsWith('nao_') ||
      p.startsWith('não_') ||
      p.startsWith('sem_')) {
    return false;
  }
  return p.contains('vital') ||
      p.contains('lifetime') ||
      p.contains('anual') ||
      p.contains('annual') ||
      p.contains('year') ||
      p.contains('mensal') ||
      p.contains('monthly') ||
      p.contains('month') ||
      p.contains('premium') ||
      p == 'pro' ||
      p.startsWith('pro_') ||
      p.startsWith('pro-');
}

