// Sincronização de Filmes/Séries Jurídicas com a Watchmode API (região BR).
// Uso:
//   WATCHMODE_API_KEY=... SUPABASE_URL=... SUPABASE_SERVICE_ROLE_KEY=... node docs/scripts/sync_watchmode.mjs
//
// Nunca grave a chave neste arquivo ou no repositório (Regra 23 de AGENTS.md).

const API_KEY = process.env.WATCHMODE_API_KEY?.trim();
const SUPABASE_URL = process.env.SUPABASE_URL?.trim().replace(/\/+$/, '');
const SERVICE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY?.trim();

if (!API_KEY || !SUPABASE_URL || !SERVICE_KEY) {
  console.error('Defina WATCHMODE_API_KEY, SUPABASE_URL e SUPABASE_SERVICE_ROLE_KEY no ambiente.');
  process.exit(1);
}

const WM_BASE = 'https://api.watchmode.com/v1';
// Logo do CDN Watchmode nao manda CORS e o Flutter web cai no
// icone generico, print de Mason em 2026-12-21. Logo servido
// do R2 aplicativo-midias, que manda Access-Control-Allow-Origin.
const R2_TEMATICA = 'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/tematica';
const slugMidia = (n) => String(n || '').normalize('NFKD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');

async function wmGet(path) {
  const sep = path.includes('?') ? '&' : '?';
  const res = await fetch(`${WM_BASE}${path}${sep}apiKey=${encodeURIComponent(API_KEY)}`);
  if (!res.ok) throw new Error(`Watchmode ${res.status} em ${path}`);
  return res.json();
}

function mapTipoFonte(type) {
  switch (String(type || '').toLowerCase()) {
    case 'free':
      return 'gratis';
    case 'tve':
      return 'anuncios';
    case 'rent':
      return 'aluguel';
    case 'buy':
      return 'compra';
    default:
      return 'assinatura';
  }
}

