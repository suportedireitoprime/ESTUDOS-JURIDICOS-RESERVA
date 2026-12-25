// Conferencia de pagamento pelo dono logado.
// Acao principal: check-pix-status, usada no polling do PIX.
// O pagamento so e mostrado e so ativa Premium se pertencer a
// conta do JWT, provado no banco ou na referencia externa.

import {
  asaas,
  autenticar,
  clienteAdmin,
  corsHeaders,
  ErroHttp,
  exigirUsuario,
  expirarPixPendentes,
  expirarPixSeVencido,
  lerJson,
  registrarFila,
  responder,
  responderErro,
  sincronizarAcesso,
  upsertPagamentoAsaas,
} from "../_shared/asaas.ts";
import { lerExternalReference, pagamentoPago } from "../_shared/regras.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return responder({ success: false, error: "Método não aceito." }, 405);
  }
  try {
    const corpo = await lerJson(req);
    const acao = String(corpo.action ?? corpo.acao ?? "check-pix-status");
    // Varredura de expiracao do PIX para cron, somente service role.
    // Cliente logado nunca chama esta acao.
    if (acao === "expirar-pix-pendentes") {
      const auth = await autenticar(req);
      if (!auth.serviceRole) {
        throw new ErroHttp(403, "somente_servico", "Ação restrita ao servidor.");
      }
      const resultado = await expirarPixPendentes(clienteAdmin());
      return responder({ success: true, ...resultado });
    }
    const usuario = await exigirUsuario(req);
    if (!["check-pix-status", "check-payment-status", "status"].includes(acao)) {
      throw new ErroHttp(422, "acao_invalida", "Ação inválida.");
    }
    const paymentId = String(
      corpo.paymentId ?? corpo.payment_id ?? corpo.pagamentoId ?? "",
    ).trim();
    if (!/^pay_[A-Za-z0-9_-]+$/.test(paymentId)) {
      throw new ErroHttp(422, "pagamento_invalido", "Pagamento inválido.");
    }
    const admin = clienteAdmin();
    const { data: local } = await admin
      .from("asaas_pagamentos")
      .select("*")
      .eq("asaas_payment_id", paymentId)
      .maybeSingle();
    if (local?.user_id && local.user_id !== usuario.userId) {
      // Nao vaza existencia de pagamento de outra conta.
      throw new ErroHttp(404, "pagamento_nao_encontrado", "Pagamento não encontrado.");
    }
    const { data: intencaoLocal } = await admin
      .from("asaas_checkout_intencoes")
      .select("user_id")
      .eq("asaas_payment_id", paymentId)
      .maybeSingle();
    if (intencaoLocal?.user_id && intencaoLocal.user_id !== usuario.userId) {
      throw new ErroHttp(404, "pagamento_nao_encontrado", "Pagamento não encontrado.");
    }
    // PIX do checkout vencido: confere no Asaas e cancela cobranca
    // e assinatura nao paga antes de responder o status.
    const expiracao = await expirarPixSeVencido(admin, paymentId);
    if (expiracao.expirado) {
      if (local?.user_id && local.user_id !== usuario.userId) {
        throw new ErroHttp(404, "pagamento_nao_encontrado", "Pagamento não encontrado.");
      }
      const acessoExpirado = await sincronizarAcesso(admin, usuario.userId);
      return responder({
        success: true,
        status: "EXPIRED",
        pago: false,
        pixExpirado: true,
        premiumAtivo: acessoExpirado.premium,
        plano: acessoExpirado.plano,
        expiresAt: acessoExpirado.expiresAt,
        pixExpiresAt: expiracao.prazoAte,
        paymentId,
        error: "O prazo de 10 minutos do PIX acabou. Gere um novo PIX.",
        codigo: "pix_expirado",
      });
    }
    const pagamento = await asaas("GET", `/payments/${paymentId}`);
    const lida = lerExternalReference(pagamento.externalReference);
    if (lida && lida.userId !== usuario.userId) {
      throw new ErroHttp(404, "pagamento_nao_encontrado", "Pagamento não encontrado.");
    }
    const resultado = await upsertPagamentoAsaas(admin, pagamento, {
      userIdHint: local?.user_id === usuario.userId ? usuario.userId : null,
    });
    if (resultado.userId !== usuario.userId) {
      await registrarFila(admin, {
        tipo: "conferencia_sem_dono",
        chave: `conferencia-sem-dono|${paymentId}`,
        motivo: "Conferencia de pagamento sem dono provado para a conta logada.",
        userId: usuario.userId,
        customerId: pagamento.customer,
        subscriptionId: pagamento.subscription,
        paymentId,
        externalReference: pagamento.externalReference,
        prioridade: 2,
      });
      throw new ErroHttp(404, "pagamento_nao_encontrado", "Pagamento não encontrado.");
    }
    const acesso = await sincronizarAcesso(admin, usuario.userId);
    return responder({
      success: true,
      status: pagamento.status,
      pago: pagamentoPago(pagamento.status),
      premiumAtivo: acesso.premium,
      plano: acesso.plano,
      expiresAt: acesso.expiresAt,
      paymentId,
      invoiceUrl: pagamento.invoiceUrl ?? null,
      pixExpiresAt: expiracao.prazoAte,
      pixExpirado: false,
    });
  } catch (erro) {
    return responderErro(erro);
  }
});
