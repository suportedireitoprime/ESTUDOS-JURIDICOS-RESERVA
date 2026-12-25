-- Estrutura de Licoes, ordem de Wesley em 2026-12-23.
-- Primeiro a estrutura completa, depois disparar conteudo:
-- trilhas de todas as leis e sumulas, uma licao por artigo e
-- por sumula, etapas texto, audio, questoes, flashcards,
-- revisao e conclusao, progresso por pessoa na conta com
-- percentual, favorito, recente, desempenho e sequencia de
-- dias, Em Alta somando todos os usuarios so em agregado.
-- Conteudo em massa NAO e inventado aqui: o catalogo nasce
-- do que ja existe, vade_mecum_artigos e sumulas, com status
-- honesto por etapa. Piloto CP 1 a 5 ja publicado em
-- lei_seca_licoes entra ligado pela chave lei:cp:N.
begin;

-- Backup do estado anterior das tabelas de licoes que ja
-- existiam, antes de qualquer escrita desta estrutura.
create table if not exists public.lei_seca_licoes_bkp_20261223_estrutura as
  select * from public.lei_seca_licoes;
create table if not exists public.lei_seca_progresso_bkp_20261223_estrutura as
  select * from public.lei_seca_progresso;
create table if not exists public.lei_seca_trilhas_bkp_20261223_estrutura as
  select * from public.lei_seca_trilhas;

-- Catalogo unico de licoes. chave deterministica:
-- lei:<slug>:<numero> e sumula:<tribunal>:<tipo>:<numero>.
-- etapas: lista fixa de 6, cada uma com pronta true ou false
-- conforme o conteudo real que ja existe na fonte.
create table if not exists public.licoes_catalogo (
  chave text primary key check (char_length(chave) between 3 and 160),
  tipo text not null check (tipo in ('lei', 'sumula')),
  trilha_slug text not null,
  trilha_nome text not null,
  lei_slug text,
  artigo_numero text,
  tribunal text,
  titulo text not null,
  subtitulo text not null default '',
  ordem integer not null default 0,
  status text not null default 'estrutura'
    check (status in ('estrutura', 'publicada')),
  etapas jsonb not null default '[]'::jsonb,
  etapas_prontas integer not null default 0 check (etapas_prontas between 0 and 6),
  total_etapas integer not null default 6 check (total_etapas = 6),
  peso integer not null default 1 check (peso between 1 and 3),
  licao_id uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists licoes_catalogo_trilha_idx
  on public.licoes_catalogo (trilha_slug, ordem);
create index if not exists licoes_catalogo_tipo_idx
  on public.licoes_catalogo (tipo, status);
create index if not exists licoes_catalogo_busca_idx
  on public.licoes_catalogo (lower(titulo), lower(subtitulo));

-- Progresso da pessoa, uma linha por pessoa e licao.
create table if not exists public.licoes_progresso_conta (
  user_id uuid not null references auth.users(id) on delete cascade,
  chave text not null references public.licoes_catalogo(chave) on delete cascade,
  etapas_concluidas text[] not null default '{}',
  etapa_atual text,
  percentual integer not null default 0 check (percentual between 0 and 100),
  concluida boolean not null default false,
  favorito boolean not null default false,
  tentativas integer not null default 0 check (tentativas >= 0),
  melhor_pontuacao integer not null default 0 check (melhor_pontuacao between 0 and 100),
  estrelas integer not null default 0 check (estrelas between 0 and 3),
  aberturas integer not null default 0 check (aberturas >= 0),
  ultimo_acesso_em timestamptz,
  concluida_em timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, chave)
);
create index if not exists licoes_progresso_recentes_idx
  on public.licoes_progresso_conta (user_id, ultimo_acesso_em desc nulls last);
create index if not exists licoes_progresso_chave_idx
  on public.licoes_progresso_conta (chave);

-- Atividade por dia para a sequencia de dias estudando.
create table if not exists public.licoes_atividade_diaria (
  user_id uuid not null references auth.users(id) on delete cascade,
  dia date not null,
  etapas integer not null default 0 check (etapas >= 0),
  licoes_concluidas integer not null default 0 check (licoes_concluidas >= 0),
  primary key (user_id, dia)
);

alter table public.licoes_catalogo enable row level security;
alter table public.licoes_progresso_conta enable row level security;
alter table public.licoes_atividade_diaria enable row level security;

drop policy if exists licoes_catalogo_select on public.licoes_catalogo;
create policy licoes_catalogo_select on public.licoes_catalogo
  for select to authenticated using (true);
revoke all on public.licoes_catalogo from anon;
grant select on public.licoes_catalogo to authenticated;
grant all on public.licoes_catalogo to service_role;

