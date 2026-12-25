-- Professor Gemini Live economico, ordem de Wesley em 2026-12-23.
-- Guarda somente numeros de uso e custo. Nenhum texto, audio, imagem
-- ou transcricao da conversa entra nesta tabela.
begin;

create table if not exists public.professor_live_sessoes (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  modelo text not null check (modelo = 'gemini-live-1'),
  status text not null default 'aberta'
    check (status in ('aberta', 'alerta', 'teto', 'encerrada', 'falha_token', 'inatividade', 'go_away')),
  limite_segundos integer not null default 300
    check (limite_segundos between 30 and 300),
  alerta_usd numeric(12,8) not null default 0.10 check (alerta_usd > 0),
  teto_usd numeric(12,8) not null default 0.15 check (teto_usd >= alerta_usd),
  prompt_tokens bigint not null default 0 check (prompt_tokens >= 0),
  cache_tokens bigint not null default 0 check (cache_tokens >= 0),
  resposta_tokens bigint not null default 0 check (resposta_tokens >= 0),
  pensamento_tokens bigint not null default 0 check (pensamento_tokens >= 0),
  total_tokens bigint not null default 0 check (total_tokens >= 0),
  detalhes jsonb not null default '{}'::jsonb,
  custo_usd numeric(12,8) not null default 0 check (custo_usd >= 0),
  duracao_segundos integer not null default 0 check (duracao_segundos >= 0),
  motivo text,
  alerta_em timestamptz,
  encerrada_em timestamptz,
  log_final_em timestamptz,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

create index if not exists professor_live_sessoes_user_criado_idx
  on public.professor_live_sessoes (user_id, criado_em desc);
create index if not exists professor_live_sessoes_criado_idx
  on public.professor_live_sessoes (criado_em desc);
create index if not exists professor_live_sessoes_alerta_idx
  on public.professor_live_sessoes (alerta_em desc)
  where alerta_em is not null;

alter table public.professor_live_sessoes enable row level security;

drop policy if exists professor_live_dono_select
  on public.professor_live_sessoes;
create policy professor_live_dono_select
  on public.professor_live_sessoes
  for select
  to authenticated
  using (user_id = (select auth.uid()));

create or replace function public.professor_live_gasto_24h(p_user_id uuid)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'usuario_usd', coalesce(sum(custo_usd) filter (where user_id = p_user_id), 0),
    'total_usd', coalesce(sum(custo_usd), 0),
    'sessoes_usuario', count(*) filter (where user_id = p_user_id),
    'sessoes_total', count(*)
  )
  from public.professor_live_sessoes
  where criado_em >= now() - interval '24 hours';
$$;

create or replace function public.professor_live_registrar_uso(
  p_sessao_id uuid,
  p_user_id uuid,
  p_prompt_tokens bigint,
  p_cache_tokens bigint,
  p_resposta_tokens bigint,
  p_pensamento_tokens bigint,
  p_total_tokens bigint,
  p_detalhes jsonb,
  p_custo_usd numeric,
  p_duracao_segundos integer,
  p_motivo text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_linha public.professor_live_sessoes%rowtype;
  v_status text;
  v_final boolean;
  v_deve_logar boolean := false;
begin
  select * into v_linha
  from public.professor_live_sessoes
  where id = p_sessao_id and user_id = p_user_id
  for update;

  if not found then
    return jsonb_build_object('ok', false, 'codigo', 'sessao_nao_encontrada');
  end if;

  v_final := p_motivo in ('encerrada', 'teto_custo', 'inatividade', 'go_away');
  v_status := case
    when p_motivo = 'teto_custo' or greatest(v_linha.custo_usd, p_custo_usd) >= v_linha.teto_usd then 'teto'
    when p_motivo = 'inatividade' then 'inatividade'
    when p_motivo = 'go_away' then 'go_away'
    when v_final then 'encerrada'
    when greatest(v_linha.custo_usd, p_custo_usd) >= v_linha.alerta_usd then 'alerta'
    else 'aberta'
  end;
  v_deve_logar := v_final and v_linha.log_final_em is null;

  update public.professor_live_sessoes
  set
    status = v_status,
    prompt_tokens = greatest(prompt_tokens, coalesce(p_prompt_tokens, 0)),
    cache_tokens = greatest(cache_tokens, coalesce(p_cache_tokens, 0)),
    resposta_tokens = greatest(resposta_tokens, coalesce(p_resposta_tokens, 0)),
    pensamento_tokens = greatest(pensamento_tokens, coalesce(p_pensamento_tokens, 0)),
    total_tokens = greatest(total_tokens, coalesce(p_total_tokens, 0)),
    detalhes = case
      when coalesce(p_total_tokens, 0) >= total_tokens then coalesce(p_detalhes, '{}'::jsonb)
      else detalhes
    end,
    custo_usd = greatest(custo_usd, coalesce(p_custo_usd, 0)),
    duracao_segundos = greatest(duracao_segundos, coalesce(p_duracao_segundos, 0)),
    motivo = left(coalesce(p_motivo, motivo), 80),
    alerta_em = case
      when alerta_em is null and greatest(custo_usd, coalesce(p_custo_usd, 0)) >= alerta_usd then now()
      else alerta_em
    end,
    encerrada_em = case when v_final then coalesce(encerrada_em, now()) else encerrada_em end,
    log_final_em = case when v_deve_logar then now() else log_final_em end,
    atualizado_em = now()
  where id = p_sessao_id and user_id = p_user_id
  returning * into v_linha;

  return jsonb_build_object(
    'ok', true,
    'status', v_linha.status,
    'custo_usd', v_linha.custo_usd,
    'alerta', v_linha.alerta_em is not null,
    'teto', v_linha.custo_usd >= v_linha.teto_usd,
    'deve_logar', v_deve_logar,
    'prompt_tokens', v_linha.prompt_tokens,
    'resposta_tokens', v_linha.resposta_tokens,
    'duracao_segundos', v_linha.duracao_segundos
  );
end;
$$;

revoke all on function public.professor_live_gasto_24h(uuid)
  from public, anon, authenticated;
revoke all on function public.professor_live_registrar_uso(
  uuid, uuid, bigint, bigint, bigint, bigint, bigint, jsonb, numeric, integer, text
) from public, anon, authenticated;
grant execute on function public.professor_live_gasto_24h(uuid)
  to service_role;
grant execute on function public.professor_live_registrar_uso(
  uuid, uuid, bigint, bigint, bigint, bigint, bigint, jsonb, numeric, integer, text
) to service_role;

commit;
