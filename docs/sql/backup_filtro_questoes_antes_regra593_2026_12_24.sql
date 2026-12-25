CREATE OR REPLACE FUNCTION public.questoes_filtrar(_segmentos text[] DEFAULT NULL::text[], _disciplinas text[] DEFAULT NULL::text[], _assuntos text[] DEFAULT NULL::text[], _anos integer[] DEFAULT NULL::integer[], _bancas text[] DEFAULT NULL::text[])
 RETURNS SETOF questoes
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  -- Disciplina e banca vem exatas das opcoes da gaveta. Assunto da gaveta
  -- e o principal, trecho de assunto ou de tema_central, coluna real da
  -- tabela. Segmento e derivado de cargo, nivel, orgao e prova, sem
  -- coluna segmento confiavel, na mesma regra do aplicativo.
  select q.* from public.questoes q
  where coalesce(q.ativo, true)
    and (_disciplinas is null or q.disciplina = any(_disciplinas))
    and (_assuntos is null or exists (
      select 1 from unnest(_assuntos) a
      where coalesce(q.assunto, '') ilike
              '%' || replace(replace(replace(a, '\', '\\'), '%', '\%'), '_', '\_') || '%'
              escape '\'
         or coalesce(q.tema_central, '') ilike
              '%' || replace(replace(replace(a, '\', '\\'), '%', '\%'), '_', '\_') || '%'
              escape '\'))
    and (_anos is null or exists (
      select 1 from unnest(_anos) a where q.ano::text = a::text))
    and (_bancas is null or q.banca = any(_bancas))
    and (_segmentos is null or exists (
      select 1 from unnest(_segmentos) s
      where (s = 'conceituais' and lower(concat_ws(' ', q.cargo, q.nivel, q.orgao, q.prova))
              like any (array['%conceitu%', '%faculdade%', '%teoria%', '%fundamento%']))
         or (s = 'concursos' and lower(concat_ws(' ', q.cargo, q.nivel, q.orgao, q.prova))
              like '%concurso%')
         or (s = 'policiais' and lower(concat_ws(' ', q.cargo, q.nivel, q.orgao, q.prova))
              like any (array['%policia%', '%polícia%', '%policial%']))
         or (s = 'oab' and lower(concat_ws(' ', q.cargo, q.nivel, q.orgao, q.prova))
              like any (array['%oab%', '%exame de ordem%', '%ordem dos advogados%']))
         or (s not in ('conceituais', 'concursos', 'policiais', 'oab')
              and lower(concat_ws(' ', q.cargo, q.nivel, q.orgao, q.prova))
                like '%' || lower(s) || '%')))
  order by random()
  limit 1000;
$function$
;
CREATE OR REPLACE FUNCTION public.questoes_filtro_counts(_segmentos text[] DEFAULT NULL::text[], _disciplinas text[] DEFAULT NULL::text[], _assuntos text[] DEFAULT NULL::text[], _anos integer[] DEFAULT NULL::integer[], _bancas text[] DEFAULT NULL::text[])
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  with base as (
    select
      nullif(btrim(coalesce(q.disciplina, '')), '') as disciplina,
      coalesce(
        nullif(btrim(coalesce(q.assunto, '')), ''),
        nullif(btrim(coalesce(q.tema_central, '')), '')
      ) as assunto,
      -- Auditoria 2026-12-24: assunto guarda o subtema detalhado
      -- (43.996 distintos, 39.679 com 1 questao) e tema_central guarda
      -- o assunto principal (6.237 distintos). O filtro lista o principal.
      coalesce(
        nullif(btrim(coalesce(q.tema_central, '')), ''),
        nullif(btrim(coalesce(q.assunto, '')), '')
      ) as assunto_principal,
      nullif(btrim(coalesce(q.banca, '')), '') as banca,
      q.ano,
      coalesce(q.assunto, '') as assunto_bruto,
      coalesce(q.tema_central, '') as tema_central,
      lower(concat_ws(' ', q.cargo, q.nivel, q.orgao, q.prova))
        as campo_segmento
    from public.questoes q
    where coalesce(q.ativo, true)
  ), marcadas as (
    select *,
      (_segmentos is null or exists (
        select 1 from unnest(_segmentos) s
        where (s = 'conceituais' and campo_segmento
                like any (array['%conceitu%', '%faculdade%', '%teoria%', '%fundamento%']))
           or (s = 'concursos' and campo_segmento like '%concurso%')
           or (s = 'policiais' and campo_segmento
                like any (array['%policia%', '%polícia%', '%policial%']))
           or (s = 'oab' and campo_segmento
                like any (array['%oab%', '%exame de ordem%', '%ordem dos advogados%']))
           or (s not in ('conceituais', 'concursos', 'policiais', 'oab')
                and campo_segmento like '%' || lower(s) || '%')
      )) as ok_segmento,
      (_disciplinas is null or disciplina = any(_disciplinas))
        as ok_disciplina,
      (_assuntos is null or exists (
        select 1 from unnest(_assuntos) a
        where assunto_bruto ilike
                '%' || replace(replace(replace(a, '\', '\\'), '%', '\%'), '_', '\_') || '%'
                escape '\'
           or tema_central ilike
                '%' || replace(replace(replace(a, '\', '\\'), '%', '\%'), '_', '\_') || '%'
                escape '\'
      )) as ok_assunto,
      (_bancas is null or banca = any(_bancas)) as ok_banca,
      (_anos is null or exists (
        select 1 from unnest(_anos) a where ano::text = a::text
      )) as ok_ano
    from base
  )
  select jsonb_build_object(
    'total', (
      select count(*) from marcadas
      where ok_segmento and ok_disciplina and ok_assunto
        and ok_banca and ok_ano
    ),
    'segmentos', jsonb_build_object(
      'conceituais', (
        select count(*) from marcadas
        where ok_disciplina and ok_assunto and ok_banca and ok_ano
          and campo_segmento
            like any (array['%conceitu%', '%faculdade%', '%teoria%', '%fundamento%'])
      ),
      'concursos', (
        select count(*) from marcadas
        where ok_disciplina and ok_assunto and ok_banca and ok_ano
          and campo_segmento like '%concurso%'
      ),
      'policiais', (
        select count(*) from marcadas
        where ok_disciplina and ok_assunto and ok_banca and ok_ano
          and campo_segmento
            like any (array['%policia%', '%polícia%', '%policial%'])
      ),
      'oab', (
        select count(*) from marcadas
        where ok_disciplina and ok_assunto and ok_banca and ok_ano
          and campo_segmento
            like any (array['%oab%', '%exame de ordem%', '%ordem dos advogados%'])
      )
    ),
    'disciplinas', coalesce((
      select jsonb_object_agg(disciplina, total)
      from (
        select disciplina, count(*) as total from marcadas
        where ok_segmento and ok_assunto and ok_banca and ok_ano
          and disciplina is not null
        group by disciplina
      ) d
    ), '{}'::jsonb),
    -- Regra 583 mais auditoria 2026-12-24: lista o assunto principal
    -- (tema_central, 6.237 distintos) e nao o subtema detalhado do campo
    -- assunto (43.996 distintos). Variacoes de caixa, acento e pontuacao
    -- do mesmo principal juntam numa opcao so, com a forma mais comum.
    -- No maximo 1.000 por contagem.
    'assuntos', coalesce((
      select jsonb_object_agg(assunto, total)
      from (
        select assunto, total
        from (
          select
            (array_agg(forma order by forma_total desc, forma))[1] as assunto,
            sum(forma_total) as total
          from (
            select
              regexp_replace(
                lower(translate(assunto_principal,
                  'áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ',
                  'aaaaaeeeeiiiiooooouuuucnAAAAAEEEEIIIIOOOOOUUUUCN')),
                '[^a-z0-9]+', ' ', 'g') as chave,
              assunto_principal as forma,
              count(*) as forma_total
            from marcadas
            where ok_segmento and ok_disciplina and ok_banca and ok_ano
              and assunto_principal is not null
            group by 1, 2
          ) formas
          where btrim(chave) <> ''
          group by chave
        ) agrupados
        order by total desc, assunto
        limit 1000
      ) a
    ), '{}'::jsonb),
    'bancas', coalesce((
      select jsonb_object_agg(banca, total)
      from (
        select banca, count(*) as total from marcadas
        where ok_segmento and ok_disciplina and ok_assunto and ok_ano
          and banca is not null
        group by banca
      ) b
    ), '{}'::jsonb),
    'anos', coalesce((
      select jsonb_object_agg(ano::text, total)
      from (
        select ano, count(*) as total from marcadas
        where ok_segmento and ok_disciplina and ok_assunto and ok_banca
          and ano is not null and btrim(ano::text) <> ''
        group by ano
      ) y
    ), '{}'::jsonb)
  );
$function$
;