drop policy if exists licoes_progresso_dono_select on public.licoes_progresso_conta;
drop policy if exists licoes_progresso_dono_insert on public.licoes_progresso_conta;
drop policy if exists licoes_progresso_dono_update on public.licoes_progresso_conta;
drop policy if exists licoes_progresso_dono_delete on public.licoes_progresso_conta;
create policy licoes_progresso_dono_select on public.licoes_progresso_conta
  for select to authenticated using (user_id = (select auth.uid()));
create policy licoes_progresso_dono_insert on public.licoes_progresso_conta
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy licoes_progresso_dono_update on public.licoes_progresso_conta
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy licoes_progresso_dono_delete on public.licoes_progresso_conta
  for delete to authenticated using (user_id = (select auth.uid()));
revoke all on public.licoes_progresso_conta from anon;
grant select, insert, update, delete on public.licoes_progresso_conta to authenticated;
grant all on public.licoes_progresso_conta to service_role;

drop policy if exists licoes_atividade_dono_select on public.licoes_atividade_diaria;
drop policy if exists licoes_atividade_dono_insert on public.licoes_atividade_diaria;
drop policy if exists licoes_atividade_dono_update on public.licoes_atividade_diaria;
drop policy if exists licoes_atividade_dono_delete on public.licoes_atividade_diaria;
create policy licoes_atividade_dono_select on public.licoes_atividade_diaria
  for select to authenticated using (user_id = (select auth.uid()));
create policy licoes_atividade_dono_insert on public.licoes_atividade_diaria
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy licoes_atividade_dono_update on public.licoes_atividade_diaria
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy licoes_atividade_dono_delete on public.licoes_atividade_diaria
  for delete to authenticated using (user_id = (select auth.uid()));
revoke all on public.licoes_atividade_diaria from anon;
grant select, insert, update, delete on public.licoes_atividade_diaria to authenticated;
grant all on public.licoes_atividade_diaria to service_role;

-- Registrar etapa atomico do dono: marca etapa, recalcula
-- percentual pelas 6 etapas, conclusao, recente e o dia da
-- sequencia. Etapa fora da lista fixa e recusada.
create or replace function public.licoes_registrar_etapa(
  p_chave text,
  p_etapa text,
  p_pontuacao integer default null
)
returns table (percentual integer, concluida boolean, etapas_concluidas text[])
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_etapas text[];
  v_percentual integer;
  v_concluida boolean;
  v_ja boolean;
begin
  if auth.uid() is null then
    raise exception 'sem sessao';
  end if;
  if p_etapa not in ('texto','audio','questoes','flashcards','revisao','conclusao') then
    raise exception 'etapa invalida';
  end if;
  select exists (
    select 1 from public.licoes_progresso_conta
    where user_id = auth.uid() and chave = p_chave
      and p_etapa = any(etapas_concluidas)
  ) into v_ja;
  insert into public.licoes_progresso_conta
    (user_id, chave, etapas_concluidas, etapa_atual, aberturas,
     ultimo_acesso_em, updated_at)
  values (auth.uid(), p_chave, array[p_etapa], p_etapa, 1, now(), now())
  on conflict (user_id, chave) do update
    set etapas_concluidas = case
          when p_etapa = any(public.licoes_progresso_conta.etapas_concluidas)
            then public.licoes_progresso_conta.etapas_concluidas
          else public.licoes_progresso_conta.etapas_concluidas || p_etapa
        end,
        etapa_atual = p_etapa,
        aberturas = public.licoes_progresso_conta.aberturas + 1,
        ultimo_acesso_em = now(),
        updated_at = now()
  returning public.licoes_progresso_conta.etapas_concluidas into v_etapas;
  v_percentual := round(cardinality(v_etapas) * 100.0 / 6)::integer;
  v_concluida := cardinality(v_etapas) >= 6;
  update public.licoes_progresso_conta
    set percentual = v_percentual,
        concluida = v_concluida,
        concluida_em = case when v_concluida
          then coalesce(concluida_em, now()) else concluida_em end,
        tentativas = tentativas + case when v_ja then 0 else 1 end,
        melhor_pontuacao = greatest(melhor_pontuacao, coalesce(p_pontuacao, 0)),
        estrelas = greatest(estrelas,
          case when coalesce(p_pontuacao, 0) >= 100 then 3
               when coalesce(p_pontuacao, 0) >= 70 then 2
               when v_concluida then 1 else 0 end)
    where user_id = auth.uid() and chave = p_chave;
  insert into public.licoes_atividade_diaria (user_id, dia, etapas, licoes_concluidas)
  values (auth.uid(), (now() at time zone 'America/Sao_Paulo')::date,
          case when v_ja then 0 else 1 end,
          case when v_concluida and not v_ja then 1 else 0 end)
  on conflict (user_id, dia) do update
    set etapas = public.licoes_atividade_diaria.etapas
          + case when v_ja then 0 else 1 end,
        licoes_concluidas = public.licoes_atividade_diaria.licoes_concluidas
          + case when v_concluida and not v_ja then 1 else 0 end;
  return query select v_percentual, v_concluida, v_etapas;
