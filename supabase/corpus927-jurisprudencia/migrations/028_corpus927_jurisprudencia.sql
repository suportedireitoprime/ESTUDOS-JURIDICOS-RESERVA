-- 028: Corpus927 jurisprudencia no Supabase Estudos da VPS.
-- Erro corrigido: corpus927-fetch e corpus927-descobrir so
-- existiam no Supabase Cloud do Vacatio, respondiam OPTIONS 404
-- no api-estudos e a tela caia no cartao de portal instavel sem
-- buscar nada, como no print do CP art. 4. As tabelas do mapa e
-- do cache tambem nao estavam provadas no estudos-db.
-- Rodar somente no estudos-db, nunca no supabase-db do Vacatio.
-- Ninguem entra sem login: mapa so leitura de autenticado, cache
-- so service role dentro do servidor, favoritos so do dono.

create table if not exists public.jurisprudencia_leis_map (
  id uuid primary key default gen_random_uuid(),
  slug_local text not null unique,
  corpus_lei_id integer not null,
  corpus_lei_slug text,
  nome_exibicao text not null,
  ativo boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.jurisprudencia_cache (
  id uuid primary key default gen_random_uuid(),
  corpus_lei_id integer not null,
  numero_artigo text not null,
  payload jsonb not null default '{}'::jsonb,
  total_itens integer not null default 0,
  fonte text not null default 'corpus927',
  fetched_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '30 days'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (corpus_lei_id, numero_artigo)
);

create table if not exists public.jurisprudencia_favoritos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  corpus_item_id bigint,
  categoria text not null default '',
  titulo text,
  conteudo text,
  url_origem text,
  slug_local text,
  numero_artigo text,
  created_at timestamptz not null default now()
);

-- Colunas que podem faltar se alguma tabela veio de importacao.
alter table public.jurisprudencia_leis_map
  add column if not exists corpus_lei_slug text;
alter table public.jurisprudencia_cache
  add column if not exists fonte text not null default 'corpus927';
alter table public.jurisprudencia_favoritos
  add column if not exists slug_local text;
alter table public.jurisprudencia_favoritos
  add column if not exists numero_artigo text;

create unique index if not exists uq_jurisprudencia_leis_map_slug
  on public.jurisprudencia_leis_map (slug_local);
create unique index if not exists uq_jurisprudencia_cache_lei_artigo
  on public.jurisprudencia_cache (corpus_lei_id, numero_artigo);
create index if not exists idx_jurisprudencia_favoritos_dono
  on public.jurisprudencia_favoritos (user_id, slug_local, numero_artigo);

-- Sementes conferidas no catalogo da Enfam em 2026-12-20, nos
-- slugs que a tela tenta. Slug que nao for usado fica parado sem
-- dano e a descoberta grava o slug real quando a lei abrir.
-- Constituicao Federal e -1, nao indexada no Corpus927.
insert into public.jurisprudencia_leis_map
  (slug_local, corpus_lei_id, corpus_lei_slug, nome_exibicao, ativo)
values
  ('cp', 20, 'cp-40', 'Código Penal', true),
  ('codigo-penal', 20, 'cp-40', 'Código Penal', true),
  ('codigo_penal', 20, 'cp-40', 'Código Penal', true),
  ('cc', 19, 'cc-02', 'Código Civil', true),
  ('codigo-civil', 19, 'cc-02', 'Código Civil', true),
  ('codigo_civil', 19, 'cc-02', 'Código Civil', true),
  ('cpc', 4, 'cpc-15', 'Código de Processo Civil', true),
  ('codigo-processo-civil', 4, 'cpc-15', 'Código de Processo Civil', true),
  ('cpp', 3, 'cpp-41', 'Código de Processo Penal', true),
  ('codigo-processo-penal', 3, 'cpp-41', 'Código de Processo Penal', true),
  ('cdc', 1, 'cdc-90', 'Código de Defesa do Consumidor', true),
  ('codigo-defesa-consumidor', 1, 'cdc-90', 'Código de Defesa do Consumidor', true),
  ('clt', 111, 'CLT-43', 'Consolidação das Leis do Trabalho', true),
  ('cf', -1, null, 'Constituição Federal', true),
  ('constituicao-federal', -1, null, 'Constituição Federal', true),
  ('constituicao_federal', -1, null, 'Constituição Federal', true)
on conflict (slug_local) do nothing;

alter table public.jurisprudencia_leis_map enable row level security;
alter table public.jurisprudencia_cache enable row level security;
alter table public.jurisprudencia_favoritos enable row level security;

-- Troca qualquer policy antiga permissiva das tres tabelas pelas
-- regras com login, sem apagar linha nenhuma.
do $$
declare
  p record;
begin
  for p in
    select policyname, tablename
    from pg_policies
    where schemaname = 'public'
      and tablename in (
        'jurisprudencia_leis_map',
        'jurisprudencia_cache',
        'jurisprudencia_favoritos'
      )
  loop
    execute format(
      'drop policy if exists %I on public.%I',
      p.policyname, p.tablename
    );
  end loop;
end $$;

create policy "jurisprudencia_leis_map_select_autenticado"
  on public.jurisprudencia_leis_map for select
  to authenticated
  using (true);

create policy "jurisprudencia_favoritos_dono"
  on public.jurisprudencia_favoritos for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Cache sem policy de leitura: so a funcao com service role le e
-- grava, dentro do servidor.
revoke all on public.jurisprudencia_leis_map from anon;
revoke all on public.jurisprudencia_cache from anon;
revoke all on public.jurisprudencia_cache from authenticated;
revoke all on public.jurisprudencia_favoritos from anon;
grant select on public.jurisprudencia_leis_map to authenticated;
grant select, insert, update, delete
  on public.jurisprudencia_favoritos to authenticated;
grant all on public.jurisprudencia_leis_map to service_role;
grant all on public.jurisprudencia_cache to service_role;
grant all on public.jurisprudencia_favoritos to service_role;
