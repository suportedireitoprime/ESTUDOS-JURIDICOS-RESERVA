// Portao do teste de 3 dias, regra 639, ordem de Wesley em
// 2026-12-25: terminou o teste e nao assinou, a pessoa entra e ve
// a tela toda de tempo acabou, sem acesso ao conteudo, com botao
// Ver planos, saida para suporte e sair da conta.
//
// Causa do buraco conferida no codigo e no servidor em 2026-12-25:
// o PortaoAuthVacatio so conferia login e triagem, nunca assinatura,
// e a tabela assinatura_trials_estudos tinha 0 testes gravados.
// Conta antiga sem assinatura entrava liberada em tudo.
//
// Quem nunca cai nesta tela: admin, assinante ativo de qualquer
// fonte que a tela de planos reconhece (Asaas, Play, Apple,
// vitalicio e Premium marcado no perfil) e teste ainda ativo.
// Falha de leitura em qualquer fonte nao bloqueia ninguem: sem
// prova completa, libera e confere de novo no proximo login, para
// assinante nao ficar preso fora por rede fora do ar.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'conta_comum.dart'
    show ehEmailAdminVacatio, planoPerfilPremiumVacatio, valorPremiumVacatio;
import 'login.dart' show sairVacatio;
import 'precos_planos_estudos.dart';
import 'rotas_deferred.dart' show TelaPlanosVacatio, TelaSuporteVacatio;

/// Decisao pura do portao, testavel sem rede.
enum DecisaoAcessoEstudos { liberado, testeAcabou }

DecisaoAcessoEstudos decidirAcessoEstudos({
  required bool admin,
  required bool premium,
  required bool trialAtivo,
  required bool leituraCompleta,
  required DateTime? contaCriadaEm,
  required DateTime agora,
  bool trialExpiradoRegistrado = false,
}) {
  if (admin || premium || trialAtivo) return DecisaoAcessoEstudos.liberado;
  if (!leituraCompleta) return DecisaoAcessoEstudos.liberado;
  if (trialExpiradoRegistrado) return DecisaoAcessoEstudos.testeAcabou;
  // Conta nova tem os 3 dias desde o cadastro, mesmo se escolheu
  // entrar gratis na triagem. Passou disso sem assinar, acabou.
  if (contaCriadaEm != null &&
      agora.difference(contaCriadaEm) > const Duration(days: 3)) {
    return DecisaoAcessoEstudos.testeAcabou;
  }
  return DecisaoAcessoEstudos.liberado;
}

