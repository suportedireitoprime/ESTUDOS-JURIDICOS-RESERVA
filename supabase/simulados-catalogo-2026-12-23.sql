create or replace function public.simulados_catalogo()
returns jsonb language sql stable security invoker set search_path = public as $$
  select coalesce(jsonb_agg(to_jsonb(x) order by x.year desc nulls last, x.titulo asc), '[]'::jsonb)
  from (
    select s.id, s.titulo, s.year, s.prova_url, s.gabarito_url, s.edital_url, s.created_at, s.exam_id,
           case when e.name is null then null else jsonb_build_object('name', e.name) end as exam,
           coalesce(q.c,0) as questoes_count
    from simulados s
    left join simulado_exams e on e.id = s.exam_id
    left join (select simulado_id, count(*)::int c from simulado_questions group by simulado_id) q
      on q.simulado_id = s.id
  ) x;
$$;
revoke all on function public.simulados_catalogo() from public;
grant execute on function public.simulados_catalogo() to anon, authenticated;
notify pgrst, 'reload schema';
