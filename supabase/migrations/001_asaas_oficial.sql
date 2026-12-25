-- Migration 006, backend Asaas oficial do Supabase Estudos.
-- Rodar somente dentro do conteiner estudos-db, nunca no supabase-db
-- do Vacatio. Idempotente e defensiva: nenhuma tabela existente e
-- presumida alem do que information_schema provar na hora.
-- Precos oficiais vivem nesta tabela, asaas_planos, que e a fonte
-- unica de preco das Edge Functions. Cliente nunca informa valor.
-- O seed abaixo so cria o que faltar: rodar de novo nao sobrescreve
-- preco ajustado no banco.
begin;

create extension if not exists pgcrypto;

-- ------------------------------------------------------------------
-- Planos, fonte unica de preco do servidor
-- ------------------------------------------------------------------
create table if not exists public.asaas_planos (
  codigo text primary key,
  nome text not null,
  valor numeric(12,2) not null check (valor > 0),
  ciclo text check (ciclo in ('MONTHLY', 'YEARLY')),
  recorrente boolean not null default false,
  parcelas_max integer not null default 1 check (parcelas_max between 1 and 12),
  ativo boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

insert into public.asaas_planos
  (codigo, nome, valor, ciclo, recorrente, parcelas_max, ativo)
values
  ('mensal', 'Premium mensal', 29.90, 'MONTHLY', true, 1, true),
  ('anual', 'Premium anual', 99.90, 'YEARLY', true, 1, true),
  ('vitalicio', 'Premium vitalicio', 149.90, null, false, 12, true),
  -- Referencia do presente dado pela equipe. Nao e vendido no checkout.
  ('presente_vitalicio', 'Premium vitalicio presente', 89.90, null, false, 1, false)
on conflict (codigo) do nothing;

-- ------------------------------------------------------------------
-- Clientes Asaas ligados a conta. CPF nunca em claro: so hash.
-- ------------------------------------------------------------------
create table if not exists public.asaas_clientes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  asaas_customer_id text not null unique,
  email_normalizado text,
  cpf_cnpj_hash text,
  external_reference text,
  principal boolean not null default false,
  origem text not null default 'checkout',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists asaas_clientes_user_idx
  on public.asaas_clientes (user_id);
create index if not exists asaas_clientes_email_idx
  on public.asaas_clientes (email_normalizado);
create unique index if not exists asaas_clientes_principal_uidx
  on public.asaas_clientes (user_id) where principal;

-- ------------------------------------------------------------------
-- Assinaturas e acessos. user_id pode ser nulo em importacao da
-- reconciliacao sem dono provado, que vai para a fila.
-- status local: pendente, ativa, cancel_at_period_end, cancelada,
-- vencida, expirada, estornada, chargeback, inativa.
-- Premium so nasce de pagamento confirmado, presente ou vitalicio pago.
-- ------------------------------------------------------------------
create table if not exists public.asaas_assinaturas (
  id uuid primary key default gen_random_uuid(),
  user_id uuid,
  plano_codigo text not null,
  origem text not null default 'asaas'
    check (origem in ('asaas', 'presente', 'vitalicio_pagamento', 'importado')),
  asaas_subscription_id text unique,
  asaas_customer_id text,
  external_reference text,
  status text not null default 'pendente',
  asaas_status text,
  billing_type text,
  cycle text,
  valor numeric(12,2),
  next_due_date date,
  start_time timestamptz,
  expires_at timestamptz,
  cancel_at_period_end boolean not null default false,
  cancelado_em timestamptz,
  ultimo_pagamento_id text,
  ultimo_evento_em timestamptz,
  dados jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists asaas_assinaturas_user_idx
  on public.asaas_assinaturas (user_id, status);
create index if not exists asaas_assinaturas_customer_idx
  on public.asaas_assinaturas (asaas_customer_id);
create index if not exists asaas_assinaturas_external_idx
  on public.asaas_assinaturas (external_reference);
-- Presente e vitalicio pago tem referencia unica por concessao.
-- Recorrencia importada pode repetir referencia antiga no Asaas e
-- por isso fica fora desta trava.
create unique index if not exists asaas_assinaturas_referencia_unica_uidx
  on public.asaas_assinaturas (external_reference)
  where external_reference is not null
    and origem in ('presente', 'vitalicio_pagamento');

create table if not exists public.asaas_pagamentos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid,
  asaas_payment_id text not null unique,
  asaas_subscription_id text,
  asaas_customer_id text,
  plano_codigo text,
  external_reference text,
  status text not null,
  billing_type text,
  valor numeric(12,2),
  valor_liquido numeric(12,2),
  due_date date,
  payment_date date,
  confirmed_date date,
  installment_count integer,
  installment_number integer,
  invoice_url text,
  deleted boolean not null default false,
  ultimo_evento_em timestamptz,
  dados jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists asaas_pagamentos_user_idx
  on public.asaas_pagamentos (user_id, status);
create index if not exists asaas_pagamentos_subscription_idx
  on public.asaas_pagamentos (asaas_subscription_id);
create index if not exists asaas_pagamentos_external_idx
  on public.asaas_pagamentos (external_reference);
create index if not exists asaas_pagamentos_customer_idx
  on public.asaas_pagamentos (asaas_customer_id);

-- ------------------------------------------------------------------
-- Intencao de checkout persistida antes de chamar o Asaas.
-- external_reference deterministico: estudos|user|plano|intencao.
-- Um checkout processando por pessoa, trava contra duplicidade.
-- ------------------------------------------------------------------
create table if not exists public.asaas_checkout_intencoes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  idempotency_key text not null,
  plano_codigo text not null,
  billing_type text not null check (billing_type in ('CREDIT_CARD', 'PIX')),
  installment_count integer not null default 1
    check (installment_count between 1 and 12),
  valor numeric(12,2) not null check (valor > 0),
  external_reference text not null unique,
  status text not null default 'criada'
    check (status in ('criada', 'processando', 'aguardando_pagamento',
                      'concluida', 'recusada', 'erro_transitorio',
                      'bloqueada', 'expirada')),
  asaas_customer_id text,
  asaas_subscription_id text,
  asaas_payment_id text,
  resposta jsonb not null default '{}'::jsonb,
  erro_codigo text,
  erro_mensagem text,
  tentativas integer not null default 0,
  processando_desde timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, idempotency_key)
);
create unique index if not exists asaas_intencoes_processando_uidx
  on public.asaas_checkout_intencoes (user_id) where status = 'processando';
