-- Push track e send push, regra 546, decisao de Wesley em
-- 2026-12-23: jurisprudencia-refinar sai porque ja refinamos,
-- push-track e send-push instalam no caminho novo dos boletins.
-- Tabela nova nasce com RLS ligado e grant fechado, na mesma
-- transacao, para nao repetir tabela backup sem fechadura.

create table if not exists public.push_aberturas (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  campaign_id text not null default '',
  boletim_id uuid,
  notificacao_id text not null default '',
  event_type text not null default 'opened'
    check (event_type in ('opened', 'clicked', 'converted', 'dwell', 'completed')),
  install_id text not null default '',
  platform text not null default '',
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- Uma abertura por pessoa por campanha e por boletim, a segunda
-- chamada nao duplica. Dwell e completed podem repetir.
create unique index if not exists push_aberturas_abertura_unica_idx
  on public.push_aberturas (user_id, campaign_id, coalesce(boletim_id::text, ''))
  where event_type in ('opened', 'clicked');

create index if not exists push_aberturas_user_idx
  on public.push_aberturas (user_id, created_at desc);
create index if not exists push_aberturas_boletim_idx
  on public.push_aberturas (boletim_id, created_at desc)
  where boletim_id is not null;

alter table public.push_aberturas enable row level security;
revoke all on public.push_aberturas from anon;
revoke all on public.push_aberturas from authenticated;
grant select, insert on public.push_aberturas to authenticated;

drop policy if exists push_aberturas_select_dono on public.push_aberturas;
create policy push_aberturas_select_dono
  on public.push_aberturas
  for select
  using (user_id = (select auth.uid()));

drop policy if exists push_aberturas_insert_dono on public.push_aberturas;
create policy push_aberturas_insert_dono
  on public.push_aberturas
  for insert
  with check (user_id = (select auth.uid()));

-- Abertura tambem marca o envio do boletim, para o resumo saber
-- quantas pessoas abriram sem expor token.
alter table public.boletim_push_envios
  add column if not exists opened_at timestamptz;
alter table public.boletim_push_envios
  add column if not exists aberturas integer not null default 0;

-- Historico do send-push geral, boas-vindas e avisos do servidor.
-- Trava unica por automacao e pessoa, um envio por pessoa.
create table if not exists public.push_envios_gerais (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  automation_key text not null default '',
  titulo text not null default '',
  corpo text not null default '',
  url text not null default '',
  status text not null default 'pendente'
    check (status in ('pendente', 'enviado', 'falho')),
  erro text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists push_envios_gerais_unica_idx
  on public.push_envios_gerais (automation_key, user_id)
  where automation_key <> '';

create index if not exists push_envios_gerais_user_idx
  on public.push_envios_gerais (user_id, created_at desc);

alter table public.push_envios_gerais enable row level security;
revoke all on public.push_envios_gerais from anon;
revoke all on public.push_envios_gerais from authenticated;
grant select on public.push_envios_gerais to authenticated;

drop policy if exists push_envios_gerais_select_dono
  on public.push_envios_gerais;
create policy push_envios_gerais_select_dono
  on public.push_envios_gerais
  for select
  using (user_id = (select auth.uid()));