end;
$$;
revoke all on function public.licoes_registrar_etapa(text, text, integer) from public, anon;
grant execute on function public.licoes_registrar_etapa(text, text, integer) to authenticated;

-- Em Alta: soma de TODOS os usuarios, so agregado por licao.
create or replace function public.licoes_em_alta(p_limite integer default 25)
returns table (chave text, titulo text, alunos bigint, aberturas bigint, concluidas bigint)
language sql
security definer
set search_path = public
as $$
  select p.chave,
         c.titulo,
         count(*) filter (where p.aberturas > 0) as alunos,
         coalesce(sum(p.aberturas), 0)::bigint as aberturas,
         count(*) filter (where p.concluida) as concluidas
  from public.licoes_progresso_conta p
  join public.licoes_catalogo c on c.chave = p.chave
  where p.aberturas > 0
  group by p.chave, c.titulo
  order by sum(p.aberturas) desc, count(*) desc, p.chave
  limit least(100, greatest(1, coalesce(p_limite, 25)));
$$;
revoke all on function public.licoes_em_alta(integer) from public, anon;
grant execute on function public.licoes_em_alta(integer) to authenticated;

-- Titulo de parte, capitulo e secao nao e licao: fora do
-- catalogo, so artigo de verdade com numero comecando em digito.
delete from public.licoes_catalogo
 where tipo = 'lei' and artigo_numero !~ '^[0-9]';

-- Catalogo das leis: uma licao por artigo real da base.
-- Etapa pronta so onde o conteudo ja existe: texto sempre,
-- audio onde audio_url existe, questoes e flashcards onde o
-- json do artigo tem itens, revisao e conclusao so no piloto
-- publicado. Nada de conteudo inventado em massa.
insert into public.licoes_catalogo
  (chave, tipo, trilha_slug, trilha_nome, lei_slug, artigo_numero,
   titulo, subtitulo, ordem, status, etapas, etapas_prontas, peso, licao_id, updated_at)
select distinct on ('lei:' || l.slug || ':' || coalesce(nullif(btrim(a.numero), ''), a.ordem::text))
  'lei:' || l.slug || ':' || coalesce(nullif(btrim(a.numero), ''), a.ordem::text),
  'lei',
  'lei:' || l.slug,
  coalesce(nullif(l.nome_curto, ''), l.nome),
  l.slug,
  coalesce(nullif(btrim(a.numero), ''), a.ordem::text),
  'Art. ' || coalesce(nullif(btrim(a.numero), ''), a.ordem::text),
  coalesce(nullif(a.epigrafe, ''), left(regexp_replace(a.texto, '\s+', ' ', 'g'), 120)),
  a.ordem,
  case when piloto.id is not null then 'publicada' else 'estrutura' end,
  jsonb_build_array(
    jsonb_build_object('chave','texto','rotulo','Texto do artigo','pronta', true),
    jsonb_build_object('chave','audio','rotulo','Áudio da lei seca','pronta', coalesce(a.audio_url, '') <> ''),
    jsonb_build_object('chave','questoes','rotulo','Questões','pronta',
      piloto.id is not null or (jsonb_typeof(a.questoes) = 'array' and jsonb_array_length(a.questoes) > 0)),
    jsonb_build_object('chave','flashcards','rotulo','Flashcards','pronta',
      piloto.id is not null or (jsonb_typeof(a.flashcards) = 'array' and jsonb_array_length(a.flashcards) > 0)),
    jsonb_build_object('chave','revisao','rotulo','Revisão','pronta', piloto.id is not null),
    jsonb_build_object('chave','conclusao','rotulo','Conclusão','pronta', piloto.id is not null)
  ),
  1
    + case when coalesce(a.audio_url, '') <> '' then 1 else 0 end
    + case when piloto.id is not null or (jsonb_typeof(a.questoes) = 'array' and jsonb_array_length(a.questoes) > 0) then 1 else 0 end
    + case when piloto.id is not null or (jsonb_typeof(a.flashcards) = 'array' and jsonb_array_length(a.flashcards) > 0) then 1 else 0 end
    + case when piloto.id is not null then 2 else 0 end,
  case when lower(coalesce(a.relevancia, '')) like '%alt%' then 3
       when lower(coalesce(a.relevancia, '')) like '%med%' or lower(coalesce(a.relevancia, '')) like '%méd%' then 2
       else 1 end,
  piloto.id,
  now()
from public.vade_mecum_artigos a
join public.vade_mecum_leis l on l.id = a.lei_id
left join public.lei_seca_licoes piloto
  on piloto.lei_slug = l.slug
 and piloto.artigo_numero = coalesce(nullif(btrim(a.numero), ''), a.ordem::text)
 and piloto.status = 'publicada'
