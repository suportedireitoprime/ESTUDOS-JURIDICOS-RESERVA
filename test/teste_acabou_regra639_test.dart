import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/acesso_teste_estudos.dart';

void main() {
  final agora = DateTime(2026, 12, 25, 19, 33);
  final contaAntiga = agora.subtract(const Duration(days: 30));
  final contaNova = agora.subtract(const Duration(days: 1));

  DecisaoAcessoEstudos decidir({
    bool admin = false,
    bool premium = false,
    bool trialAtivo = false,
    bool leituraCompleta = true,
    DateTime? criada,
    bool trialExpirado = false,
  }) =>
      decidirAcessoEstudos(
        admin: admin,
        premium: premium,
        trialAtivo: trialAtivo,
        leituraCompleta: leituraCompleta,
        contaCriadaEm: criada ?? contaAntiga,
        agora: agora,
        trialExpiradoRegistrado: trialExpirado,
      );

  test('regra 639 conta antiga sem assinatura cai na tela', () {
    expect(decidir(), DecisaoAcessoEstudos.testeAcabou);
    expect(decidir(trialExpirado: true, criada: contaNova),
        DecisaoAcessoEstudos.testeAcabou);
  });

  test('regra 639 admin assinante e teste ativo nunca caem', () {
    expect(decidir(admin: true), DecisaoAcessoEstudos.liberado);
    expect(decidir(premium: true), DecisaoAcessoEstudos.liberado);
    expect(decidir(trialAtivo: true), DecisaoAcessoEstudos.liberado);
  });

  test('regra 639 conta nova dentro dos 3 dias entra', () {
    expect(decidir(criada: contaNova), DecisaoAcessoEstudos.liberado);
  });

  test('regra 639 falha de leitura nao bloqueia assinante', () {
    expect(decidir(leituraCompleta: false), DecisaoAcessoEstudos.liberado);
  });

  test('regra 648 tela elegante fundo constituicao sem suporte', () {
    final fonte = File('lib/acesso_teste_estudos.dart').readAsStringSync();
    expect(fonte, contains('Seus 3 dias terminaram'));
    expect(fonte, contains('assets/images/auth/capa-3.webp'));
    expect(fonte, contains('Ver planos'));
    expect(fonte, contains('Sair da conta'));
    // Suporte so na tela de assinatura, sem botao nesta tela.
    expect(fonte, isNot(contains("child: const Text('Falar com o suporte')")));
    expect(fonte, isNot(contains('TelaSuporteVacatio')));
    // Sem Ja assinei: conferencia roda sozinha ao voltar dos planos.
    expect(fonte, isNot(contains('Já assinei, conferir de novo')));
    expect(fonte, contains('onConferirDeNovo?.call()'));
    final planos = File('lib/conta_planos.dart').readAsStringSync();
    expect(planos, contains('suporte-assinatura'));
    expect(fonte, contains('assinatura_trials_estudos'));
    final portao = File('lib/onboarding.dart').readAsStringSync();
    expect(portao, contains('_entrarConferindoAcesso'));
    expect(portao, contains('TelaTesteAcabouEstudos'));
  });

  test('regra 639 avisos com trava e sem assinante', () {
    final sql =
        File('supabase/trial-avisos-regra639-2026-12-25.sql')
            .readAsStringSync();
    expect(sql, contains('unique (user_id, dia, canal)'));
    expect(sql, contains('enable row level security'));
    expect(sql, contains('revoke all'));
    final funcao =
        File('supabase/functions/trial-avisos/index.ts').readAsStringSync();
    expect(funcao, contains('jaAssinou'));
    expect(funcao, contains('teste_so_admin'));
    expect(funcao, contains('sem_credencial_fcm'));
    expect(funcao, contains('Hoje é o último dia do seu teste'));
  });
}
