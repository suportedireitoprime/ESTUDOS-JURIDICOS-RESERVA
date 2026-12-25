-- Push, preparo em 2026-12-24, sem enviar teste e sem build.
-- Erro provado em transacao com rollback: o upsert do token em
-- device_tokens falhava com permission denied porque
-- authenticated nao tinha SELECT, e o INSERT com ON CONFLICT
-- DO UPDATE exige SELECT. Outra causa do zero em device_tokens.
-- Correcao: SELECT so da propria linha, RPC de registro que
-- tambem move o token quando a conta troca no mesmo aparelho,
-- e fechamento do anon que sobrava em boletim.

grant select on public.device_tokens to authenticated;

drop policy if exists device_tokens_select_dono
  on public.device_tokens;
create policy device_tokens_select_dono
  on public.device_tokens
  for select
  to authenticated
  using (user_id = (select auth.uid()));

-- Registro do token pela conta logada. O user_id vem do JWT,
-- nunca do corpo. Token que ja era de outra conta no mesmo
-- aparelho passa para a conta atual, para push nao ir para a
-- pessoa anterior depois da troca de conta.
create or replace function public.registrar_device_token(
  p_token text,
  p_platform text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'sem_sessao';
  end if;
  if length(trim(coalesce(p_token, ''))) < 20 then
    raise exception 'token_invalido';
  end if;
  insert into public.device_tokens (
    user_id, token, platform, invalidated_at, invalid_reason, updated_at
  )
  values (
    v_uid,
    trim(p_token),
    coalesce(nullif(trim(p_platform), ''), 'android'),
    null,
    null,
    now()
  )
  on conflict (token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        invalidated_at = null,
        invalid_reason = null,
        updated_at = now();
end;
$$;

revoke all on function public.registrar_device_token(text, text)
  from public;
revoke all on function public.registrar_device_token(text, text)
  from anon;
grant execute on function public.registrar_device_token(text, text)
  to authenticated;

-- Anon nao le historico de boletim nem chama o resumo.
revoke select on public.boletim_push_envios from anon;
revoke all on function public.boletim_push_resumo() from public;
revoke all on function public.boletim_push_resumo() from anon;
grant execute on function public.boletim_push_resumo()
  to authenticated;
grant execute on function public.boletim_push_resumo()
  to service_role;

-- Policies de dono valem so para authenticated, nao public.
drop policy if exists boletim_push_envios_select_dono
  on public.boletim_push_envios;
create policy boletim_push_envios_select_dono
  on public.boletim_push_envios
  for select
  to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists push_aberturas_select_dono
  on public.push_aberturas;
create policy push_aberturas_select_dono
  on public.push_aberturas
  for select
  to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists push_aberturas_insert_dono
  on public.push_aberturas;
create policy push_aberturas_insert_dono
  on public.push_aberturas
  for insert
  to authenticated
  with check (user_id = (select auth.uid()));

drop policy if exists push_envios_gerais_select_dono
  on public.push_envios_gerais;
create policy push_envios_gerais_select_dono
  on public.push_envios_gerais
  for select
  to authenticated
  using (user_id = (select auth.uid()));
