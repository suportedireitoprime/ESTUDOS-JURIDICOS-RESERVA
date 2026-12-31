-- Auditoria completa Estudos, frente 1, 2026-12-31, ordem de Wesley.
-- Fecha leitura sem login, padrao de tabela nova, escrita permissiva
-- de resumo_metodologias e trava de push. Idempotente, transacional.
-- Backup antes em ~/backups-estudos/frente1-auditoria-20261231 na VPS.
-- Rodar como supabase_admin no estudos-db: postgres nao muda o
-- default privileges do supabase_admin, provado no ensaio com rollback.
begin;
set local statement_timeout = '120s';

-- Contagem de volta, antes.
select 'antes_anon_select_tabelas', count(*)
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind in ('r', 'p')
  and has_table_privilege('anon', c.oid, 'select');

-- Tabelas que o anon lia: garante SELECT do logado antes de fechar.
create temp table frente1_tabelas_anon on commit drop as
select c.relname
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind in ('r', 'p')
  and has_table_privilege('anon', c.oid, 'select');

do $$
declare r record;
begin
  for r in select relname from frente1_tabelas_anon loop
    execute format('grant select on table public.%I to authenticated', r.relname);
  end loop;
end $$;

-- 1. Ninguem entra em conteudo sem login: anon perde tudo em tabela
-- do schema public, landing nao le banco e preco e estatico no codigo.
revoke all privileges on all tables in schema public from anon;

-- Policies de leitura que citavam anon ou public passam a logado.
do $$
declare r record;
begin
  for r in
    select tablename, policyname
    from pg_policies
    where schemaname = 'public' and cmd = 'SELECT'
      and (roles::text like '%anon%' or roles::text like '%public%')
  loop
    execute format('alter policy %I on public.%I to authenticated',
                   r.policyname, r.tablename);
  end loop;
end $$;

-- 2. Causa do grant total em tabela nova: default privileges dos
-- dois papeis criadores. Tabela, sequence e funcao novas nascem sem
-- grant para anon e authenticated, libera caso a caso na migration
-- que cria, com RLS na mesma transacao, regra 545.
alter default privileges for role postgres in schema public
  revoke all privileges on tables from anon, authenticated;
alter default privileges for role postgres in schema public
  revoke all privileges on sequences from anon, authenticated;
alter default privileges for role postgres in schema public
  revoke execute on functions from anon, authenticated;
alter default privileges for role supabase_admin in schema public
  revoke all privileges on tables from anon, authenticated;
alter default privileges for role supabase_admin in schema public
  revoke all privileges on sequences from anon, authenticated;
alter default privileges for role supabase_admin in schema public
  revoke execute on functions from anon, authenticated;

-- Sequences: anon fora, logado sem setval, mantem uso do insert.
revoke all privileges on all sequences in schema public from anon;
revoke update on all sequences in schema public from authenticated;

-- 3. Backup pesando: nada apagado sem lista aprovada. So prova e
-- revogacao de grant em tabela de backup, que ja era zero.
do $$
declare r record;
begin
  for r in
    select c.relname
    from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind in ('r', 'p')
      and (c.relname like '%bkp%' or c.relname like '%backup%')
  loop
    execute format(
      'revoke all privileges on table public.%I from anon, authenticated',
      r.relname);
  end loop;
end $$;

-- 4. resumo_metodologias: logado so grava metodo que falta, nunca
-- sobrescreve. Cliente usa ignoreDuplicates, UPDATE sai do logado.
drop policy if exists catalogo_insert_autenticado on public.resumo_metodologias;
drop policy if exists catalogo_update_autenticado on public.resumo_metodologias;
create policy catalogo_insert_autenticado on public.resumo_metodologias
  for insert to authenticated
  with check (
    metodo = any (array['cornell', 'feynman'])
    and pg_column_size(conteudo) < 262144
  );
revoke update, delete on table public.resumo_metodologias from authenticated;
grant select, insert on table public.resumo_metodologias to authenticated;

-- 5. RPC de catalogo sem login fora, logado mantem. Inclui a escrita
-- anonima increment_dicionario_click.
do $$
declare nome text;
begin
  foreach nome in array array[
    'audioaulas_resumo_leis', 'estatisticas_estudo',
    'flashcards_dashboard', 'flashcards_filtro_counts',
    'flashcards_resumo_areas', 'flashcards_resumo_areas_v2',
    'flashcards_resumo_leis', 'flashcards_sessao', 'flashcards_temas',
    'flashcards_temas_lei', 'get_resumos_areas_counts',
    'get_resumos_temas_counts', 'increment_dicionario_click',
    'pilulas_lei_area_resumo', 'pilulas_resumo_areas',
    'questoes_areas', 'questoes_filtrar', 'questoes_filtro_counts',
    'questoes_para_revisar', 'questoes_sortear', 'simulados_catalogo',
    'sumulas_resumo_tribunais'
  ] loop
    execute format(
      'revoke execute on function public.%I from anon', nome)
      ;
  end loop;
end $$;

-- 6. Push com trava no servidor: unicidade que sustenta o
-- ja_enviado das funcoes send-push e push-boletins.
create unique index if not exists push_envios_gerais_unica_idx
  on public.push_envios_gerais (automation_key, user_id)
  where automation_key <> '';
create unique index if not exists boletim_push_envios_boletim_id_user_id_key
  on public.boletim_push_envios (boletim_id, user_id);

-- Contagem de volta, depois, dentro da transacao.
select 'depois_anon_select_tabelas', count(*)
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind in ('r', 'p')
  and has_table_privilege('anon', c.oid, 'select');
select 'depois_policy_select_anon_public', count(*)
from pg_policies
where schemaname = 'public' and cmd = 'SELECT'
  and (roles::text like '%anon%' or roles::text like '%public%');
select 'depois_backup_com_grant', count(*)
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind in ('r', 'p')
  and (c.relname like '%bkp%' or c.relname like '%backup%')
  and (has_table_privilege('anon', c.oid, 'select')
       or has_table_privilege('authenticated', c.oid, 'select'));
select 'depois_default_acl', pg_get_userbyid(defaclrole), defaclobjtype, defaclacl
from pg_default_acl
where defaclnamespace = 'public'::regnamespace
order by 2, 3;

commit;
