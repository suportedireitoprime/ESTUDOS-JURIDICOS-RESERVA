// Cancelamento da renovacao pelo dono logado.
// Localiza todas as recorrencias Estudos da conta, no banco e na
// API do Asaas, e remove cada uma com DELETE /subscriptions/{id}.
// Idempotente. Acesso pago continua ate expires_at, gravado como
// cancel_at_period_end. Vitalicio pago e presente nao sao tocados.
// Email e plano do corpo sao ignorados: dono vem do JWT.

import {
  cancelarRecorrencias,
  clienteAdmin,
  corsHeaders,
  ErroHttp,
  exigirUsuario,
  lerJson,
  responder,
  responderErro,
} from "../_shared/asaas.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return responder({ success: false, error: "Método não aceito." }, 405);
  }
  try {
    const usuario = await exigirUsuario(req);
    const corpo = await lerJson(req);
    const acao = String(corpo.action ?? corpo.acao ?? "cancelar-renovacao");
    if (!["cancelar-renovacao", "cancelar", "cancel"].includes(acao)) {
      throw new ErroHttp(422, "acao_invalida", "Ação inválida.");
    }
    const admin = clienteAdmin();
    const resultado = await cancelarRecorrencias(
      admin,
      usuario,
      "Cancelamento pedido pela pessoa na conta.",
    );
    if (resultado.falhas.length > 0) {
      return responder(
        {
          success: false,
          canceled: false,
          error:
            "Parte do cancelamento não foi confirmada pelo Asaas. Tente de novo ou fale com o suporte.",
          codigo: "cancelamento_parcial",
          canceladas: resultado.canceladas.length,
          falhas: resultado.falhas,
          acessoAte: resultado.acessoAte,
          vitalicioPreservado: resultado.vitalicioPreservado,
        },
        502,
      );
    }
    return responder({
      success: true,
      canceled: true,
      cancelled: true,
      status: resultado.acessoAte
        ? "cancel_at_period_end"
        : "canceled",
      canceladas: resultado.canceladas.length,
      jaCanceladas: resultado.jaCanceladas,
      acessoAte: resultado.acessoAte,
      expiresAt: resultado.acessoAte,
      vitalicioPreservado: resultado.vitalicioPreservado,
    });
  } catch (erro) {
    return responderErro(erro);
  }
});
