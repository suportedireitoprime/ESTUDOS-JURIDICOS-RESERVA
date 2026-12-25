// Webhook oficial do Asaas dos Estudos Juridicos.
// URL oficial: https://api-estudos.direitoprime.com.br/functions/v1/asaas-webhook
// Valida asaas-access-token em tempo constante contra
// ASAAS_WEBHOOK_TOKEN, que e separado da ASAAS_API_KEY. Persiste o
// evento saneado antes de processar e usa o id do evento como
// idempotencia. Sem JWT do Supabase: quem autentica e o token.

import {
  clienteAdmin,
  corsHeaders,
  Json,
  processarEventoWebhook,
  responder,
  tokenWebhookValido,
} from "../_shared/asaas.ts";
import { sanitizar } from "../_shared/regras.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return responder({ success: false, error: "Método não aceito." }, 405);
  }
  if (!tokenWebhookValido(req)) {
    return responder({ success: false, error: "Token inválido." }, 401);
  }
  let corpo: Json;
  try {
    corpo = await req.json();
  } catch {
    return responder({ success: false, error: "JSON inválido." }, 400);
  }
  const evento = String(corpo?.event ?? "").toUpperCase();
  const eventId = String(corpo?.id ?? "").trim();
  if (!evento || !eventId) {
    return responder(
      { success: false, error: "Evento sem id ou sem nome." },
      400,
    );
  }
  const admin = clienteAdmin();
  const recurso = corpo.payment ?? corpo.subscription ?? corpo.checkout ??
    null;
  const recursoTipo = corpo.payment
    ? "payment"
    : corpo.subscription
    ? "subscription"
    : corpo.checkout
    ? "checkout"
    : null;
  const payloadSaneado = sanitizar(corpo);

  const insercao = await admin
    .from("asaas_webhook_eventos")
    .insert({
      asaas_event_id: eventId,
      evento,
      recurso_tipo: recursoTipo,
      recurso_id: recurso?.id ?? null,
      payload: payloadSaneado,
      status: "recebido",
      tentativas: 1,
    })
    .select("*")
    .single();
  let registro: Json = insercao.data;
  if (insercao.error) {
    if (insercao.error.code !== "23505") {
      console.error("webhook sem persistir", insercao.error.message);
      return responder({ success: false, error: "Falha ao registrar evento." }, 500);
    }
    const { data: existente } = await admin
      .from("asaas_webhook_eventos")
      .select("*")
      .eq("asaas_event_id", eventId)
      .maybeSingle();
    if (!existente) {
      return responder({ success: false, error: "Falha ao registrar evento." }, 500);
    }
    const idadeMs = Date.now() -
      new Date(existente.recebido_em).getTime();
    const podeReprocessar = existente.status === "erro" ||
      (existente.status === "recebido" && idadeMs > 2 * 60 * 1000);
    if (!podeReprocessar) {
      return responder({
        success: true,
        duplicado: true,
        status: existente.status,
      });
    }
    const { data: reivindicado } = await admin
      .from("asaas_webhook_eventos")
      .update({
        status: "recebido",
        tentativas: (existente.tentativas ?? 0) + 1,
        recebido_em: new Date().toISOString(),
        updated_at: new Date().toISOString(),
      })
      .eq("id", existente.id)
      .eq("status", existente.status)
      .eq("recebido_em", existente.recebido_em)
      .select("*")
      .maybeSingle();
    if (!reivindicado) {
      return responder({ success: true, duplicado: true });
    }
    registro = reivindicado;
  }

  try {
    const resultado = await processarEventoWebhook(admin, evento, corpo);
    const ignorado = resultado.resultado.startsWith("ignorado");
    await admin
      .from("asaas_webhook_eventos")
      .update({
        status: ignorado ? "ignorado" : "processado",
        erro: null,
        processado_em: new Date().toISOString(),
        updated_at: new Date().toISOString(),
      })
      .eq("id", registro.id);
    return responder({ success: true, resultado: resultado.resultado });
  } catch (erro) {
    await admin
      .from("asaas_webhook_eventos")
      .update({
        status: "erro",
        erro: String(erro instanceof Error ? erro.message : erro).slice(0, 300),
        updated_at: new Date().toISOString(),
      })
      .eq("id", registro.id);
    // 500 faz o Asaas tentar de novo. O evento ja esta persistido e
    // a reconciliacao tambem reprocessa a fila de erros.
    return responder(
      { success: false, error: "Falha ao processar evento." },
      500,
    );
  }
});
