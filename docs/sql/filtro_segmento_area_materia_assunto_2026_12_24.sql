-- Estudos regra 593, filtro Segmento, Area, Materia e Assunto.
-- Banco estudos-db. Backup em backup_filtro_questoes_antes_regra593_2026_12_24.sql.
-- Nao tocar no banco Vacatio.
-- Hierarquia real conferida em 2026-12-24:
-- Questoes, area em disciplina, materia em tema_central, assunto em assunto.
-- Flashcards, area em area, materia em tema, assunto em subtema.
-- Segmento de flashcards, materias sem lei_slug, lei_artigo com lei_slug.

create or replace function public.questoes_filtro_counts(
  _segmentos text[] default null,
  _disciplinas text[] default null,
  _materias text[] default null,
  _assuntos text[] default null,
  _anos integer[] default null,
  _bancas text[] default null
)
returns jsonb
language sql
stable
set search_path to ''
as $function$
  with base as (
    select
      nullif(btrim(coalesce(q.disciplina, '')), '') as disciplina,
      nullif(btrim(coalesce(q.tema_central, '')), '') as materia,
      public.unaccent(lower(btrim(coalesce(q.tema_central, '')))) as materia_chave,
      nullif(btrim(coalesce(q.assunto, '')), '') as assunto,
      public.unaccent(lower(btrim(coalesce(q.assunto, '')))) as assunto_chave,
      nullif(btrim(coalesce(q.banca, '')), '') as banca,
      q.ano,
      lower(concat_ws(' ', q.cargo, q.nivel, q.orgao, q.prova)) as campo
    from public.questoes q
    where coalesce(q.ativo, true)
  ), marcadas as (
    select *,
      (_segmentos is null or exists (
        select 1 from unnest(_segmentos) s
        where (s = 'conceituais' and campo like any (array['%conceitu%', '%faculdade%', '%teoria%', '%fundamento%']))
           or (s = 'concursos' and campo like '%concurso%')
           or (s = 'policiais' and campo like any (array['%policia%', '%polícia%', '%policial%']))
           or (s = 'oab' and campo like any (array['%oab%', '%exame de ordem%', '%ordem dos advogados%']))
           or (s not in ('conceituais', 'concursos', 'policiais', 'oab')
               and campo like '%' || lower(s) || '%')
      )) as ok_segmento,
      (_disciplinas is null or disciplina = any(_disciplinas)) as ok_disciplina,
      (_materias is null or materia_chave = any(
        select public.unaccent(lower(btrim(m))) from unnest(_materias) m
      )) as ok_materia,
      (_assuntos is null or assunto_chave = any(
        select public.unaccent(lower(btrim(a))) from unnest(_assuntos) a
      )) as ok_assunto,
      (_bancas is null or banca = any(_bancas)) as ok_banca,
      (_anos is null or ano = any(_anos)) as ok_ano
    from base
  )
  select jsonb_build_object(
    'total', (
      select count(*) from marcadas
      where ok_segmento and ok_disciplina and ok_materia and ok_assunto
        and ok_banca and ok_ano
    ),
    'segmentos', jsonb_build_object(
      'conceituais', (select count(*) from marcadas
        where ok_disciplina and ok_materia and ok_assunto and ok_banca and ok_ano
          and campo like any (array['%conceitu%', '%faculdade%', '%teoria%', '%fundamento%'])),
      'concursos', (select count(*) from marcadas
        where ok_disciplina and ok_materia and ok_assunto and ok_banca and ok_ano
          and campo like '%concurso%'),
      'policiais', (select count(*) from marcadas
        where ok_disciplina and ok_materia and ok_assunto and ok_banca and ok_ano
          and campo like any (array['%policia%', '%polícia%', '%policial%'])),
      'oab', (select count(*) from marcadas
        where ok_disciplina and ok_materia and ok_assunto and ok_banca and ok_ano
          and campo like any (array['%oab%', '%exame de ordem%', '%ordem dos advogados%']))
    ),
    'disciplinas', coalesce((
      select jsonb_object_agg(disciplina, total) from (
        select disciplina, count(*) as total from marcadas
        where ok_segmento and ok_materia and ok_assunto and ok_banca and ok_ano
          and disciplina is not null
        group by disciplina
      ) d
    ), '{}'::jsonb),
    'materias', coalesce((
      select jsonb_object_agg(materia, total) from (
        select materia, total from (
          select min(materia) as materia, count(*) as total
          from marcadas
          where ok_segmento and ok_disciplina and ok_assunto and ok_banca and ok_ano
            and materia is not null and materia_chave <> ''
          group by materia_chave
        ) agrupadas
        order by total desc, materia
        limit 1000
      ) m
    ), '{}'::jsonb),
    'assuntos', coalesce((
      select jsonb_object_agg(assunto, total) from (
        select assunto, total from (
          select min(assunto) as assunto, count(*) as total
          from marcadas
          where ok_segmento and ok_disciplina and ok_materia and ok_banca and ok_ano
            and assunto is not null and assunto_chave <> ''
          group by assunto_chave
        ) agrupados
        order by total desc, assunto
        limit 1000
      ) a
    ), '{}'::jsonb),
    'bancas', coalesce((
      select jsonb_object_agg(banca, total) from (
        select banca, count(*) as total from marcadas
        where ok_segmento and ok_disciplina and ok_materia and ok_assunto and ok_ano
          and banca is not null
        group by banca
      ) b
    ), '{}'::jsonb),
    'anos', coalesce((
      select jsonb_object_agg(ano::text, total) from (
        select ano, count(*) as total from marcadas
        where ok_segmento and ok_disciplina and ok_materia and ok_assunto and ok_banca
          and ano is not null
        group by ano
      ) y
    ), '{}'::jsonb)
  );
