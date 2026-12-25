-- Fecha tabelas publicas sem RLS encontradas nos logs/auditoria.
-- Catalogo: leitura. Conta: dono. Assinatura/legado/mapa: servidor.
begin;

do $$
declare t text;
begin
  foreach t in array array[
    'apple_subscriptions','asaas_subscriptions','erros_questoes',
    'legacy_subscribers','premium_usage','questoes_cargos',
    'questoes_favoritos','questoes_mapa_20261220',
    'questoes_simulado_itens','questoes_simulados','questoes_trilhas',
    'simulado_exams','simulado_questions','simulados','study_questions',
    'triagem_respostas','user_activity_state','user_preferences',
    'user_simulados_historico','user_simulados_respostas',
    'user_subscriptions'
  ] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
end $$;

-- Catalogos de leitura
do $$
declare t text;
begin
  foreach t in array array[
    'questoes_cargos','questoes_trilhas','simulado_exams',
    'simulado_questions','simulados','study_questions'
  ] loop
    execute format('drop policy if exists %I on public.%I', t || '_select_catalogo', t);
    execute format(
      'create policy %I on public.%I for select to anon, authenticated using (true)',
      t || '_select_catalogo', t);
    execute format('grant select on public.%I to anon, authenticated', t);
  end loop;
end $$;

-- Conta, CRUD do dono
do $$
declare t text;
begin
  foreach t in array array[
    'questoes_favoritos','questoes_simulados','triagem_respostas',
    'user_activity_state','user_preferences','user_simulados_historico'
  ] loop
    execute format('drop policy if exists %I on public.%I', t || '_select_dono', t);
    execute format('drop policy if exists %I on public.%I', t || '_insert_dono', t);
    execute format('drop policy if exists %I on public.%I', t || '_update_dono', t);
    execute format('drop policy if exists %I on public.%I', t || '_delete_dono', t);
    execute format(
      'create policy %I on public.%I for select to authenticated using (user_id = (select auth.uid()))',
      t || '_select_dono', t);
    execute format(
      'create policy %I on public.%I for insert to authenticated with check (user_id = (select auth.uid()))',
      t || '_insert_dono', t);
    execute format(
      'create policy %I on public.%I for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))',
      t || '_update_dono', t);
    execute format(
      'create policy %I on public.%I for delete to authenticated using (user_id = (select auth.uid()))',
      t || '_delete_dono', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
  end loop;
end $$;

-- Conta, leitura do dono e escrita do servidor
do $$
declare t text;
begin
  foreach t in array array[
    'apple_subscriptions','asaas_subscriptions','premium_usage',
    'user_subscriptions'
  ] loop
    execute format('drop policy if exists %I on public.%I', t || '_select_dono', t);
    execute format(
      'create policy %I on public.%I for select to authenticated using (user_id = (select auth.uid()))',
      t || '_select_dono', t);
    execute format('grant select on public.%I to authenticated', t);
  end loop;
end $$;

-- Erro de questao: dono le e registra
drop policy if exists erros_questoes_select_dono on public.erros_questoes;
drop policy if exists erros_questoes_insert_dono on public.erros_questoes;
create policy erros_questoes_select_dono on public.erros_questoes
  for select to authenticated using (user_id = (select auth.uid()));
create policy erros_questoes_insert_dono on public.erros_questoes
  for insert to authenticated with check (user_id = (select auth.uid()));
grant select, insert on public.erros_questoes to authenticated;

-- Itens e respostas ligados ao historico/simulado do dono
drop policy if exists questoes_simulado_itens_dono on public.questoes_simulado_itens;
create policy questoes_simulado_itens_dono on public.questoes_simulado_itens
  for all to authenticated
  using (exists (
    select 1 from public.questoes_simulados s
    where s.id = simulado_id and s.user_id = (select auth.uid())))
  with check (exists (
    select 1 from public.questoes_simulados s
    where s.id = simulado_id and s.user_id = (select auth.uid())));
grant select, insert, update, delete on public.questoes_simulado_itens to authenticated;

drop policy if exists user_simulados_respostas_dono on public.user_simulados_respostas;
create policy user_simulados_respostas_dono on public.user_simulados_respostas
  for all to authenticated
  using (exists (
    select 1 from public.user_simulados_historico h
    where h.id = historico_id and h.user_id = (select auth.uid())))
  with check (exists (
    select 1 from public.user_simulados_historico h
    where h.id = historico_id and h.user_id = (select auth.uid())));
grant select, insert, update, delete on public.user_simulados_respostas to authenticated;

-- legacy_subscribers e questoes_mapa_20261220: sem acesso do cliente.

notify pgrst, 'reload schema';
commit;
