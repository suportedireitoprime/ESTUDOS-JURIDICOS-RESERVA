// Corpus927 (Enfam/STJ) no Supabase Estudos da VPS.
// Nucleo compartilhado das funcoes corpus927-fetch e
// corpus927-descobrir, copiado igual nas duas pastas para nao
// depender de import fora da pasta da funcao no volume da VPS.
//
// Erro que isto corrige: no Estudos as duas funcoes respondiam
// OPTIONS 404 NOT_FOUND, porque so existiam no Supabase Cloud do
// Vacatio. A tela chamava corpus927-fetch no api-estudos, caia no
// cartao de portal instavel e nunca buscava jurisprudencia, como
// no print do CP art. 4. Alem disso, no Cloud as funcoes eram
// publicas sem login, com apply e force livres. Aqui toda chamada
// exige login de verdade, servico ou usuario autenticado, e a
// descoberta so grava mapa novo com confianca alta, nunca
// sobrescreve mapa existente.

export const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

export function json(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

export function texto(valor) {
  return valor == null ? "" : String(valor).trim();
}

export function inteiro(valor) {
  const n = Number(valor);
  return Number.isFinite(n) ? Math.trunc(n) : 0;
}

// Login de verdade: servico (instalador e cron) ou usuario
// autenticado conferido no /auth/v1/user. Anonimo, chave publica
// sozinha e token invalido voltam ok=false e a funcao responde
// 401 login_necessario, nunca busca no Corpus927 sem login.
export async function autorizacao(req) {
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const auth = req.headers.get("Authorization") ?? "";
  const token = auth.toLowerCase().startsWith("bearer ")
    ? auth.slice(7).trim()
    : "";
  const apikey = req.headers.get("apikey") ?? "";
  if (service && (token === service || apikey === service)) {
    return { ok: true, servico: true, admin: true, userId: "" };
  }
  const url = (Deno.env.get("SUPABASE_URL") ?? "").replace(/\/$/, "");
  const anon = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  if (!url || !anon || !token) {
    return { ok: false, servico: false, admin: false, userId: "" };
  }
  try {
    const resposta = await fetch(`${url}/auth/v1/user`, {
      headers: { Authorization: auth, apikey: anon },
    });
    if (!resposta.ok) {
      return { ok: false, servico: false, admin: false, userId: "" };
    }
    const user = await resposta.json().catch(() => null);
    if (!user?.id) {
      return { ok: false, servico: false, admin: false, userId: "" };
    }
    let admin = false;
    try {
      const rpc = await fetch(
        `${url}/rest/v1/rpc/is_admin_user_estudos`,
        {
          method: "POST",
          headers: {
            Authorization: auth,
            apikey: anon,
            "Content-Type": "application/json",
          },
          body: "{}",
        },
      );
      if (rpc.ok) admin = (await rpc.json().catch(() => false)) === true;
    } catch (_) {
      admin = false;
    }
    return { ok: true, servico: false, admin, userId: String(user.id) };
  } catch (_) {
    return { ok: false, servico: false, admin: false, userId: "" };
  }
}

// Chamada ao PostgREST interno com service role, so dentro do
// servidor. A chave nunca sai daqui nem entra em resposta.
export async function restServico(caminho, init = {}) {
  const url = (Deno.env.get("SUPABASE_URL") ?? "").replace(/\/$/, "");
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!url || !service) throw new Error("servidor_sem_configuracao");
  return await fetch(`${url}/rest/v1/${caminho}`, {
    ...init,
    headers: {
      apikey: service,
      Authorization: `Bearer ${service}`,
      "Content-Type": "application/json",
      ...(init.headers ?? {}),
    },
  });
}