where coalesce(nullif(btrim(a.numero), ''), a.ordem::text) ~ '^[0-9]'
order by 'lei:' || l.slug || ':' || coalesce(nullif(btrim(a.numero), ''), a.ordem::text), a.ordem
on conflict (chave) do update
  set trilha_nome = excluded.trilha_nome,
      titulo = excluded.titulo,
      subtitulo = excluded.subtitulo,
      ordem = excluded.ordem,
      status = excluded.status,
      etapas = excluded.etapas,
      etapas_prontas = excluded.etapas_prontas,
      peso = excluded.peso,
      licao_id = excluded.licao_id,
      updated_at = now();

-- Catalogo das sumulas: uma licao por sumula real, texto e
-- audio ja prontos onde existem, resto aguardando conteudo.
insert into public.licoes_catalogo
  (chave, tipo, trilha_slug, trilha_nome, tribunal,
   titulo, subtitulo, ordem, status, etapas, etapas_prontas, peso, updated_at)
select distinct on ('sumula:' || s.tribunal || ':' || s.tipo || ':' || coalesce(s.numero::text, 'psv' || s.numero_proposta::text))
  'sumula:' || s.tribunal || ':' || s.tipo || ':' ||
    coalesce(s.numero::text, 'psv' || s.numero_proposta::text),
  'sumula',
  'sumula:' || s.tribunal,
  'Súmulas ' || s.tribunal,
  s.tribunal,
  case when s.tipo = 'vinculante' then 'Súmula Vinculante ' || s.numero::text
       when s.tipo = 'proposta_vinculante' then 'Proposta de Súmula Vinculante ' || s.numero_proposta::text
       else 'Súmula ' || s.numero::text || ' ' || s.tribunal end,
  coalesce(nullif(s.titulo, ''), left(regexp_replace(s.enunciado, '\s+', ' ', 'g'), 120)),
  coalesce(s.numero, s.numero_proposta, s.ordem),
  'estrutura',
  jsonb_build_array(
    jsonb_build_object('chave','texto','rotulo','Texto da súmula','pronta', true),
    jsonb_build_object('chave','audio','rotulo','Áudio da súmula','pronta', coalesce(s.audio_url, '') <> ''),
    jsonb_build_object('chave','questoes','rotulo','Questões','pronta', false),
    jsonb_build_object('chave','flashcards','rotulo','Flashcards','pronta', false),
    jsonb_build_object('chave','revisao','rotulo','Revisão','pronta', false),
    jsonb_build_object('chave','conclusao','rotulo','Conclusão','pronta', false)
  ),
  1 + case when coalesce(s.audio_url, '') <> '' then 1 else 0 end,
  s.peso_cobranca,
  now()
from public.sumulas s
order by 'sumula:' || s.tribunal || ':' || s.tipo || ':' || coalesce(s.numero::text, 'psv' || s.numero_proposta::text), s.ordem
on conflict (chave) do update
  set titulo = excluded.titulo,
      subtitulo = excluded.subtitulo,
      ordem = excluded.ordem,
      etapas = excluded.etapas,
      etapas_prontas = excluded.etapas_prontas,
      peso = excluded.peso,
      updated_at = now();

-- Resumo das trilhas para a tela nao baixar o catalogo inteiro.
create or replace function public.licoes_trilhas_resumo()
returns table (trilha_slug text, trilha_nome text, tipo text,
               total bigint, publicadas bigint, etapas_prontas bigint)
language sql stable security invoker set search_path = public
as $$
  select trilha_slug, min(trilha_nome), min(tipo), count(*),
         count(*) filter (where status = 'publicada'),
         coalesce(sum(etapas_prontas), 0)::bigint
  from public.licoes_catalogo
  group by trilha_slug
  order by min(tipo), min(trilha_nome);
$$;
revoke all on function public.licoes_trilhas_resumo() from public, anon;
grant execute on function public.licoes_trilhas_resumo() to authenticated;

-- Abertura atomica do dono, alimenta Recentes e Em Alta sem
-- marcar etapa nenhuma como feita.
create or replace function public.licoes_registrar_abertura(p_chave text)
returns void language plpgsql security invoker set search_path = public
as $$
begin
  if auth.uid() is null then raise exception 'sem sessao'; end if;
  insert into public.licoes_progresso_conta
    (user_id, chave, aberturas, ultimo_acesso_em, updated_at)
  values (auth.uid(), p_chave, 1, now(), now())
  on conflict (user_id, chave) do update
    set aberturas = public.licoes_progresso_conta.aberturas + 1,
        ultimo_acesso_em = now(), updated_at = now();
end;
$$;
revoke all on function public.licoes_registrar_abertura(text) from public, anon;
grant execute on function public.licoes_registrar_abertura(text) to authenticated;

commit;
