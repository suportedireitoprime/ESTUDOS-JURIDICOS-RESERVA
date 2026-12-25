// Raspagem de noticias do Feed Juridico, Supabase Estudos na VPS.
//
// Erro corrigido em 2026-12-18: a versao do APP.PRIME lia os RSS
// do Gran pela api.rss2json.com sem chave. O servico gratuito
// servia cache velho, Gran Concursos parado as 11h de Brasilia e
// Gran OAB parado em 16/12, mesmo com noticia nova no RSS direto.
// Alem disso thumbnail e enclosure vinham vazios e imagem_url
// ficava nula em todas as linhas, entao a lista abria sem capa.
//
// Esta versao le o RSS direto da fonte, sem rss2json e sem chave
// de browser: Gran OAB, Gran Concursos e Migalhas respondem com
// fetch comum. A capa sai da primeira imagem do conteudo do item
// e, no Migalhas, do og:image da pagina da noticia. Grava em
// noticias_juridicas com upsert por link, retencao de 15 dias.
//
// Quem chama e um cron so, pg_cron a cada 10 minutos, ver
// ../cron-10min-unico.sql. Nenhum segredo neste arquivo: URL e
// chave de servico vem do ambiente das funcoes na VPS.

import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

interface Fonte {
  rssUrl: string;
  fonte: "migalhas" | "gran_oab" | "gran_concursos";
  categoriaDefault: string;
  limit: number;
  capaOgImage: boolean;
}

const FONTES: Fonte[] = [
  {
    rssUrl: "https://www.migalhas.com.br/rss/rss.xml",
    fonte: "migalhas",
    categoriaDefault: "Notícia Jurídica",
    limit: 20,
    capaOgImage: true,
  },
  {
    rssUrl: "https://oab.grancursosonline.com.br/blog/feed/",
    fonte: "gran_oab",
    categoriaDefault: "OAB",
    limit: 15,
    capaOgImage: false,
  },
  {
    rssUrl: "https://blog.grancursosonline.com.br/feed/",
    fonte: "gran_concursos",
    categoriaDefault: "Concursos",
    limit: 15,
    capaOgImage: false,
  },
];

const TIMEOUT_MS = 25_000;
const RETENCAO_DIAS = 15;

function decodificar(texto: string): string {
  return texto
    .replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, "$1")
    .replace(/&amp;/g, "&")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"')
    .replace(/&#039;|&apos;/g, "'")
    .replace(/&nbsp;/g, " ")
    .replace(/&#(\d+);/g, (_, c) => String.fromCharCode(Number(c)));
}

function semHtml(html: string): string {
  return decodificar(html)
    .replace(/<script[\s\S]*?<\/script>/gi, "")
    .replace(/<style[\s\S]*?<\/style>/gi, "")
    .replace(/<[^>]+>/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

function htmlParaMarkdown(html: string): string {
  if (!html) return "";
  return decodificar(html)
    .replace(/<script[\s\S]*?<\/script>/gi, "")
    .replace(/<style[\s\S]*?<\/style>/gi, "")
    .replace(
      /<h([1-4])[^>]*>([\s\S]*?)<\/h\1>/gi,
      (_, l, t) => `\n\n${"#".repeat(+l)} ${semHtml(t)}\n\n`,
    )
    .replace(/<blockquote[^>]*>([\s\S]*?)<\/blockquote>/gi, (_, t) => `\n\n> ${semHtml(t)}\n\n`)
    .replace(/<li[^>]*>([\s\S]*?)<\/li>/gi, (_, t) => `\n- ${semHtml(t)}`)
    .replace(/<img[^>]+src=["']([^"']+)["'][^>]*>/gi, (_, u) => `\n\n![](${u.startsWith("//") ? "https:" + u : u})\n\n`)
    .replace(/<(em|i)[^>]*>([\s\S]*?)<\/\1>/gi, (_, _t, c) => `*${semHtml(c)}*`)
    .replace(/<\/(p|div|section|article|blockquote|ul|ol)>/gi, "\n\n")
    .replace(/<br\s*\/?>/gi, "\n")
    .replace(/<(strong|b)[^>]*>([\s\S]*?)<\/\1>/gi, (_, _t, c) => `**${semHtml(c)}**`)
    .replace(/<a[^>]*href=["']([^"']+)["'][^>]*>([\s\S]*?)<\/a>/gi, (_, href, txt) => { const l = semHtml(txt); return l ? `[${l}](${href})` : ""; })
    .replace(/<[^>]+>/g, "")
    .replace(/[ \t]+\n/g, "\n")
    .replace(/\n{3,}/g, "\n\n")
    .trim();
}

function capaDescartavel(url: string): boolean {
  const u = url.toLowerCase();
  return u.includes("whatsapp") ||
    u.includes("emoji") ||
    u.includes("gravatar") ||
    u.includes("/avatar") ||
    u.includes("spacer") ||
    u.includes("pixel.gif") ||
    u.includes("logo-") ||
    u.includes("/logo");
}

function primeiraImagem(html: string): string | null {
  const bruto = decodificar(html);
  for (const m of bruto.matchAll(/<img[^>]+src=["']([^"']+)["']/gi)) {
    const url = m[1].trim();
    if (url.startsWith("https://") && !capaDescartavel(url)) return url;
  }
  return null;
}

function campo(item: string, nome: string): string {
  const m = item.match(new RegExp(`<${nome}[^>]*>([\\s\\S]*?)</${nome}>`, "i"));
  return m ? decodificar(m[1]).trim() : "";
}

async function buscarTexto(url: string): Promise<string> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), TIMEOUT_MS);
  try {
    const res = await fetch(url, {
      signal: controller.signal,
      headers: {
        "Accept": "application/rss+xml, application/xml, text/html",
        "User-Agent":
          "Mozilla/5.0 (compatible; EstudosJuridicosFeed/1.0; +https://direitoprime.com.br)",
      },
    });
    if (!res.ok) throw new Error(`HTTP ${res.status} em ${url}`);
    return await res.text();
  } finally {
    clearTimeout(timer);
  }
}

