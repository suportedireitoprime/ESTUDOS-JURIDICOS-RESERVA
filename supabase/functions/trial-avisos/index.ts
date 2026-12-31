// Avisos do teste de 3 dias, regra 639, ordem de Wesley em
// 2026-12-25: push e e-mail persuasivos em cada dia do teste
// para a pessoa assinar, trava contra duplicar em
// trial_avisos_estudos, unique por pessoa, dia e canal, e nada
// para quem ja assinou, admin ou Premium de qualquer fonte.
//
// Preparado, nao ativado: sem credencial FCM o push nao
// reivindica trava nenhuma e responde sem_credencial_fcm.
// E-mail usa o mesmo SMTP do suporte, remetente da equipe.
// Modo teste so aceita destino da lista admin, para Wesley
// conferir antes de qualquer cliente. Cron nasce desligado.
import { createClient } from "npm:@supabase/supabase-js@2";
import nodemailer from "npm:nodemailer@6.9.16";
import { credencialFcm, tokenAcessoFcm, tokenMortoFcm } from "../_shared/fcm.ts";

// deno-lint-ignore no-explicit-any
type Json = any;

const emailsAdmin = new Set([
  "wn7corporation@gmail.com",
  "wn7juridico@gmail.com",
]);

const mensagens: Record<number, { titulo: string; corpo: string }> = {
  1: {
    titulo: "Seu teste de 3 dias começou",
    corpo:
      "Aproveite o acesso completo: leis comentadas artigo por artigo, questões, flashcards e áudios. Conheça tudo hoje e veja como fica fácil estudar num só lugar.",
  },
  2: {
    titulo: "Faltam 2 dias do seu teste",
    corpo:
      "Seu progresso já está guardado. Assinando agora, você continua de onde parou, sem perder trilhas, favoritos nem desempenho. Anual por R$ 99,90, menos de R$ 8,33 por mês.",
  },
  3: {
    titulo: "Hoje é o último dia do seu teste",
    corpo:
      "Quando o teste acabar, o acesso completo pausa. Garanta o anual por R$ 99,90 ou o vitalício por R$ 149,90 em pagamento único e continue estudando sem interrupção.",
  },
};

function env(nome: string): string {
  return (Deno.env.get(nome) ?? "").trim();
}

