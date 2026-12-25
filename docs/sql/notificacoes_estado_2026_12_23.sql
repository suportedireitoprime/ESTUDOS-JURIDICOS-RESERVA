-- Bolinha do sino, regra 470: estado por pessoa e notificacao.
begin;
create table if not exists public.notificacoes_estado (
 user_id uuid not null references auth.users(id) on delete cascade,
 item_id text not null check (item_id ~ '^(noticia|boletim):[A-Za-z0-9._-]{1,120}$'),
 estado text not null check (estado in ('lida','apagada')),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 primary key(user_id,item_id)
);
alter table public.notificacoes_estado enable row level security;
drop policy if exists notificacoes_dono_select on public.notificacoes_estado;
drop policy if exists notificacoes_dono_insert on public.notificacoes_estado;
drop policy if exists notificacoes_dono_update on public.notificacoes_estado;
drop policy if exists notificacoes_dono_delete on public.notificacoes_estado;
create policy notificacoes_dono_select on public.notificacoes_estado for select to authenticated using(user_id=(select auth.uid()));
create policy notificacoes_dono_insert on public.notificacoes_estado for insert to authenticated with check(user_id=(select auth.uid()));
create policy notificacoes_dono_update on public.notificacoes_estado for update to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()));
create policy notificacoes_dono_delete on public.notificacoes_estado for delete to authenticated using(user_id=(select auth.uid()));
revoke all on public.notificacoes_estado from anon;
grant select,insert,update,delete on public.notificacoes_estado to authenticated;
grant all on public.notificacoes_estado to service_role;
commit;
