-- Busca universal regra 611, correcao de Wesley em 2026-12-24.
-- Sem lista generica de Funcoes. Categorias reais com contagem:
-- videoaulas, resumos, flashcards, questoes, licoes, leis, artigos,
-- sumulas, audioaulas locais no cliente, mapas, biblioteca, dicionario,
-- blog e filmes. Titulo e tema exatos primeiro, corpo so com trecho
-- citando o termo e motivo visivel. Resultado fraco fora.
-- Security invoker: RLS de cada tabela continua valendo.

update public.busca_funcoes_estudos
set palavras_chave = case slug
      when 'resumos' then 'resumo resumos revisao'
      when 'videoaulas' then 'video videoaula aula curso'
      else palavras_chave
    end,
    atualizado_em = now()
where slug in ('resumos', 'videoaulas');

drop function if exists public.busca_universal_estudos(text, text, integer, integer);

create function public.busca_universal_estudos(
  p_termo text,
  p_categoria text default 'tudo',
  p_limite integer default 24,
  p_deslocamento integer default 0
)
returns table (
  categoria text,
  slug text,
  tipo text,
  titulo text,
  subtitulo text,
  destino text,
  trecho text,
  motivo text,
  lei_slug text,
  artigo_numero text,
  total_categoria bigint,
  relevancia double precision
)
language plpgsql
stable
security invoker
set search_path = public, pg_catalog
as $$
declare
  v_termo text := public.busca_normalizar_estudos(p_termo);
  v_categoria text := lower(coalesce(nullif(trim(p_categoria), ''), 'tudo'));
  v_limite integer := least(greatest(coalesce(p_limite, 24), 1), 100);
  v_deslocamento integer := greatest(coalesce(p_deslocamento, 0), 0);
  v_tokens text[];
  v_query tsquery;
  v_query_trecho tsquery;
  v_lei_slugs text[];
  v_tokens_artigos text[];
  v_query_artigos tsquery;
