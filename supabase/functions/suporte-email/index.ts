// E-mail automatico do suporte Estudos Juridicos, regras 516 e 526.
// A fila nasce nas RPC do banco. Esta funcao so processa itens
// pendentes e usa o SMTP ja configurado no servidor. Destinatario,
// assunto e texto vem do chamado gravado, nunca do corpo do cliente.
// Segredo SMTP fica somente no ambiente da VPS.
// Remetente visivel: suporte@direitoprime.com.br, falando pela equipe.
// Rota de envio e DNS em supabase/SMTP-SUPORTE.md. Sem provedor real
// configurado, a funcao nao reivindica item nenhum da fila, para nao
// queimar tentativas com o SMTP de exemplo do modelo.

import { createClient } from "npm:@supabase/supabase-js@2";
import nodemailer from "npm:nodemailer@6.9.16";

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

function clienteAdmin(): Json {
  const url = env("SUPABASE_URL");
  const chave = env("SUPABASE_SERVICE_ROLE_KEY") || env("SERVICE_ROLE_KEY");
  if (!url || !chave) throw new Error("configuracao_supabase");
  return createClient(url, chave, {
    auth: { persistSession: false, autoRefreshToken: false },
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

async function autenticar(req: Request): Promise<{ userId: string | null; email: string; serviceRole: boolean }> {
  const token = (req.headers.get("authorization") ?? "")
    .replace(/^Bearer\s+/i, "").trim();
  if (!token) throw new Error("sem_login");
  const chaveServico = env("SUPABASE_SERVICE_ROLE_KEY") || env("SERVICE_ROLE_KEY");
  if (chaveServico && comparacaoTempoConstante(token, chaveServico)) {
    return { userId: null, email: "", serviceRole: true };
  }
  const url = env("SUPABASE_URL");
  const anon = env("SUPABASE_ANON_KEY") || env("ANON_KEY");
  const cliente = createClient(url, anon, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data, error } = await cliente.auth.getUser(token);
  if (error || !data?.user) throw new Error("sessao_invalida");
  return {
    userId: data.user.id,
    email: String(data.user.email ?? "").trim().toLowerCase(),
    serviceRole: false,
  };
}

const emailsAdmin = new Set([
  "wn7corporation@gmail.com",
  "suporte.vacatio@gmail.com",
  "wn7juridico@gmail.com",
]);

function escaparHtml(texto: string): string {
  return texto
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}

function conteudoEmail(item: Json, chamado: Json, mensagem: Json | null) {
  const numero = chamado.numero;
  const assuntoChamado = String(chamado.assunto ?? "Suporte");
  const textoMensagem = String(mensagem?.mensagem ?? chamado.ultima_mensagem_resumo ?? "");
  const nome = String(chamado.nome ?? "").trim();
  let assunto = "";
  let abertura = "";
  if (item.tipo === "recebido") {
    assunto = `[Estudos Jurídicos] Chamado #${numero} recebido`;
    abertura = `Recebemos seu chamado #${numero}. Nossa equipe vai responder por aqui e dentro do aplicativo.`;
  } else if (item.tipo === "resposta") {
    assunto = `[Estudos Jurídicos] Resposta no chamado #${numero}`;
    abertura = `A equipe respondeu seu chamado #${numero}.`;
  } else if (item.tipo === "novo_chamado_admin") {
    assunto = `[Suporte Estudos] Novo chamado #${numero}: ${assuntoChamado}`;
    abertura = `Novo chamado de ${nome || chamado.email}.`;
  } else {
    assunto = `[Suporte Estudos] Nova mensagem no chamado #${numero}`;
    abertura = `${nome || chamado.email} respondeu no chamado.`;
  }
  const texto = [
    abertura,
    "",
    `Assunto: ${assuntoChamado}`,
    "",
    textoMensagem,
    "",
    "Para continuar a conversa, abra Estudos Jurídicos, Menu, Suporte.",
    "Equipe Estudos Jurídicos",
  ].join("\n");
  // Logo redondo oficial do icone, ordem de Wesley em 2026-12-23:
  // foto da Equipe Estudos Juridicos no topo de todo e-mail do
  // suporte. Arquivo publico no R2 aplicativo-midias, conferido
  // abrindo. Tabela simples para abrir igual no celular e no
  // computador, texto alternativo para quando a imagem nao carrega.
  const logoUrl =
    "https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/marca/logo-redondo-email.png";
  const html = `<div style="font-family:Arial,sans-serif;line-height:1.55;color:#181819;max-width:600px;margin:0 auto">
<table role="presentation" cellpadding="0" cellspacing="0" style="border-collapse:collapse;margin:0 0 18px 0"><tr>
<td style="vertical-align:middle;padding-right:14px"><img src="${logoUrl}" width="64" height="64" alt="Logo Estudos Jurídicos" style="display:block;width:64px;height:64px;border-radius:50%;border:0"></td>
<td style="vertical-align:middle"><div style="font-size:20px;font-weight:bold;color:#181819">Equipe Estudos Jurídicos</div><div style="font-size:13px;color:#5b5b60">suporte@direitoprime.com.br</div></td>
</tr></table>
<p>${escaparHtml(abertura)}</p>
<p><strong>Assunto:</strong> ${escaparHtml(assuntoChamado)}</p>
<div style="white-space:pre-wrap;background:#f4f4f5;border-left:4px solid #e61942;padding:14px">${escaparHtml(textoMensagem)}</div>
<p>Para continuar a conversa, abra <strong>Estudos Jurídicos, Menu, Suporte</strong>.</p>
<p>Equipe Estudos Jurídicos</p></div>`;
  return { assunto, texto, html };
}

const REMETENTE_SUPORTE = "suporte@direitoprime.com.br";

function remetenteSuporte(): { nome: string; email: string } {
  const emailConfigurado = env("SUPORTE_EMAIL_FROM") || env("SMTP_ADMIN_EMAIL");
  const email = emailConfigurado && !emailConfigurado.endsWith("@example.com")
    ? emailConfigurado
    : REMETENTE_SUPORTE;
  const nomeConfigurado = env("SMTP_SENDER_NAME");
  const nome = nomeConfigurado && nomeConfigurado !== "fake_sender"
    ? nomeConfigurado
    : "Equipe Estudos Jurídicos";
  return { nome, email };
}

function transporteSmtp(): Json {
  const host = env("SMTP_HOST");
  const port = Number(env("SMTP_PORT") || "587");
  const user = env("SMTP_USER");
  const pass = env("SMTP_PASS");
  // Valores de exemplo do modelo do Supabase nao sao provedor real.
  // Parar antes de reivindicar a fila: item continua pendente com
  // zero tentativas ate o provedor de verdade entrar no servidor.
  if (
    !host || host === "supabase-mail" || !host.includes(".") ||
    !Number.isInteger(port) || !user || !pass
  ) {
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
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return responder({ success: false, error: "Método não aceito." }, 405);

  try {
    const auth = await autenticar(req);
    let corpo: Json = {};
    try {
      const texto = await req.text();
      corpo = texto.trim() ? JSON.parse(texto) : {};
    } catch {
      return responder({ success: false, error: "Corpo inválido." }, 400);
    }
    const chamadoId = String(corpo.chamado_id ?? corpo.chamadoId ?? "").trim();
    const admin = clienteAdmin();

    let consulta = admin
      .from("suporte_email_fila")
      .select("id,chamado_id,mensagem_id,tipo,destinatario,status,tentativas,created_at")
      .in("status", ["pendente", "erro"])
      .lt("tentativas", 5)
      .order("created_at", { ascending: true })
      .limit(auth.serviceRole ? 50 : 10);
    if (chamadoId) consulta = consulta.eq("chamado_id", chamadoId);
    const { data: fila, error: erroFila } = await consulta;
    if (erroFila) throw erroFila;

    let enviados = 0;
    let erros = 0;
    let ignorados = 0;
    const remetente = remetenteSuporte();
    // Antes de reivindicar qualquer item: sem provedor real, a fila
    // fica intacta e o cron tenta de novo quando houver provedor.
    const transporte = transporteSmtp();

    for (const item of fila ?? []) {
      const { data: chamado, error: erroChamado } = await admin
        .from("suporte_chamados")
        .select("id,numero,user_id,email,nome,assunto,status,ultima_mensagem_resumo")
        .eq("id", item.chamado_id)
        .maybeSingle();
      if (erroChamado || !chamado) {
        ignorados++;
        continue;
      }
      const podeProcessar = auth.serviceRole ||
        chamado.user_id === auth.userId || emailsAdmin.has(auth.email);
      if (!podeProcessar) {
        ignorados++;
        continue;
      }

      // Reivindica o item antes de enviar para duas chamadas nao
      // mandarem o mesmo e-mail. Se o processo cair no meio, o cron
      // de recuperacao devolve itens presos em enviando.
      const { data: reivindicado, error: erroClaim } = await admin
        .from("suporte_email_fila")
        .update({ status: "enviando", tentativas: Number(item.tentativas ?? 0) + 1 })
        .eq("id", item.id)
        .in("status", ["pendente", "erro"])
        .select("id")
        .maybeSingle();
      if (erroClaim || !reivindicado) {
        ignorados++;
        continue;
      }

      try {
        let mensagem: Json = null;
        if (item.mensagem_id) {
          const { data } = await admin
            .from("suporte_mensagens")
            .select("id,mensagem,autor_tipo,created_at")
            .eq("id", item.mensagem_id)
            .maybeSingle();
          mensagem = data;
        }
        const conteudo = conteudoEmail(item, chamado, mensagem);
        await transporte.sendMail({
          from: { name: remetente.nome, address: remetente.email },
          to: item.destinatario,
          replyTo: REMETENTE_SUPORTE,
          subject: conteudo.assunto,
          text: conteudo.texto,
          html: conteudo.html,
          headers: {
            "X-Estudos-Chamado": String(chamado.numero),
            // Mesma chave em toda tentativa do mesmo item da fila:
            // provedor com idempotencia nao manda o e-mail duas vezes.
            "Resend-Idempotency-Key": `suporte-fila-${item.id}`,
            "X-Entity-Ref-ID": `suporte-fila-${item.id}`,
          },
        });
        await admin
          .from("suporte_email_fila")
          .update({ status: "enviado", enviado_em: new Date().toISOString(), erro_resumido: null })
          .eq("id", item.id);
        enviados++;
      } catch (erro) {
        erros++;
        const codigo = String((erro as Json)?.code ?? (erro as Error)?.name ?? "smtp_erro")
          .slice(0, 80);
        const respostaSmtp = Number((erro as Json)?.responseCode ?? 0);
        // Erro permanente nao melhora tentando de novo de 5 em 5
        // minutos: DNS, login recusado, destinatario recusado e
        // resposta 5xx do provedor param na hora, com o motivo
        // legivel gravado sem segredo. Erro passageiro continua
        // tentando ate o teto de 5 tentativas da consulta.
        const permanente = ["EDNS", "EAUTH", "EENVELOPE"].includes(codigo) ||
          respostaSmtp >= 500;
        console.error("suporte email falhou", codigo, permanente ? "permanente" : "passageiro");
        await admin
          .from("suporte_email_fila")
          .update({
            status: "erro",
            erro_resumido: permanente ? `permanente:${codigo}` : codigo,
            ...(permanente ? { tentativas: 5 } : {}),
          })
          .eq("id", item.id);
      }
    }

    return responder({ success: true, enviados, erros, ignorados });
  } catch (erro) {
    const codigo = String((erro as Error)?.message ?? "erro_interno").slice(0, 80);
    if (codigo === "smtp_nao_configurado") {
      // Sem provedor real ainda: fila intacta, cron sem erro de
      // 5 em 5 minutos, e ninguem declara e-mail enviado.
      console.log("suporte email aguardando provedor smtp");
      return responder({ success: true, enviados: 0, erros: 0, aguardando_provedor: true });
    }
    console.error("suporte email erro", codigo);
    const status = codigo === "sem_login" || codigo === "sessao_invalida" ? 401 : 500;
    return responder({ success: false, error: "Não foi possível processar o e-mail agora.", codigo }, status);
  }
});
