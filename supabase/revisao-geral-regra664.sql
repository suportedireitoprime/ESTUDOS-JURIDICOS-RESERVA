-- Regra 664, 2026-12-29: revisao geral, correcoes de backend.
-- Banco estudos-db na VPS, nunca Vacatio.
-- Backup antes: supabase-estudos/backups-regra664-20261229-205316
-- na VPS, dump de resumos_lei_seca_metodos, vade_mecum_leis,
-- flashcards_areas e aulas_artigo, mais narracao_url de
-- vade_mecum_artigos em TSV.
-- Achados provados antes:
-- 1. Lei Seca audio contava mapa fixo 3 por lei no aplicativo.
--    Banco: 21983 linhas numeradas, 20654 numeradas com
--    audio_url, 11170 com narracao_url, 22 audio_url em linha
--    de titulo fora da conta numerada.
-- 2. Sumulas 2030, todas com audio, quantidades fixas duplicadas
--    no aplicativo.
-- 3. Pilulas 20451 em 167 leis e 43 areas, cada lei numa area
--    so, lei fora do mapa local de 12 abria em breve.
-- 4. flashcards_areas 22 areas somando 279836, cards reais
--    411079 em 72 areas. As 22 existentes conferem com os
--    cards, faltam 50 areas na tabela.
-- 5. Resumos 165392 linhas, 8 metodos de 20674 cada, 595
--    artigos com chave partida, 521 do CC e 74 do CPC, so o
--    feynman com ponto de milhar, 1.000 contra 1000 nos outros
--    7 metodos. Ponto em 5043 linhas no total, incluindo CC
--    com os 8 metodos pontuados e 1 do estatuto da pessoa com
--    deficiencia. Duplicados de chave lei, numero e metodo:
--    288 grupos e 392 linhas extras, vindos de 49 artigo_id a
--    mais compartilhando a mesma chave, porque o Vade tem
--    numero repetido real na mesma lei. Duplicado exato por
--    conteudo, hash e titulo: 0. Nada apagado, conteudo
--    diferente nao se apaga sem decisao.
-- 6. vade_mecum_leis.total_artigos divergia das linhas
--    numeradas reais em 5 leis e de todas as linhas, titulo
--    incluido, em 133 leis. Numerada e numero comecando por
--    digito, titulo de secao e capitulo nao conta artigo.
-- 7. narracao_url com espaco literal em 4414 linhas, 20 URLs
--    duplicadas somando 33 linhas extras, decisao pendente,
--    nao resolvido aqui.
-- 8. aulas_artigo 9 linhas com slug codigo-penal, artigos 2 a
--    10, sem o artigo 1. A tela consulta cp e codigo-penal,
--    cp primeiro, entao renomear para cp nao quebra.
-- RPCs novas so com agregado, security invoker, search_path
-- vazio, grants so execute para anon, authenticated e
-- service_role, public revogado. A de flashcards v2 le
-- progresso da propria conta, security definer com
-- search_path vazio e filtro auth.uid(), igual a regra 663.

begin;

-- 1. Audioaulas e narracoes por lei, catalogo inteiro, lei sem
-- artigo numerado aparece zerada, nunca some do mapa.
create or replace function public.audioaulas_resumo_leis()
returns table (
  lei_slug text,
  total_artigos bigint,
  com_audioaula bigint,
  com_narracao bigint
)
language sql
stable
set search_path to ''
as $function$
  select
    l.slug,
    count(a.id) filter (where a.numero ~ '^[0-9]')::bigint,
    count(a.id) filter (
      where a.numero ~ '^[0-9]'
        and coalesce(a.audio_url, '') <> ''
    )::bigint,
    count(a.id) filter (
      where a.numero ~ '^[0-9]'
        and coalesce(a.narracao_url, '') <> ''
    )::bigint
  from public.vade_mecum_leis l
  left join public.vade_mecum_artigos a on a.lei_id = l.id
  group by l.slug
  order by l.slug;
$function$;

revoke all on function public.audioaulas_resumo_leis() from public;
grant execute on function public.audioaulas_resumo_leis()
  to anon, authenticated, service_role;

-- 2. Sumulas por tribunal e tipo.
create or replace function public.sumulas_resumo_tribunais()
returns table (
  tribunal text,
  tipo text,
  total bigint,
  com_audio bigint
)
language sql
stable
set search_path to ''
as $function$
  select
    tribunal,
    coalesce(tipo, ''),
    count(*)::bigint,
    count(*) filter (where coalesce(audio_url, '') <> '')::bigint
  from public.sumulas
  group by tribunal, coalesce(tipo, '')
  order by tribunal, coalesce(tipo, '');
$function$;

revoke all on function public.sumulas_resumo_tribunais() from public;
grant execute on function public.sumulas_resumo_tribunais()
  to anon, authenticated, service_role;