function responder(corpo: Json, status = 200): Response {
  return new Response(JSON.stringify(corpo), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function comparacaoTempoConstante(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diferenca = 0;
  for (let i = 0; i < a.length; i++) {
    diferenca |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diferenca === 0;
}

async function jaAssinou(supa: Json, userId: string): Promise<boolean> {
  const agora = new Date().toISOString();
  const { data: perfil } = await supa
    .from("profiles")
    .select("email, is_premium, plano")
    .eq("id", userId)
    .maybeSingle();
  const email = String(perfil?.email ?? "").trim().toLowerCase();
  if (emailsAdmin.has(email)) return true;
  const plano = String(perfil?.plano ?? "").toLowerCase();
  if (
    perfil?.is_premium === true ||
    plano.includes("vital") || plano.includes("anual") ||
    plano.includes("mensal") || plano.includes("premium") ||
    plano === "pro"
  ) {
    return true;
  }
  for (
    const [tabela, status] of [
      ["assinaturas", ["ACTIVE", "active", "CONFIRMED", "confirmed", "RECEIVED", "received", "PAID", "paid", "cancel_at_period_end"]],
      ["play_subscriptions", ["SUBSCRIPTION_STATE_ACTIVE", "SUBSCRIPTION_STATE_IN_GRACE_PERIOD"]],
      ["apple_subscriptions", ["active", "in_grace"]],
    ] as const
  ) {
    const { data } = await supa
      .from(tabela)
      .select("user_id")
      .eq("user_id", userId)
      .in("status", [...status])
      .or(`expires_at.is.null,expires_at.gt.${agora}`)
      .limit(1);
    if ((data ?? []).length > 0) return true;
  }
  return false;
}

function transporteSmtp(): Json {
  const host = env("SMTP_HOST");
  const port = Number(env("SMTP_PORT") || "587");
  const user = env("SMTP_USER");
  const pass = env("SMTP_PASS");
  if (!host || host === "supabase-mail" || !host.includes(".") || !user || !pass) {
    throw new Error("smtp_nao_configurado");
  }
  return nodemailer.createTransport({
    host,
    port,
    secure: port === 465,
    requireTLS: port !== 465,
    auth: { user, pass },
    connectionTimeout: 15000,
    greetingTimeout: 15000,
    socketTimeout: 20000,
  });
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return responder({ erro: "metodo" }, 405);
  const chaveServico = env("SUPABASE_SERVICE_ROLE_KEY") || env("SERVICE_ROLE_KEY");
  const token = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "").trim();
  if (!chaveServico || !comparacaoTempoConstante(token, chaveServico)) {
    return responder({ erro: "somente_servidor" }, 401);
  }
  const corpo: Json = await req.json().catch(() => ({}));
  const supa = createClient(env("SUPABASE_URL"), chaveServico, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // Teste para Wesley antes de cliente: so destino admin.
  if (corpo?.teste === true) {
    const destino = String(corpo?.destino ?? "").trim().toLowerCase();
    const dia = [1, 2, 3].includes(Number(corpo?.dia)) ? Number(corpo.dia) : 1;
    if (!emailsAdmin.has(destino)) {
      return responder({ erro: "teste_so_admin" }, 400);
    }
    const m = mensagens[dia];
    await transporteSmtp().sendMail({
      from: { name: "Equipe Estudos Jurídicos", address: "suporte@direitoprime.com.br" },
      to: destino,
      replyTo: "suporte@direitoprime.com.br",
      subject: `[Teste dia ${dia}] ${m.titulo}`,
      text: `${m.corpo}\n\nAbra Estudos Jurídicos e toque em Ver planos.\nEquipe Estudos Jurídicos`,
    });
    return responder({ ok: true, teste: true, dia, enviados: 1 });
  }

  const agora = new Date();
  const { data: trials } = await supa
    .from("assinatura_trials_estudos")
    .select("user_id, iniciado_em, expira_em, status")
    .eq("status", "ativo")
    .gt("expira_em", agora.toISOString())
    .limit(500);

  let emails = 0;
  let pushes = 0;
  let ignorados = 0;
  const sa = credencialFcm();
  let acessoFcm = "";
  if (sa) {
    try {
      acessoFcm = await tokenAcessoFcm(sa);
    } catch {
      acessoFcm = "";
    }
  }

  for (const trial of trials ?? []) {
    const iniciado = new Date(trial.iniciado_em).getTime();
    const dia = Math.floor((agora.getTime() - iniciado) / 86400000) + 1;
    if (dia < 1 || dia > 3) continue;
    if (await jaAssinou(supa, trial.user_id)) {
      ignorados++;
      continue;
    }
    const m = mensagens[dia];

    // E-mail, trava reivindicada antes de enviar.
    const { data: perfil } = await supa
      .from("profiles")
      .select("email")
      .eq("id", trial.user_id)
      .maybeSingle();
    const destino = String(perfil?.email ?? "").trim().toLowerCase();
    if (destino && !emailsAdmin.has(destino)) {
      const { data: trava } = await supa
        .from("trial_avisos_estudos")
        .insert({ user_id: trial.user_id, dia, canal: "email", status: "enviando", tentativas: 1 })
        .select("id")
        .maybeSingle();
      if (trava) {
        try {
          await transporteSmtp().sendMail({
            from: { name: "Equipe Estudos Jurídicos", address: "suporte@direitoprime.com.br" },
            to: destino,
            replyTo: "suporte@direitoprime.com.br",
            subject: m.titulo,
            text: `${m.corpo}\n\nAbra Estudos Jurídicos e toque em Ver planos.\nEquipe Estudos Jurídicos`,
            headers: { "Resend-Idempotency-Key": `trial-aviso-${trava.id}` },
          });
          await supa.from("trial_avisos_estudos")
            .update({ status: "enviado", enviado_em: new Date().toISOString() })
            .eq("id", trava.id);
          emails++;
        } catch (erro) {
          await supa.from("trial_avisos_estudos")
            .update({ status: "erro", erro_resumido: String((erro as Error)?.name ?? "smtp_erro").slice(0, 80) })
            .eq("id", trava.id);
        }
      }
    }

    // Push so com credencial FCM valida, sem queimar trava antes.
    if (!sa || !acessoFcm) continue;
    const { data: tokens } = await supa
      .from("device_tokens")
      .select("token")
      .eq("user_id", trial.user_id)
      .is("invalidated_at", null)
      .limit(10);
    const validos = (tokens ?? []).filter((t: Json) => String(t.token ?? "").length > 20);
    if (!validos.length) continue;
    const { data: travaPush } = await supa
      .from("trial_avisos_estudos")
      .insert({ user_id: trial.user_id, dia, canal: "push", status: "enviando", tentativas: 1 })
      .select("id")
      .maybeSingle();
    if (!travaPush) continue;
    let entregue = false;
    for (const aparelho of validos) {
      const r = await fetch(
        `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${acessoFcm}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            message: {
              fid: aparelho.token, // identificador novo do Firebase, regra 697 frente1, aparelho registra por register e onRegistered
              notification: { title: m.titulo, body: m.corpo },
              data: { deep_link: "/planos", url: "/planos", tipo: "trial" },
              android: {
                priority: "high",
                notification: {
                    channel_id: "estudos_juridicos_push",
                      click_action: "FLUTTER_NOTIFICATION_CLICK",
                    icon: "ic_notificacao_balanca",
                    color: "#DC2626",
                  },
              },
              apns: { payload: { aps: { sound: "default" } } },
            },
          }),
        },
      ).catch(() => null);
      if (r?.ok) entregue = true;
      else if (r) {
        const textoErro = await r.text().catch(() => "");
        if (tokenMortoFcm(textoErro)) {
          await supa.from("device_tokens")
            .update({ invalidated_at: new Date().toISOString(), invalid_reason: "fcm_token_morto" })
            .eq("token", aparelho.token);
        }
      }
    }
    await supa.from("trial_avisos_estudos")
      .update({
        status: entregue ? "enviado" : "erro",
        enviado_em: entregue ? new Date().toISOString() : null,
      })
      .eq("id", travaPush.id);
    if (entregue) pushes++;
  }

  return responder({
    ok: true,
    trials: (trials ?? []).length,
    emails,
    pushes,
    ignorados,
    push_preparado: Boolean(sa && acessoFcm),
    motivo_push: sa && acessoFcm ? null : "sem_credencial_fcm",
  });
});