/// Confere as mesmas fontes da tela de planos, em leitura leve.
/// Retorna testeAcabou so com prova completa de que nao ha acesso.
/// Todas as fontes leem em paralelo com teto de 2 s: em serie
/// eram ate 9 s segurando o login antes do Inicio, regra 639
/// nao pode custar esse tempo.
Future<DecisaoAcessoEstudos> conferirAcessoEstudos(User user) async {
  if (ehEmailAdminVacatio(user.email)) {
    return DecisaoAcessoEstudos.liberado;
  }
  final db = Supabase.instance.client;
  final agora = DateTime.now();
  final agoraIso = agora.toUtc().toIso8601String();
  const teto = Duration(seconds: 2);

  Future<({bool tem, bool respondeu})> temLinha(
    String tabela,
    String colunas,
    List<String> statusAtivos,
  ) async {
    try {
      final linhas = await db
          .from(tabela)
          .select(colunas)
          .eq('user_id', user.id)
          .inFilter('status', statusAtivos)
          .or('expires_at.is.null,expires_at.gt.$agoraIso')
          .limit(1)
          .timeout(teto);
      return (tem: linhas.isNotEmpty, respondeu: true);
    } catch (_) {
      return (tem: false, respondeu: false);
    }
  }

  Future<
      ({
        bool premium,
        bool trialAtivo,
        bool trialExpirado,
        bool respondeu
      })> lerPerfil() async {
    try {
      final perfil = await db
          .from('profiles')
          .select('is_premium, plano, trial_expira_em')
          .eq('id', user.id)
          .maybeSingle()
          .timeout(teto);
      final expiraPerfil =
          DateTime.tryParse(perfil?['trial_expira_em']?.toString() ?? '');
      return (
        premium: valorPremiumVacatio(perfil?['is_premium']) ||
            planoPerfilPremiumVacatio(perfil?['plano']?.toString()),
        trialAtivo: expiraPerfil != null && expiraPerfil.isAfter(agora),
        trialExpirado: expiraPerfil != null && !expiraPerfil.isAfter(agora),
        respondeu: true,
      );
    } catch (_) {
      return (
        premium: false,
        trialAtivo: false,
        trialExpirado: false,
        respondeu: false,
      );
    }
  }

  Future<({bool trialAtivo, bool trialExpirado, bool respondeu})>
      lerTrial() async {
    try {
      final trial = await db
          .from('assinatura_trials_estudos')
          .select('status, expira_em')
          .eq('user_id', user.id)
          .maybeSingle()
          .timeout(teto);
      if (trial == null) {
        return (trialAtivo: false, trialExpirado: false, respondeu: true);
      }
      final expira = DateTime.tryParse(trial['expira_em']?.toString() ?? '');
      final status = (trial['status']?.toString() ?? '').toLowerCase();
      final ativo = status == 'ativo' && expira != null && expira.isAfter(agora);
      return (
        trialAtivo: ativo,
        trialExpirado: !ativo && status != 'convertido',
        respondeu: true,
      );
    } catch (_) {
      return (trialAtivo: false, trialExpirado: false, respondeu: false);
    }
  }

  // Dispara tudo junto e so depois espera: o pior caso e o teto
  // de uma leitura, nao a soma das cinco.
  final futuroPerfil = lerPerfil();
  final futuroTrial = lerTrial();
  final futuroFontes = Future.wait([
    temLinha('assinaturas', 'plano, status', const [
      'cancel_at_period_end',
      'ACTIVE',
      'active',
      'Active',
      'CONFIRMED',
      'confirmed',
      'RECEIVED',
      'received',
      'PAID',
      'paid',
      'TRIALING',
      'trialing',
    ]),
    temLinha('play_subscriptions', 'product_id, status', const [
      'SUBSCRIPTION_STATE_ACTIVE',
      'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
    ]),
    temLinha('apple_subscriptions', 'product_id, status', const [
      'active',
      'in_grace',
    ]),
  ]);
  final perfil = await futuroPerfil;
  final trial = await futuroTrial;
  final fontes = await futuroFontes;
  final premium = perfil.premium || fontes.any((f) => f.tem);
  var trialAtivo = perfil.trialAtivo || trial.trialAtivo;
  final trialExpirado = perfil.trialExpirado || trial.trialExpirado;
  final leituraCompleta = perfil.respondeu &&
      trial.respondeu &&
      fontes.every((f) => f.respondeu);

  // Cache local do teste so espelha o servidor. Serve de reserva
  // quando o servidor nao respondeu, nunca para bloquear.
  if (!trialAtivo && !leituraCompleta) {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString('vacatio:trial:v2:${user.id}');
      if (bruto != null) {
        final dados = jsonDecode(bruto);
        final expira = dados is Map
            ? DateTime.tryParse(dados['expiresAt']?.toString() ?? '')
            : null;
        if (expira != null && expira.isAfter(agora)) trialAtivo = true;
      }
    } catch (_) {
      // Cache ilegivel nao muda a decisao.
    }
  }

  return decidirAcessoEstudos(
    admin: false,
    premium: premium,
    trialAtivo: trialAtivo,
    leituraCompleta: leituraCompleta,
    contaCriadaEm: DateTime.tryParse(user.createdAt)?.toLocal(),
    agora: agora,
    trialExpiradoRegistrado: trialExpirado,
  );
}

/// Tela toda surgindo ao entrar quando o teste acabou.
/// Sem acesso ao conteudo, Ver planos e a saida principal.
class TelaTesteAcabouEstudos extends StatelessWidget {
  const TelaTesteAcabouEstudos({super.key, this.onConferirDeNovo});

  /// Depois de assinar em Ver planos, confere de novo sem sair.
  final VoidCallback? onConferirDeNovo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF181819),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.hourglass_bottom,
                    size: 52,
                    color: Color(0xFFE61942),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Seu teste gratuito acabou',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Os 3 dias de acesso completo terminaram e esta conta '
                    'ainda não tem assinatura ativa. Para continuar com '
                    'leis comentadas, questões, flashcards, aulas e '
                    'áudios, escolha um plano. Seu progresso continua '
                    'guardado nesta conta.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: Color(0xFFC9C9CE),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Mensal $precoMensalTextoEstudos, '
                    'anual $precoAnualTextoEstudos e '
                    'vitalício $precoVitalicioTextoEstudos em pagamento único.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: Color(0xFF9E9E9E),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TelaPlanosVacatio(),
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE61942),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Ver planos',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TelaSuporteVacatio(),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF444852)),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Falar com o suporte'),
                  ),
                  if (onConferirDeNovo != null) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: onConferirDeNovo,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: const Text('Já assinei, conferir de novo'),
                    ),
                  ],
                  TextButton(
                    onPressed: () async {
                      await sairVacatio();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF9E9E9E),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Sair da conta'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
