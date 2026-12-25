-- Lei Seca na conta, ordem de Wesley em 2026-12-23.
-- Uma linha por pessoa, lei e artigo: favorito, plays e
-- recente. Em Alta soma todos os usuarios pela funcao
-- agregada, sem expor quem ouviu. A tabela lei_seca_progresso
-- que ja existe e das licoes e trilhas, nao do audio, por
-- isso o nome proprio lei_seca_audio_progresso.
begin;

create table if not exists public.lei_seca_audio_progresso (
  user_id uuid not null references auth.users(id) on delete cascade,
  slug text not null check (slug ~ '^[a-z0-9][a-z0-9-]{0,120}$'),
  artigo text not null check (char_length(artigo) between 1 and 24),
  favorito boolean not null default false,
  plays integer not null default 0 check (plays >= 0),
  ultimo_play_em timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, slug, artigo)
);

create index if not exists lei_seca_audio_progresso_artigo_idx
  on public.lei_seca_audio_progresso (slug, artigo);
create index if not exists lei_seca_audio_progresso_recentes_idx
  on public.lei_seca_audio_progresso (user_id, ultimo_play_em desc nulls last);

alter table public.lei_seca_audio_progresso enable row level security;

drop policy if exists lei_seca_audio_dono_select on public.lei_seca_audio_progresso;
drop policy if exists lei_seca_audio_dono_insert on public.lei_seca_audio_progresso;
drop policy if exists lei_seca_audio_dono_update on public.lei_seca_audio_progresso;
drop policy if exists lei_seca_audio_dono_delete on public.lei_seca_audio_progresso;
create policy lei_seca_audio_dono_select on public.lei_seca_audio_progresso
  for select to authenticated using (user_id = (select auth.uid()));
create policy lei_seca_audio_dono_insert on public.lei_seca_audio_progresso
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy lei_seca_audio_dono_update on public.lei_seca_audio_progresso
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy lei_seca_audio_dono_delete on public.lei_seca_audio_progresso
  for delete to authenticated using (user_id = (select auth.uid()));

revoke all on public.lei_seca_audio_progresso from anon;
grant select, insert, update, delete on public.lei_seca_audio_progresso to authenticated;
grant all on public.lei_seca_audio_progresso to service_role;

-- Play atomico: soma 1 e marca recente, sem corrida entre aparelhos.
create or replace function public.lei_seca_audio_registrar_play(
  p_slug text,
  p_artigo text
)
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'sem sessao';
  end if;
  insert into public.lei_seca_audio_progresso
    (user_id, slug, artigo, plays, ultimo_play_em, updated_at)
  values (auth.uid(), p_slug, p_artigo, 1, now(), now())
  on conflict (user_id, slug, artigo) do update
    set plays = public.lei_seca_audio_progresso.plays + 1,
        ultimo_play_em = now(),
        updated_at = now();
end;
$$;
revoke all on function public.lei_seca_audio_registrar_play(text, text) from public, anon;
grant execute on function public.lei_seca_audio_registrar_play(text, text) to authenticated;

-- Em Alta: soma de TODOS os usuarios, so agregado por artigo.
-- Security definer le a tabela inteira, mas devolve apenas
-- slug, artigo, ouvintes e plays, nunca user_id.
create or replace function public.lei_seca_audio_em_alta(
  p_limite integer default 25
)
returns table (slug text, artigo text, ouvintes bigint, plays bigint)
language sql
security definer
set search_path = public
as $$
  select slug,
         artigo,
         count(*) filter (where plays > 0) as ouvintes,
         coalesce(sum(plays), 0)::bigint as plays
  from public.lei_seca_audio_progresso
  where plays > 0
  group by slug, artigo
  order by sum(plays) desc, count(*) desc, slug, artigo
  limit least(100, greatest(1, coalesce(p_limite, 25)));
$$;
revoke all on function public.lei_seca_audio_em_alta(integer) from public, anon;
grant execute on function public.lei_seca_audio_em_alta(integer) to authenticated;

commit;
