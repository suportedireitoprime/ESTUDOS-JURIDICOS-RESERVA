// corpus927-descobrir no Supabase Estudos da VPS, com login.
// Descobre o ID da lei no catalogo oficial da Enfam e, com
// apply=true e confianca alta, grava o mapa em
// public.jurisprudencia_leis_map somente se o slug ainda nao
// existir. Nunca sobrescreve mapa existente, para usuario comum
// nao envenenar o mapa que todo mundo le. Sem login responde
// 401 e nao chama a Enfam.
import {
  autorizacao,
  cors,
  escolherNorma,
  inteiro,
  json,
  restServico,
  texto,
} from "./corpus.ts";

function slugSeguro(valor) {
  const slug = texto(valor).toLowerCase();
  return /^[a-z0-9][a-z0-9_-]{0,119}$/.test(slug) ? slug : "";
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
  const slugLocal = slugSeguro(corpo.slug_local);
  const nome = texto(corpo.nome).slice(0, 200);
  if (!slugLocal || !nome) {
    return json({ error: "slug_ou_nome_invalido" }, 400);
  }

  let normas;
  try {
    const resp = await fetch("https://corpus927.enfam.jus.br/api/normas", {
      headers: {
        Accept: "application/json",
        "User-Agent": "EstudosJuridicos/1.0 Corpus927",
      },
      signal: AbortSignal.timeout(30000),
    });
    if (!resp.ok) throw new Error(`enfam_http_${resp.status}`);
    normas = await resp.json();
  } catch (_) {
    return json({ error: "corpus927_indisponivel" }, 502);
  }

  const escolha = escolherNorma(normas, {
    slug: slugLocal,
    nome,
    numero_lei: corpo.numero_lei,
    ano_lei: corpo.ano_lei,
  });
  const candidatos = escolha.candidatos.map(({ norma, nota }) => ({
    corpus_lei_id: inteiro(norma.id),
    nome: texto(norma.nome),
    slug: texto(norma.apelido),
    nota,
  }));
  if (!escolha.confiante || !escolha.primeira) {
    return json({ confident: false, matched: null, candidatos });
  }

  const norma = escolha.primeira.norma;
  const matched = {
    corpus_lei_id: inteiro(norma.id),
    nome: texto(norma.nome),
    slug: texto(norma.apelido),
    nota: escolha.primeira.nota,
  };

  let gravado = false;
  if (corpo.apply === true) {
    try {
      const resp = await restServico(
        "jurisprudencia_leis_map?on_conflict=slug_local",
        {
          method: "POST",
          headers: {
            Prefer: "resolution=ignore-duplicates,return=representation",
          },
          body: JSON.stringify({
            slug_local: slugLocal,
            corpus_lei_id: matched.corpus_lei_id,
            corpus_lei_slug: matched.slug || null,
            nome_exibicao: nome,
            ativo: true,
          }),
        },
      );
      if (resp.ok) {
        const linhas = await resp.json().catch(() => []);
        gravado = Array.isArray(linhas) && linhas.length > 0;
      }
    } catch (_) {
      gravado = false;
    }
  }

  return json({ confident: true, matched, candidatos, gravado });
});
