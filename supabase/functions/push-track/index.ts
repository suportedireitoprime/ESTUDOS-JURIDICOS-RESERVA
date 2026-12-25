// Push track, regra 546, decisao de Wesley em 2026-12-23.
// Registra abertura de push por pessoa e boletim ou notificacao.
// Dono so escreve o seu: user_id vem do JWT da sessao, nunca do
// corpo. Token nunca entra no registro nem na resposta.
// Body do aplicativo: { campaign_id, event_type, boletim_id?,
//   notificacao_id?, metadata: { install_id, platform, ... } }

import { createClient } from "npm:@supabase/supabase-js@2";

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

function texto(v: unknown, max = 200): string {
  return String(v ?? "").trim().slice(0, max);
}

const EVENTOS = ["opened", "clicked", "converted", "dwell", "completed"];
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/// Metadata limpa, sem token, sem chave, teto de tamanho.
function metadataLimpa(bruta: Json): Json {
  const limpa: Json = {};
  if (!bruta || typeof bruta !== "object") return limpa;
  for (const [chave, valor] of Object.entries(bruta)) {
    const nome = chave.toLowerCase();
    if (
      nome.includes("token") || nome.includes("key") ||
      nome.includes("secret") || nome.includes("password")
    ) continue;
    if (typeof valor === "string") limpa[chave] = valor.slice(0, 300);
    else if (typeof valor === "number" || typeof valor === "boolean") {
      limpa[chave] = valor;
    }
  }
  return limpa;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }
  try {
    const chaveServico = env("SUPABASE_SERVICE_ROLE_KEY") ||
      env("SERVICE_ROLE_KEY");
    const tokenSessao = (req.headers.get("authorization") ?? "")
      .replace(/^Bearer\s+/i, "").trim();
    if (!chaveServico || !tokenSessao) {
      return responder({ erro: "sem_sessao" }, 401);
    }
    const supa = createClient(env("SUPABASE_URL"), chaveServico, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: quem, error: erroQuem } = await supa.auth.getUser(
      tokenSessao,
    );
    const userId = quem?.user?.id ?? "";
    if (erroQuem || !userId) {
      return responder({ erro: "sem_sessao" }, 401);
    }

    const corpo: Json = await req.json().catch(() => ({}));
    const metadata = metadataLimpa(corpo?.metadata);
    const eventoBruto = texto(corpo?.event_type, 30) || "opened";
    const evento = EVENTOS.includes(eventoBruto) ? eventoBruto : "opened";
    const boletimBruto = texto(corpo?.boletim_id ?? metadata.boletim_id, 60);
    const boletimId = UUID.test(boletimBruto) ? boletimBruto : null;
    const campanha = texto(corpo?.campaign_id, 200) ||
      (boletimId ? `boletim:${boletimId}` : "");

    const { data: gravado, error: erroGravar } = await supa
      .from("push_aberturas")
      .insert({
        user_id: userId,
        campaign_id: campanha,
        boletim_id: boletimId,
        notificacao_id: texto(
          corpo?.notificacao_id ?? metadata.notificacao_id,
          200,
        ),
        event_type: evento,
        install_id: texto(metadata.install_id, 120),
        platform: texto(metadata.platform, 40),
        metadata,
      })
      .select("id,created_at")
      .maybeSingle();

    if (erroGravar) {
      // Abertura repetida cai na trava unica, nao e erro da pessoa.
      if (String(erroGravar.code) === "23505") {
        return responder({ ok: true, ja_registrado: true, evento });
      }
      throw erroGravar;
    }

    // Marca abertura no envio do boletim, so a linha do dono.
    if (boletimId && (evento === "opened" || evento === "clicked")) {
      const { data: envio } = await supa
        .from("boletim_push_envios")
        .select("id,opened_at,aberturas")
        .eq("boletim_id", boletimId)
        .eq("user_id", userId)
        .maybeSingle();
      if (envio) {
        await supa
          .from("boletim_push_envios")
          .update({
            opened_at: envio.opened_at ?? new Date().toISOString(),
            aberturas: (envio.aberturas ?? 0) + 1,
            updated_at: new Date().toISOString(),
          })
          .eq("id", envio.id);
      }
    }

    return responder({
      ok: true,
      ja_registrado: false,
      evento,
      abertura_id: gravado?.id ?? null,
    });
  } catch (e) {
    console.error("push-track erro:", e);
    return responder({ ok: false, erro: "falha_push_track" }, 500);
  }
});
