-- Audiobooks na conta, ordem de Wesley em 2026-12-23.
-- Uma linha por pessoa e obra: favorito, recente, progresso,
-- plays e segundos ouvidos. Em Alta soma todos os usuarios
-- pela funcao agregada, sem expor quem ouviu.
begin;

create table if not exists public.audiobooks_progresso (
  user_id uuid not null references auth.users(id) on delete cascade,
  slug text not null check (slug ~ '^[a-z0-9][a-z0-9-]{0,120}$'),
  favorito boolean not null default false,
  posicao_segundos numeric not null default 0 check (posicao_segundos >= 0),
  duracao_segundos numeric not null default 0 check (duracao_segundos >= 0),
  percentual numeric not null default 0 check (percentual >= 0 and percentual <= 1),
  plays integer not null default 0 check (plays >= 0),
  segundos_ouvidos numeric not null default 0 check (segundos_ouvidos >= 0),
  concluido boolean not null default false,
  ultimo_play_em timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, slug)
);

create index if not exists audiobooks_progresso_slug_idx
  on public.audiobooks_progresso (slug);
create index if not exists audiobooks_progresso_recentes_idx
  on public.audiobooks_progresso (user_id, ultimo_play_em desc nulls last);

alter table public.audiobooks_progresso enable row level security;

drop policy if exists audiobooks_dono_select on public.audiobooks_progresso;
drop policy if exists audiobooks_dono_insert on public.audiobooks_progresso;
drop policy if exists audiobooks_dono_update on public.audiobooks_progresso;
drop policy if exists audiobooks_dono_delete on public.audiobooks_progresso;
create policy audiobooks_dono_select on public.audiobooks_progresso
  for select to authenticated using (user_id = (select auth.uid()));
create policy audiobooks_dono_insert on public.audiobooks_progresso
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy audiobooks_dono_update on public.audiobooks_progresso
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy audiobooks_dono_delete on public.audiobooks_progresso
  for delete to authenticated using (user_id = (select auth.uid()));

revoke all on public.audiobooks_progresso from anon;
grant select, insert, update, delete on public.audiobooks_progresso to authenticated;
grant all on public.audiobooks_progresso to service_role;

-- Play atomico: soma 1 e marca recente, sem corrida entre aparelhos.
create or replace function public.audiobooks_registrar_play(p_slug text)
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'sem sessao';
  end if;
  insert into public.audiobooks_progresso (user_id, slug, plays, ultimo_play_em, updated_at)
  values (auth.uid(), p_slug, 1, now(), now())
  on conflict (user_id, slug) do update
    set plays = public.audiobooks_progresso.plays + 1,
        ultimo_play_em = now(),
        updated_at = now();
end;
$$;
revoke all on function public.audiobooks_registrar_play(text) from public, anon;
grant execute on function public.audiobooks_registrar_play(text) to authenticated;

-- Progresso atomico: guarda posicao e soma os segundos ouvidos
-- desde o ultimo registro, teto de 120s por chamada contra abuso.
create or replace function public.audiobooks_registrar_progresso(
  p_slug text,
  p_posicao_segundos numeric,
  p_duracao_segundos numeric,
  p_segundos_ouvidos numeric default 0
)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_percentual numeric := case
    when coalesce(p_duracao_segundos, 0) > 0
      then least(1, greatest(0, coalesce(p_posicao_segundos, 0) / p_duracao_segundos))
    else 0 end;
  v_ouvidos numeric := least(120, greatest(0, coalesce(p_segundos_ouvidos, 0)));
begin
  if auth.uid() is null then
    raise exception 'sem sessao';
  end if;
  insert into public.audiobooks_progresso (
    user_id, slug, posicao_segundos, duracao_segundos, percentual,
    segundos_ouvidos, concluido, ultimo_play_em, updated_at)
  values (
    auth.uid(), p_slug, greatest(0, coalesce(p_posicao_segundos, 0)),
    greatest(0, coalesce(p_duracao_segundos, 0)), v_percentual,
    v_ouvidos, v_percentual >= 0.99, now(), now())
  on conflict (user_id, slug) do update
    set posicao_segundos = excluded.posicao_segundos,
        duracao_segundos = excluded.duracao_segundos,
        percentual = excluded.percentual,
        segundos_ouvidos = public.audiobooks_progresso.segundos_ouvidos + v_ouvidos,
        concluido = excluded.concluido,
        ultimo_play_em = now(),
        updated_at = now();
end;
$$;
revoke all on function public.audiobooks_registrar_progresso(text, numeric, numeric, numeric) from public, anon;
grant execute on function public.audiobooks_registrar_progresso(text, numeric, numeric, numeric) to authenticated;

-- Em Alta: soma de TODOS os usuarios, so agregado por obra.
-- Security definer le a tabela inteira, mas devolve apenas slug,
-- ouvintes, plays e segundos, nunca user_id nem linha de pessoa.
create or replace function public.audiobooks_em_alta(p_limite integer default 25)
returns table (slug text, ouvintes bigint, plays bigint, segundos_ouvidos numeric)
language sql
security definer
set search_path = public
as $$
  select slug,
         count(*) filter (where plays > 0) as ouvintes,
         coalesce(sum(plays), 0)::bigint as plays,
         coalesce(sum(segundos_ouvidos), 0) as segundos_ouvidos
  from public.audiobooks_progresso
  where plays > 0 or segundos_ouvidos > 0
  group by slug
  order by sum(plays) desc, sum(segundos_ouvidos) desc, slug
  limit least(100, greatest(1, coalesce(p_limite, 25)));
$$;
revoke all on function public.audiobooks_em_alta(integer) from public, anon;
grant execute on function public.audiobooks_em_alta(integer) to authenticated;

commit;