export function limparHtml(valor) {
  return texto(valor)
    .replace(/<br\s*\/?>/gi, "\n")
    .replace(/<\/p>/gi, "\n\n")
    .replace(/<[^>]+>/g, " ")
    .replace(/&nbsp;/gi, " ")
    .replace(/&amp;/gi, "&")
    .replace(/&lt;/gi, "<")
    .replace(/&gt;/gi, ">")
    .replace(/&quot;/gi, '"')
    .replace(/&#0?39;|&apos;/gi, "'")
    .replace(/[ \t]+/g, " ")
    .replace(/\n{3,}/g, "\n\n")
    .trim();
}

function cortar(valor, limite) {
  const t = limparHtml(valor);
  return t.length > limite ? `${t.slice(0, limite).trimEnd()}...` : t;
}

// Numero do artigo aceito: 4, 121, 121-A, 5o com ordinal, sem
// texto livre virando caminho na URL da Enfam.
export function numeroArtigoSeguro(valor) {
  const bruto = texto(valor)
    .replace(/^art\.?\s*/i, "")
    .replace(/[º°]/g, "")
    .trim()
    .toUpperCase();
  return /^[0-9]{1,5}(-[A-Z])?$/.test(bruto) ? bruto : "";
}

function semAcento(valor) {
  return texto(valor)
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase();
}

// Relevancia por artigo, ligada de verdade: a Enfam devolve item
// ligado a outro artigo da mesma lei, por exemplo tema do art. 91
// aparecendo no CP art. 4 e ADPF do servico postal no CP art. 1.
// Item que cita expressamente o artigo pedido fica. Item que nao
// cita artigo nenhum fica, porque posicionamento do STJ muitas
// vezes so traz a ementa. Item que cita outro artigo e nunca cita
// o pedido sai, para nao fingir jurisprudencia daquele artigo.
export function relevanteParaArtigo(item, numero) {
  const alvo = numero.replace(/-.*$/, "");
  if (!alvo) return true;
  const corpo = semAcento(
    [item.titulo, item.tese, item.tema, item.ementa, item.conteudo]
      .filter(Boolean)
      .join(" "),
  );
  const citados = new Set();
  const re = /\bart(?:igo)?\.?\s*([0-9]{1,5})\b/g;
  let m;
  while ((m = re.exec(corpo)) !== null) citados.add(m[1]);
  if (citados.size === 0) return true;
  return citados.has(alvo);
}

function urlOrigemSegura(item) {
  const url = texto(item.url_origem);
  if (/^https?:\/\//i.test(url)) return url;
  const processo = texto(item.numero_processo) || texto(item.titulo);
  if (!processo) return "";
  const q = encodeURIComponent(processo);
  return `https://scon.stj.jus.br/SCON/pesquisar.jsp?b=ACOR&livre=${q}`;
}

function normalizarItem(bruto, tribunal) {
  const teses = Array.isArray(bruto.teses)
    ? bruto.teses.map((t) => cortar(t, 4000)).filter(Boolean)
    : [];
  const cabecalho = bruto.cabecalho && typeof bruto.cabecalho === "object"
    ? bruto.cabecalho
    : {};
  const conteudo = cortar(bruto.conteudo, 12000);
  const tese = cortar(bruto.tese, 6000) || teses[0] || "";
  const titulo = texto(bruto.titulo) || texto(cabecalho.titulo) ||
    texto(bruto.nome_corpus) || tribunal;
  return {
    id: texto(bruto.id),
    titulo,
    numero_processo: texto(bruto.numero_processo),
    conteudo,
    teses,
    tese,
    ementa: conteudo,
    descricao: cortar(bruto.tema, 2000),
    situacao: texto(bruto.situacao),
    data_publicacao: texto(bruto.data_publicacao),
    url_origem: texto(cabecalho.url_origem) || urlOrigemSegura(bruto),
  };
}

// Categorias na ordem do art. 927 do CPC, do mais vinculante ao
// mais indicativo, no formato que a tela ja le: codigo, label,
// tribunal e itens. Codigos conferidos ao vivo na Enfam em
// 2026-12-20: 70, 90, 100 e 110 em jurisprudencias, 60 e 80 em
// temas, mais agrupados e isolados do STJ.
const CATEGORIAS = [
  { fonte: "jurisprudencias", chave: "70", codigo: "sumula_vinculante", label: "Súmulas Vinculantes", tribunal: "STF" },
  { fonte: "jurisprudencias", chave: "90", codigo: "controle_concentrado", label: "Controle Concentrado de Constitucionalidade", tribunal: "STF" },
  { fonte: "temas", chave: "80", codigo: "repercussao_geral", label: "Repercussão Geral", tribunal: "STF" },
  { fonte: "temas", chave: "60", codigo: "recursos_repetitivos", label: "Recursos Repetitivos", tribunal: "STJ" },
  { fonte: "jurisprudencias", chave: "100", codigo: "sumulas", label: "Súmulas", tribunal: "STJ" },
  { fonte: "jurisprudencias", chave: "110", codigo: "jurisprudencia_em_tese", label: "Jurisprudência em Tese", tribunal: "STJ" },
  { fonte: "posicionamentos_agrupados_stj", chave: "", codigo: "posicionamentos_agrupados", label: "Posicionamentos Agrupados do STJ", tribunal: "STJ" },
  { fonte: "posicionamentos_agrupados_stj_emstj", chave: "", codigo: "posicionamentos_agrupados_tese", label: "Posicionamentos Agrupados em Tese do STJ", tribunal: "STJ" },
  { fonte: "posicionamentos_isolados_stj", chave: "", codigo: "posicionamentos_isolados", label: "Posicionamentos do STJ", tribunal: "STJ" },
];

export function normalizarCorpus(bruto, numero) {
  const categorias = [];
  let total = 0;
  for (const cat of CATEGORIAS) {
    const listaBruta = cat.chave
      ? bruto?.[cat.fonte]?.[cat.chave]
      : bruto?.[cat.fonte];
    if (!Array.isArray(listaBruta) || listaBruta.length === 0) continue;
    const vistos = new Set();
    const itens = [];
    for (const brutoItem of listaBruta) {
      if (!brutoItem || typeof brutoItem !== "object") continue;
      const item = normalizarItem(brutoItem, cat.tribunal);
      if (!item.id || vistos.has(item.id)) continue;
      if (!relevanteParaArtigo(item, numero)) continue;
      vistos.add(item.id);
      itens.push(item);
      if (itens.length >= 60) break;
    }
    if (itens.length === 0) continue;
    categorias.push({
      codigo: cat.codigo,
      label: cat.label,
      tribunal: cat.tribunal,
      itens,
    });
    total += itens.length;
  }
  return { categorias, total_itens: total };
}

// Pontuacao da descoberta de lei no catalogo da Enfam, igual ao
// desenho do Cloud: nome, slug, numero e ano, aceita com nota 55
// ou mais e vantagem de 25 sobre a segunda, ou numero e ano
// exatos com nome batendo. Sem confianca, nao grava mapa.
export function pontuarNorma(norma, busca) {
  const nomeNorma = semAcento(norma.nome);
  const nomeBusca = semAcento(busca.nome);
  const slugBusca = semAcento(busca.slug).replace(/[^a-z0-9]+/g, "-");
  const apelido = semAcento(norma.apelido);
  let nota = 0;
  const numeroBusca = inteiro(
    texto(busca.numero_lei).replace(/[^0-9]/g, ""),
  );
  const anoBusca = inteiro(busca.ano_lei);
  if (numeroBusca && inteiro(norma.numero) === numeroBusca) nota += 35;
  if (anoBusca && inteiro(norma.ano) === anoBusca) nota += 15;
  if (nomeBusca && nomeNorma === nomeBusca) nota += 50;
  else if (nomeBusca && nomeNorma.includes(nomeBusca)) nota += 35;
  else if (nomeBusca) {
    const palavras = nomeBusca.split(/[^a-z0-9]+/).filter(
      (p) => p.length > 2 && !["lei", "codigo", "de", "do", "da"].includes(p),
    );
    if (palavras.length > 0) {
      const acertos = palavras.filter((p) => nomeNorma.includes(p)).length;
      nota += Math.round((acertos / palavras.length) * 35);
    }
  }
  if (slugBusca && apelido && slugBusca === apelido) nota += 30;
  if (slugBusca && apelido && slugBusca.startsWith(apelido.split("-")[0])) {
    nota += 8;
  }
  return nota;
}

export function escolherNorma(normas, busca) {
  const pontuadas = (Array.isArray(normas) ? normas : [])
    .filter((n) => n && inteiro(n.id) > 0 && inteiro(n.ativo ?? 1) !== 0)
    .map((n) => ({ norma: n, nota: pontuarNorma(n, busca) }))
    .sort((a, b) => b.nota - a.nota);
  const primeira = pontuadas[0] ?? null;
  const segunda = pontuadas[1] ?? null;
  const confiante = Boolean(
    primeira && primeira.nota >= 55 &&
      (!segunda || primeira.nota - segunda.nota >= 25 ||
        primeira.nota >= 85),
  );
  return { confiante, primeira, candidatos: pontuadas.slice(0, 3) };
}
