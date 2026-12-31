// Push cronograma da pessoa, regra 698, ordem de Wesley em
// 2026-12-31. Continuar livro, estudo, licao do dia, revisao
// vencida, resumo do dia, audiobook e Radar, no horario que
// a pessoa escolheu, sem desafio e sem repetir: silencio se
// ja fez hoje, no maximo 2 push pessoais por dia, trava
// unica por tipo e dia em push_envios_gerais.
// Piloto: so dispara para linha piloto=true, salvo a variavel
// PUSH_CRONOGRAMA_TODOS=1 no servidor, decisao de Wesley para
// valer para todos. Chamador unico, pg_cron de 10 em 10
// minutos, igual ao push-boletins, nunca dois chamadores.
// So servidor: bearer precisa ser a chave de servico.

// deno-lint-ignore no-explicit-any
type Json = any;

import { createClient } from "npm:@supabase/supabase-js@2";
import {
  credencialFcm,
  logPush,
  tokenAcessoFcm,
  tokenMortoFcm,
} from "../_shared/fcm.ts";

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

/// Agora no fuso da pessoa, partes simples sem biblioteca.
function agoraNoFuso(fuso: string): {
  dia: string;
  minutos: number;
  inicioDiaUtc: string;
} {
  const partes = new Intl.DateTimeFormat("en-CA", {
    timeZone: fuso,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  }).formatToParts(new Date());
  const p: Record<string, string> = {};
  for (const parte of partes) p[parte.type] = parte.value;
  const dia = `${p.year}-${p.month}-${p.day}`;
  const minutos = Number(p.hour) * 60 + Number(p.minute);
  // Inicio do dia local em UTC, aproximado pelo deslocamento
  // atual do fuso, suficiente para o silencio de ja fez hoje.
  const localComoUtc = Date.parse(
    `${dia}T${p.hour}:${p.minute}:00Z`,
  );
  const deslocamento = localComoUtc - Date.now();
  const inicio = Date.parse(`${dia}T00:00:00Z`) - deslocamento;
  return { dia, minutos, inicioDiaUtc: new Date(inicio).toISOString() };
}

function minutosDoHorario(horario: string): number {
  const [h, m] = horario.split(":").map(Number);
  return (h || 0) * 60 + (m || 0);
}

type Aviso = { titulo: string; corpo: string; url: string };