begin
  select array_agg(token order by pos)
    into v_tokens
  from regexp_split_to_table(v_termo, '[^a-z0-9]+') with ordinality as t(token, pos)
  where token <> '' and (length(token) >= 2 or token ~ '^[0-9]$');

  if v_tokens is null or cardinality(v_tokens) = 0 then
    return;
  end if;

  select to_tsquery('simple', string_agg(token || ':*', ' & '))
    into v_query
  from unnest(v_tokens) as token;

  -- Trecho usa o termo como digitado, com acento, para o
  -- ts_headline achar a palavra no texto original e citar ela.
  select to_tsquery('simple', string_agg(token || ':*', ' & '))
    into v_query_trecho
  from regexp_split_to_table(lower(coalesce(p_termo, '')), '[^[:alnum:]]+') as token
  where token <> '' and (length(token) >= 2 or token ~ '^[0-9]$');
  v_query_trecho := coalesce(v_query_trecho, v_query);

  select array_agg(l.slug)
    into v_lei_slugs
  from public.vade_mecum_leis l
  where public.busca_normalizar_estudos(l.slug) = any(v_tokens)
     or public.busca_slug_estudos(l.nome_curto) = any(v_tokens);

  select array_agg(token order by pos)
    into v_tokens_artigos
  from unnest(v_tokens) with ordinality as t(token, pos)
  where not exists (
    select 1
    from public.vade_mecum_leis l
    where l.slug = any(coalesce(v_lei_slugs, array[]::text[]))
      and token in (
        public.busca_normalizar_estudos(l.slug),
        public.busca_slug_estudos(l.nome_curto)
      )
  );

  if v_tokens_artigos is not null and cardinality(v_tokens_artigos) > 0 then
    select to_tsquery('simple', string_agg(token || ':*', ' & '))
      into v_query_artigos
    from unnest(v_tokens_artigos) as token;
  end if;

  return query
  with resultados as (
    -- Leis: nome, sigla e categoria mandam. Ementa so entra citando
    -- o termo, com motivo e trecho ao redor da citacao.
    select
      'leis'::text as categoria,
      ('lei/' || l.slug)::text as slug,
      'Lei'::text as tipo,
      l.nome as titulo,
      trim(both ' · ' from coalesce(l.nome_curto,'') || ' · ' || coalesce(l.categoria,'')) as subtitulo,
      ('/lei/' || l.slug)::text as destino,
      case
        when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(l.ementa,''))) @@ v_query
        then ts_headline('simple', coalesce(l.ementa,''), v_query_trecho,
          'StartSel=<<,StopSel=>>,MaxWords=28,MinWords=12,MaxFragments=1')
        else '' end as trecho,
      case
        when l.slug = public.busca_slug_estudos(p_termo)
          or public.busca_slug_estudos(l.nome_curto) = public.busca_slug_estudos(p_termo)
          or public.busca_normalizar_estudos(l.nome) = v_termo
        then 'Nome exato da lei'
        when to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(l.nome,'') || ' ' || coalesce(l.nome_curto,''))) @@ v_query
        then 'Cita no nome da lei'
        when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(l.ementa,''))) @@ v_query
        then 'Cita na ementa da lei'
        else 'Cita na categoria da lei' end as motivo,
      l.slug as lei_slug,
      null::text as artigo_numero,
      (ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(l.nome,'') || ' ' || coalesce(l.nome_curto,'') || ' ' || coalesce(l.slug,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(l.categoria,'') || ' ' || coalesce(l.numero_lei,'') || ' ' || coalesce(l.ano_lei::text,''))), 'B')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(l.ementa,''))), 'D'),
        v_query)
       + case when l.slug = public.busca_slug_estudos(p_termo)
                or public.busca_slug_estudos(l.nome_curto) = public.busca_slug_estudos(p_termo)
                or public.busca_normalizar_estudos(l.nome) = v_termo then 10 else 0 end
       + case when to_tsvector('simple', public.busca_normalizar_estudos(
                coalesce(l.nome,'') || ' ' || coalesce(l.nome_curto,''))) @@ v_query then 4 else 0 end
      )::double precision as relevancia
    from public.vade_mecum_leis l
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(l.slug,'') || ' ' || coalesce(l.nome,'') || ' ' ||
        coalesce(l.nome_curto,'') || ' ' || coalesce(l.categoria,'') || ' ' ||
        coalesce(l.numero_lei,'') || ' ' || coalesce(l.ano_lei::text,'') || ' ' ||
        coalesce(l.ementa,''))) @@ v_query

    union all

    -- Artigos: epigrafe e numero mandam. Texto so entra citando o
    -- termo no comeco ou mais de uma vez. Mencao unica e tardia em
    -- artigo longo e resultado fraco e fica fora.
    select
      'artigos',
      'artigo/' || l.slug || '/' || public.busca_slug_estudos(a.numero),
      'Artigo',
      trim(coalesce(a.numero,'') || ' ' || coalesce(a.epigrafe,'')),
      coalesce(l.nome_curto, l.nome),
      '/lei/' || l.slug || '/art-' || a.numero,
      case when v_query_artigos is null then left(coalesce(a.texto,''), 280)
        else ts_headline('simple', coalesce(a.texto,''), v_query_trecho,
          'StartSel=<<,StopSel=>>,MaxWords=30,MinWords=14,MaxFragments=1') end,
      case
        when public.busca_slug_estudos(a.numero) = any(v_tokens)
        then 'Numero exato do artigo'
        when v_query_artigos is not null and to_tsvector('simple',
          public.busca_normalizar_estudos(coalesce(a.epigrafe,''))) @@ v_query_artigos
        then 'Cita no titulo do artigo'
        else 'Cita no texto do artigo' end,
      l.slug,
      a.numero,
      (case when v_query_artigos is null then 2
         else ts_rank_cd(
           setweight(to_tsvector('simple', public.busca_normalizar_estudos(
             coalesce(a.numero,'') || ' ' || coalesce(a.epigrafe,''))), 'A')
           || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(a.texto,''))), 'D'),
           v_query_artigos) end
       + case when public.busca_slug_estudos(a.numero) = any(v_tokens) then 8 else 0 end
       + case when v_query_artigos is not null and to_tsvector('simple',
                public.busca_normalizar_estudos(coalesce(a.epigrafe,''))) @@ v_query_artigos
              then 4 else 0 end
       + case when position(v_tokens[1] in public.busca_normalizar_estudos(coalesce(a.texto,''))) between 1 and 160
              then 3
              when position(v_tokens[1] in public.busca_normalizar_estudos(coalesce(a.texto,''))) between 161 and 300
              then 2
              when position(v_tokens[1] in public.busca_normalizar_estudos(coalesce(a.texto,''))) between 301 and 600
              then 1 else 0 end
      )::double precision
    from public.vade_mecum_artigos a
    join public.vade_mecum_leis l on l.id = a.lei_id
    where a.numero ~ '^[0-9]'
      and (v_lei_slugs is null or l.slug = any(v_lei_slugs))
      and (v_query_artigos is null or (
        to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(a.numero,'') || ' ' || coalesce(a.epigrafe,'') || ' ' ||
          coalesce(a.texto,''))) @@ v_query_artigos
        and (
          public.busca_slug_estudos(a.numero) = any(v_tokens)
          or to_tsvector('simple', public.busca_normalizar_estudos(coalesce(a.epigrafe,''))) @@ v_query_artigos
          or position(v_tokens[1] in public.busca_normalizar_estudos(coalesce(a.texto,''))) between 1 and 600
          or (length(public.busca_normalizar_estudos(coalesce(a.texto,'')))
              - length(replace(public.busca_normalizar_estudos(coalesce(a.texto,'')), v_tokens[1], '')))
             / greatest(length(v_tokens[1]), 1) >= 2
        )
      ))

    union all

    select
      'licoes',
      'licao/' || public.busca_slug_estudos(c.chave),
      'Lição',
      c.titulo,
      trim(both ' · ' from coalesce(c.trilha_nome,'') || ' · ' || coalesce(c.subtitulo,'')),
      '/estudos/licoes',
      left(coalesce(c.subtitulo,''), 240),
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(c.titulo,''))) @@ v_query
        then 'Cita no titulo da licao' else 'Cita no tema da licao' end,
      c.lei_slug,
      c.artigo_numero,
      (ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(c.titulo,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(c.subtitulo,'') || ' ' || coalesce(c.capitulo,''))), 'B')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(c.trilha_nome,''))), 'C'),
        v_query)
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(c.titulo,''))) @@ v_query then 4 else 0 end
      )::double precision
    from public.licoes_catalogo c
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(c.titulo,'') || ' ' || coalesce(c.subtitulo,'') || ' ' ||
        coalesce(c.capitulo,'') || ' ' || coalesce(c.trilha_nome,''))) @@ v_query

    union all

    select
      'sumulas',
      'sumula/' || public.busca_slug_estudos(coalesce(s.tribunal,'') || '-' || coalesce(s.numero::text,'')),
      'Súmula',
      coalesce(nullif(s.titulo,''), 'Súmula ' || coalesce(s.numero::text,'')),
      trim(both ' · ' from coalesce(s.tribunal,'') || ' · ' || coalesce(s.ramo,'')),
      '/sumulas-audio',
      ts_headline('simple', coalesce(s.enunciado,''), v_query_trecho,
        'StartSel=<<,StopSel=>>,MaxWords=28,MinWords=12,MaxFragments=1'),
      case when to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(s.titulo,'') || ' ' || coalesce(s.ramo,''))) @@ v_query
        then 'Cita no tema da sumula' else 'Cita no enunciado da sumula' end,
      null,
      null,
      (ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(s.titulo,'') || ' ' || coalesce(s.ramo,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(s.enunciado,''))), 'D'),
        v_query)
       + case when to_tsvector('simple', public.busca_normalizar_estudos(
                coalesce(s.titulo,'') || ' ' || coalesce(s.ramo,''))) @@ v_query then 4 else 0 end
      )::double precision
    from public.sumulas s
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(s.titulo,'') || ' ' || coalesce(s.ramo,'') || ' ' ||
        coalesce(s.enunciado,''))) @@ v_query
      and (
        to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(s.titulo,'') || ' ' || coalesce(s.ramo,''))) @@ v_query
        or position(v_tokens[1] in public.busca_normalizar_estudos(coalesce(s.enunciado,''))) between 1 and 600
        or (length(public.busca_normalizar_estudos(coalesce(s.enunciado,'')))
            - length(replace(public.busca_normalizar_estudos(coalesce(s.enunciado,'')), v_tokens[1], '')))
           / greatest(length(v_tokens[1]), 1) >= 2
      )

    union all

    select
      'dicionario',
      'termo/' || public.busca_slug_estudos(d.palavra),
      'Termo',
      d.palavra,
      'Dicionário Jurídico',
      '/dicionario/' || public.busca_slug_estudos(d.palavra),
      ts_headline('simple', coalesce(d.significado,''), v_query_trecho,
        'StartSel=<<,StopSel=>>,MaxWords=24,MinWords=10,MaxFragments=1'),
      case when public.busca_normalizar_estudos(d.palavra) = v_termo
        then 'Termo exato do dicionario'
        when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(d.palavra,''))) @@ v_query
        then 'Cita no termo do dicionario'
        else 'Cita no significado do termo' end,
      null,
      null,
      (ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(d.palavra,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(d.categoria,''))), 'B')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(d.significado,''))), 'D'),
        v_query)
       + case when public.busca_normalizar_estudos(d.palavra) = v_termo then 8 else 0 end
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(d.palavra,''))) @@ v_query then 4 else 0 end
      )::double precision
    from public.dicionario_juridico d
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(d.palavra,'') || ' ' || coalesce(d.categoria,'') || ' ' ||
        coalesce(d.significado,''))) @@ v_query
      and to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(d.palavra,'') || ' ' || coalesce(d.categoria,''))) @@ v_query

    union all

    select
      'biblioteca',
      'livro/' || b.id::text,
      'Livro',
      b.tema,
      trim(both ' · ' from coalesce(b.area,'') || ' · Biblioteca'),
      '/biblioteca?livro=' || b.id::text,
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(b.sobre,''))) @@ v_query
        then ts_headline('simple', coalesce(b.sobre,''), v_query_trecho,
          'StartSel=<<,StopSel=>>,MaxWords=24,MinWords=10,MaxFragments=1')
        else '' end,
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(b.tema,''))) @@ v_query
        then 'Cita no titulo do livro' else 'Cita na descricao do livro' end,
      null,
      null,
      (ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(b.tema,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(b.area,''))), 'B')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(b.sobre,''))), 'D'),
        v_query)
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(b.tema,''))) @@ v_query then 4 else 0 end
      )::double precision
    from public.biblioteca_estudos b
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(b.tema,'') || ' ' || coalesce(b.area,'') || ' ' || coalesce(b.sobre,''))) @@ v_query
      and (
        to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(b.tema,'') || ' ' || coalesce(b.area,''))) @@ v_query
        or position(v_tokens[1] in public.busca_normalizar_estudos(coalesce(b.sobre,''))) between 1 and 400
      )

    union all

    select
      'biblioteca',
      'audiobook/' || a.slug,
      'Audiobook',
      a.titulo,
      trim(both ' · ' from coalesce(a.autor,'') || ' · Biblioteca'),
      '/biblioteca',
      '',
      'Cita no titulo do audiobook',
      null,
      null,
      (ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(a.titulo,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(a.autor,''))), 'B'),
        v_query)
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(a.titulo,''))) @@ v_query then 4 else 0 end
      )::double precision
    from public.audiobooks_catalogo a
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(a.titulo,'') || ' ' || coalesce(a.autor,''))) @@ v_query

    union all

    select
      'blog',
      'blog/' || p.id::text,
      'Blog',
      p.titulo,
      coalesce(p.categoria, 'Blog'),
      '/blog',
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(p.resumo,''))) @@ v_query
        then ts_headline('simple', coalesce(p.resumo,''), v_query_trecho,
          'StartSel=<<,StopSel=>>,MaxWords=24,MinWords=10,MaxFragments=1')
        else left(coalesce(p.resumo,''), 200) end,
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(p.titulo,''))) @@ v_query
        then 'Cita no titulo do artigo do blog' else 'Cita no resumo do blog' end,
      null,
      null,
      (ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(p.titulo,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(p.categoria,'') || ' ' || coalesce(p.resumo,''))), 'B'),
        v_query)
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(p.titulo,''))) @@ v_query then 4 else 0 end
      )::double precision
    from public.blog_edicao_posts p
    where p.publicado
      and to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(p.titulo,'') || ' ' || coalesce(p.categoria,'') || ' ' ||
        coalesce(p.resumo,''))) @@ v_query

    union all

    select
      'mapas',
      'mapa/' || coalesce(m.lei_slug,'geral') || '/' ||
        public.busca_slug_estudos(coalesce(m.artigo_numero, m.id::text)),
      'Mapa mental',
      coalesce(nullif(m.titulo,''), m.item_label),
      trim(both ' · ' from coalesce(m.categoria,'') || ' · ' || coalesce(m.item_label,'')),
      '/mapas-mentais',
      '',
      'Cita no titulo do mapa mental',
      m.lei_slug,
      m.artigo_numero,
      (ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(m.titulo,'') || ' ' || coalesce(m.item_label,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(m.categoria,''))), 'B'),
        v_query)
       + case when to_tsvector('simple', public.busca_normalizar_estudos(
                coalesce(m.titulo,'') || ' ' || coalesce(m.item_label,''))) @@ v_query then 4 else 0 end
      )::double precision
    from public.mapas_conteudo m
    where m.ativo
      and to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(m.titulo,'') || ' ' || coalesce(m.item_label,'') || ' ' ||
        coalesce(m.categoria,''))) @@ v_query

    union all

    select
      'videoaulas',
      'videoaula/' || v.video_id,
      'Videoaula',
      v.titulo,
      trim(both ' · ' from coalesce(v.canal,'') || ' · Videoaulas'),
      '/videoaulas',
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(v.resumo_md,''))) @@ v_query
        then ts_headline('simple',
          regexp_replace(coalesce(v.resumo_md,''), '[#*_>`]+', ' ', 'g'), v_query_trecho,
          'StartSel=<<,StopSel=>>,MaxWords=26,MinWords=12,MaxFragments=1')
        else '' end,
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(v.titulo,''))) @@ v_query
        then 'Cita no titulo da videoaula' else 'Cita no resumo da videoaula' end,
      null,
      v.artigo_numero,
      (ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(v.titulo,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(v.canal,'') || ' ' || coalesce(v.artigo_numero,''))), 'B')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(v.resumo_md,''))), 'D'),
        v_query)
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(v.titulo,''))) @@ v_query then 5 else 0 end
      )::double precision
    from public.videoaula_conteudo v
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(v.titulo,'') || ' ' || coalesce(v.canal,'') || ' ' ||
        coalesce(v.artigo_numero,'') || ' ' || coalesce(v.resumo_md,''))) @@ v_query
      and (
        to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(v.titulo,'') || ' ' || coalesce(v.canal,'') || ' ' ||
          coalesce(v.artigo_numero,''))) @@ v_query
        or position(v_tokens[1] in public.busca_normalizar_estudos(coalesce(v.resumo_md,''))) between 1 and 800
        or (length(public.busca_normalizar_estudos(coalesce(v.resumo_md,'')))
            - length(replace(public.busca_normalizar_estudos(coalesce(v.resumo_md,'')), v_tokens[1], '')))
           / greatest(length(v_tokens[1]), 1) >= 2
      )

    union all

    select
      'filmes',
      'filme/' || f.id::text,
      'Filme',
      f.titulo,
      trim(both ' · ' from coalesce(f.categoria,'') || ' · Filmes Jurídicos'),
      '/filmes-juridicos?id=' || f.id::text,
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(f.sinopse,''))) @@ v_query
        then ts_headline('simple', coalesce(f.sinopse,''), v_query_trecho,
          'StartSel=<<,StopSel=>>,MaxWords=24,MinWords=10,MaxFragments=1')
        else '' end,
      case when to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(f.titulo,'') || ' ' || coalesce(f.titulo_original,''))) @@ v_query
        then 'Cita no titulo do filme' else 'Cita no tema do filme' end,
      null,
      null,
      (ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(f.titulo,'') || ' ' || coalesce(f.titulo_original,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(f.categoria,'') || ' ' || coalesce(f.categorias_juridicas::text,'') || ' ' ||
          coalesce(f.temas_estudo::text,''))), 'B')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(f.sinopse,''))), 'D'),
        v_query)
       + case when to_tsvector('simple', public.busca_normalizar_estudos(
                coalesce(f.titulo,'') || ' ' || coalesce(f.titulo_original,''))) @@ v_query then 4 else 0 end
      )::double precision
    from public.tematica_juridica_obras f
    where coalesce(f.ativo, true)
      and to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(f.titulo,'') || ' ' || coalesce(f.titulo_original,'') || ' ' ||
        coalesce(f.categoria,'') || ' ' || coalesce(f.categorias_juridicas::text,'') || ' ' ||
        coalesce(f.temas_estudo::text,'') || ' ' || coalesce(f.sinopse,''))) @@ v_query
      and (
        to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(f.titulo,'') || ' ' || coalesce(f.titulo_original,'') || ' ' ||
          coalesce(f.categoria,'') || ' ' || coalesce(f.categorias_juridicas::text,'') || ' ' ||
          coalesce(f.temas_estudo::text,''))) @@ v_query
        or position(v_tokens[1] in public.busca_normalizar_estudos(coalesce(f.sinopse,''))) between 1 and 400
      )

    union all

    -- Questoes agrupadas pela materia principal, nunca pelo subtema
    -- fino que inflava a contagem. Motivo mostra o assunto que cita.
    select
      'questoes',
      'tema-questoes/' || public.busca_slug_estudos(q.disciplina) || '/' ||
        public.busca_slug_estudos(q.tema_central),
      'Tema de Questões',
      q.tema_central,
      trim(both ' · ' from coalesce(q.disciplina,'') || ' · ' ||
        count(*)::text || ' questões'),
      '/estudos/questoes',
      '',
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(q.tema_central,''))) @@ v_query
        then 'Cita na materia das questoes'
        else 'Cita no assunto: ' || coalesce(max(case
          when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(q.assunto,''))) @@ v_query
          then q.assunto end), q.tema_central) end,
      null,
      null,
      (max(ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(q.tema_central,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(q.assunto,''))), 'B'),
        v_query))
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(q.tema_central,''))) @@ v_query then 5 else 0 end
       + ln(count(*) + 1) / 20.0)::double precision
    from public.questoes q
    where coalesce(q.ativo, true)
      and to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(q.tema_central,'') || ' ' || coalesce(q.assunto,''))) @@ v_query
    group by q.disciplina, q.tema_central

    union all

    select
      'flashcards',
      'tema-flashcards/' || public.busca_slug_estudos(c.area) || '/' ||
        public.busca_slug_estudos(c.tema),
      'Tema de Flashcards',
      c.tema,
      trim(both ' · ' from coalesce(c.area,'') || ' · ' ||
        count(*)::text || ' cards'),
      '/estudos/flashcards',
      '',
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(c.tema,''))) @@ v_query
        then 'Cita na materia dos flashcards'
        else 'Cita no assunto: ' || coalesce(max(case
          when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(c.subtema,''))) @@ v_query
          then c.subtema end), c.tema) end,
      null,
      null,
      (max(ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(c.tema,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(c.subtema,''))), 'B'),
        v_query))
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(c.tema,''))) @@ v_query then 5 else 0 end
       + ln(count(*) + 1) / 20.0)::double precision
    from public.flashcards_cards c
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(c.tema,'') || ' ' || coalesce(c.subtema,''))) @@ v_query
    group by c.area, c.tema

    union all

    select
      'resumos',
      'tema-resumos/' || public.busca_slug_estudos(r.area) || '/' ||
        public.busca_slug_estudos(r.tema),
      'Tema de Resumos',
      r.tema,
      trim(both ' · ' from coalesce(r.area,'') || ' · Resumos'),
      '/resumos-juridicos',
      '',
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(r.tema,''))) @@ v_query
        then 'Cita na materia dos resumos'
        else 'Cita no assunto: ' || coalesce(max(case
          when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(r.subtema,''))) @@ v_query
          then r.subtema end), r.tema) end,
      null,
      null,
      (max(ts_rank_cd(
        setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(r.tema,''))), 'A')
        || setweight(to_tsvector('simple', public.busca_normalizar_estudos(coalesce(r.subtema,''))), 'B'),
        v_query))
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(r.tema,''))) @@ v_query then 5 else 0 end
      )::double precision
    from public.resumos_juridicos r
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(r.tema,'') || ' ' || coalesce(r.subtema,''))) @@ v_query
    group by r.area, r.tema
  ),
  filtrados as (
    select r.*
    from resultados r
    where v_categoria = 'tudo'
       or r.categoria = v_categoria
       or (v_categoria = 'conteudos' and r.categoria not in ('leis', 'artigos'))
  ),
  numerados as (
    select
      f.*,
      count(*) over (partition by f.categoria) as total,
      row_number() over (
        partition by f.categoria
        order by f.relevancia desc, f.titulo asc, f.slug asc
      ) as posicao
    from filtrados f
  )
  select
    n.categoria,
    n.slug,
    n.tipo,
    n.titulo,
    n.subtitulo,
    n.destino,
    n.trecho,
    n.motivo,
    n.lei_slug,
    n.artigo_numero,
    n.total,
    n.relevancia
  from numerados n
  where n.posicao > v_deslocamento
    and n.posicao <= v_deslocamento + v_limite
  order by
    case n.categoria
      when 'videoaulas' then 1
      when 'resumos' then 2
      when 'flashcards' then 3
      when 'questoes' then 4
      when 'licoes' then 5
      when 'leis' then 6
      when 'artigos' then 7
      when 'sumulas' then 8
      when 'mapas' then 9
      when 'biblioteca' then 10
      when 'dicionario' then 11
      when 'blog' then 12
      when 'filmes' then 13
      else 14
    end,
    n.relevancia desc,
    n.titulo asc,
    n.slug asc;
end;
$$;

revoke all on function public.busca_universal_estudos(text, text, integer, integer)
  from public, anon;
grant execute on function public.busca_universal_estudos(text, text, integer, integer)
  to authenticated, service_role;

comment on function public.busca_universal_estudos(text, text, integer, integer) is
  'Busca universal regra 611: categorias reais com contagem, titulo e tema primeiro, motivo e trecho citando o termo, sem funcao generica e sem resultado fraco.';
