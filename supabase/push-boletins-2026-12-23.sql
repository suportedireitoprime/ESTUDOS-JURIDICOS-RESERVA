-- Push dos boletins, regra 536, ordem de Wesley em 2026-12-23.
-- Banco Estudos na VPS, conteiner estudos-db. Nunca supabase-db.
-- Categoria Boletins nas configuracoes de notificacao: Leis 9h,
-- Concursos 20h e Noticias 21h, ligados por padrao para quem
-- permitiu push, desligado respeitado na conta.
-- Historico com trava de um push por pessoa por boletim.

alter table public.user_reminder_preferences
  add column if not exists boletim_leis_push boolean not null default true,
  add column if not exists boletim_concursos_push boolean not null default true,
  add column if not exists boletim_noticias_push boolean not null default true;

create table if not exists public.boletim_push_envios (
  id uuid primary key default gen_random_uuid(),
  boletim_id uuid not null references public.boletins_juridicos(id) on delete cascade,
  user_id uuid not null,
  tipo text not null check (tipo in ('juridico', 'concursos', 'noticias')),
  status text not null default 'pendente'
    check (status in ('pendente', 'enviado', 'falho')),
  titulo text not null default '',
  corpo text not null default '',
  imagem_url text not null default '',
  deep_link text not null default '',
  erro text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (boletim_id, user_id)
);

create index if not exists boletim_push_envios_criado_idx
  on public.boletim_push_envios (created_at desc);
create index if not exists boletim_push_envios_tipo_idx
  on public.boletim_push_envios (tipo, created_at desc);

alter table public.boletim_push_envios enable row level security;

drop policy if exists boletim_push_envios_select_dono
  on public.boletim_push_envios;
create policy boletim_push_envios_select_dono
  on public.boletim_push_envios
  for select
  using (user_id = (select auth.uid()));

-- Resumo agregado para a configuracao e o admin, sem token e sem
-- identificar pessoa: ultimo boletim com push, pessoas, entregues
-- e falhos. So contagem, por isso security definer com leitura
-- restrita a quem esta logado.
create or replace function public.boletim_push_resumo()
returns table (
  boletim_id uuid,
  tipo text,
  titulo text,
  ultimo_envio timestamptz,
  pessoas bigint,
  entregues bigint,
  falhos bigint
)
language sql
security definer
set search_path = public
as $$
  with ultimo as (
    select e.boletim_id
    from public.boletim_push_envios e
    order by e.created_at desc
    limit 1
  )
  select
    e.boletim_id,
    e.tipo,
    max(e.titulo),
    max(e.created_at),
    count(distinct e.user_id),
    count(*) filter (where e.status = 'enviado'),
    count(*) filter (where e.status = 'falho')
  from public.boletim_push_envios e
  join ultimo u on u.boletim_id = e.boletim_id
  group by e.boletim_id, e.tipo;
$$;

revoke all on function public.boletim_push_resumo() from public;
grant execute on function public.boletim_push_resumo() to authenticated;
grant execute on function public.boletim_push_resumo() to service_role;
