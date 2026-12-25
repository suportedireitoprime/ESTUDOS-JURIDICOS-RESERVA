-- Auditoria area 2, 2026-12-23: consultas, listas, paginacao,
-- indices, RLS e progresso na conta.
-- Banco: estudos-db (Estudos), nunca supabase-db (Vacatio).
-- Backup antes: ~/backups-auditoria/estudos-pre-auditoria2-20261223-213110.dump
-- Erros provados antes desta migracao:
-- 1. O codigo chamava 11 tabelas que nao existiam no banco
--    (pilulas_favoritos, pilulas_recentes, avisos, user_reminders,
--    reading_reminders, user_reminder_preferences,
--    reminder_dispatch_log, praticar_progresso_artigo,
--    questoes_lembretes, questoes_desafios_progresso,
--    location_reminders). Progresso e favoritos dessas funcoes
--    ficavam so no aparelho, erro engolido em silencio.
-- 2. Tabelas de backup *_bkp_* em public sem RLS e com grant
--    total para anon: qualquer pessoa com a chave publica lia,
--    apagava e truncava backup.
-- 3. Grant TRUNCATE/REFERENCES/TRIGGER para anon e authenticated
--    em tabelas publicas: TRUNCATE nao passa por RLS, usuario
--    logado podia truncar catalogo e progresso de todos.
-- 4. flashcards_areas.total_cards divergente: Direito Penal
--    5.867 na area contra 5.917 cards reais, total 42.485
--    contra 42.535.
-- 5. Buscas ilike sem indice (seq scan): flashcards area,
--    licoes titulo, sumulas enunciado, lei seca epigrafe/texto.
-- 6. resumo_metodologias: upsert do aplicativo precisava de
--    UPDATE e so tinha INSERT, segunda gravacao falhava.

begin;

create extension if not exists pg_trgm;

-- ---------- Tabelas que faltavam, RLS so do dono ----------

create table if not exists public.pilulas_favoritos (
  user_id uuid not null references auth.users(id) on delete cascade,
  pilula_id text not null,
  lei_id text not null default '',
  lei_nome text not null default '',
  artigo_numero text not null default '',
  artigo_rotulo text not null default '',
  titulo text not null default '',
  cor text,
  duracao text,
  audio_url text,
  criado_em timestamptz not null default now(),
  created_at timestamptz not null default now(),
  primary key (user_id, pilula_id)
);
create index if not exists pilulas_favoritos_recentes_idx
  on public.pilulas_favoritos (user_id, created_at desc);

create table if not exists public.pilulas_recentes (
  user_id uuid not null references auth.users(id) on delete cascade,
  pilula_id text not null,
  lei_id text not null default '',
  lei_nome text not null default '',
  artigo_numero text not null default '',
  artigo_rotulo text not null default '',
  titulo text not null default '',
  cor text,
  duracao text,
  audio_url text,
  ultimo_acesso_em timestamptz not null default now(),
  primary key (user_id, pilula_id)
);
create index if not exists pilulas_recentes_recentes_idx
  on public.pilulas_recentes (user_id, ultimo_acesso_em desc);

create table if not exists public.avisos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  titulo text not null,
  mensagem text,
  avisar_em timestamptz not null,
  recorrencia text not null default 'unica',
  ativo boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists avisos_dono_quando_idx
  on public.avisos (user_id, avisar_em);