// Migalhas: o RSS traz so o resumo (media de 349 caracteres no banco,
// print de Mason em 2026-12-21). O corpo inteiro mora na pagina da
// materia, div topico__body, igual a funcao do Vacatio. Busca a pagina
// uma vez e devolve capa og:image e corpo completo em Markdown.
async function materiaCompleta(
  link: string,
): Promise<{ capa: string | null; corpoMd: string }> {
  try {
    const html = await buscarTexto(link);
    const m = html.match(
      /property=["']og:image["'][^>]*content=["']([^"']+)["']/i,
    ) ?? html.match(/content=["']([^"']+)["'][^>]*property=["']og:image["']/i);
    const url = m?.[1]?.trim() ?? "";
    const capa = url.startsWith("https://") && !capaDescartavel(url)
      ? url
      : null;
    const corpoHtml = html.match(
      /class="[^"]*topico__body[^"]*"[^>]*>([\s\S]*?)(?:<\/article>|<footer|<div[^>]*class="[^"]*(?:topico__compartilhar|topico__tags|topico__autor|materia__autor))/i,
    )?.[1] ?? html.match(/<article[^>]*>([\s\S]*?)<\/article>/i)?.[1] ??
      "";
    let corpoMd = htmlParaMarkdown(corpoHtml)
      .replace(/^.*Siga o canal do Migalhas.*$/gim, "")
      .replace(/_+/g, "")
      .replace(/^[-\s]*$/gm, "")
      .replace(/\n{3,}/g, "\n\n")
      .trim();
    if (corpoMd.length < 60) corpoMd = "";
    return { capa, corpoMd };
  } catch (_) {
    return { capa: null, corpoMd: "" };
  }
}

async function idDoLink(link: string): Promise<string> {
  const buf = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(link),
  );
  const bytes = new Uint8Array(buf).slice(0, 16);
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  const hex = Array.from(bytes)
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${
    hex.slice(16, 20)
  }-${hex.slice(20, 32)}`;
}

async function rasparFonte(
  fonte: Fonte,
  admin: ReturnType<typeof createClient>,
): Promise<{ fetched: number; upserted: number; comCapa: number; error?: string }> {
  try {
    const xml = await buscarTexto(fonte.rssUrl);
    const itens = [...xml.matchAll(/<item>([\s\S]*?)<\/item>/gi)]
      .map((m) => m[1])
      .slice(0, fonte.limit);
    if (itens.length === 0) {
      return { fetched: 0, upserted: 0, comCapa: 0, error: "RSS sem itens" };
    }

    const processar = async (
      item: string,
    ): Promise<Record<string, unknown> | null> => {
      const titulo = semHtml(campo(item, "title"));
      const link = campo(item, "link") || campo(item, "guid");
      if (!titulo || !link.startsWith("http")) return null;

      const descricao = campo(item, "description");
      const conteudo = campo(item, "content:encoded") || descricao;
      const resumo = semHtml(descricao).slice(0, 320) || titulo;
      const categoria = semHtml(campo(item, "category")) ||
        fonte.categoriaDefault;
      const dataBruta = campo(item, "pubDate");
      const data = dataBruta ? new Date(dataBruta) : new Date();
      const dataPublicacao = isNaN(data.getTime())
        ? new Date().toISOString()
        : data.toISOString();

      let imagemUrl = primeiraImagem(conteudo) ??
        primeiraImagem(descricao);
      let corpo = htmlParaMarkdown(conteudo) || resumo;
      // Sem content:encoded o corpo e so o resumo do RSS: busca a
      // materia inteira na pagina e usa o Markdown completo.
      if (fonte.capaOgImage && !campo(item, "content:encoded")) {
        const materia = await materiaCompleta(link);
        if (!imagemUrl) imagemUrl = materia.capa;
        if (materia.corpoMd.length > corpo.length) corpo = materia.corpoMd;
      }
      return {
        id: await idDoLink(link),
        titulo,
        resumo,
        conteudo_md: imagemUrl ? `![capa](${imagemUrl})\n\n${corpo}` : corpo,
        imagem_url: imagemUrl,
        categoria,
        link,
        data_publicacao: dataPublicacao,
        fonte: fonte.fonte,
        updated_at: new Date().toISOString(),
      };
    };
    const linhas = (await Promise.all(itens.map(processar)))
      .filter((l): l is Record<string, unknown> => l !== null);
    if (linhas.length === 0) {
      return { fetched: itens.length, upserted: 0, comCapa: 0 };
    }

    // Preserva o id ja gravado para o mesmo link, upsert sem duplicar.
    const links = linhas.map((l) => String(l.link));
    const { data: existentes } = await admin
      .from("noticias_juridicas")
      .select("id, link")
      .in("link", links);
    const idPorLink = new Map(
      (existentes ?? []).map((e: { id: string; link: string }) => [
        e.link,
        e.id,
      ]),
    );
    const finais = linhas.map((l) => ({
      ...l,
      id: idPorLink.get(String(l.link)) ?? l.id,
    }));

    const { error } = await admin
      .from("noticias_juridicas")
      .upsert(finais, { onConflict: "id" });
    if (error) {
      return {
        fetched: itens.length,
        upserted: 0,
        comCapa: 0,
        error: error.message,
      };
    }
    return {
      fetched: itens.length,
      upserted: finais.length,
      comCapa: finais.filter((l) => l.imagem_url).length,
    };
  } catch (err) {
    return {
      fetched: 0,
      upserted: 0,
      comCapa: 0,
      error: err instanceof Error ? err.message : String(err),
    };
  }
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  try {
    const resultados = await Promise.all(
      FONTES.map((f) => rasparFonte(f, admin)),
    );
    const corte = new Date(Date.now() - RETENCAO_DIAS * 24 * 60 * 60 * 1000)
      .toISOString();
    const { error: erroLimpeza } = await admin
      .from("noticias_juridicas")
      .delete()
      .lt("data_publicacao", corte);
    const summary = Object.fromEntries(
      FONTES.map((f, i) => [f.fonte, resultados[i]]),
    );
    // Falha alta, regra de 2026-12-20: se qualquer fonte falhar ou
    // voltar vazia, a resposta e 502 com o resumo das tres. Antes
    // era ok:true mesmo com Migalhas quebrado, e as juridicas
    // sumiam em silencio enquanto concursos e OAB entravam.
    const quebradas = FONTES.filter((f, i) =>
      resultados[i].error || resultados[i].fetched === 0 ||
      resultados[i].upserted === 0
    ).map((f) => f.fonte);
    return new Response(
      JSON.stringify({
        ok: quebradas.length === 0,
        quebradas,
        summary,
        limpeza: erroLimpeza ? erroLimpeza.message : "ok",
      }),
      {
        status: quebradas.length === 0 ? 200 : 502,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({
        ok: false,
        error: err instanceof Error ? err.message : String(err),
      }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});
