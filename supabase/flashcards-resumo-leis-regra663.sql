-- Regra 663, 2026-12-29: contagem de flashcards por lei e por area
-- contando o banco de verdade, nunca total velho nem length de
-- linhas cortadas em 1000 pelo PostgREST.
-- Causa do print: CP 1000 era o corte do servidor rotulado como
-- total do CP, CC CPC CPP CLT nasciam zero fixo no Flutter.
-- Banco conferido antes: flashcards_cards 411079, lei_seca
-- 348019 em 168 slugs com adct 540, sumula 18702, materia antiga
-- 42485, conceitual 1873. Catalogo vade_mecum_leis 178 leis, 167
-- com flashcards lei_seca, 11 zeradas, adct fora do catalogo e
-- linkado na contagem e na escolha Constituicao do aplicativo.
-- Funcoes com progresso sao security definer com search_path
-- vazio e filtro auth.uid(), porque anon nao tem select em
-- flashcards_progresso e a RPC antiga quebrava para anon.
-- So agregado sai da funcao, progresso so da propria conta.

begin;

create or replace function public.flashcards_resumo_leis()
returns table (
  lei_slug text,
  tipo text,
  total_cards bigint,
  revisados bigint,
  compreendidos bigint,
  a_revisar bigint
)
language sql
stable
security definer
set search_path to ''
as $function$
  select
    c.lei_slug,
    c.tipo,
    count(*)::bigint,
    count(distinct p.card_id)::bigint,
    count(distinct p.card_id) filter (where p.status = 'compreendido')::bigint,
    count(distinct p.card_id) filter (where p.status = 'revisar')::bigint
  from public.flashcards_cards c
  left join public.flashcards_progresso p
    on p.card_id = c.id
   and p.user_id = (select auth.uid())
  where c.lei_slug is not null
    and c.lei_slug <> ''
    and c.tipo in ('lei_seca', 'sumula')
  group by c.lei_slug, c.tipo
  order by c.tipo, c.lei_slug;
$function$;

revoke all on function public.flashcards_resumo_leis() from public;
grant execute on function public.flashcards_resumo_leis()
  to anon, authenticated, service_role;

create or replace function public.flashcards_temas_lei(_lei_slug text)
returns table (tema text, total_cards bigint)
language sql
stable
set search_path to ''
as $function$
  select tema, count(*)::bigint
  from public.flashcards_cards
  where lei_slug = _lei_slug
    and tipo in ('lei_seca', 'sumula')
    and coalesce(tema, '') <> ''
  group by tema
  order by min(created_at), tema;
$function$;

revoke all on function public.flashcards_temas_lei(text) from public;
grant execute on function public.flashcards_temas_lei(text)
  to anon, authenticated, service_role;

-- Resumo de areas contando cards reais por area. Recorte: todos
-- os flashcards_cards, soma igual ao total do banco. Antes lia
-- flashcards_areas.total_cards velho e somava 42535.
create or replace function public.flashcards_resumo_areas()
returns table (
  area text,
  total_cards bigint,
  compreendidos bigint,
  a_revisar bigint,
  revisados bigint,
  estudados bigint
)
language sql
stable
security definer
set search_path to ''
as $function$
  with totais as (
    select area, count(*)::bigint as total
    from public.flashcards_cards
    where coalesce(area, '') <> ''
    group by area
  ), meu as (
    select
      area,
      count(distinct card_id)::bigint as revisados,
      count(distinct card_id) filter (where status = 'compreendido')::bigint
        as compreendidos,
      count(distinct card_id) filter (where status = 'revisar')::bigint
        as a_revisar
    from public.flashcards_progresso
    where user_id = (select auth.uid())
    group by area
  )
  select
    t.area,
    t.total,
    coalesce(m.compreendidos, 0),
    coalesce(m.a_revisar, 0),
    coalesce(m.revisados, 0),
    coalesce(m.revisados, 0)
  from totais t
  left join public.flashcards_areas a on a.area = t.area
  left join meu m on m.area = t.area
  order by a.ordem nulls last, t.total desc, t.area;
$function$;

revoke all on function public.flashcards_resumo_areas() from public;
grant execute on function public.flashcards_resumo_areas()
  to anon, authenticated, service_role;

-- Tabela de areas coerente para a reserva direta do aplicativo.
-- So as areas ja cadastradas, nenhuma area nova inventada aqui.
update public.flashcards_areas a
set total_cards = t.total,
    updated_at = now()
from (
  select area, count(*)::bigint as total
  from public.flashcards_cards
  group by area
) t
where t.area = a.area
  and a.total_cards is distinct from t.total;

-- Pilulas: total por area real do catalogo, sem mapa fixo velho.
create or replace function public.pilulas_resumo_areas()
returns table (area_id text, total_pilulas bigint)
language sql
stable
set search_path to ''
as $function$
  select area_id, count(*)::bigint
  from public.pilulas_catalogo
  where coalesce(area_id, '') <> ''
  group by area_id
  order by area_id;
$function$;

revoke all on function public.pilulas_resumo_areas() from public;
grant execute on function public.pilulas_resumo_areas()
  to anon, authenticated, service_role;

commit;
