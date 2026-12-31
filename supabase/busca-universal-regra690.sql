CREATE OR REPLACE FUNCTION public.busca_universal_estudos(p_termo text, p_categoria text DEFAULT 'tudo'::text, p_limite integer DEFAULT 24, p_deslocamento integer DEFAULT 0)
 RETURNS TABLE(categoria text, slug text, tipo text, titulo text, subtitulo text, destino text, trecho text, motivo text, lei_slug text, artigo_numero text, total_categoria bigint, relevancia double precision)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog'
AS $function$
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

  if v_categoria = 'artigos' then
    return query
    with resultados(categoria,slug,tipo,titulo,subtitulo,destino,trecho,motivo,lei_slug,artigo_numero,relevancia,fonte_trecho) as (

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
        else ''::text end,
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
         else 0 end
       + case when public.busca_slug_estudos(a.numero) = any(v_tokens) then 8 else 0 end
       + case when v_query_artigos is not null and to_tsvector('simple',
                public.busca_normalizar_estudos(coalesce(a.epigrafe,''))) @@ v_query_artigos
              then 4 else 0 end
       + 0
      )::double precision,
      (coalesce(a.texto,'')) as fonte_trecho
    from public.vade_mecum_artigos a
    join public.vade_mecum_leis l on l.id = a.lei_id
    where (v_categoria = 'tudo' or v_categoria = 'artigos' or (v_categoria = 'conteudos' and 'artigos' not in ('leis','artigos'))) and (a.numero ~ '^[0-9]'
      and (v_lei_slugs is null or l.slug = any(v_lei_slugs))
      and (v_query_artigos is null or (
        to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(a.numero,'') || ' ' || coalesce(a.epigrafe,'') || ' ' ||
          coalesce(a.texto,''))) @@ v_query_artigos
        and true
      ))
    )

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
    case when n.fonte_trecho <> '' then ts_headline('simple', n.fonte_trecho, v_query_trecho,
      'StartSel=<<,StopSel=>>,MaxWords=28,MinWords=12,MaxFragments=1')
      else n.trecho end,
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
    return;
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
        then ''::text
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
      (0
       + case when l.slug = public.busca_slug_estudos(p_termo)
                or public.busca_slug_estudos(l.nome_curto) = public.busca_slug_estudos(p_termo)
                or public.busca_normalizar_estudos(l.nome) = v_termo then 10 else 0 end
       + case when to_tsvector('simple', public.busca_normalizar_estudos(
                coalesce(l.nome,'') || ' ' || coalesce(l.nome_curto,''))) @@ v_query then 4 else 0 end
      )::double precision as relevancia,
      (coalesce(l.ementa,'')) as fonte_trecho
    from public.vade_mecum_leis l
    where (v_categoria = 'tudo' or v_categoria = 'leis' or (v_categoria = 'conteudos' and 'leis' not in ('leis','artigos'))) and (to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(l.slug,'') || ' ' || coalesce(l.nome,'') || ' ' ||
        coalesce(l.nome_curto,'') || ' ' || coalesce(l.categoria,'') || ' ' ||
        coalesce(l.numero_lei,'') || ' ' || coalesce(l.ano_lei::text,'') || ' ' ||
        coalesce(l.ementa,''))) @@ v_query
    )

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
        else ''::text end,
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
         else 0 end
       + case when public.busca_slug_estudos(a.numero) = any(v_tokens) then 8 else 0 end
       + case when v_query_artigos is not null and to_tsvector('simple',
                public.busca_normalizar_estudos(coalesce(a.epigrafe,''))) @@ v_query_artigos
              then 4 else 0 end
       + 0
      )::double precision,
      (coalesce(a.texto,'')) as fonte_trecho
    from public.vade_mecum_artigos a
    join public.vade_mecum_leis l on l.id = a.lei_id
    where (v_categoria = 'tudo' or v_categoria = 'artigos' or (v_categoria = 'conteudos' and 'artigos' not in ('leis','artigos'))) and (a.numero ~ '^[0-9]'
      and (v_lei_slugs is null or l.slug = any(v_lei_slugs))
      and (v_query_artigos is null or (
        to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(a.numero,'') || ' ' || coalesce(a.epigrafe,'') || ' ' ||
          coalesce(a.texto,''))) @@ v_query_artigos
        and true
      ))
    )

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
      (0
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(c.titulo,''))) @@ v_query then 4 else 0 end
      )::double precision,
      (''::text) as fonte_trecho
    from public.licoes_catalogo c
    where (v_categoria = 'tudo' or v_categoria = 'licoes' or (v_categoria = 'conteudos' and 'licoes' not in ('leis','artigos'))) and (to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(c.titulo,'') || ' ' || coalesce(c.subtitulo,'') || ' ' ||
        coalesce(c.capitulo,'') || ' ' || coalesce(c.trilha_nome,''))) @@ v_query
    )

    union all

    select
      'sumulas',
      'sumula/' || public.busca_slug_estudos(coalesce(s.tribunal,'') || '-' || coalesce(s.numero::text,'')),
      'Súmula',
      coalesce(nullif(s.titulo,''), 'Súmula ' || coalesce(s.numero::text,'')),
      trim(both ' · ' from coalesce(s.tribunal,'') || ' · ' || coalesce(s.ramo,'')),
      '/sumulas-audio',
      ''::text,
      case when to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(s.titulo,'') || ' ' || coalesce(s.ramo,''))) @@ v_query
        then 'Cita no tema da sumula' else 'Cita no enunciado da sumula' end,
      null,
      null,
      (0
       + case when to_tsvector('simple', public.busca_normalizar_estudos(
                coalesce(s.titulo,'') || ' ' || coalesce(s.ramo,''))) @@ v_query then 4 else 0 end
      )::double precision,
      (coalesce(s.enunciado,'')) as fonte_trecho
    from public.sumulas s
    where (v_categoria = 'tudo' or v_categoria = 'sumulas' or (v_categoria = 'conteudos' and 'sumulas' not in ('leis','artigos'))) and (to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(s.titulo,'') || ' ' || coalesce(s.ramo,'') || ' ' ||
        coalesce(s.enunciado,''))) @@ v_query
    )

    union all

    select
      'dicionario',
      'termo/' || public.busca_slug_estudos(d.palavra),
      'Termo',
      d.palavra,
      'Dicionário Jurídico',
      '/dicionario/' || public.busca_slug_estudos(d.palavra),
      ''::text,
      case when public.busca_normalizar_estudos(d.palavra) = v_termo
        then 'Termo exato do dicionario'
        when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(d.palavra,''))) @@ v_query
        then 'Cita no termo do dicionario'
        else 'Cita no significado do termo' end,
      null,
      null,
      (0
       + case when public.busca_normalizar_estudos(d.palavra) = v_termo then 8 else 0 end
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(d.palavra,''))) @@ v_query then 4 else 0 end
      )::double precision,
      (coalesce(d.significado,'')) as fonte_trecho
    from public.dicionario_juridico d
    where (v_categoria = 'tudo' or v_categoria = 'dicionario' or (v_categoria = 'conteudos' and 'dicionario' not in ('leis','artigos'))) and (to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(d.palavra,'') || ' ' || coalesce(d.categoria,'') || ' ' ||
        coalesce(d.significado,''))) @@ v_query
      and to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(d.palavra,'') || ' ' || coalesce(d.categoria,''))) @@ v_query
    )

    union all

    select
      'biblioteca',
      'livro/' || b.id::text,
      'Livro',
      b.tema,
      trim(both ' · ' from coalesce(b.area,'') || ' · Biblioteca'),
      '/biblioteca?livro=' || b.id::text,
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(b.sobre,''))) @@ v_query
        then ''::text
        else '' end,
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(b.tema,''))) @@ v_query
        then 'Cita no titulo do livro' else 'Cita na descricao do livro' end,
      null,
      null,
      (0
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(b.tema,''))) @@ v_query then 4 else 0 end
      )::double precision,
      (coalesce(b.sobre,'')) as fonte_trecho
    from public.biblioteca_estudos b
    where (v_categoria = 'tudo' or v_categoria = 'biblioteca' or (v_categoria = 'conteudos' and 'biblioteca' not in ('leis','artigos'))) and (to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(b.tema,'') || ' ' || coalesce(b.area,'') || ' ' || coalesce(b.sobre,''))) @@ v_query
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
      (0
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(a.titulo,''))) @@ v_query then 4 else 0 end
      )::double precision,
      (''::text) as fonte_trecho
    from public.audiobooks_catalogo a
    where (v_categoria = 'tudo' or v_categoria = 'biblioteca' or (v_categoria = 'conteudos' and 'biblioteca' not in ('leis','artigos'))) and (to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(a.titulo,'') || ' ' || coalesce(a.autor,''))) @@ v_query
    )

    union all

    select
      'blog',
      'blog/' || p.id::text,
      'Blog',
      p.titulo,
      coalesce(p.categoria, 'Blog'),
      '/blog',
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(p.resumo,''))) @@ v_query
        then ''::text
        else left(coalesce(p.resumo,''), 200) end,
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(p.titulo,''))) @@ v_query
        then 'Cita no titulo do artigo do blog' else 'Cita no resumo do blog' end,
      null,
      null,
      (0
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(p.titulo,''))) @@ v_query then 4 else 0 end
      )::double precision,
      (coalesce(p.resumo,'')) as fonte_trecho
    from public.blog_edicao_posts p
    where (v_categoria = 'tudo' or v_categoria = 'blog' or (v_categoria = 'conteudos' and 'blog' not in ('leis','artigos'))) and (p.publicado
      and to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(p.titulo,'') || ' ' || coalesce(p.categoria,'') || ' ' ||
        coalesce(p.resumo,''))) @@ v_query
    )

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
      (0
       + case when to_tsvector('simple', public.busca_normalizar_estudos(
                coalesce(m.titulo,'') || ' ' || coalesce(m.item_label,''))) @@ v_query then 4 else 0 end
      )::double precision,
      (''::text) as fonte_trecho
    from public.mapas_conteudo m
    where (v_categoria = 'tudo' or v_categoria = 'mapas' or (v_categoria = 'conteudos' and 'mapas' not in ('leis','artigos'))) and (m.ativo
      and to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(m.titulo,'') || ' ' || coalesce(m.item_label,'') || ' ' ||
        coalesce(m.categoria,''))) @@ v_query
    )

    union all

    select
      'videoaulas',
      'videoaula/' || v.video_id,
      'Videoaula',
      v.titulo,
      trim(both ' · ' from coalesce(v.canal,'') || ' · Videoaulas'),
      '/videoaulas',
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(v.resumo_md,''))) @@ v_query
        then ''::text
        else '' end,
      case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(v.titulo,''))) @@ v_query
        then 'Cita no titulo da videoaula' else 'Cita no resumo da videoaula' end,
      null,
      v.artigo_numero,
      (0
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(v.titulo,''))) @@ v_query then 5 else 0 end
      )::double precision,
      (regexp_replace(coalesce(v.resumo_md,''), '[#*_>`]+', ' ', 'g')) as fonte_trecho
    from public.videoaula_conteudo v
    where (v_categoria = 'tudo' or v_categoria = 'videoaulas' or (v_categoria = 'conteudos' and 'videoaulas' not in ('leis','artigos'))) and (to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(v.titulo,'') || ' ' || coalesce(v.canal,'') || ' ' ||
        coalesce(v.artigo_numero,'') || ' ' || coalesce(v.resumo_md,''))) @@ v_query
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
        then ''::text
        else '' end,
      case when to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(f.titulo,'') || ' ' || coalesce(f.titulo_original,''))) @@ v_query
        then 'Cita no titulo do filme' else 'Cita no tema do filme' end,
      null,
      null,
      (0
       + case when to_tsvector('simple', public.busca_normalizar_estudos(
                coalesce(f.titulo,'') || ' ' || coalesce(f.titulo_original,''))) @@ v_query then 4 else 0 end
      )::double precision,
      (coalesce(f.sinopse,'')) as fonte_trecho
    from public.tematica_juridica_obras f
    where (v_categoria = 'tudo' or v_categoria = 'filmes' or (v_categoria = 'conteudos' and 'filmes' not in ('leis','artigos'))) and (coalesce(f.ativo, true)
      and to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(f.titulo,'') || ' ' || coalesce(f.titulo_original,'') || ' ' ||
        coalesce(f.categoria,'') || ' ' || coalesce(f.categorias_juridicas::text,'') || ' ' ||
        coalesce(f.temas_estudo::text,'') || ' ' || coalesce(f.sinopse,''))) @@ v_query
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
        else 'Cita no assunto' end,
      null,
      null,
      (max(0)
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(q.tema_central,''))) @@ v_query then 5 else 0 end
       + ln(count(*) + 1) / 20.0)::double precision,
      (''::text) as fonte_trecho
    from public.questoes q
    where (v_categoria = 'tudo' or v_categoria = 'questoes' or (v_categoria = 'conteudos' and 'questoes' not in ('leis','artigos'))) and (coalesce(q.ativo, true)
      and to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(q.tema_central,'') || ' ' || coalesce(q.assunto,''))) @@ v_query
    )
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
        else 'Cita no assunto' end,
      null,
      null,
      (max(0)
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(c.tema,''))) @@ v_query then 5 else 0 end
       + ln(count(*) + 1) / 20.0)::double precision,
      (''::text) as fonte_trecho
    from public.flashcards_cards c
    where (v_categoria = 'tudo' or v_categoria = 'flashcards' or (v_categoria = 'conteudos' and 'flashcards' not in ('leis','artigos'))) and (to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(c.tema,'') || ' ' || coalesce(c.subtema,''))) @@ v_query
    )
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
        else 'Cita no assunto' end,
      null,
      null,
      (max(0)
       + case when to_tsvector('simple', public.busca_normalizar_estudos(coalesce(r.tema,''))) @@ v_query then 5 else 0 end
      )::double precision,
      (''::text) as fonte_trecho
    from public.resumos_juridicos r
    where (v_categoria = 'tudo' or v_categoria = 'resumos' or (v_categoria = 'conteudos' and 'resumos' not in ('leis','artigos'))) and (to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(r.tema,'') || ' ' || coalesce(r.subtema,''))) @@ v_query
    )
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
    case when n.fonte_trecho <> '' then ts_headline('simple', n.fonte_trecho, v_query_trecho,
      'StartSel=<<,StopSel=>>,MaxWords=28,MinWords=12,MaxFragments=1')
      else n.trecho end,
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
$function$