async function main() {
  // 1) Logos oficiais dos serviços no Brasil
  const sourcesCatalog = await wmGet('/sources/?regions=BR');
  const logos = new Map();
  for (const s of sourcesCatalog) {
    if (s?.id && s?.logo_100px) logos.set(s.id, s.logo_100px);
  }
  console.log(`Catalogo BR carregado: ${logos.size} servicos com logo.`);

  // 2) Obras da tabela tematica_juridica_obras
  const resObras = await fetch(
    `${SUPABASE_URL}/rest/v1/tematica_juridica_obras?select=id,titulo,titulo_original,tipo,ano,tmdb_id,watchmode_id,sinopse,poster_url,backdrop_url,nota,elenco_json,trailer_youtube_id,duracao_min,generos&ativo=eq.true&limit=500`,
    { headers: { apikey: SERVICE_KEY, Authorization: `Bearer ${SERVICE_KEY}` } },
  );
  if (!resObras.ok) {
    const detalhe = (await resObras.text()).slice(0, 300);
    throw new Error(`Supabase SELECT ${resObras.status}: ${detalhe}`);
  }
  const obras = await resObras.json();
  console.log(`Obras encontradas: ${obras.length}`);

  for (const obra of obras) {
    try {
      let wmId = obra.watchmode_id;
      if (obra.tmdb_id) {
        // Busca Watchmode por TMDB usa search_field proprio,
        // tmdb_movie_id ou tmdb_tv_id, com o numero puro. O
        // formato movie-123 so vale no caminho /title/movie-123/;
        // em /search/ ele devolve 400 e a obra fica sem streaming.
        // O TMDB manda sobre um watchmode_id antigo: Filadélfia
        // tinha casado com outra obra pelo nome em português e
        // ficou com 0 streaming e 0 elenco mesmo sincronizando.
        const campo = obra.tipo === 'tv' ? 'tmdb_tv_id' : 'tmdb_movie_id';
        const sr = await wmGet(`/search/?search_field=${campo}&search_value=${encodeURIComponent(obra.tmdb_id)}`);
        wmId = sr?.title_results?.[0]?.id ?? wmId;
      }
      if (!wmId) {
        // Título original primeiro: a Watchmode indexa pelo nome
        // original, então buscar só o título em português deixava
        // 8 das 18 obras sem match e sem streaming na tela.
        const nomes = [obra.titulo_original, obra.titulo]
          .map((n) => String(n || '').trim())
          .filter((n, i, todos) => n && todos.indexOf(n) === i);
        for (const nome of nomes) {
          const sr = await wmGet(`/search/?search_field=name&search_value=${encodeURIComponent(nome)}`);
          const resultados = Array.isArray(sr?.title_results) ? sr.title_results : [];
          // Nome igual sem ano e tipo iguais pode trazer remake
          // ou obra errada, então sem casamento exato não grava.
          const tipoEsperado = obra.tipo === 'tv' ? 'tv' : 'movie';
          const exato = resultados.find((r) =>
            String(r.year || '') === String(obra.ano || '') &&
            (!r.type || String(r.type).toLowerCase().startsWith(tipoEsperado)));
          if (exato) {
            wmId = exato.id;
            break;
          }
        }
      }
      if (!wmId) {
        console.log(`Sem match Watchmode: ${obra.titulo}`);
        continue;
      }

      const [details, sources, credits, seasons] = await Promise.all([
        wmGet(`/title/${wmId}/details/`),
        wmGet(`/title/${wmId}/sources/?regions=BR`),
        wmGet(`/title/${wmId}/cast-crew/`),
        obra.tipo === 'tv' ? wmGet(`/title/${wmId}/seasons/`).catch(() => []) : Promise.resolve([]),
      ]);

      const ondeAssistirWatchmode = (Array.isArray(sources) ? sources : []).map((s) => ({
        // Watchmode chama Globoplay de Globalplay na fonte BR.
        nome: (s.name || '').replace(/^Globalplay$/i, 'Globoplay'),
        tipo: mapTipoFonte(s.type),
        logo_url: logos.get(s.source_id) ? `${R2_TEMATICA}/logos/${slugMidia((s.name || '').replace(/^Globalplay$/i, 'Globoplay'))}.webp` : '',
        url: s.web_url || '',
        android_url: s.android_url || '',
        ios_url: s.ios_url || '',
        formato: s.format || '',
        preco: s.price ?? null,
        temporadas: s.seasons ?? null,
        episodios: s.episodes ?? null,
      }));
      // Complemento conferido fora da Watchmode. Ela nao lista
      // Belas Artes a La Carte nem Claro tv+ para este filme,
      // mas a JustWatch Brasil confirmou assinatura em
      // 2026-12-20 e a pagina oficial da Claro tv+ lista a obra.
      // So entra quando a Watchmode volta sem nenhuma fonte BR,
      // para a sincronizacao mensal nao apagar o streaming real.
      const complementoBrasil = {
        'Julgamento em Nuremberg': [
          {
            nome: 'Belas Artes à La Carte',
            tipo: 'assinatura',
            logo_url: '',
            url: 'https://www.justwatch.com/br/filme/julgamento-em-nuremberg',
            android_url: '',
            ios_url: '',
          },
          {
            nome: 'Claro tv+',
            tipo: 'assinatura',
            logo_url: '',
            url: 'https://www.clarotvmais.com.br/filme/julgamento-em-nuremberg/3610817',
            android_url: '',
            ios_url: '',
          },
        ],
      };
      const ondeAssistir = ondeAssistirWatchmode.length
        ? ondeAssistirWatchmode
        : (complementoBrasil[obra.titulo] || []);

      const elenco = (Array.isArray(credits) ? credits : [])
        .filter((p) => !p.type || String(p.type).toLowerCase() === 'cast')
        .slice(0, 16)
        .map((p) => ({
          nome: p.full_name || p.name || '',
          personagem: p.role || '',
          papel: p.role || '',
          // Watchmode devolve headshot vazio: foto espelhada no
          // R2 por nome, preservando a que ja esta no banco.
          foto_url: p.headshot_url || (obra.elenco_json || []).find((a) => a.nome === (p.full_name || p.name))?.foto_url || `${R2_TEMATICA}/atores/${slugMidia(p.full_name || p.name)}.webp`,
        }))
        .filter((p) => p.nome);

      const cenas = details?.backdrop ? [details.backdrop] : [];
      const nomes = (v) => (Array.isArray(v) ? v : []).map((x) => typeof x === 'string' ? x : (x?.name || x?.title || x?.nome || '')).filter(Boolean);
      const trailerBruto = String(details?.trailer || details?.trailer_url || details?.youtube_trailer || '');
      const trailerId = (trailerBruto.match(/(?:v=|youtu\.be\/|embed\/)([A-Za-z0-9_-]{6,})/)?.[1]) || (/^[A-Za-z0-9_-]{6,}$/.test(trailerBruto) ? trailerBruto : '');
      const crew = (Array.isArray(credits) ? credits : []).filter((p) => String(p.type || '').toLowerCase() === 'crew');
      const diretor = crew.filter((p) => /director|diretor/i.test(p.role || '')).map((p) => p.full_name || p.name).filter(Boolean).join(', ');
      const temporadasLista = Array.isArray(seasons) ? seasons : (seasons?.seasons || []);
      const detalhesApi = {
        nota_critica: details?.critic_score ?? null,
        nota_usuarios: details?.user_rating ?? null,
        data_lancamento: details?.release_date || '',
        redes: nomes(details?.networks || details?.network_names),
        semelhantes: nomes(details?.similar_titles || details?.similar || details?.recommendations),
        premios: nomes(details?.awards || details?.award_nominations),
        diretor,
        classificacao: details?.us_rating || details?.content_rating || details?.rating || '',
        temporadas: temporadasLista.length || details?.season_count || details?.seasons || 0,
        episodios: temporadasLista.reduce((n, x) => n + Number(x?.episode_count || x?.episodes || 0), 0) || details?.episode_count || details?.episodes || 0,
        popularidade: details?.popularity_score ?? details?.relevance_score ?? null,
        idioma_original: details?.original_language || '',
        pais_origem: details?.country || details?.origin_country || '',
      };

      const patchRes = await fetch(
        `${SUPABASE_URL}/rest/v1/tematica_juridica_obras?id=eq.${encodeURIComponent(obra.id)}`,
        {
          method: 'PATCH',
          headers: {
            apikey: SERVICE_KEY,
            Authorization: `Bearer ${SERVICE_KEY}`,
            'Content-Type': 'application/json',
            Prefer: 'return=minimal',
          },
          body: JSON.stringify({
            watchmode_id: wmId,
            // Canonico que a tela le, alem dos campos _json da
            // sincronizacao. Sem isto streaming e atores existiam
            // no banco e nao apareciam no detalhe.
            providers: {
              flatrate: ondeAssistir.filter((x) => x.tipo === 'assinatura'),
              free: ondeAssistir.filter((x) => x.tipo === 'gratis'),
              ads: ondeAssistir.filter((x) => x.tipo === 'anuncios'),
              rent: ondeAssistir.filter((x) => x.tipo === 'aluguel'),
              buy: ondeAssistir.filter((x) => x.tipo === 'compra'),
            },
            elenco,
            providers_atualizado_em: new Date().toISOString(),
            elenco_json: elenco,
            cenas_json: cenas,
            onde_assistir_json: ondeAssistir,
            watchmode_atualizado_em: new Date().toISOString(),
            detalhes_api_json: detalhesApi,
            ...(trailerId ? { trailer_youtube_id: trailerId, trailer_url: `https://www.youtube.com/watch?v=${trailerId}` } : {}),
            ...(details?.runtime_minutes ? { duracao_min: details.runtime_minutes } : {}),
            ...(nomes(details?.genre_names || details?.genres).length ? { generos: nomes(details?.genre_names || details?.genres) } : {}),
            ...(details?.imdb_id ? { imdb_id: details.imdb_id } : {}),
            ...(diretor ? { diretor } : {}),
            ...(detalhesApi.classificacao ? { classificacao_indicativa: detalhesApi.classificacao } : {}),
            ...(detalhesApi.temporadas ? { temporadas: detalhesApi.temporadas } : {}),
            ...(detalhesApi.episodios ? { episodios: detalhesApi.episodios } : {}),
            ...(detalhesApi.idioma_original ? { idioma_original: detalhesApi.idioma_original } : {}),
            ...(detalhesApi.pais_origem ? { pais_origem: String(detalhesApi.pais_origem) } : {}),
            // Sinopse nunca vem da Watchmode: ela devolve em ingles e Mason
            // mandou portugues nas 18 obras em 2026-12-21. A sinopse curada
            // vive no banco e em sinopsesTematicaJuridica no aplicativo.
            ...(obra.poster_url ? {} : { poster_url: details?.poster || null }),
            ...(obra.backdrop_url ? {} : { backdrop_url: details?.backdrop || null }),
            ...(Number(obra.nota) > 0 || !details?.user_rating
              ? {}
              : { nota: details.user_rating }),
          }),
        },
      );
      if (!patchRes.ok) {
        console.warn(`Falha PATCH ${obra.titulo}: ${patchRes.status}`);
      } else {
        console.log(`OK ${obra.titulo}: ${ondeAssistir.length} streamings BR, ${elenco.length} elenco, trailer=${trailerId ? 'sim' : 'nao'}, generos=${nomes(details?.genre_names || details?.genres).length}, semelhantes=${detalhesApi.semelhantes.length}.`);
      }
    } catch (err) {
      console.warn(`Erro em ${obra.titulo}:`, err.message);
    }
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