/// Monta o aviso do tipo, ou null para silencio: ja fez hoje,
/// nada em andamento ou nada novo. Nunca inventa conteudo.
async function montarAviso(
  supa: Json,
  userId: string,
  tipo: string,
  inicioDiaUtc: string,
): Promise<Aviso | null> {
  if (tipo === "continuar_livro") {
    const { data } = await supa
      .from("biblioteca_leitura_progresso")
      .select("titulo,pagina_atual,total_paginas,percentual,updated_at")
      .eq("user_id", userId)
      .lt("percentual", 100)
      .order("updated_at", { ascending: false })
      .limit(1)
      .maybeSingle();
    if (!data || data.updated_at >= inicioDiaUtc) return null;
    const pagina = data.pagina_atual
      ? ` Voce parou na pagina ${data.pagina_atual}.`
      : "";
    return {
      titulo: "Continue seu livro",
      corpo: `${texto(data.titulo, 80)} esta esperando voce.${pagina}`,
      url: "/biblioteca",
    };
  }
  if (tipo === "audiobook") {
    const { data } = await supa
      .from("audiobooks_progresso")
      .select("slug,percentual,concluido,ultimo_play_em")
      .eq("user_id", userId)
      .eq("concluido", false)
      .gt("percentual", 0)
      .order("ultimo_play_em", { ascending: false })
      .limit(1)
      .maybeSingle();
    if (!data || (data.ultimo_play_em ?? "") >= inicioDiaUtc) {
      return null;
    }
    const nome = texto(data.slug, 80).replace(/-/g, " ");
    return {
      titulo: "Continue ouvindo",
      corpo: `Seu audiobook ${nome} parou em ${
        Math.round(Number(data.percentual) || 0)
      } por cento.`,
      url: "/biblioteca",
    };
  }
  if (tipo === "revisao_vencida") {
    const { count } = await supa
      .from("flashcards_progresso")
      .select("id", { count: "exact", head: true })
      .eq("user_id", userId)
      .lte("proxima_revisao_em", new Date().toISOString());
    if (!count) return null;
    const { count: fezHoje } = await supa
      .from("flashcards_progresso")
      .select("id", { count: "exact", head: true })
      .eq("user_id", userId)
      .gte("ultima_resposta_em", inicioDiaUtc);
    if (fezHoje) return null;
    return {
      titulo: "Revisao de hoje",
      corpo: count === 1
        ? "1 flashcard vencido esperando sua revisao."
        : `${count} flashcards vencidos esperando sua revisao.`,
      url: "/flashcards",
    };
  }
  if (tipo === "licao_dia") {
    const { count: fezHoje } = await supa
      .from("licoes_progresso_conta")
      .select("chave", { count: "exact", head: true })
      .eq("user_id", userId)
      .gte("concluida_em", inicioDiaUtc);
    if (fezHoje) return null;
    return {
      titulo: "Licao do dia",
      corpo: "Sua licao de hoje esta pronta, poucos minutos.",
      url: "/estudos/licoes",
    };
  }
  if (tipo === "continuar_estudo") {
    const { data } = await supa
      .from("licoes_progresso_conta")
      .select("chave,percentual,concluida,ultimo_acesso_em")
      .eq("user_id", userId)
      .eq("concluida", false)
      .gt("percentual", 0)
      .order("ultimo_acesso_em", { ascending: false })
      .limit(1)
      .maybeSingle();
    if (!data || (data.ultimo_acesso_em ?? "") >= inicioDiaUtc) {
      return null;
    }
    return {
      titulo: "Continue de onde parou",
      corpo: "Seu estudo ficou no meio, retome em poucos minutos.",
      url: "/estudos/licoes",
    };
  }
  if (tipo === "resumo_dia") {
    const { count: fezHoje } = await supa
      .from("estruturas_progresso_conta")
      .select("chave", { count: "exact", head: true })
      .eq("user_id", userId)
      .ilike("funcao", "resumo%")
      .gte("ultimo_acesso_em", inicioDiaUtc);
    if (fezHoje) return null;
    return {
      titulo: "Resumo do dia",
      corpo: "Um resumo curto para fixar o artigo de hoje.",
      url: "/resumos-juridicos",
    };
  }
  if (tipo === "radar_novidade") {
    const { count } = await supa
      .from("radar_proposicoes")
      .select("id", { count: "exact", head: true })
      .gte("created_at", inicioDiaUtc);
    if (!count) return null;
    return {
      titulo: "Novidade no Radar",
      corpo: count === 1
        ? "1 proposicao nova entrou no Radar hoje."
        : `${count} proposicoes novas entraram no Radar hoje.`,
      url: "/radar",
    };
  }
  return null;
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
    if (!chaveServico || !comparacaoTempoConstante(token, chaveServico)) {
      return responder({ erro: "somente_servidor" }, 401);
    }
    const corpo: Json = await req.json().catch(() => ({}));
    const forcarTipo = texto(corpo?.forcar_tipo, 40);
    const somenteUser = texto(corpo?.somente_user_id, 60);
    const todos = env("PUSH_CRONOGRAMA_TODOS") === "1";

    const supa = createClient(env("SUPABASE_URL"), chaveServico, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    let consulta = supa
      .from("push_cronograma_pessoa")
      .select("user_id,tipo,horario,timezone,piloto")
      .eq("ativo", true)
      .limit(500);
    if (!todos) consulta = consulta.eq("piloto", true);
    // Regra 699: continuar_livro e audiobook saem pela
    // notificacao local do aparelho, com barra de
    // porcentagem. O servidor nao envia estes dois tipos,
    // para nao duplicar. Subir esta funcao junto da build
    // que leva a local, nunca antes, senao o piloto fica
    // sem os dois avisos ate instalar.
    if (!forcarTipo) {
      consulta = consulta.not(
        "tipo",
        "in",
        "(continuar_livro,audiobook)",
      );
    }
    if (somenteUser) consulta = consulta.eq("user_id", somenteUser);
    if (forcarTipo) consulta = consulta.eq("tipo", forcarTipo);
    const { data: linhas, error: erroLinhas } = await consulta;
    if (erroLinhas) {
      logPush("cronograma_erro_linhas", {});
      return responder({ ok: false, erro: "linhas" }, 500);
    }

    const sa = credencialFcm();
    if (!sa) {
      logPush("cronograma_sem_credencial", {});
      return responder({ ok: false, motivo: "sem_credencial_fcm" });
    }
    let acesso = "";
    try {
      acesso = await tokenAcessoFcm(sa);
    } catch {
      logPush("cronograma_credencial_recusada", {});
      return responder({ ok: false, motivo: "credencial_fcm_recusada" });
    }

    let devidos = 0;
    let entregues = 0;
    let silencios = 0;
    let jaEnviados = 0;
    const enviadosPorPessoa = new Map<string, number>();

    for (const linha of linhas ?? []) {
      const fuso = texto(linha.timezone, 60) || "America/Sao_Paulo";
      const agora = agoraNoFuso(fuso);
      const alvo = minutosDoHorario(texto(linha.horario, 10));
      // Devido na janela de 10 minutos do chamador, ou forcado
      // em teste nomeado pelo servidor.
      const devido = forcarTipo
        ? true
        : agora.minutos >= alvo && agora.minutos < alvo + 10;
      if (!devido) continue;
      devidos++;

      // Teto de poucas por dia, 2 push pessoais, boletim fora.
      const { count: hojePessoa } = await supa
        .from("push_envios_gerais")
        .select("id", { count: "exact", head: true })
        .eq("user_id", linha.user_id)
        .ilike("automation_key", `cronograma:%:${agora.dia}`)
        .eq("status", "enviado");
      const jaHoje = (hojePessoa ?? 0) +
        (enviadosPorPessoa.get(linha.user_id) ?? 0);
      if (jaHoje >= 2 && !forcarTipo) {
        silencios++;
        continue;
      }

      const aviso = await montarAviso(
        supa,
        linha.user_id,
        linha.tipo,
        agora.inicioDiaUtc,
      );
      if (!aviso) {
        silencios++;
        continue;
      }

      const { data: tokens } = await supa
        .from("device_tokens")
        .select("token,platform")
        .eq("user_id", linha.user_id)
        .is("invalidated_at", null)
        .limit(10);
      const validos = (tokens ?? []).filter((t: Json) =>
        texto(t.token, 500).length > 20
      );
      if (!validos.length) {
        silencios++;
        continue;
      }

      const automacao = `cronograma:${linha.tipo}:${agora.dia}`;
      let { data: reivindicado } = await supa
        .from("push_envios_gerais")
        .insert({
          user_id: linha.user_id,
          automation_key: automacao,
          titulo: aviso.titulo,
          corpo: aviso.corpo,
          url: aviso.url,
          status: "pendente",
        })
        .select("id")
        .maybeSingle();
      if (!reivindicado) {
        const { data: retomado } = await supa
          .from("push_envios_gerais")
          .update({
            status: "pendente",
            titulo: aviso.titulo,
            corpo: aviso.corpo,
            url: aviso.url,
            erro: "",
            updated_at: new Date().toISOString(),
          })
          .eq("automation_key", automacao)
          .eq("user_id", linha.user_id)
          .eq("status", "falho")
          .select("id")
          .maybeSingle();
        reivindicado = retomado;
      }
      if (!reivindicado) {
        jaEnviados++;
        continue;
      }

      let entregue = false;
      let ultimoErro = "";
      for (const aparelho of validos) {
        try {
          const r = await fetch(
            `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
            {
              method: "POST",
              headers: {
                Authorization: `Bearer ${acesso}`,
                "Content-Type": "application/json",
              },
              body: JSON.stringify({
                message: {
                  fid: aparelho.token,
                  notification: {
                    title: aviso.titulo,
                    body: aviso.corpo,
                  },
                  data: {
                    deep_link: aviso.url,
                    url: aviso.url,
                    tipo: linha.tipo,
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
                  apns: { payload: { aps: { sound: "default" } } },
                },
              }),
            },
          );
          if (r.ok) entregue = true;
          else {
            ultimoErro = texto(await r.text(), 300);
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
        } catch {
          ultimoErro = "rede_fcm";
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
      if (entregue) {
        entregues++;
        enviadosPorPessoa.set(
          linha.user_id,
          (enviadosPorPessoa.get(linha.user_id) ?? 0) + 1,
        );
      }
    }

    logPush("cronograma_resumo", {
      linhas: (linhas ?? []).length,
      devidos,
      entregues,
      silencios,
      ja_enviados: jaEnviados,
      piloto: !todos,
    });
    return responder({
      ok: true,
      linhas: (linhas ?? []).length,
      devidos,
      entregues,
      silencios,
      ja_enviados: jaEnviados,
      piloto: !todos,
    });
  } catch (e) {
    console.error("push-cronograma erro:", e);
    return responder({ ok: false, erro: "falha_push_cronograma" }, 500);
  }
});
