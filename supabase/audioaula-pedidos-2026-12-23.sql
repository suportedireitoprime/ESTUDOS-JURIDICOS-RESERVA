-- Audioaula pedida pelo Chat Juridico e pelo Horus, decisao de
-- Wesley em 2026-12-23. Regra 545: tabela nova nasce com RLS
-- ligado, policies e grants minimos na mesma transacao.
-- Regra 544 e simulacao aprovada: plano mensal ativo tem 5
-- audioaulas novas por mes, tema ja no cache nao gasta limite.
-- Uso mensal e contagem de pedidos com gastou_limite true no
-- mes corrente, sem tabela de uso separada para nao divergir.
-- Posicao na fila e derivavel da ordem de criado_em entre os
-- pedidos ativos, ver view audioaula_fila_posicao.
-- Banco alvo: estudos-db da VPS Oracle, nunca o supabase-db do
-- Vacatio. Build 174 congelada, nada de interface aqui.

begin;

create table if not exists public.audioaula_cache (
  tema_chave text primary key
    check (char_length(tema_chave) between 3 and 200),
  tema text not null check (char_length(tema) between 3 and 300),
  audio_url text not null check (audio_url like 'https://%'),
  transcricao text not null default '',
  estudo jsonb not null default '{}'::jsonb,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

create table if not exists public.audioaula_pedidos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  tema text not null check (char_length(tema) between 3 and 300),
  tema_chave text not null
    check (char_length(tema_chave) between 3 and 200),
  origem text not null default 'chat'
    check (origem in ('chat', 'horus')),
  estado text not null default 'recebido'
    check (estado in (
      'recebido', 'verificando', 'gerando',
      'pronto', 'recusado', 'erro'
    )),
  etapa text not null default 'recebido'
    check (char_length(etapa) between 1 and 60),
  audio_url text check (audio_url is null or audio_url like 'https://%'),
  transcricao text,
  estudo jsonb,
  motivo_recusa text,
  gastou_limite boolean not null default false,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  pronto_em timestamptz
);

-- Um pedido ativo por pessoa e tema, clique repetido nao duplica.
create unique index if not exists audioaula_pedidos_ativo_unico_idx
  on public.audioaula_pedidos (user_id, tema_chave)
  where estado in ('recebido', 'verificando', 'gerando');

create index if not exists audioaula_pedidos_user_criado_idx
  on public.audioaula_pedidos (user_id, criado_em desc);
create index if not exists audioaula_pedidos_estado_criado_idx
  on public.audioaula_pedidos (estado, criado_em);
create index if not exists audioaula_pedidos_tema_chave_idx
  on public.audioaula_pedidos (tema_chave);
-- Contagem do limite mensal, so linhas que gastaram.
create index if not exists audioaula_pedidos_uso_mensal_idx
  on public.audioaula_pedidos (user_id, criado_em desc)
  where gastou_limite;

-- atualizado_em sempre do servidor, nunca do cliente.
create or replace function public.audioaula_tocar_atualizado()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  new.atualizado_em := now();
  return new;
end;
$$;
revoke all on function public.audioaula_tocar_atualizado()
  from public, anon, authenticated;

drop trigger if exists audioaula_pedidos_tocar
  on public.audioaula_pedidos;
create trigger audioaula_pedidos_tocar
  before update on public.audioaula_pedidos
  for each row execute function public.audioaula_tocar_atualizado();

drop trigger if exists audioaula_cache_tocar
  on public.audioaula_cache;
create trigger audioaula_cache_tocar
  before update on public.audioaula_cache
  for each row execute function public.audioaula_tocar_atualizado();

-- Posicao derivavel na fila ativa, 1 e o proximo a gerar.
-- security_invoker: a RLS de pedidos manda, dono ve so o seu.
create or replace view public.audioaula_fila_posicao
with (security_invoker = true) as
select
  id,
  user_id,
  estado,
  criado_em,
  row_number() over (order by criado_em, id) as posicao
from public.audioaula_pedidos
where estado in ('recebido', 'verificando', 'gerando');

-- RLS ligado na mesma transacao, regra 545.
alter table public.audioaula_pedidos enable row level security;
alter table public.audioaula_cache enable row level security;

-- Grants minimos: anon nenhum, authenticated so select e insert
-- em pedidos, cache so servidor com service role.
revoke all on public.audioaula_pedidos from public, anon, authenticated;
revoke all on public.audioaula_cache from public, anon, authenticated;
revoke truncate, references, trigger
  on public.audioaula_pedidos from public, anon, authenticated;
revoke truncate, references, trigger
  on public.audioaula_cache from public, anon, authenticated;
grant select, insert on public.audioaula_pedidos to authenticated;
revoke all on public.audioaula_fila_posicao
  from public, anon, authenticated;
revoke truncate, references, trigger
  on public.audioaula_fila_posicao from public, anon, authenticated;
grant select on public.audioaula_fila_posicao to authenticated;

-- Dono le e cria o proprio pedido. Update e delete so servidor,
-- sem policy e sem grant, a pessoa nao muda estado nem audio.
drop policy if exists audioaula_pedidos_select_dono
  on public.audioaula_pedidos;
create policy audioaula_pedidos_select_dono
  on public.audioaula_pedidos
  for select
  to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists audioaula_pedidos_insert_dono
  on public.audioaula_pedidos;
create policy audioaula_pedidos_insert_dono
  on public.audioaula_pedidos
  for insert
  to authenticated
  with check (
    user_id = (select auth.uid())
    and estado = 'recebido'
    and audio_url is null
    and gastou_limite = false
  );

-- Cache sem policy nenhuma: cliente nao le nem escreve direto,
-- quem entrega tema pronto e a funcao audioaula-pedido.

-- Seed real provada em 2026-12-23: audio da sumula 340 do STF
-- ja existe no R2, range respondeu 206, enunciado confere no
-- banco, bens dominicais nao podem ser adquiridos por
-- usucapiao. Tema seed nomeado pelo conteudo real do audio,
-- nao e aula geral de usucapiao.
insert into public.audioaula_cache
  (tema_chave, tema, audio_url, transcricao, estudo)
values (
  'usucapiao de bem publico sumula 340 stf',
  'Usucapião de bem público, súmula 340 do STF',
  'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/audioaulas/sumulas/stf-0340-droll-barge.mp3',
  '',
  jsonb_build_object(
    'fonte', 'sumulas',
    'tribunal', 'STF',
    'numero', 340,
    'enunciado',
    'Desde a vigência do Código Civil, os bens dominicais, como os demais bens públicos, não podem ser adquiridos por usucapião.'
  )
)
on conflict (tema_chave) do nothing;

commit;
