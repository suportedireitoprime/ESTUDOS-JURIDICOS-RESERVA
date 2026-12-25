-- Estrutura generica de progresso, ordem de Wesley em
-- 2026-12-23. Uma linha por pessoa, funcao e chave, para
-- qualquer funcao do Estudos montar a folha de estrutura
-- com percentual, concluida, favorito e aberturas salvos
-- na conta. Em Alta soma todos os usuarios pela funcao
-- agregada, sem expor quem abriu. Nada de conteudo aqui:
-- item sem conteudo e estado aguardando no aplicativo,
-- nunca linha inventada nesta tabela.
begin;

-- Backup da tabela relacionada se ela ja existir de uma
-- rodada anterior, antes de qualquer escrita. Na primeira
-- aplicacao a tabela nao existe e nenhum backup e criado.
do $$
begin
  if to_regclass('public.estruturas_progresso_conta') is not null then
    execute 'create table if not exists '
      || 'public.estruturas_progresso_conta_bkp_20261223 as '
      || 'select * from public.estruturas_progresso_conta';
  end if;
end $$;

create table if not exists public.estruturas_progresso_conta (
  user_id uuid not null references auth.users(id) on delete cascade,
  funcao text not null check (char_length(funcao) between 1 and 160),
  chave text not null check (char_length(chave) between 1 and 160),
  percentual integer not null default 0 check (percentual between 0 and 100),
  concluida boolean not null default false,
  favorito boolean not null default false,
  aberturas integer not null default 0 check (aberturas >= 0),
  ultimo_acesso_em timestamptz,
  primary key (user_id, funcao, chave)
);

create index if not exists estruturas_progresso_funcao_chave_idx
  on public.estruturas_progresso_conta (funcao, chave);
create index if not exists estruturas_progresso_recentes_idx
  on public.estruturas_progresso_conta
    (user_id, funcao, ultimo_acesso_em desc nulls last);

alter table public.estruturas_progresso_conta enable row level security;

drop policy if exists estruturas_progresso_dono_select
  on public.estruturas_progresso_conta;
drop policy if exists estruturas_progresso_dono_insert
  on public.estruturas_progresso_conta;
drop policy if exists estruturas_progresso_dono_update
  on public.estruturas_progresso_conta;
drop policy if exists estruturas_progresso_dono_delete
  on public.estruturas_progresso_conta;
create policy estruturas_progresso_dono_select
  on public.estruturas_progresso_conta
  for select to authenticated using (user_id = (select auth.uid()));
create policy estruturas_progresso_dono_insert
  on public.estruturas_progresso_conta
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy estruturas_progresso_dono_update
  on public.estruturas_progresso_conta
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy estruturas_progresso_dono_delete
  on public.estruturas_progresso_conta
  for delete to authenticated using (user_id = (select auth.uid()));

revoke all on public.estruturas_progresso_conta from anon;
-- O default ACL do banco concede tudo a authenticated na
-- criacao, por isso revoga e concede so o CRUD do dono.
revoke all on public.estruturas_progresso_conta from authenticated;
grant select, insert, update, delete
  on public.estruturas_progresso_conta to authenticated;
grant all on public.estruturas_progresso_conta to service_role;

-- Em Alta: soma de TODOS os usuarios da funcao, so agregado
-- por chave. Security definer le a tabela inteira, mas
-- devolve apenas chave e contagens, nunca user_id.
create or replace function public.estruturas_em_alta(
  p_funcao text
)
returns table (
  chave text,
  aberturas bigint,
  pessoas bigint,
  concluidas bigint,
  favoritos bigint
)
language sql
security definer
set search_path = public
as $$
  select chave,
         coalesce(sum(aberturas), 0)::bigint as aberturas,
         count(*) filter (where aberturas > 0) as pessoas,
         count(*) filter (where concluida) as concluidas,
         count(*) filter (where favorito) as favoritos
  from public.estruturas_progresso_conta
  where funcao = p_funcao
    and (aberturas > 0 or concluida or favorito)
  group by chave
  order by sum(aberturas) desc, count(*) desc, chave
  limit 100;
$$;
revoke all on function public.estruturas_em_alta(text) from public, anon;
grant execute on function public.estruturas_em_alta(text)
  to authenticated, service_role;

commit;
