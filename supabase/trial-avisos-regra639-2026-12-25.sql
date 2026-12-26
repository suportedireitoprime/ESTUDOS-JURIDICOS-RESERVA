-- Avisos do teste de 3 dias, regra 639, ordem de Wesley em
-- 2026-12-25: push e e-mail persuasivos em cada dia do teste,
-- trava contra duplicar e nada para quem ja assinou.
-- Preparado, nao ativado: aplicar com backup antes e contagem
-- de volta, teste de e-mail para Wesley antes de cliente, push
-- so depois dos arquivos do Firebase. Cron nasce desligado
-- neste arquivo, religar so com ordem expressa.
begin;

create table if not exists public.trial_avisos_estudos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  dia int not null check (dia in (1, 2, 3)),
  canal text not null check (canal in ('push', 'email')),
  status text not null default 'pendente'
    check (status in ('pendente', 'enviando', 'enviado', 'erro', 'ignorado')),
  tentativas int not null default 0,
  erro_resumido text,
  criado_em timestamptz not null default now(),
  enviado_em timestamptz,
  unique (user_id, dia, canal)
);

create index if not exists trial_avisos_estudos_status_idx
  on public.trial_avisos_estudos (status, criado_em);

alter table public.trial_avisos_estudos enable row level security;
revoke all on public.trial_avisos_estudos
  from public, anon, authenticated;
grant select, insert, update, delete
  on public.trial_avisos_estudos to service_role;

commit;
