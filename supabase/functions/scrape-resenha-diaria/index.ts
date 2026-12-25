// scrape-resenha-diaria, nossa, para Novidades e Radar no Vade.
//
// Coleta a Resenha Diaria oficial do Portal da Legislacao da
// Presidencia e grava em public.resenha_diaria com upsert por
// numero_ato e data_dou. A coleta padrao cobre os ultimos 7 dias
// em America/Sao_Paulo, inclusive quando a semana cruza o mes.
// Backfill com desde e ate so aceita chamada de servico, do cron
// ou do instalador, nunca parametro livre de usuario comum.
//
// Erro de fonte nao vira sucesso vazio: cada mes volta com status,
// quantidade e erro, e se nenhuma fonte entregar ato a resposta e
// 502. Foi esse sucesso falso, somado a funcao nao publicada, que
// deixou Novidades mostrando 0 atos numa semana com leis reais.
//
// Sem popular-texto-resenha: decisao de Mason em 2026-12-19. O
// upsert nao manda texto_completo nem explicacao, entao nunca apaga
// texto ja gravado. Escrita so com service role no servidor.
import {
  decodificarHtmlResenha,
  parseResenhaHtml,
  urlResenhaMes,
  type AtoResenha,
} from "./parser.ts";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-cron-secret",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

interface FonteResenha {
  ano: number;
  mes: number;
  url: string;
  status: number;
  atos: number;
  erro: string | null;
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

function hojeSaoPaulo(): string {
  const partes = new Intl.DateTimeFormat("en-CA", {
    timeZone: "America/Sao_Paulo",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).formatToParts(new Date());
  const valor = Object.fromEntries(partes.map((p) => [p.type, p.value]));
  return `${valor.year}-${valor.month}-${valor.day}`;
}

function somarDias(iso: string, dias: number): string {
  const [ano, mes, dia] = iso.split("-").map(Number);
  const data = new Date(Date.UTC(ano, mes - 1, dia + dias));
  return data.toISOString().slice(0, 10);
}

function dataValida(valor: unknown): valor is string {
  if (typeof valor !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(valor)) {
    return false;
  }
  const [ano, mes, dia] = valor.split("-").map(Number);
  const data = new Date(Date.UTC(ano, mes - 1, dia));
  return data.toISOString().slice(0, 10) === valor;
}

function mesesDoIntervalo(desde: string, ate: string): [number, number][] {
  const meses: [number, number][] = [];
  let [ano, mes] = desde.split("-").map(Number);
  const [anoFim, mesFim] = ate.split("-").map(Number);
  while (ano < anoFim || (ano === anoFim && mes <= mesFim)) {
    meses.push([ano, mes]);
    mes++;
    if (mes > 12) {
      mes = 1;
      ano++;
    }
  }
  return meses;
}

async function autorizacao(
  req: Request,
): Promise<{ ok: boolean; servico: boolean }> {
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const auth = req.headers.get("Authorization") ?? "";
  const token = auth.toLowerCase().startsWith("bearer ")
    ? auth.slice(7).trim()
    : "";
  const apikey = req.headers.get("apikey") ?? "";
  if (service && (token === service || apikey === service)) {
    return { ok: true, servico: true };
  }
  const segredo = Deno.env.get("RESENHA_CRON_SECRET") ?? "";
  if (segredo && req.headers.get("x-cron-secret") === segredo) {
    return { ok: true, servico: true };
  }
  const url = (Deno.env.get("SUPABASE_URL") ?? "").replace(/\/$/, "");
  const anon = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  if (!url || !anon || !token) return { ok: false, servico: false };
  const resposta = await fetch(`${url}/auth/v1/user`, {
    headers: { Authorization: auth, apikey: anon },
  });
  if (!resposta.ok) return { ok: false, servico: false };
  const user = await resposta.json().catch(() => null);
  return { ok: Boolean(user?.id), servico: false };
}

async function buscarHtml(
  url: string,
  timeoutMs: number,
): Promise<{ html: string; status: number } | null> {
  const controle = new AbortController();
  const relogio = setTimeout(() => controle.abort(), timeoutMs);
  try {
    const resposta = await fetch(url, {
      signal: controle.signal,
      headers: {
        "User-Agent":
          "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
        "Accept": "text/html,application/xhtml+xml",
        "Accept-Language": "pt-BR,pt;q=0.9,en;q=0.8",
      },
    });
    if (!resposta.ok) return { html: "", status: resposta.status };
    const html = decodificarHtmlResenha(
      new Uint8Array(await resposta.arrayBuffer()),
      resposta.headers.get("content-type") ?? "",
    );
    return { html, status: resposta.status };
  } catch (_) {
    return null;
  } finally {
    clearTimeout(relogio);
  }
}

// O Planalto tem defesa anti-robo F5 BIG-IP que derruba a conexao
// direta da VPS, provado em 2026-12-23: fetch direto falha de rede
// e a resenha_diaria do Estudos ficou vazia com a coleta agendada
// respondendo 502. A rota que passa e a mesma da funcao antiga do
// Vacatio na mesma VPS: Browserless /unblock com a chave do
// servidor, depois Jina Reader de reserva. Chave so no ambiente,
// nunca no codigo nem no relatorio.
async function buscarHtmlDesbloqueado(
  url: string,
): Promise<string | null> {
  const chave = Deno.env.get("BROWSERLESS_API_KEY") ?? "";
  if (chave) {
    const controle = new AbortController();
    const relogio = setTimeout(() => controle.abort(), 90000);
    try {
      const resposta = await fetch(
        `https://production-sfo.browserless.io/unblock?token=${chave}`,
        {
          method: "POST",
          signal: controle.signal,
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            url,
            content: true,
            waitForTimeout: 15000,
            ttl: 75000,
          }),
        },
      );
      if (resposta.ok) {
        const dados = await resposta.json().catch(() => null);
        const conteudo = typeof dados?.content === "string"
          ? dados.content
          : "";
        if (conteudo && !conteudo.includes("\uFFFD")) return conteudo;
      }
    } catch (_) {
      // cai para a reserva
    } finally {
      clearTimeout(relogio);
    }
  }
  const controle = new AbortController();
  const relogio = setTimeout(() => controle.abort(), 60000);
  try {
    const resposta = await fetch(`https://r.jina.ai/${url}`, {
      signal: controle.signal,
      headers: { "Accept": "text/html", "X-Return-Format": "html" },
    });
    if (!resposta.ok) return null;
    const html = decodificarHtmlResenha(
      new Uint8Array(await resposta.arrayBuffer()),
      resposta.headers.get("content-type") ?? "",
    );
    return html.includes("\uFFFD") ? null : html;
  } catch (_) {
    return null;
  } finally {
    clearTimeout(relogio);
  }
}