create index if not exists asaas_intencoes_user_idx
  on public.asaas_checkout_intencoes (user_id, created_at desc);

-- ------------------------------------------------------------------
-- Eventos de webhook persistidos antes de processar, idempotentes
-- pelo id do evento. Payload saneado, sem CPF, email, telefone e
-- sem dados de cartao.
-- ------------------------------------------------------------------
create table if not exists public.asaas_webhook_eventos (
  id uuid primary key default gen_random_uuid(),
  asaas_event_id text not null unique,
  evento text not null,
  recurso_tipo text,
  recurso_id text,
  payload jsonb not null default '{}'::jsonb,
  status text not null default 'recebido'
    check (status in ('recebido', 'processado', 'ignorado', 'erro')),
  erro text,
  tentativas integer not null default 0,
  recebido_em timestamptz not null default now(),
  processado_em timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists asaas_webhook_eventos_status_idx
  on public.asaas_webhook_eventos (status, recebido_em);

-- ------------------------------------------------------------------
-- Fila de reconciliacao: duplicidade, cliente multiplo, sem dono,
-- chargeback, estorno parcial e divergencia. Detalhes sem PII.
-- ------------------------------------------------------------------
create table if not exists public.asaas_reconciliacao_fila (
  id uuid primary key default gen_random_uuid(),
  tipo text not null,
  chave_dedupe text not null,
  user_id uuid,
  asaas_customer_id text,
  asaas_subscription_id text,
  asaas_payment_id text,
  external_reference text,
  motivo text not null,
  detalhes jsonb not null default '{}'::jsonb,
  status text not null default 'pendente'
    check (status in ('pendente', 'resolvido', 'ignorado')),
  prioridade integer not null default 5,
  resolvido_em timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index if not exists asaas_fila_pendente_uidx
  on public.asaas_reconciliacao_fila (chave_dedupe) where status = 'pendente';
create index if not exists asaas_fila_status_idx
  on public.asaas_reconciliacao_fila (status, prioridade, created_at);

-- ------------------------------------------------------------------
-- Presentes vitalicios dados pela equipe, referencia de 89,90,
-- sem assinatura no Asaas e sem recorrencia.
-- ------------------------------------------------------------------
create table if not exists public.asaas_presentes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  concedido_por uuid,
  assinatura_id uuid references public.asaas_assinaturas (id),
  valor_referencia numeric(12,2) not null default 89.90
    check (valor_referencia = 89.90),
  origem text not null default 'presente',
  motivo text,
  idempotency_key text,
  cancelou_recorrencias boolean not null default false,
  detalhes jsonb not null default '{}'::jsonb,
  revogado_em timestamptz,
  revogado_por uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index if not exists asaas_presentes_ativo_uidx
  on public.asaas_presentes (user_id) where revogado_em is null;
create unique index if not exists asaas_presentes_idempotencia_uidx
  on public.asaas_presentes (idempotency_key)
  where idempotency_key is not null;

-- ------------------------------------------------------------------
-- Compatibilidade com o aplicativo: tabela assinaturas lida com
-- plano, status, expires_at, start_time e user_id. Se ja existir,
-- so adiciona coluna que faltar, sem presumir o resto do schema.
-- ------------------------------------------------------------------
create table if not exists public.assinaturas (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  plano text,
  status text,
  expires_at timestamptz,
  start_time timestamptz,
  asaas_subscription_id text,
  asaas_customer_id text,
  external_reference text,
  origem text,
  cancel_at_period_end boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

do $$
declare
  coluna record;
begin
  for coluna in
    select * from (values
      ('user_id', 'uuid'),
      ('plano', 'text'),
      ('status', 'text'),
      ('expires_at', 'timestamptz'),
      ('start_time', 'timestamptz'),
      ('asaas_subscription_id', 'text'),
      ('asaas_customer_id', 'text'),
      ('external_reference', 'text'),
      ('origem', 'text'),
      ('cancel_at_period_end', 'boolean not null default false'),
      ('created_at', 'timestamptz not null default now()'),
      ('updated_at', 'timestamptz not null default now()')
    ) as c(nome, tipo)
  loop
    if not exists (
      select 1 from information_schema.columns
      where table_schema = 'public' and table_name = 'assinaturas'
        and column_name = coluna.nome
    ) then
      execute format(
        'alter table public.assinaturas add column %I %s',
        coluna.nome, coluna.tipo);
    end if;
  end loop;
end $$;

-- Indice unico so se os dados antigos permitirem. Duplicata antiga
-- nao derruba a migration: vira indice comum e a reconciliacao
-- aponta o caso na fila.
do $$
begin
  begin
    create unique index if not exists assinaturas_asaas_subscription_uidx
      on public.assinaturas (asaas_subscription_id)
      where asaas_subscription_id is not null;
  exception when unique_violation then
    raise notice 'assinaturas com asaas_subscription_id duplicado, indice comum criado';
    create index if not exists assinaturas_asaas_subscription_idx
      on public.assinaturas (asaas_subscription_id);
  end;
  begin
    create unique index if not exists assinaturas_external_reference_uidx
      on public.assinaturas (external_reference)
      where external_reference is not null;
  exception when unique_violation then
    raise notice 'assinaturas com external_reference duplicado, indice comum criado';
    create index if not exists assinaturas_external_reference_idx
      on public.assinaturas (external_reference);
  end;
end $$;
create index if not exists assinaturas_user_idx
  on public.assinaturas (user_id, status);

-- Registro de cancelamento que o aplicativo conhece. Quem grava e a
-- funcao cancelar-assinatura, com service role.
create table if not exists public.assinatura_cancelamentos (
  user_id uuid primary key,
  canceled_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'assinatura_cancelamentos'
      and column_name = 'canceled_at'
  ) then
    alter table public.assinatura_cancelamentos
      add column canceled_at timestamptz;
  end if;
  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'assinatura_cancelamentos'
      and column_name = 'created_at'
  ) then
    alter table public.assinatura_cancelamentos
      add column created_at timestamptz not null default now();
  end if;
  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'assinatura_cancelamentos'
      and column_name = 'updated_at'
  ) then
    alter table public.assinatura_cancelamentos
      add column updated_at timestamptz not null default now();
  end if;
end $$;

-- ------------------------------------------------------------------
-- RLS fechada para escrita do cliente. Tabelas asaas_* so service
-- role. Planos tem leitura publica do preco. Assinaturas de
-- compatibilidade: dono le a propria, ninguem escreve pelo cliente.
-- ------------------------------------------------------------------
do $$
declare
  t text;
  pol record;
  fechadas text[] := array[
    'asaas_clientes', 'asaas_assinaturas', 'asaas_pagamentos',
    'asaas_checkout_intencoes', 'asaas_webhook_eventos',
    'asaas_reconciliacao_fila', 'asaas_presentes'
  ];
begin
  foreach t in array fechadas loop
    execute format('alter table public.%I enable row level security', t);
    for pol in
      select policyname from pg_policies
      where schemaname = 'public' and tablename = t
    loop
      execute format('drop policy if exists %I on public.%I',
                     pol.policyname, t);
    end loop;
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
end $$;

alter table public.asaas_planos enable row level security;
drop policy if exists asaas_planos_select on public.asaas_planos;
create policy asaas_planos_select on public.asaas_planos
  for select to anon, authenticated using (true);
revoke insert, update, delete on public.asaas_planos
  from anon, authenticated;
grant select on public.asaas_planos to anon, authenticated;
grant all on public.asaas_planos to service_role;

do $$
declare
  pol record;
begin
  alter table public.assinaturas enable row level security;
  for pol in
    select policyname from pg_policies
    where schemaname = 'public' and tablename = 'assinaturas'
  loop
    execute format('drop policy if exists %I on public.assinaturas',
                   pol.policyname);
  end loop;
  -- user_id pode nao existir se a tabela antiga tiver outro desenho.
  -- Nesse caso a leitura do dono nao e liberada e a fila operacional
  -- e a conferencia manual do schema real.
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'assinaturas'
      and column_name = 'user_id'
  ) then
    execute 'create policy assinaturas_dono_select
      on public.assinaturas for select to authenticated
      using (user_id = (select auth.uid()))';
    execute 'grant select on public.assinaturas to authenticated';
  end if;
  execute 'revoke all on public.assinaturas from anon';
  execute 'revoke insert, update, delete on public.assinaturas
    from authenticated';
  execute 'grant all on public.assinaturas to service_role';

  alter table public.assinatura_cancelamentos
    enable row level security;
  for pol in
    select policyname from pg_policies
    where schemaname = 'public'
      and tablename = 'assinatura_cancelamentos'
  loop
    execute format(
      'drop policy if exists %I on public.assinatura_cancelamentos',
      pol.policyname);
  end loop;
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'assinatura_cancelamentos'
      and column_name = 'user_id'
  ) then
    execute 'create policy assinatura_cancelamentos_dono_select
      on public.assinatura_cancelamentos for select to authenticated
      using (user_id = (select auth.uid()))';
    execute 'grant select on public.assinatura_cancelamentos
      to authenticated';
  end if;
  execute 'revoke all on public.assinatura_cancelamentos from anon';
  execute 'revoke insert, update, delete
    on public.assinatura_cancelamentos from authenticated';
  execute 'grant all on public.assinatura_cancelamentos to service_role';