-- 3. Pilulas por lei e area, ligacao lei-area vinda do banco,
-- sem mapa local. lei_id e o id da lei no catalogo de pilulas.
create or replace function public.pilulas_lei_area_resumo()
returns table (
  lei_id text,
  area_id text,
  total_pilulas bigint,
  com_audio bigint
)
language sql
stable
set search_path to ''
as $function$
  select
    lei_id,
    area_id,
    count(*)::bigint,
    count(*) filter (where coalesce(audio_url, '') <> '')::bigint
  from public.pilulas_catalogo
  where coalesce(lei_id, '') <> ''
    and coalesce(area_id, '') <> ''
  group by lei_id, area_id
  order by lei_id, area_id;
$function$;

revoke all on function public.pilulas_lei_area_resumo() from public;
grant execute on function public.pilulas_lei_area_resumo()
  to anon, authenticated, service_role;

-- 4. Flashcards: tabela de areas completa com as 72 areas
-- reais somando 411079 e RPC v2 com a mesma assinatura da
-- flashcards_resumo_areas da regra 663. Mais seguro que so a
-- RPC, porque a reserva direta do aplicativo le a tabela.
-- Ordem 0 igual as 22 existentes, slug sem acento.
insert into public.flashcards_areas (area, slug, ordem, total_cards)
select
  t.area,
  trim(both '-' from regexp_replace(
    lower(public.unaccent(t.area)), '[^a-z0-9]+', '-', 'g')),
  0,
  t.total::integer
from (
  select area, count(*) as total
  from public.flashcards_cards
  where coalesce(area, '') <> ''
  group by area
) t
where not exists (
  select 1 from public.flashcards_areas a where a.area = t.area
);

update public.flashcards_areas a
set total_cards = t.total::integer,
    updated_at = now()
from (
  select area, count(*) as total
  from public.flashcards_cards
  group by area
) t
where t.area = a.area
  and a.total_cards is distinct from t.total::integer;

create or replace function public.flashcards_resumo_areas_v2()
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

revoke all on function public.flashcards_resumo_areas_v2() from public;
grant execute on function public.flashcards_resumo_areas_v2()
  to anon, authenticated, service_role;

-- 5. Resumos: chave canonica sem ponto de milhar, 1.000 vira
-- 1000, unindo o feynman aos outros 7 metodos sem perder
-- conteudo, so o numero_canonico muda.
update public.resumos_lei_seca_metodos
set numero_canonico = replace(numero_canonico, '.', ''),
    updated_at = now()
where numero_canonico ~ '^[0-9]+\.[0-9]+';

-- 6. total_artigos recalculado das linhas numeradas reais.
update public.vade_mecum_leis l
set total_artigos = t.total::integer,
    updated_at = now()
from (
  select l2.id, count(a.id) filter (where a.numero ~ '^[0-9]') as total
  from public.vade_mecum_leis l2
  left join public.vade_mecum_artigos a on a.lei_id = l2.id
  group by l2.id
) t
where t.id = l.id
  and l.total_artigos is distinct from t.total::integer;

-- 7. Espaco literal na narracao_url vira %20.
update public.vade_mecum_artigos
set narracao_url = replace(narracao_url, ' ', '%20'),
    updated_at = now()
where narracao_url like '% %';

-- 8. aulas_artigo no slug do banco, cp. A tela ja consulta cp
-- primeiro e codigo-penal como variante, nao quebra.
update public.aulas_artigo
set lei_slug = 'cp',
    updated_at = now()
where lei_slug = 'codigo-penal';

-- Provas dentro da transacao, qualquer falha volta tudo.
do $$
declare
  n bigint;
begin
  select count(*) into n from public.resumos_lei_seca_metodos
   where numero_canonico like '%.%';
  if n <> 0 then raise exception 'resumos com ponto restando: %', n; end if;

  select count(*) into n from (
    select 1 from public.resumos_lei_seca_metodos
    group by lei_slug, numero_canonico
    having count(distinct metodo) <> 8
  ) s;
  if n <> 0 then raise exception 'artigos sem 8 metodos: %', n; end if;

  select count(*) into n from public.vade_mecum_leis l
   where l.total_artigos is distinct from (
     select count(*) from public.vade_mecum_artigos a
      where a.lei_id = l.id and a.numero ~ '^[0-9]');
  if n <> 0 then raise exception 'leis divergentes: %', n; end if;

  select count(*) into n from public.vade_mecum_artigos
   where narracao_url like '% %';
  if n <> 0 then raise exception 'narracao com espaco: %', n; end if;

  select count(*) into n from public.aulas_artigo
   where lei_slug = 'codigo-penal';
  if n <> 0 then raise exception 'aulas codigo-penal restando: %', n; end if;

  select count(*) into n from public.flashcards_areas;
  if n <> 72 then raise exception 'flashcards_areas: %', n; end if;

  if (select sum(total_cards) from public.flashcards_areas)
     <> (select count(*) from public.flashcards_cards) then
    raise exception 'flashcards_areas soma diverge dos cards';
  end if;
end $$;

commit;
