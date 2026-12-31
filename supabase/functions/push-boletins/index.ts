// Push dos boletins, regra 536, ordem de Wesley em 2026-12-23.
// Vigia chamado pelo pg_cron a cada 10 minutos e tambem logo apos
// a geracao, sempre com a mesma trava: boletim pronto, audio em
// todas as cenas, um push por pessoa por boletim no historico
// boletim_push_envios, tipo ligado na conta da pessoa, capa da
// primeira cena de conteudo, clique abrindo o player do boletim
// certo pelo deep link do tipo com id.
//
// Sem credencial FCM do projeto direito-prime no ambiente
// (FCM_SERVICE_ACCOUNT_JSON ou FCM_ESTUDOS_SERVICE_ACCOUNT_JSON),
// a funcao nao reivindica envio nenhum e devolve
// sem_credencial_fcm, para o vigia tentar de novo depois que a
// credencial entrar, sem queimar a trava de ninguem.
// Sem boletim pronto com audio completo, nao manda generico.
//
// Body opcional, so com service role:
// { boletim_id?: string, somente_user_id?: string, teste?: boolean }
// somente_user_id limita o disparo a uma pessoa, para teste.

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

const TIPOS = ["juridico", "concursos", "noticias"] as const;
type TipoBoletim = typeof TIPOS[number];

const NOME_TIPO: Record<TipoBoletim, string> = {
  juridico: "Boletim de Leis",
  concursos: "Boletim de Concursos",
  noticias: "Boletim de Notícias",
};

const ROTA_TIPO: Record<TipoBoletim, string> = {
  juridico: "/boletins",
  concursos: "/boletins-concursos",
  noticias: "/boletins-noticias",
};

// Canal Android por tipo, regra 539: boletim no canal de
// boletins e noticia no canal de noticias, igual ao push em
// primeiro plano. Canal padrao fica para aviso geral.
const CANAL_TIPO: Record<TipoBoletim, string> = {
  juridico: "boletins_estudos",
  concursos: "boletins_estudos",
  noticias: "noticias_estudos",
};

const COLUNA_PREF: Record<TipoBoletim, string> = {
  juridico: "boletim_leis_push",
  concursos: "boletim_concursos_push",
  noticias: "boletim_noticias_push",
};

function texto(v: unknown): string {
  return String(v ?? "").trim();
}

function cortar(s: string, max: number): string {
  const limpo = s.replace(/\s+/g, " ").trim();
  if (limpo.length <= max) return limpo;
  return limpo.slice(0, max - 1).trimEnd() + "…";
}