create table if not exists public.user_reminders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  dias text[] not null default '{}',
  horario time not null default '20:00',
  ativo boolean not null default true,
  mensagem_tipo text not null default 'geral',
  local_notification_ids integer[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.reading_reminders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  livro_id text,
  livro_area text,
  livro_titulo text,
  livro_capa text,
  title text not null default 'Rotina de leitura',
  time_of_day time not null default '20:00',
  timezone text not null default 'America/Sao_Paulo',
  preset text not null default 'daily',
  days_of_week integer[] not null default '{}',
  channels text[] not null default '{local}',
  message_style text not null default 'padrao',
  enabled boolean not null default true,
  next_fire_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists reading_reminders_dono_idx
  on public.reading_reminders (user_id, created_at desc);

create table if not exists public.user_reminder_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  timezone text not null default 'America/Sao_Paulo',
  default_time text not null default '09:00',
  push_enabled boolean not null default true,
  horus_enabled boolean not null default false,
  failure_alerts boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.reminder_dispatch_log (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  reminder_type text not null default '',
  canal text not null default '',
  status text not null default '',
  error text,
  retry_attempt integer not null default 0,
  livro_titulo text,
  article_titulo text,
  created_at timestamptz not null default now()
);
create index if not exists reminder_dispatch_log_dono_idx
  on public.reminder_dispatch_log (user_id, created_at desc);

create table if not exists public.praticar_progresso_artigo (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  artigo_id text not null,
  lei_id text,
  estrelas integer not null default 0 check (estrelas between 0 and 5),
  melhor_pct integer not null default 0 check (melhor_pct between 0 and 100),
  tentativas integer not null default 0 check (tentativas >= 0),
  acertos_total integer not null default 0 check (acertos_total >= 0),
  ultima_sessao_em timestamptz not null default now(),
  created_at timestamptz not null default now(),
  unique (user_id, artigo_id)
);
create index if not exists praticar_progresso_lei_idx
  on public.praticar_progresso_artigo (user_id, lei_id);

create table if not exists public.questoes_lembretes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  ativo boolean not null default true,
  horario text not null default '19:00',
  dias_semana integer[] not null default '{1,2,3,4,5}',
  meta_diaria integer not null default 20 check (meta_diaria >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.questoes_desafios_progresso (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  desafio_id text not null,
  dias_concluidos integer not null default 0 check (dias_concluidos >= 0),
  ultimo_dia_contado date,
  status text not null default 'ativo',
  concluido_em timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, desafio_id)
);

create table if not exists public.location_reminders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  label text not null default '',
  address text not null default '',
  radius_m integer not null default 200 check (radius_m > 0),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists location_reminders_dono_idx
  on public.location_reminders (user_id, created_at desc);

-- RLS do dono e grants minimos nas tabelas novas.
do $$
declare t text;
begin
  foreach t in array array[
    'pilulas_favoritos','pilulas_recentes','avisos','user_reminders',
    'reading_reminders','user_reminder_preferences',
    'praticar_progresso_artigo','questoes_lembretes',
    'questoes_desafios_progresso','location_reminders']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon', t);
    execute format(
      'grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('drop policy if exists dono_select on public.%I', t);
    execute format('drop policy if exists dono_insert on public.%I', t);
    execute format('drop policy if exists dono_update on public.%I', t);
    execute format('drop policy if exists dono_delete on public.%I', t);
    execute format(
      'create policy dono_select on public.%I for select to authenticated using (user_id = (select auth.uid()))', t);
    execute format(
      'create policy dono_insert on public.%I for insert to authenticated with check (user_id = (select auth.uid()))', t);
    execute format(
      'create policy dono_update on public.%I for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))', t);
    execute format(
      'create policy dono_delete on public.%I for delete to authenticated using (user_id = (select auth.uid()))', t);
  end loop;
end $$;

-- Historico de disparo: dono so le, escrita so do servidor.
alter table public.reminder_dispatch_log enable row level security;
revoke all on public.reminder_dispatch_log from anon;
revoke insert, update, delete on public.reminder_dispatch_log from authenticated;
grant select on public.reminder_dispatch_log to authenticated;
drop policy if exists dono_select on public.reminder_dispatch_log;
create policy dono_select on public.reminder_dispatch_log
  for select to authenticated using (user_id = (select auth.uid()));

-- ---------- Fechar backup e legado exposto ----------
-- Backup em public nao e catalogo: sem grant para anon nem
-- authenticated, RLS ligada. Service role continua acessando.
do $$
declare r record;
begin
  for r in
    select tablename from pg_tables
    where schemaname = 'public'
      and (tablename like '%\_bkp\_%' escape '\'
           or tablename in ('flashcards_cargos','flashcards_deck_itens',
                            'questoes_trilha_progresso','study_flashcards'))
  loop
    execute format('alter table public.%I enable row level security', r.tablename);
    execute format('revoke all on public.%I from anon, authenticated', r.tablename);
  end loop;
end $$;

-- TRUNCATE nao passa por RLS. Nenhuma tela precisa de
-- TRUNCATE, REFERENCES ou TRIGGER com chave publica ou login.
do $$
declare r record;
begin
  for r in select tablename from pg_tables where schemaname = 'public'
  loop
    execute format(
      'revoke truncate, references, trigger on public.%I from anon, authenticated',
      r.tablename);
  end loop;
end $$;

-- ---------- Indices das consultas reais ----------
create index if not exists flashcards_cards_area_tema_idx
  on public.flashcards_cards (area, tema);
create index if not exists flashcards_decks_dono_idx
  on public.flashcards_decks (user_id, created_at desc);
create index if not exists flashcards_areas_ordem_idx
  on public.flashcards_areas (ordem);
create index if not exists flashcards_progresso_dono_status_idx
  on public.flashcards_progresso (user_id, status);
create index if not exists licoes_catalogo_titulo_trgm_idx
  on public.licoes_catalogo using gin (titulo gin_trgm_ops);
create index if not exists licoes_catalogo_subtitulo_trgm_idx
  on public.licoes_catalogo using gin (subtitulo gin_trgm_ops);
create index if not exists sumulas_enunciado_trgm_idx
  on public.sumulas using gin (enunciado gin_trgm_ops);
create index if not exists sumulas_peso_audio_idx
  on public.sumulas (peso_cobranca desc)
  where audio_url is not null and audio_url <> '';
create index if not exists vade_artigos_epigrafe_trgm_idx
  on public.vade_mecum_artigos using gin (epigrafe gin_trgm_ops)
  where audio_url is not null and audio_url <> '';
create index if not exists vade_artigos_texto_trgm_idx
  on public.vade_mecum_artigos using gin (texto gin_trgm_ops)
  where audio_url is not null and audio_url <> '';
create index if not exists resumos_busca_trgm_idx
  on public.resumos_juridicos using gin (
    (coalesce(area,'') || ' ' || coalesce(tema,'') || ' ' ||
     coalesce(subtema,'')) gin_trgm_ops);

-- Total de cards por area conferido contra os cards reais.
update public.flashcards_areas a
set total_cards = (select count(*) from public.flashcards_cards c
                   where c.area = a.area),
    updated_at = now()
where a.total_cards <> (select count(*) from public.flashcards_cards c
                        where c.area = a.area);

-- ---------- Resumos: upsert de metodologia ----------
-- Insert e update so de metodo conhecido e conteudo com teto.
-- Catalogo compartilhado continua sem dono, pendencia registrada
-- no relatorio: envenenamento por usuario logado ainda possivel
-- dentro do teto, fechar de vez pede funcao no servidor.
grant update on public.resumo_metodologias to authenticated;
drop policy if exists catalogo_insert_autenticado on public.resumo_metodologias;
create policy catalogo_insert_autenticado on public.resumo_metodologias
  for insert to authenticated
  with check (metodo in ('cornell','feynman')
              and pg_column_size(conteudo) < 262144);
drop policy if exists catalogo_update_autenticado on public.resumo_metodologias;
create policy catalogo_update_autenticado on public.resumo_metodologias
  for update to authenticated
  using (true)
  with check (metodo in ('cornell','feynman')
              and pg_column_size(conteudo) < 262144);

commit;

-- Complemento da conferencia de volta: backup tambem aparece
-- como *_backup_*, bkp_* e *_bkp<numero>. Mesmo fechamento.
begin;
do $$
declare r record;
begin
  for r in
    select tablename from pg_tables
    where schemaname = 'public'
      and (tablename like '%backup%' or tablename like 'bkp\_%' escape '\'
           or tablename like '%\_bkp%' escape '\'
           or tablename like '%\_staging\_%' escape '\'
           or tablename like '%\_preservadas\_%' escape '\')
  loop
    execute format('alter table public.%I enable row level security', r.tablename);
    execute format('revoke all on public.%I from anon, authenticated', r.tablename);
  end loop;
end $$;
commit;
