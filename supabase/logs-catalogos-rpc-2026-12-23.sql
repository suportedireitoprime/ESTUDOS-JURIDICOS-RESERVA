begin;

create table if not exists public.jurisprudencia_prontas (
  id text primary key, tribunal text not null, ramo text, assunto text,
  titulo text not null, slug text not null, query_url text,
  ordem integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(tribunal, slug)
);
create table if not exists public.jurisprudencia_teses_edicoes (
  id text primary key, tribunal text not null, edicao integer not null,
  titulo text, ramo text, data_publicacao date,
  total_teses integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(tribunal, edicao)
);
create table if not exists public.jurisprudencia_teses_itens (
  id text primary key, edicao_id text references public.jurisprudencia_teses_edicoes(id) on delete cascade,
  tribunal text not null, edicao integer not null, numero integer not null,
  tese text not null, julgados text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(tribunal, edicao, numero)
);

create table if not exists public.radar_deputados (
  id text primary key, nome text not null, sigla_partido text, sigla_uf text,
  foto_url text, email text, dados_json jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.radar_votacoes (
  id text primary key, id_externo text unique, descricao text, resultado text,
  data timestamptz, dados_json jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.radar_proposicoes (
  id text primary key, id_externo text unique, sigla_tipo text, numero text,
  ano text, ementa text, dados_json jsonb,
  atualizado_em timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.radar_ranking (
  deputado_id text primary key, nome text, sigla_partido text, sigla_uf text,
  foto_url text, total_despesas numeric not null default 0,
  total_proposicoes numeric not null default 0,
  presenca_percentual numeric not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

do $$ declare t text; begin
 foreach t in array array[
  'jurisprudencia_prontas','jurisprudencia_teses_edicoes',
  'jurisprudencia_teses_itens','radar_deputados','radar_votacoes',
  'radar_proposicoes','radar_ranking'
 ] loop
  execute format('alter table public.%I enable row level security',t);
  execute format('revoke all on public.%I from anon, authenticated',t);
  execute format('grant all on public.%I to service_role',t);
  execute format('drop policy if exists %I on public.%I',t||'_select_catalogo',t);
  execute format('create policy %I on public.%I for select to anon, authenticated using(true)',t||'_select_catalogo',t);
  execute format('grant select on public.%I to anon, authenticated',t);
 end loop;
end $$;

create or replace function public.questoes_desempenho()
returns jsonb
language sql stable security definer set search_path=public, pg_temp as $$
  with respostas as (
    select r.*, q.area, q.disciplina
    from public.questoes_respostas r
    left join public.questoes q on q.id = r.questao_id
    where r.user_id = auth.uid()
  ), por_area as (
    select coalesce(nullif(area,''), nullif(disciplina,''), 'Sem area') as area,
           count(*)::int as respondidas,
           count(*) filter (where acertou)::int as acertos
    from respostas group by 1
  )
  select jsonb_build_object(
    'total', (select count(*)::int from respostas),
    'acertos', (select count(*) filter (where acertou)::int from respostas),
    'hoje', (select count(*)::int from respostas
             where created_at >= date_trunc('day', now() at time zone 'America/Sao_Paulo')
                   at time zone 'America/Sao_Paulo'),
    'simulados', (select count(*)::int from public.user_simulados_historico
                  where user_id = auth.uid()),
    'por_area', coalesce((
      select jsonb_agg(jsonb_build_object(
        'area', area, 'respondidas', respondidas, 'acertos', acertos
      ) order by respondidas desc, area)
      from por_area
    ), '[]'::jsonb)
  )
$$;
revoke all on function public.questoes_desempenho() from public, anon;
grant execute on function public.questoes_desempenho() to authenticated, service_role;

-- Sem catalogo de desafios gravado no Estudos hoje. Retorno vazio
-- honesto, com as colunas que a tela espera, em vez de 404 ou
-- desafio inventado. Quando o catalogo entrar, esta funcao passa
-- a cruzar catalogo, progresso e respostas do dia.
create or replace function public.questoes_desafio_status()
returns table(
  desafio_id text, trilha text, trilha_label text, titulo text,
  subtitulo text, nivel text, area text, dias integer,
  dias_concluidos integer, meta_diaria integer,
  respondidas_hoje integer, desbloqueado boolean, status text
)
language sql stable security definer set search_path=public, pg_temp as $$
  select p.desafio_id, ''::text, ''::text, p.desafio_id, ''::text,
         ''::text, ''::text, 0, p.dias_concluidos, 0, 0, true, p.status
  from public.questoes_desafios_progresso p
  where p.user_id = auth.uid()
$$;
revoke all on function public.questoes_desafio_status() from public, anon;
grant execute on function public.questoes_desafio_status() to authenticated, service_role;

notify pgrst, 'reload schema';
commit;

-- Complemento da conferencia dos mapeamentos: informativos chamados
-- pela tela antiga e slug de pesquisa pronta unico global, porque o
-- detalhe busca so por slug, sem tribunal.
begin;
create table if not exists public.informativos_stf (
  id text primary key, edicao integer not null, processo text, tema text,
  ramo_direito text, destaque text, inteiro_teor text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(edicao, processo, tema)
);
create table if not exists public.informativos_stj (
  id text primary key, edicao integer not null, processo text, tema text,
  ramo_direito text, destaque text, inteiro_teor text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(edicao, processo, tema)
);
do $$ declare t text; begin
 foreach t in array array['informativos_stf','informativos_stj'] loop
  execute format('alter table public.%I enable row level security',t);
  execute format('revoke all on public.%I from anon, authenticated',t);
  execute format('grant all on public.%I to service_role',t);
  execute format('drop policy if exists %I on public.%I',t||'_select_catalogo',t);
  execute format('create policy %I on public.%I for select to anon, authenticated using(true)',t||'_select_catalogo',t);
  execute format('grant select on public.%I to anon, authenticated',t);
 end loop;
end $$;
create unique index if not exists jurisprudencia_prontas_slug_unico
  on public.jurisprudencia_prontas(slug);
notify pgrst, 'reload schema';
commit;
