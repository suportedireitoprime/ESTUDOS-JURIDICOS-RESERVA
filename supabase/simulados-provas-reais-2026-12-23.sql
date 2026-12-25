-- Regra 505, ordem de Wesley em 2026-12-23: Simulados so com provas
-- reais de concurso e OAB, sem Conceituais. As questoes de concurso ja
-- estavam no banco (questoes, origem_conteudo concursos e policiais,
-- 205 provas agrupadas por prova, ano, cargo e banca, 20.587 questoes
-- ativas, 25 provas do TJSP com 2.344 questoes) e a OAB real ja estava
-- em simulados e simulado_questions (47 exames, 3.762 questoes).
-- O catalogo junta as duas fontes reais e exclui Conceituais
-- (simulado_exams Conceituais Direito Penal e origem conceituais).
-- Cargo exibido e familia normalizada do cargo real gravado, TJSP pelo
-- texto da prova porque orgao e nulo nas questoes de concurso.
create or replace function public.simulados_catalogo()
returns jsonb language sql stable security invoker set search_path = public as $$
  select coalesce(jsonb_agg(to_jsonb(x) order by x.year desc nulls last, x.titulo asc), '[]'::jsonb)
  from (
    select s.id::text as id, s.titulo, s.year, s.prova_url, s.gabarito_url,
           s.edital_url, s.created_at, s.exam_id,
           jsonb_build_object('name', 'OAB') as exam,
           coalesce(q.c,0) as questoes_count,
           'simulado'::text as fonte_tipo,
           null::text as prova_chave, null::text as cargo_original,
           null::text as banca, 'oab'::text as origem_conteudo
    from simulados s
    join simulado_exams e on e.id = s.exam_id
    left join (select simulado_id, count(*)::int c from simulado_questions group by simulado_id) q
      on q.simulado_id = s.id
    where e.name ilike '%oab%' or e.name ilike '%exame de ordem%'
    union all
    select 'q-' || md5(g.prova || '|' || g.ano::text || '|' || g.cargo || '|' || g.banca) as id,
           g.prova as titulo, g.ano as year,
           null::text as prova_url, null::text as gabarito_url,
           null::text as edital_url, null::timestamptz as created_at,
           null::uuid as exam_id,
           jsonb_build_object('name', g.cargo_familia) as exam,
           g.c as questoes_count,
           'questoes'::text as fonte_tipo,
           g.prova as prova_chave, g.cargo as cargo_original,
           g.banca as banca, g.origem_conteudo
    from (
      select prova, ano, cargo, banca, origem_conteudo, count(*)::int as c,
        case
          when cargo ilike 'escrevente%' then 'Escrevente TJSP'
          when (prova ilike '%TJSP%' or prova ilike '%TJ-SP%')
               and cargo ilike 'juiz%substituto%' then 'Juiz Substituto TJSP'
          when cargo ilike 'juiz federal%' or cargo ilike 'juiz(a) federal%' then 'Juiz Federal'
          when cargo ilike 'juiz do trabalho%' then 'Juiz do Trabalho'
          when cargo ilike 'juiz leigo%' then 'Juiz Leigo'
          when cargo ilike 'juiz%auditor%' or cargo ilike '%juizo militar%' or cargo ilike '%juízo militar%' then 'Juiz Militar'
          when cargo ilike 'juiz%substituto%' then 'Juiz Substituto'
          when cargo ilike 'delegado%federal%' then 'Delegado de Polícia Federal'
          when cargo ilike 'delegado%' then 'Delegado de Polícia Civil'
          when cargo ilike 'agente%policia federal%' or cargo ilike 'agente%polícia federal%' then 'Agente de Polícia Federal'
          when cargo ilike 'escrivao%federal%' or cargo ilike 'escrivão%federal%' then 'Escrivão de Polícia Federal'
          when cargo ilike 'perito criminal federal%' then 'Perito Criminal Federal'
          when cargo ilike 'policial rodoviario federal%' or cargo ilike 'policial rodoviário federal%' then 'Policial Rodoviário Federal (PRF)'
          when cargo ilike '%(PRF)%' or cargo ilike '%DPRF%' then 'Outros cargos (PRF)'
          when cargo ilike '%policia federal%' or cargo ilike '%polícia federal%' then 'Outros cargos (PF)'
          else cargo
        end as cargo_familia
      from questoes
      where ativo
        and origem_conteudo in ('concursos', 'policiais')
        and ano is not null
        and banca <> 'Conceitual'
        and cargo <> 'Questão conceitual'
      group by prova, ano, cargo, banca, origem_conteudo
    ) g
  ) x;
$$;
revoke all on function public.simulados_catalogo() from public;
grant execute on function public.simulados_catalogo() to anon, authenticated;
notify pgrst, 'reload schema';
