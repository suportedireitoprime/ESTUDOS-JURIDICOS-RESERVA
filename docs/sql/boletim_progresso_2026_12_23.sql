-- Progresso e visto completo dos boletins, regra 533 emenda
-- de Wesley em 2026-12-23 as 21:43. Progresso por conta e
-- aparelho, retomar onde parou, selo Visto so ao completar a
-- ultima cena ou 90 por cento das cenas.
-- Tambem corrige a trava de item_id: as chaves boletim-aviso:
-- e boletim-visto: nao cabiam no padrao antigo e a gravacao
-- na conta falhava em silencio, so o aparelho guardava.
begin;
create table if not exists public.boletim_progresso (
  user_id uuid not null references auth.users(id) on delete cascade,
  boletim_id text not null check (boletim_id ~ '^[A-Za-z0-9._-]{1,120}$'),
  cena_atual integer not null default 0 check (cena_atual >= 0),
  total_cenas integer not null default 0 check (total_cenas >= 0),
  cenas_concluidas integer[] not null default '{}',
  completo boolean not null default false,
  atualizado_em timestamptz not null default now(),
  primary key (user_id, boletim_id)
);
alter table public.boletim_progresso enable row level security;
drop policy if exists boletim_progresso_dono_select on public.boletim_progresso;
drop policy if exists boletim_progresso_dono_insert on public.boletim_progresso;
drop policy if exists boletim_progresso_dono_update on public.boletim_progresso;
drop policy if exists boletim_progresso_dono_delete on public.boletim_progresso;
create policy boletim_progresso_dono_select on public.boletim_progresso
  for select to authenticated using (user_id = (select auth.uid()));
create policy boletim_progresso_dono_insert on public.boletim_progresso
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy boletim_progresso_dono_update on public.boletim_progresso
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy boletim_progresso_dono_delete on public.boletim_progresso
  for delete to authenticated using (user_id = (select auth.uid()));
revoke all on public.boletim_progresso from anon;
grant select, insert, update, delete on public.boletim_progresso to authenticated;
grant all on public.boletim_progresso to service_role;

alter table public.notificacoes_estado
  drop constraint if exists notificacoes_estado_item_id_check;
alter table public.notificacoes_estado
  add constraint notificacoes_estado_item_id_check
  check (item_id ~ '^(noticia|boletim|boletim-aviso|boletim-visto):[A-Za-z0-9._-]{1,120}$');
commit;
