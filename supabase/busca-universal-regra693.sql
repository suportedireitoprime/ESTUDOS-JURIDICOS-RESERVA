-- Regra 693, busca universal maior: candidato estreito por
-- categoria com limite antes de ordenar a pagina e montar trecho.
-- Antes, a uniao carregava o texto fonte, slug, motivo e subtitulo
-- de todas as linhas casadas e so cortava no fim: codigo penal
-- 10,7s estourando os 8s do autenticado, direito 2,6s, di 7,1s.
-- Agora cada categoria devolve so chave, titulo, relevancia, total
-- e a pagina pedida. Slug, motivo, subtitulo e ts_headline nascem
-- so nas linhas da pagina, no join de volta pela chave.
-- Totais por categoria iguais aos de antes. Desempate com titulo e
-- relevancia iguais passa a ser pela chave, nao pelo slug.
-- Termo com menos de 3 letras e numeros nao procura prefixo
-- generico, igual ao minimo da tela universal. Sigla exata de lei
-- continua valendo, cp e cc acham a lei e os artigos dela.
-- Timeout honesto fica no papel: anon 3s, autenticado 8s, erro
-- sobe para a tela mostrar, sem resultado vazio disfarcado.
-- Indices de expressao nascem concorrentes, sem travar tabela e
-- sem tabela nova, RLS intocado, regra 545.

CREATE INDEX CONCURRENTLY IF NOT EXISTS busca_dicionario_palavra_categoria_gin_idx
  ON public.dicionario_juridico USING gin
  (to_tsvector('simple'::regconfig, public.busca_normalizar_estudos(
    coalesce(palavra, '') || ' ' || coalesce(categoria, ''))));

CREATE INDEX CONCURRENTLY IF NOT EXISTS busca_biblioteca_tema_area_sobre_gin_idx
  ON public.biblioteca_estudos USING gin
  (to_tsvector('simple'::regconfig, public.busca_normalizar_estudos(
    coalesce(tema, '') || ' ' || coalesce(area, '') || ' ' ||
    coalesce(sobre, ''))));

CREATE INDEX CONCURRENTLY IF NOT EXISTS busca_blog_titulo_resumo_gin_idx
  ON public.blog_edicao_posts USING gin
  (to_tsvector('simple'::regconfig, public.busca_normalizar_estudos(
    coalesce(titulo, '') || ' ' || coalesce(categoria, '') || ' ' ||
    coalesce(resumo, ''))))
  WHERE publicado;

CREATE INDEX CONCURRENTLY IF NOT EXISTS busca_videoaulas_titulo_resumo_gin_idx
  ON public.videoaula_conteudo USING gin
  (to_tsvector('simple'::regconfig, public.busca_normalizar_estudos(
    coalesce(titulo, '') || ' ' || coalesce(canal, '') || ' ' ||
    coalesce(artigo_numero, '') || ' ' || coalesce(resumo_md, ''))));

CREATE INDEX CONCURRENTLY IF NOT EXISTS busca_filmes_titulo_tema_gin_idx
  ON public.tematica_juridica_obras USING gin
  (to_tsvector('simple'::regconfig, public.busca_normalizar_estudos(
    coalesce(titulo, '') || ' ' || coalesce(titulo_original, '') || ' ' ||
    coalesce(categoria, '') || ' ' ||
    coalesce(categorias_juridicas::text, '') || ' ' ||
    coalesce(temas_estudo::text, '') || ' ' || coalesce(sinopse, ''))))
  WHERE coalesce(ativo, true);

CREATE INDEX CONCURRENTLY IF NOT EXISTS busca_audiobooks_titulo_autor_gin_idx
  ON public.audiobooks_catalogo USING gin
  (to_tsvector('simple'::regconfig, public.busca_normalizar_estudos(
    coalesce(titulo, '') || ' ' || coalesce(autor, ''))));

CREATE INDEX CONCURRENTLY IF NOT EXISTS busca_resumos_tema_subtema_gin_idx
  ON public.resumos_juridicos USING gin
  (to_tsvector('simple'::regconfig, public.busca_normalizar_estudos(
    coalesce(tema, '') || ' ' || coalesce(subtema, ''))));