end $$;

-- ------------------------------------------------------------------
-- profiles defensivo: se existir com is_premium e plano, o cliente
-- nao escreve nessas colunas. A trava e por privilegio de coluna,
-- entao politica permissiva antiga nao reabre o Premium. As demais
-- colunas continuam editaveis pelo dono, como nome e avatar.
-- ------------------------------------------------------------------
do $$
declare
  colunas_insert text;
  colunas_update text;
  chave text;
  pol record;
begin
  if to_regclass('public.profiles') is null then
    raise notice 'profiles ausente, etapa de profiles pulada';
    return;
  end if;

  select string_agg(quote_ident(column_name), ', ')
    into colunas_insert
  from information_schema.columns
  where table_schema = 'public' and table_name = 'profiles'
    and column_name not in ('is_premium', 'plano')
    and is_generated = 'NEVER';
  select string_agg(quote_ident(column_name), ', ')
    into colunas_update
  from information_schema.columns
  where table_schema = 'public' and table_name = 'profiles'
    and column_name not in ('is_premium', 'plano')
    and is_generated = 'NEVER';

  revoke all on public.profiles from anon;
  revoke insert, update, delete on public.profiles from authenticated;
  if colunas_insert is not null then
    execute format('grant insert (%s) on public.profiles to authenticated',
                   colunas_insert);
  end if;
  if colunas_update is not null then
    execute format('grant update (%s) on public.profiles to authenticated',
                   colunas_update);
  end if;
  grant select on public.profiles to authenticated;
  grant all on public.profiles to service_role;

  select case
    when exists (
      select 1 from information_schema.columns
      where table_schema = 'public' and table_name = 'profiles'
        and column_name = 'id') then 'id'
    when exists (
      select 1 from information_schema.columns
      where table_schema = 'public' and table_name = 'profiles'
        and column_name = 'user_id') then 'user_id'
    else null end
  into chave;

  if chave is not null then
    alter table public.profiles enable row level security;
    for pol in
      select policyname from pg_policies
      where schemaname = 'public' and tablename = 'profiles'
        and policyname like 'profiles_dono_%'
    loop
      execute format('drop policy if exists %I on public.profiles',
                     pol.policyname);
    end loop;
    execute format(
      'create policy profiles_dono_select on public.profiles
       for select to authenticated using (%I = (select auth.uid()))',
      chave);
    execute format(
      'create policy profiles_dono_insert on public.profiles
       for insert to authenticated with check (%I = (select auth.uid()))',
      chave);
    execute format(
      'create policy profiles_dono_update on public.profiles
       for update to authenticated
       using (%I = (select auth.uid()))
       with check (%I = (select auth.uid()))',
      chave, chave);
  end if;
end $$;

-- ------------------------------------------------------------------
-- Schema real para as funcoes, sem presumir coluna. Somente
-- service role executa.
-- ------------------------------------------------------------------
create or replace function public.asaas_schema_info()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_object_agg(tabela, colunas), '{}'::jsonb)
  from (
    select table_name as tabela,
           jsonb_agg(column_name order by ordinal_position) as colunas
    from information_schema.columns
    where table_schema = 'public'
      and table_name in ('assinaturas', 'profiles',
                         'assinatura_cancelamentos')
    group by table_name
  ) s;
$$;
revoke all on function public.asaas_schema_info()
  from public, anon, authenticated;
grant execute on function public.asaas_schema_info() to service_role;

commit;
notify pgrst, 'reload schema';
