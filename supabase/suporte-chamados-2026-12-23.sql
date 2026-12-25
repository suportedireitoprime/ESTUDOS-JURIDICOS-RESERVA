-- Suporte com chamado e conversa em tempo real, regra 516.
-- Usuario abre chamado, conversa com a equipe e recebe e-mail de
-- recebimento e de resposta. Admin ve todos os chamados em Funcoes
-- Admin, responde na mesma conversa e muda o status.
-- Escrita somente pelas RPC abaixo: o cliente nunca escolhe dono,
-- autor, destinatario de e-mail nem contador de nao lidas.

begin;

create table if not exists public.suporte_chamados (
  id uuid primary key default gen_random_uuid(),
  numero bigint generated always as identity unique,
  user_id uuid not null references auth.users(id) on delete cascade,
  email text not null,
  nome text not null default '',
  assunto text not null check (char_length(btrim(assunto)) between 1 and 100),
  status text not null default 'aberto'
    check (status in ('aberto', 'em_atendimento', 'aguardando_usuario', 'resolvido', 'fechado')),
  ultima_mensagem_em timestamptz not null default now(),
  ultima_mensagem_resumo text not null default '',
  nao_lidas_usuario integer not null default 0 check (nao_lidas_usuario >= 0),
  nao_lidas_admin integer not null default 0 check (nao_lidas_admin >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  resolvido_em timestamptz
);

create table if not exists public.suporte_mensagens (
  id uuid primary key default gen_random_uuid(),
  chamado_id uuid not null references public.suporte_chamados(id) on delete cascade,
  autor_id uuid references auth.users(id) on delete set null,
  autor_tipo text not null check (autor_tipo in ('usuario', 'admin', 'sistema')),
  mensagem text not null check (char_length(btrim(mensagem)) between 1 and 4000),
  created_at timestamptz not null default now(),
  lida_em timestamptz
);

create table if not exists public.suporte_email_fila (
  id uuid primary key default gen_random_uuid(),
  chamado_id uuid not null references public.suporte_chamados(id) on delete cascade,
  mensagem_id uuid references public.suporte_mensagens(id) on delete cascade,
  tipo text not null check (tipo in ('recebido', 'novo_chamado_admin', 'resposta', 'nova_mensagem_admin')),
  destinatario text not null,
  status text not null default 'pendente'
    check (status in ('pendente', 'enviando', 'enviado', 'erro')),
  tentativas integer not null default 0 check (tentativas >= 0),
  erro_resumido text,
  created_at timestamptz not null default now(),
  enviado_em timestamptz,
  unique (mensagem_id, tipo)
);

create index if not exists suporte_chamados_user_idx
  on public.suporte_chamados (user_id, ultima_mensagem_em desc);
create index if not exists suporte_chamados_status_idx
  on public.suporte_chamados (status, ultima_mensagem_em desc);
create index if not exists suporte_mensagens_chamado_idx
  on public.suporte_mensagens (chamado_id, created_at);
create index if not exists suporte_email_fila_pendente_idx
  on public.suporte_email_fila (status, created_at)
  where status in ('pendente', 'erro');

alter table public.suporte_chamados enable row level security;
alter table public.suporte_mensagens enable row level security;
alter table public.suporte_email_fila enable row level security;

revoke all on public.suporte_chamados from anon, authenticated;
revoke all on public.suporte_mensagens from anon, authenticated;
revoke all on public.suporte_email_fila from anon, authenticated;
grant select on public.suporte_chamados to authenticated;
grant select on public.suporte_mensagens to authenticated;
grant all on public.suporte_chamados to service_role;
grant all on public.suporte_mensagens to service_role;
grant all on public.suporte_email_fila to service_role;

drop policy if exists suporte_chamados_select_dono_admin on public.suporte_chamados;
create policy suporte_chamados_select_dono_admin
  on public.suporte_chamados for select to authenticated
  using (user_id = (select auth.uid()) or public.is_admin_user_estudos());

drop policy if exists suporte_mensagens_select_dono_admin on public.suporte_mensagens;
create policy suporte_mensagens_select_dono_admin
  on public.suporte_mensagens for select to authenticated
  using (
    exists (
      select 1 from public.suporte_chamados c
      where c.id = chamado_id
        and (c.user_id = (select auth.uid()) or public.is_admin_user_estudos())
    )
  );

-- Realtime respeita a RLS acima: dono so recebe o proprio chamado e
-- admin recebe todos. Replica identity full entrega update completo.
alter table public.suporte_chamados replica identity full;
alter table public.suporte_mensagens replica identity full;
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public'
        and tablename = 'suporte_chamados'
    ) then
      alter publication supabase_realtime add table public.suporte_chamados;
    end if;
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public'
        and tablename = 'suporte_mensagens'
    ) then
      alter publication supabase_realtime add table public.suporte_mensagens;
    end if;
  end if;
