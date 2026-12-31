// Send push, regra 546, decisao de Wesley em 2026-12-23.
// Trava de idempotencia conferida na regra 697 frente1, 2026-12-31:
// unicidade no banco em push_envios_gerais e boletim_push_envios,
// numero 688 fica so da rolagem do Inicio, sem duplicar.
// Nao revive a funcao antiga cega, dois caminhos fechados:
// 1. Boletim, so servidor: delega para push-boletins regra 536,
//    audio completo, configuracao por tipo, um push por pessoa
//    por boletim na trava, capa grande, clique no player certo,
//    resumo entregues e falhos sem token.
// 2. Boas-vindas do onboarding, pessoa logada so para ela mesma:
//    audience com o proprio id, trava unica por automacao e
//    pessoa em push_envios_gerais.
// Sem credencial FCM no servidor, nada e reivindicado e a
// resposta e sem_credencial_fcm, para tentar de novo depois que
// a credencial entrar sem queimar a trava de ninguem. Wesley
// decidiu deixar o push para depois da build em 2026-12-23.

import { createClient } from "npm:@supabase/supabase-js@2";
import {
  credencialFcm,
  logPush,
  tokenAcessoFcm,
  tokenMortoFcm,
} from "../_shared/fcm.ts";

// deno-lint-ignore no-explicit-any
type Json = any;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function responder(corpo: Json, status = 200): Response {
  return new Response(JSON.stringify(corpo), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function env(nome: string): string {
  return (Deno.env.get(nome) ?? "").trim();
}

function texto(v: unknown, max = 300): string {
  return String(v ?? "").trim().slice(0, max);
}

function comparacaoTempoConstante(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diferenca = 0;
  for (let i = 0; i < a.length; i++) {
    diferenca |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diferenca === 0;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }
  try {
    const chaveServico = env("SUPABASE_SERVICE_ROLE_KEY") ||
      env("SERVICE_ROLE_KEY");
    const token = (req.headers.get("authorization") ?? "")
      .replace(/^Bearer\s+/i, "").trim();
    if (!chaveServico || !token) {
      return responder({ erro: "sem_sessao" }, 401);
    }
    const corpo: Json = await req.json().catch(() => ({}));
    const ehServidor = comparacaoTempoConstante(token, chaveServico);
    const supa = createClient(env("SUPABASE_URL"), chaveServico, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    // Caminho 1, boletim, so servidor, delega para regra 536.
    if (corpo?.boletim_id || corpo?.tipo === "boletim") {
      if (!ehServidor) {
        return responder({ erro: "somente_servidor" }, 401);
      }
      const r = await fetch(
        `${env("SUPABASE_URL")}/functions/v1/push-boletins`,
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${chaveServico}`,
            apikey: chaveServico,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            boletim_id: texto(corpo?.boletim_id, 60) || undefined,
            somente_user_id: texto(corpo?.somente_user_id, 60) || undefined,
            teste: Boolean(corpo?.teste),
          }),
        },
      );
      const dados = await r.json().catch(() => ({}));
      return responder({ via: "push-boletins", ...dados }, r.status);
    }

    // Caminho 2, boas-vindas, pessoa logada so para ela mesma.
    let userId = "";
    if (ehServidor) {
      const ids: string[] = Array.isArray(corpo?.audience?.user_ids)
        ? corpo.audience.user_ids.map((v: unknown) => texto(v, 60))
        : [];
      if (ids.length !== 1) {
        return responder({ erro: "audiencia_invalida" }, 400);
      }
      userId = ids[0];
    } else {
      const { data: quem, error: erroQuem } = await supa.auth.getUser(token);
      userId = quem?.user?.id ?? "";
      if (erroQuem || !userId) {
        return responder({ erro: "sem_sessao" }, 401);
      }
      const ids: string[] = Array.isArray(corpo?.audience?.user_ids)
        ? corpo.audience.user_ids.map((v: unknown) => texto(v, 60))
        : [];
      if (ids.length && (ids.length !== 1 || ids[0] !== userId)) {
        return responder({ erro: "so_para_voce" }, 403);
      }
    }

    const titulo = texto(corpo?.title, 110);
    const corpoTexto = texto(corpo?.body, 300);
    const url = texto(corpo?.url, 300) || "/";
    const automacao = texto(corpo?.data?.automation_key, 80) ||
      "boas_vindas_push";
    if (!titulo || !corpoTexto) {
      return responder({ erro: "titulo_e_corpo_obrigatorios" }, 400);
    }

    // Sem credencial, nao reivindica nada e nao queima a trava.
    const sa = credencialFcm();
    if (!sa) {
      logPush("geral_sem_credencial", { automacao });
      return responder({
        ok: false,
        motivo: "sem_credencial_fcm",
        pessoas: 1,
        entregues: 0,
        falhos: 0,
      });
    }
    // OAuth antes de reivindicar: credencial recusada nao
    // queima a trava e a proxima tentativa continua possivel.
    let acesso = "";
    try {
      acesso = await tokenAcessoFcm(sa);
    } catch {
      logPush("geral_credencial_recusada", { automacao });
      return responder({
        ok: false,
        motivo: "credencial_fcm_recusada",
        pessoas: 1,
        entregues: 0,
        falhos: 0,
      });
    }

    const { data: tokens } = await supa
      .from("device_tokens")
      .select("token,platform")
      .eq("user_id", userId)
      .is("invalidated_at", null)
      .limit(10);
    const validos = (tokens ?? []).filter((t: Json) =>
      texto(t.token, 500).length > 20
    );
    if (!validos.length) {
      return responder({
        ok: true,
        motivo: "sem_token_valido",
        pessoas: 1,
        entregues: 0,
        falhos: 0,
      });
    }

    // Trava, um envio por automacao e pessoa, reivindicado antes.
    let { data: reivindicado, error: erroTrava } = await supa
      .from("push_envios_gerais")
      .insert({
        user_id: userId,
        automation_key: automacao,
        titulo,
        corpo: corpoTexto,
        url,
        status: "pendente",
      })
      .select("id")
      .maybeSingle();
    if (erroTrava || !reivindicado) {
      // Falho pode tentar de novo, enviado e pendente nunca
      // repetem, preparo de 2026-12-24.
      const { data: retomado } = await supa
        .from("push_envios_gerais")
        .update({
          status: "pendente",
          titulo,
          corpo: corpoTexto,
          url,
          erro: "",
          updated_at: new Date().toISOString(),
        })
        .eq("automation_key", automacao)
        .eq("user_id", userId)
        .eq("status", "falho")
        .select("id")
        .maybeSingle();
      reivindicado = retomado;
      if (!reivindicado) {
        return responder({
          ok: true,
          ja_enviado: true,
          pessoas: 1,
          entregues: 0,
          falhos: 0,
        });
      }
    }

    let entregue = false;
    let ultimoErro = "";
    for (const aparelho of validos) {
      let r: Response;
      try {
        r = await fetch(
        `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${acesso}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            message: {
              fid: aparelho.token, // identificador novo do Firebase, regra 697 frente1, aparelho registra por register e onRegistered
              notification: { title: titulo, body: corpoTexto },
              data: {
                deep_link: url,
                url,
                tipo: "geral",
                campaign_id: automacao,
                automation_key: automacao,
              },
              android: {
                priority: "high",
                notification: {
                    channel_id: "estudos_juridicos_push",
                      click_action: "FLUTTER_NOTIFICATION_CLICK",
                    icon: "ic_notificacao_balanca",
                    color: "#DC2626",
                  },
              },
              apns: {
                payload: { aps: { sound: "default" } },
              },
            },
          }),
          },
        );
      } catch {
        ultimoErro = "rede_fcm";
        continue;
      }
      if (r.ok) entregue = true;
      else {
        ultimoErro = texto(await r.text(), 300);
        // Token morto invalida igual ao boletim, para nao
        // tentar de novo no mesmo aparelho desinstalado.
        if (tokenMortoFcm(ultimoErro)) {
          await supa
            .from("device_tokens")
            .update({
              invalidated_at: new Date().toISOString(),
              invalid_reason: "fcm_token_morto",
            })
            .eq("token", aparelho.token);
        }
      }
    }

    await supa
      .from("push_envios_gerais")
      .update({
        status: entregue ? "enviado" : "falho",
        erro: entregue ? "" : ultimoErro,
        updated_at: new Date().toISOString(),
      })
      .eq("id", reivindicado.id);

    logPush("geral_resumo", {
      automacao,
      entregues: entregue ? 1 : 0,
      falhos: entregue ? 0 : 1,
    });
    return responder({
      ok: true,
      pessoas: 1,
      entregues: entregue ? 1 : 0,
      falhos: entregue ? 0 : 1,
    });
  } catch (e) {
    console.error("send-push erro:", e);
    return responder({ ok: false, erro: "falha_send_push" }, 500);
  }
});
