-- Onboarding Jornada Visual e teste gratuito de 3 dias no servidor.
-- Regra 612, ordem de Wesley em 2026-12-24.
-- Idempotente: pode rodar de novo sem duplicar triagem nem estender teste.
-- Backup antes de aplicar: profiles, triagem_respostas e
-- funil_assinatura_eventos em ~/backups/estudos na VPS Estudos.
begin;

alter table public.triagem_respostas
  add column if not exists onboarding_tipo text,
  add column if not exists objetivo_id text,
  add column if not exists objetivo_label text,
  add column if not exists dificuldade_id text,
  add column if not exists dificuldade_label text,
  add column if not exists rotina_id text,
  add column if not exists rotina_label text,
  add column if not exists plano_interesse text,
  add column if not exists trial_solicitado boolean not null default false,
  add column if not exists atualizado_em timestamptz;

create unique index if not exists triagem_jornada_visual_user_uidx
  on public.triagem_respostas (user_id)
  where onboarding_tipo = 'jornada_visual';

alter table public.profiles
  add column if not exists onboarding_tipo text,
  add column if not exists objetivo_perfil text,
  add column if not exists dificuldade_perfil text,
  add column if not exists rotina_perfil text,
  add column if not exists plano_interesse text,
  add column if not exists trial_iniciado_em timestamptz,
  add column if not exists trial_expira_em timestamptz;

create table if not exists public.assinatura_trials_estudos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  plano_codigo text not null default 'trial_3_dias'
    check (plano_codigo = 'trial_3_dias'),
  origem text not null default 'onboarding_jornada_visual',
  status text not null default 'ativo'
    check (status in ('ativo', 'expirado', 'convertido', 'cancelado')),
  iniciado_em timestamptz not null default now(),
  expira_em timestamptz not null,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  check (expira_em > iniciado_em),
  check (expira_em <= iniciado_em + interval '3 days')
);

create index if not exists assinatura_trials_estudos_expira_idx
  on public.assinatura_trials_estudos (expira_em);

alter table public.assinatura_trials_estudos enable row level security;
revoke all on public.assinatura_trials_estudos
  from public, anon, authenticated;
grant select on public.assinatura_trials_estudos to authenticated;
grant select, insert, update, delete
  on public.assinatura_trials_estudos to service_role;

drop policy if exists assinatura_trials_estudos_dono_select
  on public.assinatura_trials_estudos;
create policy assinatura_trials_estudos_dono_select
  on public.assinatura_trials_estudos
  for select
  to authenticated
  using (user_id = (select auth.uid()));

