import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'registro_erros.dart';

/// Eventos reais do funil de assinatura lidos nas Funcoes Admin.
///
/// O cliente nunca grava direto na tabela. A RPC usa a conta logada,
/// valida o evento e deduplica pessoa, etapa e dia no servidor.
/// Falha aqui nunca bloqueia planos nem pagamento.
const eventoViuPlanosEstudos = 'viu_planos';
const eventoAbriuCheckoutEstudos = 'abriu_checkout';
const eventoPreencheuInformacoesEstudos = 'preencheu_informacoes';
const eventoEnviouPagamentoEstudos = 'enviou_pagamento';
const eventoIniciouTesteEstudos = 'iniciou_teste';

typedef EnviarEventoFunilAssinaturaEstudos = Future<void> Function(
  String evento, {
  String? plano,
  String? metodo,
  DateTime? ocorridoEm,
});

EnviarEventoFunilAssinaturaEstudos? enviarEventoFunilAssinaturaTesteEstudos;

Future<void> registrarEventoFunilAssinaturaEstudos(
  String evento, {
  String? plano,
  String? metodo,
  DateTime? ocorridoEm,
}) async {
  try {
    final enviarTeste = enviarEventoFunilAssinaturaTesteEstudos;
    if (enviarTeste != null) {
      await enviarTeste(
        evento,
        plano: plano,
        metodo: metodo,
        ocorridoEm: ocorridoEm,
      );
      return;
    }
    if (supabaseAnonKeyVacatio.isEmpty) return;
    final cliente = Supabase.instance.client;
    if (cliente.auth.currentUser == null) return;
    await cliente
        .rpc(
          'registrar_evento_funil_assinatura_estudos',
          params: {
            'p_evento': evento,
            'p_plano': plano,
            'p_metodo': metodo,
            'p_ocorrido_em': ocorridoEm?.toUtc().toIso8601String(),
          },
        )
        .timeout(const Duration(milliseconds: 1200));
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'funil_assinatura');
  }
}

void registrarEventoFunilAssinaturaSemEsperarEstudos(
  String evento, {
  String? plano,
  String? metodo,
  DateTime? ocorridoEm,
}) {
  unawaited(
    registrarEventoFunilAssinaturaEstudos(
      evento,
      plano: plano,
      metodo: metodo,
      ocorridoEm: ocorridoEm,
    ),
  );
}