/// Titulo persuasivo com o fato principal real da primeira cena
/// de conteudo e corpo curto com beneficio e chamada para ouvir.
/// Exportado para a trava conferir sem mandar push.
export function montarPushBoletim(boletim: Json): {
  titulo: string;
  corpo: string;
  imagem: string;
  deepLink: string;
  totalConteudo: number;
} | null {
  const tipo = (TIPOS.includes(boletim?.tipo) ? boletim.tipo : "juridico") as
    TipoBoletim;
  const cenas: Json[] = Array.isArray(boletim?.roteiro_json)
    ? boletim.roteiro_json
    : [];
  if (!cenas.length) return null;
  // Audio em todas as cenas, sem excecao: cena sem audio segura
  // o push inteiro ate o boletim ficar completo.
  if (cenas.some((c) => !texto(c?.audio_url).startsWith("http"))) {
    return null;
  }
  const conteudo = cenas.filter((c) => texto(c?.kind) === "norma");
  const primeira = conteudo[0];
  if (!primeira) return null;
  const fato = cortar(texto(primeira.titulo), 90);
  if (!fato) return null;
  const total = conteudo.length;
  const unidade = tipo === "noticias"
    ? (total === 1 ? "notícia" : "notícias")
    : tipo === "concursos"
    ? (total === 1 ? "concurso" : "concursos")
    : (total === 1 ? "norma" : "normas");
  const titulo = cortar(`${NOME_TIPO[tipo]}: ${fato}`, 110);
  const corpo = total > 1
    ? `São ${total} ${unidade} de hoje, resumidas em áudio. Toque e ouça agora, sem ler nada.`
    : `O destaque de hoje, resumido em áudio. Toque e ouça agora, sem ler nada.`;
  const imagem = texto(primeira.imagem_url).startsWith("http")
    ? texto(primeira.imagem_url)
    : texto(boletim.thumbnail_url).startsWith("http")
    ? texto(boletim.thumbnail_url)
    : "";
  return {
    titulo,
    corpo,
    imagem,
    deepLink: `${ROTA_TIPO[tipo]}/${boletim.id}`,
    totalConteudo: total,
  };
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
    if (
      !chaveServico || !token ||
      !comparacaoTempoConstante(token, chaveServico)
    ) {
      return responder({ erro: "somente_servidor" }, 401);
    }

    const corpoReq: Json = await req.json().catch(() => ({}));
    const boletimIdPedido = texto(corpoReq?.boletim_id);
    const somenteUserId = texto(corpoReq?.somente_user_id);

    const supa = createClient(env("SUPABASE_URL"), chaveServico, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    // Boletins candidatos: prontos dos ultimos 2 dias, ou o
    // boletim pedido no teste. sem_leis nunca manda push.
    let consulta = supa
      .from("boletins_juridicos")
      .select(
        "id,tipo,data_ref,titulo,status,roteiro_json,thumbnail_url,created_at",
      )
      .eq("status", "pronto")
      .in("tipo", [...TIPOS])
      .order("created_at", { ascending: false })
      .limit(12);
    if (boletimIdPedido) {
      consulta = consulta.eq("id", boletimIdPedido);
    } else {
      const doisDiasAtras = new Date(Date.now() - 2 * 24 * 3600 * 1000)
        .toISOString();
      consulta = consulta.gte("created_at", doisDiasAtras);
    }
    const { data: boletins, error: erroBoletins } = await consulta;
    if (erroBoletins) throw erroBoletins;

    // So boletim de hoje, horario de Brasilia: token que entrar
    // depois nao recebe lote de boletim antigo de uma vez.
    const hojeBrt = new Date(Date.now() - 3 * 3600 * 1000)
      .toISOString().slice(0, 10);
    const prontos = (boletins ?? [])
      .filter((b: Json) => boletimIdPedido || texto(b.data_ref) === hojeBrt)
      .map((b: Json) => ({ boletim: b, push: montarPushBoletim(b) }))
      .filter((x: Json) => x.push !== null);

    if (!prontos.length) {
      return responder({
        ok: true,
        motivo: "sem_boletim_pronto_com_audio_completo",
        boletins: 0,
        pessoas: 0,
        entregues: 0,
        falhos: 0,
      });
    }

    // Tokens validos, um por aparelho, agrupados por pessoa.
    let consultaTokens = supa
      .from("device_tokens")
      .select("user_id,token,platform")
      .is("invalidated_at", null)
      .limit(50000);
    if (somenteUserId) {
      consultaTokens = consultaTokens.eq("user_id", somenteUserId);
    }
    const { data: tokens, error: erroTokens } = await consultaTokens;
    if (erroTokens) throw erroTokens;
    const tokensValidos = (tokens ?? []).filter((t: Json) =>
      texto(t.token).length > 20
    );
    if (!tokensValidos.length) {
      return responder({
        ok: true,
        motivo: "sem_token_valido",
        boletins: prontos.length,
        pessoas: 0,
        entregues: 0,
        falhos: 0,
      });
    }

    // Preferencia por tipo na conta. Sem linha de preferencia,
    // vale o padrao ligado para quem permitiu push.
    const userIds = [...new Set(tokensValidos.map((t: Json) => t.user_id))];
    const { data: prefs } = await supa
      .from("user_reminder_preferences")
      .select(
        "user_id,push_enabled,boletim_leis_push,boletim_concursos_push,boletim_noticias_push",
      )
      .in("user_id", userIds);
    const prefPorUsuario = new Map<string, Json>(
      (prefs ?? []).map((p: Json) => [p.user_id, p]),
    );

    // Credencial FCM do projeto do aplicativo. Sem ela, nada e
    // reivindicado no historico e o vigia tenta de novo depois.
    const sa = credencialFcm();
    if (!sa) {
      logPush("boletins_sem_credencial", {
        boletins: prontos.length,
        pessoas: userIds.length,
      });
      return responder({
        ok: false,
        motivo: "sem_credencial_fcm",
        boletins: prontos.length,
        pessoas: userIds.length,
        entregues: 0,
        falhos: 0,
      });
    }
    // OAuth antes de reivindicar qualquer envio: credencial
    // recusada nao queima a trava de ninguem.
    let acesso = "";
    try {
      acesso = await tokenAcessoFcm(sa);
    } catch {
      logPush("boletins_credencial_recusada", {
        boletins: prontos.length,
        pessoas: userIds.length,
      });
      return responder({
        ok: false,
        motivo: "credencial_fcm_recusada",
        boletins: prontos.length,
        pessoas: userIds.length,
        entregues: 0,
        falhos: 0,
      });
    }

    let pessoas = 0;
    let entregues = 0;
    let falhos = 0;
    let jaEnviados = 0;

    for (const { boletim, push } of prontos) {
      const tipo = boletim.tipo as TipoBoletim;
      const coluna = COLUNA_PREF[tipo];
      const tokensDoTipo = tokensValidos.filter((t: Json) => {
        const pref = prefPorUsuario.get(t.user_id);
        if (!pref) return true;
        if (pref.push_enabled === false) return false;
        return pref[coluna] !== false;
      });
      const porUsuario = new Map<string, Json[]>();
      for (const t of tokensDoTipo) {
        const lista = porUsuario.get(t.user_id) ?? [];
        lista.push(t);
        porUsuario.set(t.user_id, lista);
      }

      for (const [userId, aparelhos] of porUsuario) {
        // Trava: reivindica a linha unica pessoa mais boletim
        // antes de enviar. Vigia rodando de novo, ou dois
        // chamadores juntos, o segundo nao manda nada.
        let { data: reivindicado, error: erroTrava } = await supa
          .from("boletim_push_envios")
          .insert({
            boletim_id: boletim.id,
            user_id: userId,
            tipo,
            status: "pendente",
            titulo: push.titulo,
            corpo: push.corpo,
            imagem_url: push.imagem,
            deep_link: push.deepLink,
          })
          .select("id")
          .maybeSingle();
        if (erroTrava || !reivindicado) {
          // Envio falho pode tentar de novo no vigia seguinte,
          // preparo de 2026-12-24. Reivindicar so linha falho,
          // um chamador vence e o outro nao manda nada. Enviado
          // e pendente nunca repetem.
          const { data: retomado } = await supa
            .from("boletim_push_envios")
            .update({
              status: "pendente",
              titulo: push.titulo,
              corpo: push.corpo,
              imagem_url: push.imagem,
              deep_link: push.deepLink,
              erro: "",
              updated_at: new Date().toISOString(),
            })
            .eq("boletim_id", boletim.id)
            .eq("user_id", userId)
            .eq("status", "falho")
            .select("id")
            .maybeSingle();
          reivindicado = retomado;
          if (!reivindicado) {
            jaEnviados++;
            continue;
          }
        }
        pessoas++;

        let algumEntregue = false;
        let ultimoErro = "";
        for (const aparelho of aparelhos) {
          const mensagem: Json = {
            message: {
              fid: aparelho.token, // identificador novo do Firebase, regra 697 frente1, aparelho registra por register e onRegistered
              notification: {
                title: push.titulo,
                body: push.corpo,
                ...(push.imagem ? { image: push.imagem } : {}),
              },
              data: {
                deep_link: push.deepLink,
                url: push.deepLink,
                tipo: "boletim",
                boletim_tipo: tipo,
                boletim_id: String(boletim.id),
                campaign_id: `boletim:${boletim.id}`,
                ...(push.imagem ? { image: push.imagem } : {}),
              },
              android: {
                priority: "high",
                notification: {
                  channel_id: CANAL_TIPO[tipo],
                      click_action: "FLUTTER_NOTIFICATION_CLICK",
                  icon: "ic_notificacao_balanca",
                  color: "#DC2626",
                  ...(push.imagem ? { image: push.imagem } : {}),
                },
              },
              apns: {
                payload: { aps: { sound: "default", "mutable-content": 1 } },
                ...(push.imagem
                  ? { fcm_options: { image: push.imagem } }
                  : {}),
              },
            },
          };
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
                body: JSON.stringify(mensagem),
              },
            );
          } catch {
            // Rede caiu no meio: marca falho para o vigia
            // seguinte tentar de novo, nunca pendente eterno.
            ultimoErro = "rede_fcm";
            continue;
          }
          if (r.ok) {
            algumEntregue = true;
          } else {
            const detalhe = await r.text();
            ultimoErro = cortar(detalhe, 300);
            // Token morto, aplicativo desinstalado ou dados
            // limpos: invalida para nao tentar de novo.
            if (tokenMortoFcm(detalhe)) {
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
          .from("boletim_push_envios")
          .update({
            status: algumEntregue ? "enviado" : "falho",
            erro: algumEntregue ? "" : ultimoErro,
            updated_at: new Date().toISOString(),
          })
          .eq("id", reivindicado.id);
        if (algumEntregue) entregues++;
        else falhos++;
      }
    }

    logPush("boletins_resumo", {
      boletins: prontos.length,
      pessoas,
      entregues,
      falhos,
      ja_enviados: jaEnviados,
    });
    return responder({
      ok: true,
      boletins: prontos.length,
      pessoas,
      entregues,
      falhos,
      ja_enviados: jaEnviados,
      teste: Boolean(somenteUserId),
    });
  } catch (e) {
    console.error("push-boletins erro:", e);
    return responder({ ok: false, erro: "falha_push_boletins" }, 500);
  }
});