create or replace function public.concluir_onboarding_jornada_visual_estudos(
  p_dados jsonb,
  p_iniciar_trial boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'auth', 'pg_temp'
as $function$
declare
  v_user auth.users%rowtype;
  v_nome text;
  v_categoria text;
  v_genero text;
  v_persona text;
  v_faixa text;
  v_dor_id text;
  v_dor_label text;
  v_dor_solucao text;
  v_objetivo_id text;
  v_objetivo_label text;
  v_dificuldade_id text;
  v_dificuldade_label text;
  v_rotina_id text;
  v_rotina_label text;
  v_plano text;
  v_trial public.assinatura_trials_estudos%rowtype;
  v_trial_criado boolean := false;
  v_agora timestamptz := now();
begin
  if auth.uid() is null then
    raise exception 'auth_required: Entre para concluir a triagem.'
      using errcode = '42501';
  end if;

  select * into v_user from auth.users where id = auth.uid();
  if not found then
    raise exception 'user_not_found: Conta nao encontrada.'
      using errcode = 'P0002';
  end if;

  v_nome := nullif(left(trim(coalesce(p_dados ->> 'nome', '')), 60), '');
  v_categoria := lower(trim(coalesce(p_dados ->> 'categoria', '')));
  if v_categoria not in (
    'faculdade', 'faculdade-oab', 'concurso', 'advogado', 'professor'
  ) then
    v_categoria := 'faculdade';
  end if;

  v_genero := lower(trim(coalesce(p_dados ->> 'genero', 'unissex')));
  if v_genero not in ('m', 'f', 'unissex') then
    v_genero := 'unissex';
  end if;

  v_persona := case
    when v_categoria = 'concurso' and v_genero = 'f' then 'Concurseira'
    when v_categoria = 'concurso' then 'Concurseiro'
    when v_categoria = 'advogado' and v_genero = 'f' then 'Advogada'
    when v_categoria = 'advogado' then 'Advogado'
    when v_categoria = 'professor' and v_genero = 'f' then 'Professora'
    when v_categoria = 'professor' then 'Professor'
    when v_categoria = 'faculdade-oab' then 'OAB'
    else 'Faculdade'
  end;

  v_faixa := trim(coalesce(p_dados ->> 'faixa_etaria', ''));
  if v_faixa not in (
    '18 a 24 anos', '25 a 34 anos', '35 a 44 anos',
    '45 a 54 anos', '55 anos ou mais', 'Menos de 18 anos'
  ) then
    v_faixa := null;
  end if;

  v_dor_id := lower(trim(coalesce(p_dados ->> 'dor_id', '')));
  select dor_label, dor_solucao
    into v_dor_label, v_dor_solucao
  from (values
    ('desatualizada', 'Leis desatualizadas',
     'Suas leis ficam sempre na versão vigente, e o Radar avisa a cada mudança.'),
    ('dificil', 'Lei difícil de entender',
     'Cada artigo vem explicado em linguagem simples, com exemplo prático.'),
    ('jurisprudencia', 'Achar jurisprudência demora',
     'Súmulas e decisões aparecem ligadas ao artigo, sem caçar em mil sites.'),
    ('espalhado', 'Material espalhado',
     'Lei, explicação, áudio, livros e questões, tudo num só lugar.'),
    ('comecar', 'Não sei por onde começar',
     'Você recebe trilhas por área, na ordem certa para estudar.')
  ) as dores(id, dor_label, dor_solucao)
  where id = v_dor_id;
  if v_dor_label is null then
    v_dor_id := null;
    v_dor_solucao :=
      'Toda a legislação atualizada, com narração, explicação e jurisprudência no mesmo lugar.';
  end if;

  v_objetivo_id := lower(trim(coalesce(p_dados ->> 'objetivo_id', '')));
  v_objetivo_label := case v_objetivo_id
    when 'aprovacao' then 'Passar na prova'
    when 'base' then 'Construir a base'
    when 'fixacao' then 'Revisar e fixar'
    when 'pratica' then 'Atuar com segurança'
    when 'constancia' then 'Criar constância'
    else null
  end;
  if v_objetivo_label is null then v_objetivo_id := null; end if;

  v_dificuldade_id :=
    lower(trim(coalesce(p_dados ->> 'dificuldade_id', '')));
  v_dificuldade_label := case v_dificuldade_id
    when 'constitucional' then 'Direito Constitucional'
    when 'penal' then 'Penal e Processo Penal'
    when 'civil' then 'Civil e Processo Civil'
    when 'administrativo_tributario' then 'Administrativo e Tributário'
    when 'trabalho_previdenciario' then 'Trabalho e Previdenciário'
    when 'nao_sei' then 'Ainda não sei'
    else null
  end;
  if v_dificuldade_label is null then v_dificuldade_id := null; end if;

  v_rotina_id := lower(trim(coalesce(p_dados ->> 'rotina_id', '')));
  v_rotina_label := case v_rotina_id
    when '15min' then '15 minutos por dia'
    when '30min' then '30 minutos por dia'
    when '60min' then '1 hora por dia'
    when '120min' then '2 horas ou mais por dia'
    when 'fins_de_semana' then 'Mais nos fins de semana'
    else null
  end;
  if v_rotina_label is null then v_rotina_id := null; end if;

  v_plano := lower(trim(coalesce(p_dados ->> 'plano_interesse', 'anual')));
  if v_plano not in ('mensal', 'anual', 'vitalicio') then
    v_plano := 'anual';
  end if;

  insert into public.triagem_respostas (
    user_id, nome, categoria, genero, persona_label, faixa_etaria,
    dor_id, dor_label, dor_solucao, interesses, areas_interesse,
    onboarding_tipo, objetivo_id, objetivo_label,
    dificuldade_id, dificuldade_label, rotina_id, rotina_label,
    plano_interesse, trial_solicitado, atualizado_em
  ) values (
    v_user.id, v_nome, v_categoria, v_genero, v_persona, v_faixa,
    v_dor_id, v_dor_label, v_dor_solucao,
    case when v_dor_id is null then '[]'::jsonb
         else jsonb_build_array(v_dor_id) end,
    case when v_dificuldade_id is null or v_dificuldade_id = 'nao_sei'
         then '[]'::jsonb else jsonb_build_array(v_dificuldade_id) end,
    'jornada_visual', v_objetivo_id, v_objetivo_label,
    v_dificuldade_id, v_dificuldade_label, v_rotina_id, v_rotina_label,
    v_plano, coalesce(p_iniciar_trial, false), v_agora
  )
  on conflict (user_id) where onboarding_tipo = 'jornada_visual'
  do update set
    nome = excluded.nome,
    categoria = excluded.categoria,
    genero = excluded.genero,
    persona_label = excluded.persona_label,
    faixa_etaria = excluded.faixa_etaria,
    dor_id = excluded.dor_id,
    dor_label = excluded.dor_label,
    dor_solucao = excluded.dor_solucao,
    interesses = excluded.interesses,
    areas_interesse = excluded.areas_interesse,
    objetivo_id = excluded.objetivo_id,
    objetivo_label = excluded.objetivo_label,
    dificuldade_id = excluded.dificuldade_id,
    dificuldade_label = excluded.dificuldade_label,
    rotina_id = excluded.rotina_id,
    rotina_label = excluded.rotina_label,
    plano_interesse = excluded.plano_interesse,
    trial_solicitado =
      public.triagem_respostas.trial_solicitado or excluded.trial_solicitado,
    atualizado_em = excluded.atualizado_em;

  if coalesce(p_iniciar_trial, false) then
    insert into public.assinatura_trials_estudos (
      user_id, plano_codigo, origem, status, iniciado_em, expira_em
    ) values (
      v_user.id, 'trial_3_dias', 'onboarding_jornada_visual', 'ativo',
      v_agora, v_agora + interval '3 days'
    )
    on conflict (user_id) do nothing
    returning * into v_trial;

    if v_trial.id is not null then
      v_trial_criado := true;
    else
      select * into v_trial
      from public.assinatura_trials_estudos
      where user_id = v_user.id;
    end if;

    if to_regclass('public.funil_assinatura_eventos') is not null
       and not public.admin_email_estudos(v_user.email)
       and not public.conta_teste_admin_estudos(v_user.email) then
      insert into public.funil_assinatura_eventos (
        user_id, evento, plano_codigo, metodo, ocorrido_em, dia
      ) values (
        v_user.id, 'iniciou_teste', 'trial_3_dias', null,
        v_trial.iniciado_em,
        (v_trial.iniciado_em at time zone 'America/Sao_Paulo')::date
      )
      on conflict do nothing;
    end if;
  end if;

  insert into public.profiles (
    id, email, display_name, nome, status_perfil, categoria_perfil,
    genero_perfil, faixa_etaria, interesses, areas_interesse,
    desktop_onboarding_done_at, onboarding_completed_at,
    onboarding_tipo, objetivo_perfil, dificuldade_perfil,
    rotina_perfil, plano_interesse, trial_iniciado_em, trial_expira_em,
    updated_at
  )
  select
    v_user.id, v_user.email, v_nome, v_nome, v_categoria, v_categoria,
    v_genero, v_faixa,
    case when v_dor_id is null then '{}'::text[] else array[v_dor_id] end,
    case when v_dificuldade_id is null or v_dificuldade_id = 'nao_sei'
         then '{}'::text[] else array[v_dificuldade_id] end,
    v_agora, v_agora, 'jornada_visual', v_objetivo_id,
    v_dificuldade_id, v_rotina_id, v_plano,
    v_trial.iniciado_em, v_trial.expira_em, v_agora
  where not exists (
    select 1 from public.profiles where id = v_user.id
  );

  update public.profiles set
    display_name = coalesce(v_nome, display_name),
    nome = coalesce(v_nome, nome),
    status_perfil = v_categoria,
    categoria_perfil = v_categoria,
    genero_perfil = v_genero,
    faixa_etaria = coalesce(v_faixa, faixa_etaria),
    interesses =
      case when v_dor_id is null then interesses else array[v_dor_id] end,
    areas_interesse =
      case when v_dificuldade_id is null or v_dificuldade_id = 'nao_sei'
           then areas_interesse else array[v_dificuldade_id] end,
    desktop_onboarding_done_at = v_agora,
    onboarding_completed_at = coalesce(onboarding_completed_at, v_agora),
    onboarding_tipo = 'jornada_visual',
    objetivo_perfil = v_objetivo_id,
    dificuldade_perfil = v_dificuldade_id,
    rotina_perfil = v_rotina_id,
    plano_interesse = v_plano,
    trial_iniciado_em = coalesce(v_trial.iniciado_em, trial_iniciado_em),
    trial_expira_em = coalesce(v_trial.expira_em, trial_expira_em),
    updated_at = v_agora
  where id = v_user.id;

  return jsonb_build_object(
    'ok', true,
    'onboarding_tipo', 'jornada_visual',
    'trial', jsonb_build_object(
      'solicitado', coalesce(p_iniciar_trial, false),
      'criado_agora', v_trial_criado,
      'ativo', v_trial.id is not null and v_trial.expira_em > v_agora
        and v_trial.status = 'ativo',
      'plano_codigo', v_trial.plano_codigo,
      'iniciado_em', v_trial.iniciado_em,
      'expira_em', v_trial.expira_em
    )
  );
end;
$function$;

revoke all on function public.concluir_onboarding_jornada_visual_estudos(
  jsonb, boolean
) from public, anon;
grant execute on function public.concluir_onboarding_jornada_visual_estudos(
  jsonb, boolean
) to authenticated, service_role;

commit;
