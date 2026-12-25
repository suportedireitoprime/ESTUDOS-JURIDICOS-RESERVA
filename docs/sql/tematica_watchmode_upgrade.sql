-- Upgrade da tabela tematica_juridica_obras para dados completos da Watchmode API.
-- Aplicar no SQL Editor do Supabase Estudos (api-estudos.direitoprime.com.br).

alter table public.tematica_juridica_obras
  add column if not exists watchmode_id integer,
  add column if not exists sinopse text,
  add column if not exists elenco_json jsonb not null default '[]'::jsonb,
  add column if not exists cenas_json jsonb not null default '[]'::jsonb,
  add column if not exists onde_assistir_json jsonb not null default '[]'::jsonb,
  add column if not exists watchmode_atualizado_em timestamptz;

create index if not exists idx_tematica_obras_watchmode_id
  on public.tematica_juridica_obras (watchmode_id)
  where watchmode_id is not null;
