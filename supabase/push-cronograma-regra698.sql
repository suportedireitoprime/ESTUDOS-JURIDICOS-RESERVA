-- Push cronograma da pessoa, regra 698, ordem de Wesley em
-- 2026-12-31: notificacao de continuar livro, estudo, licao,
-- revisao, resumo, audiobook e Radar, no horario da pessoa,
-- piloto so na conta dele. Tabela nova com RLS, regra 545:
-- dono le e escreve so a propria linha, anon nada, service
-- role opera o disparo. Trava contra duplicar fica em
-- push_envios_gerais, automation_key cronograma tipo e dia,
-- indice unico ja provado na regra 697.

create table if not exists public.push_cronograma_pessoa (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  tipo text not null check (tipo in (
    'continuar_livro',
    'continuar_estudo',
    'licao_dia',
    'revisao_vencida',
    'resumo_dia',
    'audiobook',
    'radar_novidade'
  )),
  ativo boolean not null default true,
  horario time not null,
  timezone text not null default 'America/Sao_Paulo',
  piloto boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, tipo)
);

create index if not exists push_cronograma_pessoa_user_idx
  on public.push_cronograma_pessoa (user_id);
create index if not exists push_cronograma_pessoa_ativo_idx
  on public.push_cronograma_pessoa (ativo, piloto, horario);

alter table public.push_cronograma_pessoa enable row level security;

revoke all on public.push_cronograma_pessoa from public, anon;
revoke truncate, references, trigger
  on public.push_cronograma_pessoa from authenticated;
grant select, insert, update, delete
  on public.push_cronograma_pessoa to authenticated;
grant all on public.push_cronograma_pessoa to service_role;

drop policy if exists push_cronograma_dono_select
  on public.push_cronograma_pessoa;
create policy push_cronograma_dono_select
  on public.push_cronograma_pessoa
  for select to authenticated
  using (auth.uid() = user_id);

drop policy if exists push_cronograma_dono_insert
  on public.push_cronograma_pessoa;
create policy push_cronograma_dono_insert
  on public.push_cronograma_pessoa
  for insert to authenticated
  with check (auth.uid() = user_id and piloto = false);

drop policy if exists push_cronograma_dono_update
  on public.push_cronograma_pessoa;
create policy push_cronograma_dono_update
  on public.push_cronograma_pessoa
  for update to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Piloto so o servidor liga ou desliga, a pessoa mexe em
-- ativo e horario sem se colocar no piloto sozinha.
create or replace function public.push_cronograma_preserva_piloto()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if current_user <> 'service_role'
     and coalesce(auth.role(), '') <> 'service_role' then
    new.piloto := old.piloto;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

revoke all on function public.push_cronograma_preserva_piloto()
  from public, anon, authenticated;

drop trigger if exists push_cronograma_preserva_piloto_trg
  on public.push_cronograma_pessoa;
create trigger push_cronograma_preserva_piloto_trg
  before update on public.push_cronograma_pessoa
  for each row
  execute function public.push_cronograma_preserva_piloto();

drop policy if exists push_cronograma_dono_delete
  on public.push_cronograma_pessoa;
create policy push_cronograma_dono_delete
  on public.push_cronograma_pessoa
  for delete to authenticated
  using (auth.uid() = user_id);