async function coletarMes(
  ano: number,
  mes: number,
): Promise<{ atos: AtoResenha[]; fonte: FonteResenha }> {
  const url = urlResenhaMes(ano, mes);
  const fonte: FonteResenha = {
    ano,
    mes,
    url,
    status: 0,
    atos: 0,
    erro: null,
  };
  // Portal novo primeiro e Planalto classico de reserva, mesma
  // resenha oficial. Provado em 2026-12-23: o portal novo devolve
  // pagina de desafio anti-robo para a VPS e o classico responde
  // direto ao runtime com a tabela do mes.
  const mm = String(mes).padStart(2, "0");
  const nomeMes = url.split("-").pop()?.replace(".html", "") ?? "";
  const urls = [
    `https://www.planalto.gov.br/ccivil_03/_ato2023-2026/${ano}/resenha/${mm}-${nomeMes}-${ano}.htm`,
    url,
  ];
  let html = "";
  let atos: AtoResenha[] = [];
  for (const candidata of urls) {
    const direto = await buscarHtml(candidata, 60000);
    if (direto && direto.status > 0) fonte.status = direto.status;
    html = direto?.html ?? "";
    atos = html && !html.includes("\uFFFD")
      ? parseResenhaHtml(html, candidata)
      : [];
    if (atos.length > 0) break;
    const desbloqueado = await buscarHtmlDesbloqueado(candidata);
    if (desbloqueado) {
      html = desbloqueado;
      atos = parseResenhaHtml(html, candidata);
      if (atos.length > 0) {
        fonte.status = 200;
        break;
      }
    }
  }
  fonte.atos = atos.length;
  if (atos.length === 0) {
    fonte.erro = html.includes("\uFFFD")
      ? "charset_com_caractere_quebrado"
      : fonte.status > 0 && fonte.status !== 200
      ? `http_${fonte.status}`
      : "falha_de_rede_ou_fonte_sem_atos";
  }
  return { atos, fonte };
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ erro: "metodo" }, 405);

  const auth = await autorizacao(req);
  if (!auth.ok) return json({ erro: "sem_login" }, 401);

  const corpo = await req.json().catch(() => ({})) as Record<string, unknown>;
  const hoje = hojeSaoPaulo();
  let ate = hoje;
  let desde = somarDias(hoje, -6);
  const pediuIntervalo = corpo.desde !== undefined || corpo.ate !== undefined;
  if (pediuIntervalo) {
    if (!auth.servico) {
      return json({ erro: "backfill_so_servico" }, 403);
    }
    if (!dataValida(corpo.desde) || !dataValida(corpo.ate)) {
      return json({ erro: "intervalo_invalido" }, 400);
    }
    desde = corpo.desde;
    ate = corpo.ate;
    const dias = Math.round(
      (Date.parse(`${ate}T00:00:00Z`) - Date.parse(`${desde}T00:00:00Z`)) /
        86400000,
    ) + 1;
    if (dias < 1 || dias > 62) {
      return json({ erro: "intervalo_maximo_62_dias" }, 400);
    }
  }

  const url = (Deno.env.get("SUPABASE_URL") ?? "").replace(/\/$/, "");
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!url || !service) return json({ erro: "sem_configuracao" }, 500);

  const fontes: FonteResenha[] = [];
  const porChave = new Map<string, AtoResenha>();
  for (const [ano, mes] of mesesDoIntervalo(desde, ate)) {
    const coleta = await coletarMes(ano, mes);
    fontes.push(coleta.fonte);
    for (const ato of coleta.atos) {
      if (ato.data_dou < desde || ato.data_dou > ate) continue;
      porChave.set(`${ato.numero_ato}|${ato.data_dou}`, ato);
    }
  }
  const atos = [...porChave.values()].sort((a, b) =>
    b.data_dou.localeCompare(a.data_dou) ||
    a.numero_ato.localeCompare(b.numero_ato)
  );
  const parcial = fontes.some((f) => f.erro !== null);
  if (atos.length === 0) {
    return json(
      {
        erro: "nenhum_ato_coletado",
        novos: 0,
        total: 0,
        desde,
        ate,
        parcial: true,
        fontes,
      },
      502,
    );
  }

  const existentes: Array<{ numero_ato: string; data_dou: string }> = [];
  for (let deslocamento = 0; ; deslocamento += 1000) {
    const existentesResposta = await fetch(
      `${url}/rest/v1/resenha_diaria?select=numero_ato,data_dou` +
        `&data_dou=gte.${desde}&data_dou=lte.${ate}` +
        `&order=data_dou.asc,numero_ato.asc&limit=1000&offset=${deslocamento}`,
      { headers: { Authorization: `Bearer ${service}`, apikey: service } },
    );
    if (!existentesResposta.ok) {
      return json(
        {
          erro: "ler_existentes",
          status: existentesResposta.status,
          desde,
          ate,
          fontes,
        },
        502,
      );
    }
    const pagina = await existentesResposta.json() as Array<
      { numero_ato: string; data_dou: string }
    >;
    existentes.push(...pagina);
    if (pagina.length < 1000) break;
  }
  const chaves = new Set(
    existentes.map((linha) => `${linha.numero_ato}|${linha.data_dou}`),
  );
  const novos = atos.filter((a) =>
    !chaves.has(`${a.numero_ato}|${a.data_dou}`)
  ).length;

  const gravar = await fetch(
    `${url}/rest/v1/resenha_diaria?on_conflict=numero_ato,data_dou`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${service}`,
        apikey: service,
        "Content-Type": "application/json",
        Prefer: "resolution=merge-duplicates,return=minimal",
      },
      body: JSON.stringify(atos),
    },
  );
  if (!gravar.ok) {
    return json(
      { erro: "gravar", status: gravar.status, desde, ate, fontes },
      502,
    );
  }

  const porDia: Record<string, number> = {};
  for (const ato of atos) porDia[ato.data_dou] = (porDia[ato.data_dou] ?? 0) + 1;
  return json({
    novos,
    total: atos.length,
    desde,
    ate,
    por_dia: porDia,
    parcial,
    fontes,
    fonte: "resenha-diaria",
  });
});