end $$;

create or replace function public.suporte_abrir_chamado_estudos(
  p_assunto text,
  p_mensagem text
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $$
declare
  v_user auth.users%rowtype;
  v_chamado public.suporte_chamados%rowtype;
  v_mensagem public.suporte_mensagens%rowtype;
  v_assunto text := btrim(coalesce(p_assunto, ''));
  v_texto text := btrim(coalesce(p_mensagem, ''));
  v_nome text;
begin
  if auth.uid() is null then
    raise exception 'login_required: Entre na sua conta para falar com o suporte.'
      using errcode = '42501';
  end if;
  if char_length(v_assunto) < 1 or char_length(v_assunto) > 100 then
    raise exception 'assunto_invalido: Escreva um assunto de ate 100 caracteres.'
      using errcode = '22023';
  end if;
  if char_length(v_texto) < 1 or char_length(v_texto) > 4000 then
    raise exception 'mensagem_invalida: Escreva uma mensagem de ate 4000 caracteres.'
      using errcode = '22023';
  end if;

  select * into v_user from auth.users where id = auth.uid();
  if not found or coalesce(v_user.email, '') = '' then
    raise exception 'conta_sem_email: Sua conta nao tem e-mail para retorno do suporte.'
      using errcode = '42501';
  end if;
  v_nome := coalesce(
    nullif(btrim(v_user.raw_user_meta_data ->> 'full_name'), ''),
    nullif(btrim(v_user.raw_user_meta_data ->> 'name'), ''),
    split_part(v_user.email, '@', 1)
  );

  insert into public.suporte_chamados (
    user_id, email, nome, assunto, status,
    ultima_mensagem_em, ultima_mensagem_resumo, nao_lidas_admin
  ) values (
    v_user.id, lower(v_user.email), v_nome, v_assunto, 'aberto',
    now(), left(v_texto, 180), 1
  ) returning * into v_chamado;

  insert into public.suporte_mensagens (chamado_id, autor_id, autor_tipo, mensagem)
  values (v_chamado.id, v_user.id, 'usuario', v_texto)
  returning * into v_mensagem;

  insert into public.suporte_email_fila (chamado_id, mensagem_id, tipo, destinatario)
  values
    (v_chamado.id, v_mensagem.id, 'recebido', lower(v_user.email)),
    (v_chamado.id, v_mensagem.id, 'novo_chamado_admin', 'wn7corporation@gmail.com')
  on conflict (mensagem_id, tipo) do nothing;

  -- Tabela antiga continua como historico simples, sem ser a conversa.
  insert into public.mensagens_suporte (user_id, email, assunto, mensagem)
  values (v_user.id, lower(v_user.email), v_assunto, v_texto);

  return to_jsonb(v_chamado);
end;
$$;

create or replace function public.suporte_enviar_mensagem_estudos(
  p_chamado_id uuid,
  p_mensagem text
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $$
declare
  v_chamado public.suporte_chamados%rowtype;
  v_mensagem public.suporte_mensagens%rowtype;
  v_texto text := btrim(coalesce(p_mensagem, ''));
  v_admin boolean := public.is_admin_user_estudos();
  v_tipo text;
begin
  if auth.uid() is null then
    raise exception 'login_required: Entre na sua conta para falar com o suporte.'
      using errcode = '42501';
  end if;
  if char_length(v_texto) < 1 or char_length(v_texto) > 4000 then
    raise exception 'mensagem_invalida: Escreva uma mensagem de ate 4000 caracteres.'
      using errcode = '22023';
  end if;

  select * into v_chamado
  from public.suporte_chamados
  where id = p_chamado_id
  for update;
  if not found or (v_chamado.user_id <> auth.uid() and not v_admin) then
    raise exception 'chamado_nao_encontrado: Chamado nao encontrado.'
      using errcode = '42501';
  end if;
  if v_chamado.status = 'fechado' and not v_admin then
    raise exception 'chamado_fechado: Este chamado foi fechado. Abra um novo chamado.'
      using errcode = '22023';
  end if;

  v_tipo := case when v_admin and v_chamado.user_id <> auth.uid()
                 then 'admin' else 'usuario' end;

  insert into public.suporte_mensagens (chamado_id, autor_id, autor_tipo, mensagem)
  values (v_chamado.id, auth.uid(), v_tipo, v_texto)
  returning * into v_mensagem;

  update public.suporte_chamados
  set ultima_mensagem_em = v_mensagem.created_at,
      ultima_mensagem_resumo = left(v_texto, 180),
      updated_at = now(),
      status = case
        when v_tipo = 'admin' then 'aguardando_usuario'
        when status in ('resolvido', 'fechado', 'aguardando_usuario') then 'aberto'
        else status
      end,
      resolvido_em = case when v_tipo = 'usuario' then null else resolvido_em end,
      nao_lidas_usuario = case when v_tipo = 'admin'
                               then nao_lidas_usuario + 1 else nao_lidas_usuario end,
      nao_lidas_admin = case when v_tipo = 'usuario'
                             then nao_lidas_admin + 1 else nao_lidas_admin end
  where id = v_chamado.id
  returning * into v_chamado;

  if v_tipo = 'admin' then
    insert into public.suporte_email_fila (chamado_id, mensagem_id, tipo, destinatario)
    values (v_chamado.id, v_mensagem.id, 'resposta', v_chamado.email)
    on conflict (mensagem_id, tipo) do nothing;
  else
    insert into public.suporte_email_fila (chamado_id, mensagem_id, tipo, destinatario)
    values (v_chamado.id, v_mensagem.id, 'nova_mensagem_admin', 'wn7corporation@gmail.com')
    on conflict (mensagem_id, tipo) do nothing;
  end if;

  return jsonb_build_object(
    'mensagem', to_jsonb(v_mensagem),
    'chamado', to_jsonb(v_chamado)
  );
end;
$$;

create or replace function public.suporte_marcar_lido_estudos(p_chamado_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $$
declare
  v_chamado public.suporte_chamados%rowtype;
  v_admin boolean := public.is_admin_user_estudos();
begin
  select * into v_chamado
  from public.suporte_chamados where id = p_chamado_id for update;
  if not found or (v_chamado.user_id <> auth.uid() and not v_admin) then
    raise exception 'chamado_nao_encontrado: Chamado nao encontrado.'
      using errcode = '42501';
  end if;

  update public.suporte_mensagens
  set lida_em = coalesce(lida_em, now())
  where chamado_id = p_chamado_id
    and autor_tipo = case when v_admin and v_chamado.user_id <> auth.uid()
                          then 'usuario' else 'admin' end
    and lida_em is null;

  update public.suporte_chamados
  set nao_lidas_usuario = case when v_admin and user_id <> auth.uid()
                               then nao_lidas_usuario else 0 end,
      nao_lidas_admin = case when v_admin and user_id <> auth.uid()
                             then 0 else nao_lidas_admin end,
      updated_at = now()
  where id = p_chamado_id
  returning * into v_chamado;
  return to_jsonb(v_chamado);
end;
$$;

create or replace function public.suporte_alterar_status_estudos(
  p_chamado_id uuid,
  p_status text
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $$
declare
  v_chamado public.suporte_chamados%rowtype;
begin
  perform public.exigir_admin_estudos();
  if p_status not in ('aberto', 'em_atendimento', 'aguardando_usuario', 'resolvido', 'fechado') then
    raise exception 'status_invalido: Status de chamado invalido.'
      using errcode = '22023';
  end if;
  update public.suporte_chamados
  set status = p_status,
      updated_at = now(),
      resolvido_em = case when p_status in ('resolvido', 'fechado')
                          then coalesce(resolvido_em, now()) else null end
  where id = p_chamado_id
  returning * into v_chamado;
  if not found then
    raise exception 'chamado_nao_encontrado: Chamado nao encontrado.'
      using errcode = '42501';
  end if;
  return to_jsonb(v_chamado);
end;
$$;

revoke all on function public.suporte_abrir_chamado_estudos(text, text) from public, anon;
revoke all on function public.suporte_enviar_mensagem_estudos(uuid, text) from public, anon;
revoke all on function public.suporte_marcar_lido_estudos(uuid) from public, anon;
revoke all on function public.suporte_alterar_status_estudos(uuid, text) from public, anon;
grant execute on function public.suporte_abrir_chamado_estudos(text, text) to authenticated, service_role;
grant execute on function public.suporte_enviar_mensagem_estudos(uuid, text) to authenticated, service_role;
grant execute on function public.suporte_marcar_lido_estudos(uuid) to authenticated, service_role;
grant execute on function public.suporte_alterar_status_estudos(uuid, text) to authenticated, service_role;

notify pgrst, 'reload schema';

commit;
