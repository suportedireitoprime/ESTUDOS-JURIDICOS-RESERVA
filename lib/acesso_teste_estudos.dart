// Portao do teste de 3 dias, regra 639, ordem de Wesley em
// 2026-12-25: terminou o teste e nao assinou, a pessoa entra e ve
// a tela toda de tempo acabou, sem acesso ao conteudo, com botao
// Ver planos e sair da conta discreto. Regra 648, correcao de
// Wesley em 2026-12-25: tela elegante sobre o fundo da menina
// segurando a Constituicao, o mesmo do login, com animacao fluida,
// sem Falar com o suporte, suporte so na tela de assinatura, e sem
// Ja assinei conferir de novo, a conferencia roda sozinha ao voltar
// da tela de planos.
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
import 'rotas_deferred.dart' show TelaPlanosVacatio;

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
Future<DecisaoAcessoEstudos> conferirAcessoEstudos(User user) async {
  if (ehEmailAdminVacatio(user.email)) {
    return DecisaoAcessoEstudos.liberado;
  }
  final db = Supabase.instance.client;
  final agora = DateTime.now();
  final agoraIso = agora.toUtc().toIso8601String();
  var leituraCompleta = true;

  Future<bool> temLinha(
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
          .timeout(const Duration(seconds: 3));
      return linhas.isNotEmpty;
    } catch (_) {
      leituraCompleta = false;
      return false;
    }
  }

  var premium = false;
  var trialAtivo = false;
  var trialExpirado = false;

  // Perfil: Premium marcado direto, vitalicio incluido.
  try {
    final perfil = await db
        .from('profiles')
        .select('is_premium, plano, trial_expira_em')
        .eq('id', user.id)
        .maybeSingle()
        .timeout(const Duration(seconds: 3));
    if (valorPremiumVacatio(perfil?['is_premium']) ||
        planoPerfilPremiumVacatio(perfil?['plano']?.toString())) {
      premium = true;
    }
    final expiraPerfil =
        DateTime.tryParse(perfil?['trial_expira_em']?.toString() ?? '');
    if (expiraPerfil != null) {
      if (expiraPerfil.isAfter(agora)) {
        trialAtivo = true;
      } else {
        trialExpirado = true;
      }
    }
  } catch (_) {
    leituraCompleta = false;
  }

  // Teste gravado no servidor manda sobre o cache do aparelho.
  try {
    final trial = await db
        .from('assinatura_trials_estudos')
        .select('status, expira_em')
        .eq('user_id', user.id)
        .maybeSingle()
        .timeout(const Duration(seconds: 3));
    if (trial != null) {
      final expira = DateTime.tryParse(trial['expira_em']?.toString() ?? '');
      final status = (trial['status']?.toString() ?? '').toLowerCase();
      if (status == 'ativo' && expira != null && expira.isAfter(agora)) {
        trialAtivo = true;
      } else if (status != 'convertido') {
        trialExpirado = true;
      }
    }
  } catch (_) {
    leituraCompleta = false;
  }

  if (!premium && !trialAtivo) {
    final fontes = await Future.wait([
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
    premium = fontes.any((tem) => tem);
  }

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
/// Elegante sobre o fundo da menina segurando a Constituicao, o
/// mesmo do login, com animacao fluida de aproximacao lenta e
/// entrada em cascata. Sem acesso ao conteudo, Ver planos e a
/// saida principal e sair da conta fica discreto.
class TelaTesteAcabouEstudos extends StatefulWidget {
  const TelaTesteAcabouEstudos({super.key, this.onConferirDeNovo});

  /// Depois de assinar em Ver planos, confere de novo sem sair.
  /// Roda sozinho ao voltar da tela de planos, sem botao na tela.
  final VoidCallback? onConferirDeNovo;

  @override
  State<TelaTesteAcabouEstudos> createState() =>
      _TelaTesteAcabouEstudosState();
}

class _TelaTesteAcabouEstudosState extends State<TelaTesteAcabouEstudos>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animacao = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void initState() {
    super.initState();
    _animacao.forward();
  }

  @override
  void dispose() {
    _animacao.dispose();
    super.dispose();
  }

  /// Entrada em cascata: cada bloco sobe e aparece na sua vez.
  Widget _entrada(double inicio, double fim, Widget filho) {
    final curva = CurvedAnimation(
      parent: _animacao,
      curve: Interval(inicio, fim, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curva,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(curva),
        child: filho,
      ),
    );
  }

  Future<void> _verPlanos() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const TelaPlanosVacatio()),
    );
    // Voltou dos planos: confere sozinho se a assinatura entrou,
    // sem pedir toque em conferir de novo.
    if (mounted) widget.onConferirDeNovo?.call();
  }

  @override
  Widget build(BuildContext context) {
    final semAnimacao = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFF181819),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Fundo da menina segurando a Constituicao, o mesmo do
          // login, aproximando devagar e sem parar no meio.
          AnimatedBuilder(
            animation: _animacao,
            builder: (context, filho) {
              final t = semAnimacao
                  ? 0.0
                  : Curves.easeInOut.transform(_animacao.value);
              return Transform.scale(
                scale: 1.0 + 0.08 * t,
                child: Transform.translate(
                  offset: Offset(0, -10 * t),
                  child: filho,
                ),
              );
            },
            child: Image.asset(
              'assets/images/auth/capa-3.webp',
              key: const ValueKey('fundo-teste-acabou'),
              cacheWidth: 1080,
              excludeFromSemantics: true,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -.18),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x5905060A),
                  Color(0x1405060A),
                  Color(0x8C05060A),
                  Color(0xF705060A),
                ],
                stops: [0, .32, .62, .92],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, limites) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: limites.maxHeight - 44,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(height: limites.maxHeight * 0.30),
                            _entrada(
                              0.0,
                              0.35,
                              const Text(
                                'Seus 3 dias terminaram',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 30,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _entrada(
                              0.10,
                              0.45,
                              const Text(
                                'Você testou tudo, leis comentadas, '
                                'questões, flashcards, aulas e áudios. '
                                'Seu progresso continua guardado nesta '
                                'conta, é só escolher um plano para '
                                'continuar de onde parou.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  height: 1.55,
                                  color: Color(0xFFE3E3E8),
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            _entrada(
                              0.20,
                              0.55,
                              const Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _PrecoTesteAcabou(
                                    'Mensal',
                                    precoMensalTextoEstudos,
                                  ),
                                  _PrecoTesteAcabou(
                                    'Anual',
                                    precoAnualTextoEstudos,
                                  ),
                                  _PrecoTesteAcabou(
                                    'Vitalício',
                                    precoVitalicioTextoEstudos,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 26),
                            _entrada(
                              0.30,
                              0.65,
                              FilledButton(
                                onPressed: _verPlanos,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFE61942),
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size.fromHeight(54),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: const Text(
                                  'Ver planos',
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            _entrada(
                              0.40,
                              0.75,
                              TextButton(
                                onPressed: () async {
                                  await sairVacatio();
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFB9B9C0),
                                  minimumSize: const Size.fromHeight(48),
                                ),
                                child: const Text('Sair da conta'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Preco em pilula discreta sobre o fundo, sem texto corrido.
class _PrecoTesteAcabou extends StatelessWidget {
  const _PrecoTesteAcabou(this.nome, this.preco);

  final String nome;
  final String preco;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0x8C181819),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x66FFFFFF)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          '$nome $preco',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
