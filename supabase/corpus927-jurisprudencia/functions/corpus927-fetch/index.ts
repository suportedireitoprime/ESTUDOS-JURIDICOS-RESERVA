// corpus927-fetch no Supabase Estudos da VPS, com login.
// Busca a jurisprudencia do artigo na Enfam, normaliza nas
// categorias que a tela ja le e guarda cache de 30 dias em
// public.jurisprudencia_cache. Sem login responde 401 e nao
// chama a Enfam. Force de usuario comum respeita cache de 1
// hora, para ninguem furar o cache em rajada; servico e admin
// forcarm de verdade, como o botao atualizar do admin.
import {
  autorizacao,
  cors,
  inteiro,
  json,
  normalizarCorpus,
  numeroArtigoSeguro,
  restServico,
  texto,
} from "./corpus.ts";

const DIAS_CACHE = 30;
const MINUTOS_FORCE_USUARIO = 60;

async function lerCache(corpusLeiId, numero) {
  try {
    const resp = await restServico(
      `jurisprudencia_cache?corpus_lei_id=eq.${corpusLeiId}` +
        `&numero_artigo=eq.${encodeURIComponent(numero)}` +
        `&select=payload,total_itens,fetched_at,expires_at&limit=1`,
    );
    if (!resp.ok) return null;
    const linhas = await resp.json().catch(() => []);
    return Array.isArray(linhas) && linhas.length > 0 ? linhas[0] : null;
  } catch (_) {
    return null;
  }
}

async function gravarCache(corpusLeiId, numero, resultado) {
  const agora = new Date();
  const expira = new Date(
    agora.getTime() + DIAS_CACHE * 24 * 60 * 60 * 1000,
  );
  try {
    await restServico(
      "jurisprudencia_cache?on_conflict=corpus_lei_id,numero_artigo",
      {
        method: "POST",
        headers: { Prefer: "resolution=merge-duplicates,return=minimal" },
        body: JSON.stringify({
          corpus_lei_id: corpusLeiId,
          numero_artigo: numero,
          payload: resultado,
          total_itens: resultado.total_itens,
          fonte: "corpus927",
          fetched_at: agora.toISOString(),
          expires_at: expira.toISOString(),
          updated_at: agora.toISOString(),
        }),
      },
    );
  } catch (_) {
    // Cache falhar nao derruba a resposta ja buscada na Enfam.
  }
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: cors });
  }
  if (req.method !== "POST") {
    return json({ error: "metodo_nao_permitido" }, 405);
  }
  const auth = await autorizacao(req);
  if (!auth.ok) return json({ error: "login_necessario" }, 401);

  const corpo = await req.json().catch(() => ({}));
  const corpusLeiId = inteiro(corpo.corpus_lei_id);
  const numero = numeroArtigoSeguro(corpo.numero_artigo);
  const force = corpo.force === true;
  if (corpusLeiId === -1) {
    return json({
      categorias: [],
      total_itens: 0,
      nao_indexada: true,
      fonte: "corpus927",
    });
  }
  if (corpusLeiId <= 0 || !numero) {
    return json({ error: "lei_ou_artigo_invalido" }, 400);
  }

  const cache = await lerCache(corpusLeiId, numero);
  const agora = Date.now();
  const cacheFresco = cache &&
    new Date(cache.expires_at).getTime() > agora;
  const cacheRecente = cache &&
    agora - new Date(cache.fetched_at).getTime() <
      MINUTOS_FORCE_USUARIO * 60 * 1000;
  const podeForcar = auth.servico || auth.admin || !cacheRecente;
  if (cacheFresco && (!force || !podeForcar)) {
    return json({ ...cache.payload, cache: true, fonte: "corpus927" });
  }

  let bruto;
  try {
    const resp = await fetch(
      `https://corpus927.enfam.jus.br/jurisprudencia/nrm:${corpusLeiId}|art:${numero}`,
      {
        headers: {
          Accept: "application/json",
          "User-Agent": "EstudosJuridicos/1.0 Corpus927",
        },
        signal: AbortSignal.timeout(30000),
      },
    );
    if (!resp.ok) throw new Error(`enfam_http_${resp.status}`);
    bruto = await resp.json();
  } catch (_) {
    if (cache?.payload) {
      return json({
        ...cache.payload,
        cache: true,
        desatualizado: true,
        fonte: "corpus927",
      });
    }
    return json({ error: "corpus927_indisponivel" }, 502);
  }

  const resultado = normalizarCorpus(bruto, numero);
  await gravarCache(corpusLeiId, numero, resultado);
  return json({ ...resultado, cache: false, fonte: "corpus927" });
});