CREATE INDEX CONCURRENTLY IF NOT EXISTS busca_mapas_casa_titulo_gin_idx
  ON public.mapas_conteudo USING gin
  (to_tsvector('simple'::regconfig, public.busca_normalizar_estudos(
    coalesce(titulo, '') || ' ' || coalesce(item_label, ''))))
  WHERE ativo;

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
  v_pagina integer;
  v_tokens text[];
  v_query tsquery;
  v_query_trecho tsquery;
  v_lei_slugs text[];
  v_tokens_artigos text[];
  v_query_artigos tsquery;
  v_slug_termo text := public.busca_slug_estudos(p_termo);
  v_numeros_exatos text[];
begin
  -- Pagina alem de 10000 por categoria nao existe na tela e nao
  -- varre o banco a toa.
  if v_deslocamento > 10000 then
    return;
  end if;
  v_pagina := v_deslocamento + v_limite;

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

  -- Minimo da tela universal tambem no servidor: prefixo generico
  -- de 2 letras, di, de, do, casava dezenas de milhares de linhas
  -- e estourava o tempo. Sigla exata de lei passa, cp acha a lei.
  if length(regexp_replace(v_termo, '[^a-z0-9]', '', 'g')) < 3
     and (v_lei_slugs is null or cardinality(v_lei_slugs) = 0) then
    return;
  end if;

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

  select array_agg(x) into v_numeros_exatos
  from (select unnest(v_tokens) as x
        union all select unnest(v_tokens) || 'º') s;

  return query
  with pagina(categoria, chave_num, chave_txt, titulo, relevancia,
              total, qtd, casa, exato) as (
    -- Leis
    (select 'leis', s.id::text, null::text, s.titulo,
       (case when s.exato then 10 else 0 end
        + case when s.casa then 4 else 0 end)::double precision,
       s.total, null::bigint, s.casa, s.exato
     from (
       select l.id, l.nome as titulo,
         (l.slug = v_slug_termo
          or public.busca_slug_estudos(l.nome_curto) = v_slug_termo
          or public.busca_normalizar_estudos(l.nome) = v_termo) as exato,
         (to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(l.nome, '') || ' ' || coalesce(l.nome_curto, '')))
          @@ v_query) as casa,
         count(*) over () as total
       from public.vade_mecum_leis l
       where (v_categoria in ('tudo', 'leis'))
         and to_tsvector('simple', public.busca_normalizar_estudos(
           coalesce(l.slug, '') || ' ' || coalesce(l.nome, '') || ' ' ||
           coalesce(l.nome_curto, '') || ' ' || coalesce(l.categoria, '') || ' ' ||
           coalesce(l.numero_lei, '') || ' ' || coalesce(l.ano_lei::text, '') || ' ' ||
           coalesce(l.ementa, ''))) @@ v_query
     ) s
     order by 5 desc, s.titulo asc, s.id asc
     limit v_limite offset v_deslocamento)

    union all

    -- Artigos, sem baixar o texto de quem nao entra na pagina.
    (select 'artigos', s.id::text, null::text, s.titulo,
       ((case when v_query_artigos is null then 2 else 0 end)
        + case when s.exato then 8 else 0 end
        + case when s.casa then 4 else 0 end)::double precision,
       s.total, null::bigint, s.casa, s.exato
     from (
       select a.id,
         trim(coalesce(a.numero, '') || ' ' || coalesce(a.epigrafe, '')) as titulo,
         (a.numero = any(v_numeros_exatos)) as exato,
         (v_query_artigos is not null and to_tsvector('simple',
            public.busca_normalizar_estudos(coalesce(a.epigrafe, '')))
          @@ v_query_artigos) as casa,
         count(*) over () as total
       from public.vade_mecum_artigos a
       join public.vade_mecum_leis l on l.id = a.lei_id
       where (v_categoria in ('tudo', 'artigos'))
         and a.numero ~ '^[0-9]'
         and (v_lei_slugs is null or l.slug = any(v_lei_slugs))
         and (v_query_artigos is null or to_tsvector('simple',
           public.busca_normalizar_estudos(
             coalesce(a.numero, '') || ' ' || coalesce(a.epigrafe, '') || ' ' ||
             coalesce(a.texto, ''))) @@ v_query_artigos)
     ) s
     order by 5 desc, s.titulo asc, s.id asc
     limit v_limite offset v_deslocamento)

    union all

    -- Licoes
    (select 'licoes', null::text, s.chave, s.titulo,
       (case when s.casa then 4 else 0 end)::double precision,
       s.total, null::bigint, s.casa, false
     from (
       select c.chave, c.titulo,
         (to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(c.titulo, ''))) @@ v_query) as casa,
         count(*) over () as total
       from public.licoes_catalogo c
       where (v_categoria in ('tudo', 'licoes', 'conteudos'))
         and to_tsvector('simple', public.busca_normalizar_estudos(
           coalesce(c.titulo, '') || ' ' || coalesce(c.subtitulo, '') || ' ' ||
           coalesce(c.capitulo, '') || ' ' || coalesce(c.trilha_nome, '')))
           @@ v_query
     ) s
     order by 5 desc, s.titulo asc, s.chave asc
     limit v_limite offset v_deslocamento)

    union all

    -- Sumulas
    (select 'sumulas', s.id::text, null::text, s.titulo,
       (case when s.casa then 4 else 0 end)::double precision,
       s.total, null::bigint, s.casa, false
     from (
       select sm.id,
         coalesce(nullif(sm.titulo, ''), 'Súmula ' || coalesce(sm.numero::text, '')) as titulo,
         (to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(sm.titulo, '') || ' ' || coalesce(sm.ramo, '')))
          @@ v_query) as casa,
         count(*) over () as total
       from public.sumulas sm
       where (v_categoria in ('tudo', 'sumulas', 'conteudos'))
         and to_tsvector('simple', public.busca_normalizar_estudos(
           coalesce(sm.titulo, '') || ' ' || coalesce(sm.ramo, '') || ' ' ||
           coalesce(sm.enunciado, ''))) @@ v_query
     ) s
     order by 5 desc, s.titulo asc, s.id asc
     limit v_limite offset v_deslocamento)

    union all

    -- Dicionario: palavra e categoria mandam, significado sozinho
    -- nao entra, igual a antes, agora com indice da expressao.
    (select 'dicionario', s.id::text, null::text, s.titulo,
       ((case when s.exato then 8 else 0 end)
        + case when s.casa then 4 else 0 end)::double precision,
       s.total, null::bigint, s.casa, s.exato
     from (
       select d.id, d.palavra as titulo,
         (public.busca_normalizar_estudos(d.palavra) = v_termo) as exato,
         (to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(d.palavra, ''))) @@ v_query) as casa,
         count(*) over () as total
       from public.dicionario_juridico d
       where (v_categoria in ('tudo', 'dicionario', 'conteudos'))
         and to_tsvector('simple', public.busca_normalizar_estudos(
           coalesce(d.palavra, '') || ' ' || coalesce(d.categoria, '')))
           @@ v_query
     ) s
     order by 5 desc, s.titulo asc, s.id asc
     limit v_limite offset v_deslocamento)

    union all

    -- Biblioteca, livros e audiobooks juntos na mesma pagina e
    -- no mesmo total, igual a antes.
    (select 'biblioteca', s.chave_num, s.chave_txt, s.titulo,
       (case when s.casa then 4 else 0 end)::double precision,
       s.total, null::bigint, s.casa, false
     from (
       select u.chave_num, u.chave_txt, u.titulo, u.casa,
         count(*) over () as total
       from (
         select b.id as chave_num, null::text as chave_txt,
           b.tema as titulo,
           (to_tsvector('simple', public.busca_normalizar_estudos(
              coalesce(b.tema, ''))) @@ v_query) as casa
         from public.biblioteca_estudos b
         where (v_categoria in ('tudo', 'biblioteca', 'conteudos'))
           and to_tsvector('simple', public.busca_normalizar_estudos(
             coalesce(b.tema, '') || ' ' || coalesce(b.area, '') || ' ' ||
             coalesce(b.sobre, ''))) @@ v_query
         union all
         select null::text, 'audiobook:' || a.slug, a.titulo,
           (to_tsvector('simple', public.busca_normalizar_estudos(
              coalesce(a.titulo, ''))) @@ v_query)
         from public.audiobooks_catalogo a
         where (v_categoria in ('tudo', 'biblioteca', 'conteudos'))
           and to_tsvector('simple', public.busca_normalizar_estudos(
             coalesce(a.titulo, '') || ' ' || coalesce(a.autor, '')))
             @@ v_query
       ) u
     ) s
     order by 5 desc, s.titulo asc, s.chave_num asc nulls last,
       s.chave_txt asc nulls last
     limit v_limite offset v_deslocamento)

    union all

    -- Blog
    (select 'blog', s.id::text, null::text, s.titulo,
       (case when s.casa then 4 else 0 end)::double precision,
       s.total, null::bigint, s.casa, false
     from (
       select p.id, p.titulo,
         (to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(p.titulo, ''))) @@ v_query) as casa,
         count(*) over () as total
       from public.blog_edicao_posts p
       where (v_categoria in ('tudo', 'blog', 'conteudos'))
         and p.publicado
         and to_tsvector('simple', public.busca_normalizar_estudos(
           coalesce(p.titulo, '') || ' ' || coalesce(p.categoria, '') || ' ' ||
           coalesce(p.resumo, ''))) @@ v_query
     ) s
     order by 5 desc, s.titulo asc, s.id asc
     limit v_limite offset v_deslocamento)

    union all

    -- Mapas em dois niveis pelo indice de titulo: quem cita no
    -- titulo entra primeiro sem normalizar 9604 linhas em codigo
    -- penal. O segundo nivel so roda se o primeiro nao enche a
    -- pagina. Total vem da contagem pelo indice principal.
    (select 'mapas', s.id::text, null::text, s.titulo, s.relevancia,
       s.total, null::bigint, s.casa, false
     from (
       (select m.id,
          coalesce(nullif(m.titulo, ''), m.item_label) as titulo,
          4.0::double precision as relevancia, true as casa,
          (select count(*) from public.mapas_conteudo mt
            where (v_categoria in ('tudo', 'mapas', 'conteudos'))
              and mt.ativo
              and to_tsvector('simple', public.busca_normalizar_estudos(
                coalesce(mt.titulo, '') || ' ' || coalesce(mt.item_label, '') || ' ' ||
                coalesce(mt.categoria, ''))) @@ v_query) as total
        from public.mapas_conteudo m
        where (v_categoria in ('tudo', 'mapas', 'conteudos'))
          and m.ativo
          and to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(m.titulo, '') || ' ' || coalesce(m.item_label, '') || ' ' ||
            coalesce(m.categoria, ''))) @@ v_query
          and to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(m.titulo, '') || ' ' || coalesce(m.item_label, '')))
            @@ v_query
        order by titulo asc, m.id asc
        limit v_pagina)
       union all
       (select m.id,
          coalesce(nullif(m.titulo, ''), m.item_label) as titulo,
          0.0::double precision as relevancia, false as casa,
          (select count(*) from public.mapas_conteudo mt
            where (v_categoria in ('tudo', 'mapas', 'conteudos'))
              and mt.ativo
              and to_tsvector('simple', public.busca_normalizar_estudos(
                coalesce(mt.titulo, '') || ' ' || coalesce(mt.item_label, '') || ' ' ||
                coalesce(mt.categoria, ''))) @@ v_query) as total
        from public.mapas_conteudo m
        where (v_categoria in ('tudo', 'mapas', 'conteudos'))
          and m.ativo
          and (select count(*) from public.mapas_conteudo mc
                where mc.ativo
                  and to_tsvector('simple', public.busca_normalizar_estudos(
                    coalesce(mc.titulo, '') || ' ' || coalesce(mc.item_label, '') || ' ' ||
                    coalesce(mc.categoria, ''))) @@ v_query
                  and to_tsvector('simple', public.busca_normalizar_estudos(
                    coalesce(mc.titulo, '') || ' ' || coalesce(mc.item_label, '')))
                    @@ v_query) < v_pagina
          and to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(m.titulo, '') || ' ' || coalesce(m.item_label, '') || ' ' ||
            coalesce(m.categoria, ''))) @@ v_query
          and not (to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(m.titulo, '') || ' ' || coalesce(m.item_label, '')))
            @@ v_query)
        order by titulo asc, m.id asc
        limit v_pagina)
     ) s
     order by s.relevancia desc, s.titulo asc, s.id asc
     limit v_limite offset v_deslocamento)

    union all

    -- Videoaulas
    (select 'videoaulas', null::text, s.video_id, s.titulo,
       (case when s.casa then 5 else 0 end)::double precision,
       s.total, null::bigint, s.casa, false
     from (
       select v.video_id, v.titulo,
         (to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(v.titulo, ''))) @@ v_query) as casa,
         count(*) over () as total
       from public.videoaula_conteudo v
       where (v_categoria in ('tudo', 'videoaulas', 'conteudos'))
         and to_tsvector('simple', public.busca_normalizar_estudos(
           coalesce(v.titulo, '') || ' ' || coalesce(v.canal, '') || ' ' ||
           coalesce(v.artigo_numero, '') || ' ' || coalesce(v.resumo_md, '')))
           @@ v_query
     ) s
     order by 5 desc, s.titulo asc, s.video_id asc
     limit v_limite offset v_deslocamento)

    union all

    -- Filmes
    (select 'filmes', s.id::text, null::text, s.titulo,
       (case when s.casa then 4 else 0 end)::double precision,
       s.total, null::bigint, s.casa, false
     from (
       select f.id, f.titulo,
         (to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(f.titulo, '') || ' ' || coalesce(f.titulo_original, '')))
          @@ v_query) as casa,
         count(*) over () as total
       from public.tematica_juridica_obras f
       where (v_categoria in ('tudo', 'filmes', 'conteudos'))
         and coalesce(f.ativo, true)
         and to_tsvector('simple', public.busca_normalizar_estudos(
           coalesce(f.titulo, '') || ' ' || coalesce(f.titulo_original, '') || ' ' ||
           coalesce(f.categoria, '') || ' ' ||
           coalesce(f.categorias_juridicas::text, '') || ' ' ||
           coalesce(f.temas_estudo::text, '') || ' ' ||
           coalesce(f.sinopse, ''))) @@ v_query
     ) s
     order by 5 desc, s.titulo asc, s.id asc
     limit v_limite offset v_deslocamento)

    union all

    -- Questoes agrupadas pela materia, grupo estreito antes do
    -- slug e do motivo, que so nascem na pagina.
    (select 'questoes', null::text,
       s.disciplina || chr(31) || s.tema_central, s.tema_central,
       ((case when s.casa then 5 else 0 end)
        + ln(s.qtd + 1) / 20.0)::double precision,
       s.total, s.qtd, s.casa, false
     from (
       select g.disciplina, g.tema_central, g.qtd, g.total,
         (to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(g.tema_central, ''))) @@ v_query) as casa
       from (
         select q.disciplina, q.tema_central, count(*) as qtd,
           count(*) over () as total
         from public.questoes q
         where (v_categoria in ('tudo', 'questoes', 'conteudos'))
           and coalesce(q.ativo, true)
           and to_tsvector('simple', public.busca_normalizar_estudos(
             coalesce(q.tema_central, '') || ' ' || coalesce(q.assunto, '')))
             @@ v_query
         group by q.disciplina, q.tema_central
       ) g
     ) s
     order by 5 desc, s.tema_central asc, s.disciplina asc
     limit v_limite offset v_deslocamento)

    union all

    -- Flashcards agrupados
    (select 'flashcards', null::text,
       s.area || chr(31) || s.tema, s.tema,
       ((case when s.casa then 5 else 0 end)
        + ln(s.qtd + 1) / 20.0)::double precision,
       s.total, s.qtd, s.casa, false
     from (
       select g.area, g.tema, g.qtd, g.total,
         (to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(g.tema, ''))) @@ v_query) as casa
       from (
         select c.area, c.tema, count(*) as qtd,
           count(*) over () as total
         from public.flashcards_cards c
         where (v_categoria in ('tudo', 'flashcards', 'conteudos'))
           and to_tsvector('simple', public.busca_normalizar_estudos(
             coalesce(c.tema, '') || ' ' || coalesce(c.subtema, '')))
             @@ v_query
         group by c.area, c.tema
       ) g
     ) s
     order by 5 desc, s.tema asc, s.area asc
     limit v_limite offset v_deslocamento)

    union all

    -- Resumos agrupados
    (select 'resumos', null::text,
       s.area || chr(31) || s.tema, s.tema,
       (case when s.casa then 5 else 0 end)::double precision,
       s.total, s.qtd, s.casa, false
     from (
       select g.area, g.tema, g.qtd, g.total,
         (to_tsvector('simple', public.busca_normalizar_estudos(
            coalesce(g.tema, ''))) @@ v_query) as casa
       from (
         select r.area, r.tema, count(*) as qtd,
           count(*) over () as total
         from public.resumos_juridicos r
         where (v_categoria in ('tudo', 'resumos', 'conteudos'))
           and to_tsvector('simple', public.busca_normalizar_estudos(
             coalesce(r.tema, '') || ' ' || coalesce(r.subtema, '')))
             @@ v_query
         group by r.area, r.tema
       ) g
     ) s
     order by 5 desc, s.tema asc, s.area asc
     limit v_limite offset v_deslocamento)
  )
  select
    p.categoria,
    case p.categoria
      when 'leis' then 'lei/' || lei.slug
      when 'artigos' then 'artigo/' || lei_art.slug || '/' ||
        public.busca_slug_estudos(art.numero)
      when 'licoes' then 'licao/' || public.busca_slug_estudos(lic.chave)
      when 'sumulas' then 'sumula/' || public.busca_slug_estudos(
        coalesce(sm.tribunal, '') || '-' || coalesce(sm.numero::text, ''))
      when 'dicionario' then 'termo/' || public.busca_slug_estudos(dic.palavra)
      when 'biblioteca' then case when p.chave_num is not null
        then 'livro/' || liv.id::text
        else 'audiobook/' || aud.slug end
      when 'blog' then 'blog/' || blg.id::text
      when 'mapas' then 'mapa/' || coalesce(map.lei_slug, 'geral') || '/' ||
        public.busca_slug_estudos(coalesce(map.artigo_numero, map.id::text))
      when 'videoaulas' then 'videoaula/' || vid.video_id
      when 'filmes' then 'filme/' || fil.id::text
      when 'questoes' then 'tema-questoes/' ||
        public.busca_slug_estudos(split_part(p.chave_txt, chr(31), 1)) || '/' ||
        public.busca_slug_estudos(p.titulo)
      when 'flashcards' then 'tema-flashcards/' ||
        public.busca_slug_estudos(split_part(p.chave_txt, chr(31), 1)) || '/' ||
        public.busca_slug_estudos(p.titulo)
      when 'resumos' then 'tema-resumos/' ||
        public.busca_slug_estudos(split_part(p.chave_txt, chr(31), 1)) || '/' ||
        public.busca_slug_estudos(p.titulo)
    end,
    case p.categoria
      when 'leis' then 'Lei'
      when 'artigos' then 'Artigo'
      when 'licoes' then 'Lição'
      when 'sumulas' then 'Súmula'
      when 'dicionario' then 'Termo'
      when 'biblioteca' then case when p.chave_num is not null
        then 'Livro' else 'Audiobook' end
      when 'blog' then 'Blog'
      when 'mapas' then 'Mapa mental'
      when 'videoaulas' then 'Videoaula'
      when 'filmes' then 'Filme'
      when 'questoes' then 'Tema de Questões'
      when 'flashcards' then 'Tema de Flashcards'
      when 'resumos' then 'Tema de Resumos'
    end,
    p.titulo,
    case p.categoria
      when 'leis' then trim(both ' · ' from
        coalesce(lei.nome_curto, '') || ' · ' || coalesce(lei.categoria, ''))
      when 'artigos' then coalesce(lei_art.nome_curto, lei_art.nome)
      when 'licoes' then trim(both ' · ' from
        coalesce(lic.trilha_nome, '') || ' · ' || coalesce(lic.subtitulo, ''))
      when 'sumulas' then trim(both ' · ' from
        coalesce(sm.tribunal, '') || ' · ' || coalesce(sm.ramo, ''))
      when 'dicionario' then 'Dicionário Jurídico'
      when 'biblioteca' then case when p.chave_num is not null
        then trim(both ' · ' from coalesce(liv.area, '') || ' · Biblioteca')
        else trim(both ' · ' from coalesce(aud.autor, '') || ' · Biblioteca') end
      when 'blog' then coalesce(blg.categoria, 'Blog')
      when 'mapas' then trim(both ' · ' from
        coalesce(map.categoria, '') || ' · ' || coalesce(map.item_label, ''))
      when 'videoaulas' then trim(both ' · ' from
        coalesce(vid.canal, '') || ' · Videoaulas')
      when 'filmes' then trim(both ' · ' from
        coalesce(fil.categoria, '') || ' · Filmes Jurídicos')
      when 'questoes' then trim(both ' · ' from
        split_part(p.chave_txt, chr(31), 1) || ' · ' ||
        p.qtd::text || ' questões')
      when 'flashcards' then trim(both ' · ' from
        split_part(p.chave_txt, chr(31), 1) || ' · ' ||
        p.qtd::text || ' cards')
      when 'resumos' then trim(both ' · ' from
        split_part(p.chave_txt, chr(31), 1) || ' · Resumos')
    end,
    case p.categoria
      when 'leis' then '/lei/' || lei.slug
      when 'artigos' then '/lei/' || lei_art.slug || '/art-' || art.numero
      when 'licoes' then '/estudos/licoes'
      when 'sumulas' then '/sumulas-audio'
      when 'dicionario' then '/dicionario/' ||
        public.busca_slug_estudos(dic.palavra)
      when 'biblioteca' then case when p.chave_num is not null
        then '/biblioteca?livro=' || liv.id::text else '/biblioteca' end
      when 'blog' then '/blog'
      when 'mapas' then '/mapas-mentais'
      when 'videoaulas' then '/videoaulas'
      when 'filmes' then '/filmes-juridicos?id=' || fil.id::text
      when 'questoes' then '/estudos/questoes'
      when 'flashcards' then '/estudos/flashcards'
      when 'resumos' then '/resumos-juridicos'
    end,
    case
      when coalesce(fonte.texto, '') <> '' then
        ts_headline('simple', fonte.texto, v_query_trecho,
          'StartSel=<<,StopSel=>>,MaxWords=28,MinWords=12,MaxFragments=1')
      when p.categoria = 'licoes' then left(coalesce(lic.subtitulo, ''), 240)
      when p.categoria = 'blog' then left(coalesce(blg.resumo, ''), 200)
      else ''
    end,
    case p.categoria
      when 'leis' then case
        when p.exato then 'Nome exato da lei'
        when p.casa then 'Cita no nome da lei'
        when to_tsvector('simple', public.busca_normalizar_estudos(
               coalesce(lei.ementa, ''))) @@ v_query
          then 'Cita na ementa da lei'
        else 'Cita na categoria da lei' end
      when 'artigos' then case
        when p.exato then 'Numero exato do artigo'
        when p.casa then 'Cita no titulo do artigo'
        else 'Cita no texto do artigo' end
      when 'licoes' then case when p.casa
        then 'Cita no titulo da licao' else 'Cita no tema da licao' end
      when 'sumulas' then case when p.casa
        then 'Cita no tema da sumula' else 'Cita no enunciado da sumula' end
      when 'dicionario' then case
        when p.exato then 'Termo exato do dicionario'
        when p.casa then 'Cita no termo do dicionario'
        else 'Cita no significado do termo' end
      when 'biblioteca' then case when p.chave_num is null
        then 'Cita no titulo do audiobook'
        when p.casa then 'Cita no titulo do livro'
        else 'Cita na descricao do livro' end
      when 'blog' then case when p.casa
        then 'Cita no titulo do artigo do blog' else 'Cita no resumo do blog' end
      when 'mapas' then 'Cita no titulo do mapa mental'
      when 'videoaulas' then case when p.casa
        then 'Cita no titulo da videoaula' else 'Cita no resumo da videoaula' end
      when 'filmes' then case when p.casa
        then 'Cita no titulo do filme' else 'Cita no tema do filme' end
      when 'questoes' then case when p.casa
        then 'Cita na materia das questoes' else 'Cita no assunto' end
      when 'flashcards' then case when p.casa
        then 'Cita na materia dos flashcards' else 'Cita no assunto' end
      when 'resumos' then case when p.casa
        then 'Cita na materia dos resumos' else 'Cita no assunto' end
    end,
    case p.categoria
      when 'leis' then lei.slug
      when 'artigos' then lei_art.slug
      when 'licoes' then lic.lei_slug
      when 'mapas' then map.lei_slug
      else null
    end,
    case p.categoria
      when 'artigos' then art.numero
      when 'licoes' then lic.artigo_numero
      when 'mapas' then map.artigo_numero
      when 'videoaulas' then vid.artigo_numero
      else null
    end,
    p.total,
    p.relevancia
  from pagina p
  left join public.vade_mecum_leis lei
    on p.categoria = 'leis' and lei.id = case when p.categoria='leis' then p.chave_num::uuid end
  left join public.vade_mecum_artigos art
    on p.categoria = 'artigos' and art.id = case when p.categoria='artigos' then p.chave_num::uuid end
  left join public.vade_mecum_leis lei_art
    on p.categoria = 'artigos' and lei_art.id = art.lei_id
  left join public.licoes_catalogo lic
    on p.categoria = 'licoes' and lic.chave = p.chave_txt
  left join public.sumulas sm
    on p.categoria = 'sumulas' and sm.id = case when p.categoria='sumulas' then p.chave_num::uuid end
  left join public.dicionario_juridico dic
    on p.categoria = 'dicionario' and dic.id = case when p.categoria='dicionario' then p.chave_num::bigint end
  left join public.biblioteca_estudos liv
    on p.categoria = 'biblioteca' and liv.id = p.chave_num
  left join public.audiobooks_catalogo aud
    on p.categoria = 'biblioteca' and p.chave_num is null
   and aud.slug = substring(p.chave_txt from 11)
  left join public.blog_edicao_posts blg
    on p.categoria = 'blog' and blg.id = p.chave_num
  left join public.mapas_conteudo map
    on p.categoria = 'mapas' and map.id = case when p.categoria='mapas' then p.chave_num::uuid end
  left join public.videoaula_conteudo vid
    on p.categoria = 'videoaulas' and vid.video_id = p.chave_txt
  left join public.tematica_juridica_obras fil
    on p.categoria = 'filmes' and fil.id = case when p.categoria='filmes' then p.chave_num::uuid end
  left join lateral (
    select case p.categoria
      when 'leis' then coalesce(lei.ementa, '')
      when 'artigos' then coalesce(art.texto, '')
      when 'sumulas' then coalesce(sm.enunciado, '')
      when 'dicionario' then coalesce(dic.significado, '')
      when 'biblioteca' then case when p.chave_num is not null
        then coalesce(liv.sobre, '') else '' end
      when 'blog' then coalesce(blg.resumo, '')
      when 'videoaulas' then regexp_replace(
        coalesce(vid.resumo_md, ''), '[#*_>`]+', ' ', 'g')
      when 'filmes' then coalesce(fil.sinopse, '')
      else ''
    end as texto
  ) fonte on true
  order by
    case p.categoria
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
    p.relevancia desc,
    p.titulo asc,
    p.chave_num asc nulls last,
    p.chave_txt asc nulls last;
end;
$function$;