$function$;

create or replace function public.questoes_filtrar(
  _segmentos text[] default null,
  _disciplinas text[] default null,
  _materias text[] default null,
  _assuntos text[] default null,
  _anos integer[] default null,
  _bancas text[] default null
)
returns setof public.questoes
language sql
stable
set search_path to ''
as $function$
  select q.* from public.questoes q
  where coalesce(q.ativo, true)
    and (_disciplinas is null or q.disciplina = any(_disciplinas))
    and (_materias is null or
      public.unaccent(lower(btrim(coalesce(q.tema_central, '')))) = any(
        select public.unaccent(lower(btrim(m))) from unnest(_materias) m
      ))
    and (_assuntos is null or
      public.unaccent(lower(btrim(coalesce(q.assunto, '')))) = any(
        select public.unaccent(lower(btrim(a))) from unnest(_assuntos) a
      ))
    and (_anos is null or q.ano = any(_anos))
    and (_bancas is null or q.banca = any(_bancas))
    and (_segmentos is null or exists (
      select 1 from unnest(_segmentos) s
      where (s = 'conceituais' and lower(concat_ws(' ', q.cargo, q.nivel, q.orgao, q.prova))
              like any (array['%conceitu%', '%faculdade%', '%teoria%', '%fundamento%']))
         or (s = 'concursos' and lower(concat_ws(' ', q.cargo, q.nivel, q.orgao, q.prova)) like '%concurso%')
         or (s = 'policiais' and lower(concat_ws(' ', q.cargo, q.nivel, q.orgao, q.prova))
              like any (array['%policia%', '%polícia%', '%policial%']))
         or (s = 'oab' and lower(concat_ws(' ', q.cargo, q.nivel, q.orgao, q.prova))
              like any (array['%oab%', '%exame de ordem%', '%ordem dos advogados%']))
         or (s not in ('conceituais', 'concursos', 'policiais', 'oab')
             and lower(concat_ws(' ', q.cargo, q.nivel, q.orgao, q.prova))
               like '%' || lower(s) || '%')))
  order by random()
  limit 1000;
$function$;

create or replace function public.flashcards_filtro_counts(
  _segmento text default null,
  _area text default null,
  _materia text default null
)
returns jsonb
language sql
stable
set search_path to ''
as $function$
  with base as (
    select
      case when nullif(btrim(coalesce(c.lei_slug, '')), '') is null
        then 'materias' else 'lei_artigo' end as segmento,
      nullif(btrim(coalesce(c.area, '')), '') as area,
      nullif(btrim(coalesce(c.tema, '')), '') as materia,
      nullif(btrim(coalesce(c.subtema, '')), '') as assunto
    from public.flashcards_cards c
  ), marcadas as (
    select *,
      (_segmento is null or segmento = _segmento) as ok_segmento,
      (_area is null or area = _area) as ok_area,
      (_materia is null or materia = _materia) as ok_materia
    from base
  )
  select jsonb_build_object(
    'total', (select count(*) from marcadas
      where ok_segmento and ok_area and ok_materia),
    'segmentos', jsonb_build_object(
      'materias', (select count(*) from marcadas
        where ok_area and ok_materia and segmento = 'materias'),
      'lei_artigo', (select count(*) from marcadas
        where ok_area and ok_materia and segmento = 'lei_artigo')
    ),
    'areas', coalesce((
      select jsonb_object_agg(area, total) from (
        select area, count(*) as total from marcadas
        where ok_segmento and ok_materia and area is not null
        group by area
      ) a
    ), '{}'::jsonb),
    'materias', coalesce((
      select jsonb_object_agg(materia, total) from (
        select materia, total from (
          select materia, count(*) as total from marcadas
          where ok_segmento and ok_area and materia is not null
          group by materia
        ) agrupadas
        order by total desc, materia
        limit 1000
      ) m
    ), '{}'::jsonb),
    'assuntos', coalesce((
      select jsonb_object_agg(assunto, total) from (
        select assunto, total from (
          select assunto, count(*) as total from marcadas
          where ok_segmento and ok_area and ok_materia and assunto is not null
          group by assunto
        ) agrupados
        order by total desc, assunto
        limit 1000
      ) a
    ), '{}'::jsonb)
  );
$function$;

revoke all on function public.questoes_filtro_counts(text[], text[], text[], text[], integer[], text[]) from public;
revoke all on function public.questoes_filtrar(text[], text[], text[], text[], integer[], text[]) from public;
revoke all on function public.flashcards_filtro_counts(text, text, text) from public;
grant execute on function public.questoes_filtro_counts(text[], text[], text[], text[], integer[], text[])
  to anon, authenticated, service_role;
grant execute on function public.questoes_filtrar(text[], text[], text[], text[], integer[], text[])
  to anon, authenticated, service_role;
grant execute on function public.flashcards_filtro_counts(text, text, text)
  to anon, authenticated, service_role;

create index concurrently if not exists questoes_filtro_area_materia_idx
  on public.questoes (disciplina, tema_central)
  where coalesce(ativo, true);
create index concurrently if not exists questoes_filtro_materia_assunto_idx
  on public.questoes (tema_central, assunto)
  where coalesce(ativo, true);
create index concurrently if not exists flashcards_filtro_area_materia_assunto_idx
  on public.flashcards_cards (area, tema, subtema);
create index concurrently if not exists flashcards_filtro_segmento_area_idx
  on public.flashcards_cards (lei_slug, area, tema);
