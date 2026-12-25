-- Capitulos da trilha de Licoes, regra 576, ordem de Wesley
-- em 2026-12-23 pelo print do Codigo Civil vazio demorando:
-- a trilha grande mostra primeiro os capitulos reais com
-- faixa de artigos, contagem e progresso, sem baixar as
-- 2.083 licoes do CC na abertura. Tocar no capitulo busca
-- so os artigos dele, paginado. Security invoker: RLS do
-- catalogo e do progresso do dono continuam valendo.
create or replace function public.licoes_capitulos_resumo(p_trilha_slug text)
returns table (
  capitulo_chave text,
  capitulo text,
  capitulo_ordem integer,
  total bigint,
  artigo_inicio text,
  artigo_fim text,
  etapas_feitas bigint,
  concluidas bigint,
  favoritos bigint,
  continuar_chave text,
  continuar_titulo text,
  continuar_artigo text,
  ultimo_acesso timestamptz
)
language sql stable security invoker set search_path = public
as $$
  with base as (
    select
      c.*,
      nullif(substring(coalesce(c.artigo_numero, '') from '^[0-9]+'), '')::integer as numero,
      case
        when c.capitulo_ordem is not null then 'ord:' || c.capitulo_ordem::text
        else 'bloco:' || (((coalesce(nullif(substring(coalesce(c.artigo_numero, '') from '^[0-9]+'), '')::integer, c.ordem) - 1) / 10) * 10 + 1)::text
      end as chave_grupo
    from public.licoes_catalogo c
    where c.trilha_slug = p_trilha_slug
  ),
  grupos as (
    select
      chave_grupo,
      min(capitulo_ordem) as ordem_grupo,
      min(capitulo) as nome_capitulo,
      count(*) as total,
      (array_agg(artigo_numero order by numero nulls last, ordem, chave))[1] as artigo_inicio,
      (array_agg(artigo_numero order by numero desc nulls last, ordem desc, chave desc))[1] as artigo_fim,
      min(numero) as numero_inicio,
      max(numero) as numero_fim
    from base
    group by chave_grupo
  )
  select
    g.chave_grupo,
    coalesce(
      nullif(g.nome_capitulo, ''),
      case
        when g.numero_inicio is not null and g.numero_fim is not null
          then 'Artigos ' || g.numero_inicio::text || ' a ' || g.numero_fim::text
        else 'Artigos da trilha'
      end
    ),
    g.ordem_grupo,
    g.total,
    g.artigo_inicio,
    g.artigo_fim,
    coalesce(sum(coalesce(cardinality(p.etapas_concluidas), 0)), 0)::bigint,
    count(*) filter (where p.concluida)::bigint,
    count(*) filter (where p.favorito)::bigint,
    cont.chave,
    cont.titulo,
    cont.artigo_numero,
    cont.ultimo_acesso_em
  from grupos g
  join base b on b.chave_grupo = g.chave_grupo
  left join public.licoes_progresso_conta p
    on p.chave = b.chave and p.user_id = auth.uid()
  left join lateral (
    select b2.chave, b2.titulo, b2.artigo_numero, p2.ultimo_acesso_em
    from base b2
    join public.licoes_progresso_conta p2
      on p2.chave = b2.chave and p2.user_id = auth.uid()
    where b2.chave_grupo = g.chave_grupo
      and coalesce(p2.concluida, false) = false
      and coalesce(p2.aberturas, 0) > 0
    order by p2.ultimo_acesso_em desc nulls last
    limit 1
  ) cont on true
  group by g.chave_grupo, g.nome_capitulo, g.numero_inicio, g.numero_fim,
           g.ordem_grupo, g.total, g.artigo_inicio, g.artigo_fim,
           cont.chave, cont.titulo, cont.artigo_numero, cont.ultimo_acesso_em
  order by g.ordem_grupo nulls last, g.numero_inicio nulls last, g.chave_grupo;
$$;
revoke all on function public.licoes_capitulos_resumo(text) from public, anon;
grant execute on function public.licoes_capitulos_resumo(text) to authenticated;

create or replace function public.licoes_itens_capitulo(
  p_trilha_slug text,
  p_capitulo_chave text,
  p_limite integer default 200,
  p_deslocamento integer default 0
)
returns table (
  chave text, tipo text, trilha_slug text, trilha_nome text,
  lei_slug text, artigo_numero text, titulo text, subtitulo text,
  ordem integer, status text, etapas jsonb,
  capitulo text, capitulo_ordem integer
)
language sql stable security invoker set search_path = public
as $$
  with base as (
    select
      c.*,
      nullif(substring(coalesce(c.artigo_numero, '') from '^[0-9]+'), '')::integer as numero,
      case
        when c.capitulo_ordem is not null then 'ord:' || c.capitulo_ordem::text
        else 'bloco:' || (((coalesce(nullif(substring(coalesce(c.artigo_numero, '') from '^[0-9]+'), '')::integer, c.ordem) - 1) / 10) * 10 + 1)::text
      end as chave_grupo
    from public.licoes_catalogo c
    where c.trilha_slug = p_trilha_slug
  )
  select chave, tipo, trilha_slug, trilha_nome, lei_slug,
         artigo_numero, titulo, subtitulo, ordem, status, etapas,
         capitulo, capitulo_ordem
  from base
  where chave_grupo = p_capitulo_chave
  order by numero nulls last, artigo_numero, ordem, chave
  limit least(greatest(coalesce(p_limite, 200), 1), 500)
  offset greatest(coalesce(p_deslocamento, 0), 0);
$$;
revoke all on function public.licoes_itens_capitulo(text, text, integer, integer) from public, anon;
grant execute on function public.licoes_itens_capitulo(text, text, integer, integer) to authenticated;

create index if not exists licoes_catalogo_trilha_capitulo_idx
  on public.licoes_catalogo (trilha_slug, capitulo_ordem, ordem);
