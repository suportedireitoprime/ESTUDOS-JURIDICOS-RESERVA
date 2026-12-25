-- Funil Admin de assinatura, ordem de Wesley em 2026-12-23.
-- Presenca e cadastro separados da triagem: online 5 min, online
-- 30 min, online hoje e cadastrados hoje em cima. Embaixo, viu
-- planos, abriu checkout, preencheu informacoes com formulario
-- valido antes de enviar, enviou pagamento e assinou ou teste.
-- Evento de tela nasce na RPC da conta logada. Enviou pagamento
-- tambem le as intencoes reais do Asaas. Assinou ou teste le as
-- tabelas de assinatura e o evento do teste local de 3 dias.
begin;

create table if not exists public.funil_assinatura_eventos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  evento text not null check (evento in (
    'viu_planos', 'abriu_checkout', 'preencheu_informacoes',
    'enviou_pagamento', 'iniciou_teste'
  )),
  plano_codigo text,
  metodo text,
  ocorrido_em timestamptz not null default now(),
  dia date not null,
  criado_em timestamptz not null default now()
);

-- Tabela ja existente da regra 509: troca a trava de eventos para
-- aceitar preencheu_informacoes sem apagar evento nenhum.
do $bloco$
declare
  v_restricao text;
begin
  select conname into v_restricao
  from pg_constraint
  where conrelid = 'public.funil_assinatura_eventos'::regclass
    and contype = 'c'
    and pg_get_constraintdef(oid) like '%viu_planos%'
  limit 1;
  if v_restricao is not null then
    execute format(
      'alter table public.funil_assinatura_eventos drop constraint %I',
      v_restricao
    );
  end if;
  alter table public.funil_assinatura_eventos
    add constraint funil_assinatura_eventos_evento_check
    check (evento in (
      'viu_planos', 'abriu_checkout', 'preencheu_informacoes',
      'enviou_pagamento', 'iniciou_teste'
    ));
end
$bloco$;

create unique index if not exists funil_assinatura_eventos_dedupe_idx
  on public.funil_assinatura_eventos (
    user_id, evento, dia,
    coalesce(plano_codigo, ''), coalesce(metodo, '')
  );
create index if not exists funil_assinatura_eventos_dia_idx
  on public.funil_assinatura_eventos (dia, evento, user_id);

alter table public.funil_assinatura_eventos enable row level security;
revoke all on public.funil_assinatura_eventos from public, anon, authenticated;
grant select, insert, update, delete
  on public.funil_assinatura_eventos to service_role;


create or replace function public.conta_teste_admin_estudos(p_email text)
returns boolean
language sql
immutable
set search_path to ''
as $function$
  select lower(coalesce(p_email, '')) like '%@example.com'
      or lower(coalesce(p_email, '')) like '%@example.org'
      or lower(coalesce(p_email, '')) like '%@example.net'
      or lower(coalesce(p_email, '')) like '%@test.local';
$function$;

revoke all on function public.conta_teste_admin_estudos(text)
  from public, anon, authenticated;
grant execute on function public.conta_teste_admin_estudos(text)
  to service_role;

create or replace function public.registrar_evento_funil_assinatura_estudos(
  p_evento text,
  p_plano text default null,
  p_metodo text default null,
  p_ocorrido_em timestamptz default null
)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'auth', 'pg_temp'
as $function$
declare
  v_user auth.users%rowtype;
  v_evento text := lower(trim(coalesce(p_evento, '')));
  v_plano text := nullif(lower(trim(coalesce(p_plano, ''))), '');
  v_metodo text := nullif(lower(trim(coalesce(p_metodo, ''))), '');
  v_ocorrido timestamptz := coalesce(p_ocorrido_em, now());
begin
  if auth.uid() is null then
    raise exception 'auth_required: Entre para registrar o evento.'
      using errcode = '42501';
  end if;
  if v_evento not in (
    'viu_planos', 'abriu_checkout', 'preencheu_informacoes',
    'enviou_pagamento', 'iniciou_teste'
  ) then
    raise exception 'evento_invalido: Etapa do funil desconhecida.'
      using errcode = '22023';
  end if;
  if v_plano is not null and v_plano not in (
    'mensal', 'anual', 'vitalicio', 'trial_3_dias'
  ) then
    v_plano := null;
  end if;
  if v_metodo is not null and v_metodo not in ('cartao', 'pix') then
    v_metodo := null;
  end if;
  if v_ocorrido > now() + interval '60 seconds'
     or v_ocorrido < now() - interval '30 days' then
    v_ocorrido := now();
  end if;

  select * into v_user from auth.users where id = auth.uid();
  if not found then
    raise exception 'user_not_found: Conta nao encontrada.'
      using errcode = 'P0002';
  end if;
  if public.admin_email_estudos(v_user.email)
     or public.conta_teste_admin_estudos(v_user.email) then
    return jsonb_build_object('ok', true, 'ignorado_admin_ou_teste', true);
  end if;

  insert into public.funil_assinatura_eventos (
    user_id, evento, plano_codigo, metodo, ocorrido_em, dia
  ) values (
    v_user.id, v_evento, v_plano, v_metodo, v_ocorrido,
    (v_ocorrido at time zone 'America/Sao_Paulo')::date
  )
  on conflict (
    user_id, evento, dia,
    coalesce(plano_codigo, ''), coalesce(metodo, '')
  ) do update
  set ocorrido_em = greatest(
        public.funil_assinatura_eventos.ocorrido_em,
        excluded.ocorrido_em
      );

  return jsonb_build_object('ok', true, 'evento', v_evento);
end;
$function$;

revoke all on function public.registrar_evento_funil_assinatura_estudos(
  text, text, text, timestamptz
) from public, anon;
grant execute on function public.registrar_evento_funil_assinatura_estudos(
  text, text, text, timestamptz
) to authenticated, service_role;

create or replace function public.admin_eventos_funil_assinatura_estudos()
returns table (
  user_id uuid,
  evento text,
  ocorrido_em timestamptz,
  rotulo text
)
language sql
stable
security definer
set search_path to 'public', 'auth', 'pg_temp'
as $function$
  select
    e.user_id,
    e.evento,
    e.ocorrido_em,
    case e.evento
      when 'viu_planos' then 'Viu planos'
      when 'abriu_checkout' then
        'Abriu checkout' || case when e.plano_codigo is null then ''
          else ', plano ' || e.plano_codigo end
      when 'preencheu_informacoes' then
        'Preencheu informações' || case when e.metodo is null then ''
          else ', ' || e.metodo end
          || case when e.plano_codigo is null then ''
            else ', plano ' || e.plano_codigo end
      when 'enviou_pagamento' then
        'Enviou pagamento' || case when e.metodo is null then ''
          else ', ' || e.metodo end
          || case when e.plano_codigo is null then ''
            else ', plano ' || e.plano_codigo end
      when 'iniciou_teste' then 'Iniciou teste de 3 dias'
      else e.evento
    end
  from public.funil_assinatura_eventos e
  where e.evento in (
    'viu_planos', 'abriu_checkout', 'preencheu_informacoes',
    'enviou_pagamento'
  )

  union all

  select
    i.user_id,
    'enviou_pagamento',
    i.created_at,
    'Enviou pagamento, ' || coalesce(i.billing_type, 'asaas')
      || ', plano ' || coalesce(i.plano_codigo, '')
      || ', status ' || coalesce(i.status, '')
  from public.asaas_checkout_intencoes i
  where i.user_id is not null and i.created_at is not null

  union all

  select
    i.user_id,
    'assinou_ou_teste',
    i.inicio_em,
    'Assinou ou iniciou plano, fonte ' || i.origem
  from public.admin_inicios_plano_estudos() i

  union all

  select
    e.user_id,
    'assinou_ou_teste',
    e.ocorrido_em,
    'Iniciou teste de 3 dias'
  from public.funil_assinatura_eventos e
  where e.evento = 'iniciou_teste';
$function$;

revoke all on function public.admin_eventos_funil_assinatura_estudos()
  from public, anon, authenticated;
grant execute on function public.admin_eventos_funil_assinatura_estudos()
  to service_role;

CREATE OR REPLACE FUNCTION public.admin_lista_dia_estudos(p_tipo text, p_dia date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
declare
  v_dia date := coalesce(
    p_dia,
    (now() at time zone 'America/Sao_Paulo')::date
  );
  v_tipo text := coalesce(nullif(trim(p_tipo), ''), 'online_hoje');
  v_provider text;
  v_resultado jsonb;
begin
  perform public.exigir_admin_estudos();

  if v_tipo like 'provider:%' then
    v_provider := split_part(v_tipo, ':', 2);
    v_tipo := split_part(v_tipo, ':', 3);
  end if;

  with base as (
    select pessoa
    from public.admin_pessoas_base_estudos() pessoa
    where not coalesce((pessoa ->> 'admin')::boolean, false)
      and not public.conta_teste_admin_estudos(pessoa ->> 'email')
      and (v_provider is null or pessoa ->> 'provider' = v_provider)
  ),
  escolhidos as (
    select
      b.pessoa,
      act.last_seen_at as ordem_em,
      act.acessos_hoje,
      act.segundos_hoje,
      act.last_seen_at as evento_em,
      case when v_tipo = 'online_30min'
        then 'Online nos últimos 30 minutos'
        else 'Online nos últimos 5 minutos'
      end as evento_rotulo
    from base b
    join public.user_activity_log act
      on act.user_id = (b.pessoa ->> 'id')::uuid
    where v_tipo in ('online_5min', 'online_30min')
      and act.last_seen_at >= now() - case
        when v_tipo = 'online_30min' then interval '30 minutes'
        else interval '5 minutes'
      end
      and act.last_seen_at <= now() + interval '60 seconds'

    union all

    select
      b.pessoa,
      d.ultimo_sinal_em as ordem_em,
      d.acessos as acessos_hoje,
      d.segundos as segundos_hoje,
      d.ultimo_sinal_em as evento_em,
      'Online hoje'::text as evento_rotulo
    from base b
    join public.user_daily_activity d
      on d.user_id = (b.pessoa ->> 'id')::uuid
    where v_tipo = 'online_hoje'
      and d.dia = v_dia

    union all

    select
      b.pessoa,
      (b.pessoa ->> 'criado_em')::timestamptz as ordem_em,
      coalesce((b.pessoa ->> 'acessos_hoje')::integer, 0),
      coalesce((b.pessoa ->> 'segundos_hoje')::integer, 0),
      (b.pessoa ->> 'criado_em')::timestamptz as evento_em,
      'Cadastro criado'::text as evento_rotulo
    from base b
    where v_tipo = 'cadastrados'
      and ((b.pessoa ->> 'criado_em')::timestamptz
        at time zone 'America/Sao_Paulo')::date = v_dia

    union all

    select
      b.pessoa,
      max(e.ocorrido_em) as ordem_em,
      coalesce((b.pessoa ->> 'acessos_hoje')::integer, 0),
      coalesce((b.pessoa ->> 'segundos_hoje')::integer, 0),
      max(e.ocorrido_em) as evento_em,
      (array_agg(e.rotulo order by e.ocorrido_em desc))[1] as evento_rotulo
    from base b
    join public.admin_eventos_funil_assinatura_estudos() e
      on e.user_id = (b.pessoa ->> 'id')::uuid
    where v_tipo in (
        'viu_planos', 'abriu_checkout', 'preencheu_informacoes',
        'enviou_pagamento', 'plano'
      )
      and e.evento = case when v_tipo = 'plano'
        then 'assinou_ou_teste' else v_tipo end
      and (e.ocorrido_em at time zone 'America/Sao_Paulo')::date = v_dia
    group by b.pessoa
  )
  select coalesce(
    jsonb_agg(
      pessoa || jsonb_build_object(
        'acessos_hoje', acessos_hoje,
        'segundos_hoje', segundos_hoje,
        'ultimo_sinal_em', coalesce(
          pessoa -> 'ultimo_sinal_em',
          to_jsonb(ordem_em)
        ),
        'evento_em', evento_em,
        'evento_rotulo', evento_rotulo
      )
      order by ordem_em desc nulls last
    ),
    '[]'::jsonb
  )
  into v_resultado
  from escolhidos;

  return coalesce(v_resultado, '[]'::jsonb);
end;
$function$;

CREATE OR REPLACE FUNCTION public.admin_metricas_dia_estudos(p_dia date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$
declare
  v_dia date := coalesce(
    p_dia,
    (now() at time zone 'America/Sao_Paulo')::date
  );
  v_resultado jsonb;
  v_presenca_total bigint;
  v_presenca_nao_admin bigint;
  v_fontes_plano jsonb;
begin
  perform public.exigir_admin_estudos();

  select count(*) into v_presenca_total
  from public.user_activity_log;

  select count(*) into v_presenca_nao_admin
  from public.user_activity_log act
  join auth.users u on u.id = act.user_id
  where not public.admin_email_estudos(u.email)
        and not public.conta_teste_admin_estudos(u.email);

  v_fontes_plano := public.admin_fontes_plano_estudos(v_dia);

  select jsonb_build_object(
    'dia', v_dia,
    'fonte', 'supabase-estudos-vps',
    'gerado_em', now(),
    'diagnostico_alerta',
      'Fonte: VPS Estudos. Online conta só o sinal do aplicativo novo '
      || 'na VPS, sem admin; uso no aplicativo antigo/Cloud não entra. '
      || 'Cadastros e planos contam só o já sincronizado na VPS. '
      || 'Presenca e cadastro separados da triagem. Triagem conta '
      || 'pessoas distintas por etapa no dia: viu planos, abriu '
      || 'checkout, preencheu informacoes, enviou pagamento e '
      || 'assinou ou iniciou teste.',
    'escopo_online',
      'heartbeat do aplicativo novo em user_activity_log, sem admin',
    'escopo_cadastrados',
      'auth.users ja presente na VPS, dia America/Sao_Paulo, sem admin',
    'escopo_plano',
      'eventos reais do funil, intencoes Asaas e inicio de Premium ou teste',
    'auth_users_total', (select count(*) from auth.users),
    'profiles_total', (select count(*) from public.profiles),
    'presenca_total', v_presenca_total,
    'presenca_nao_admin_total', v_presenca_nao_admin,
    'ultimo_sinal_presenca_em', (
      select max(last_seen_at) from public.user_activity_log
    ),
    'ultimo_cadastro_em', (select max(created_at) from auth.users),
    'ultimo_login_em', (select max(last_sign_in_at) from auth.users),
    'fontes_plano', v_fontes_plano,
    'online_5min', (
      select count(*)
      from public.user_activity_log act
      join auth.users u on u.id = act.user_id
      where act.last_seen_at >= now() - interval '5 minutes'
        and act.last_seen_at <= now() + interval '60 seconds'
        and not public.admin_email_estudos(u.email)
        and not public.conta_teste_admin_estudos(u.email)
    ),
    'online_30min', (
      select count(*)
      from public.user_activity_log act
      join auth.users u on u.id = act.user_id
      where act.last_seen_at >= now() - interval '30 minutes'
        and act.last_seen_at <= now() + interval '60 seconds'
        and not public.admin_email_estudos(u.email)
        and not public.conta_teste_admin_estudos(u.email)
    ),
    'online_hoje', (
      select count(distinct d.user_id)
      from public.user_daily_activity d
      join auth.users u on u.id = d.user_id
      where d.dia = v_dia
        and not public.admin_email_estudos(u.email)
        and not public.conta_teste_admin_estudos(u.email)
    ),
    'cadastrados_hoje', (
      select count(*)
      from auth.users u
      where (u.created_at at time zone 'America/Sao_Paulo')::date = v_dia
        and not public.admin_email_estudos(u.email)
        and not public.conta_teste_admin_estudos(u.email)
    ),
    'viu_planos_hoje', (
      select count(distinct e.user_id)
      from public.admin_eventos_funil_assinatura_estudos() e
      join auth.users u on u.id = e.user_id
      where e.evento = 'viu_planos'
        and (e.ocorrido_em at time zone 'America/Sao_Paulo')::date = v_dia
        and not public.admin_email_estudos(u.email)
        and not public.conta_teste_admin_estudos(u.email)
    ),
    'abriu_checkout_hoje', (
      select count(distinct e.user_id)
      from public.admin_eventos_funil_assinatura_estudos() e
      join auth.users u on u.id = e.user_id
      where e.evento = 'abriu_checkout'
        and (e.ocorrido_em at time zone 'America/Sao_Paulo')::date = v_dia
        and not public.admin_email_estudos(u.email)
        and not public.conta_teste_admin_estudos(u.email)
    ),
    'preencheu_informacoes_hoje', (
      select count(distinct e.user_id)
      from public.admin_eventos_funil_assinatura_estudos() e
      join auth.users u on u.id = e.user_id
      where e.evento = 'preencheu_informacoes'
        and (e.ocorrido_em at time zone 'America/Sao_Paulo')::date = v_dia
        and not public.admin_email_estudos(u.email)
        and not public.conta_teste_admin_estudos(u.email)
    ),
    'enviou_pagamento_hoje', (
      select count(distinct e.user_id)
      from public.admin_eventos_funil_assinatura_estudos() e
      join auth.users u on u.id = e.user_id
      where e.evento = 'enviou_pagamento'
        and (e.ocorrido_em at time zone 'America/Sao_Paulo')::date = v_dia
        and not public.admin_email_estudos(u.email)
        and not public.conta_teste_admin_estudos(u.email)
    ),
    'assinou_ou_teste_hoje', (
      select count(distinct e.user_id)
      from public.admin_eventos_funil_assinatura_estudos() e
      join auth.users u on u.id = e.user_id
      where e.evento = 'assinou_ou_teste'
        and (e.ocorrido_em at time zone 'America/Sao_Paulo')::date = v_dia
        and not public.admin_email_estudos(u.email)
        and not public.conta_teste_admin_estudos(u.email)
    ),
    'iniciou_plano', (
      select count(distinct e.user_id)
      from public.admin_eventos_funil_assinatura_estudos() e
      join auth.users u on u.id = e.user_id
      where e.evento = 'assinou_ou_teste'
        and (e.ocorrido_em at time zone 'America/Sao_Paulo')::date = v_dia
        and not public.admin_email_estudos(u.email)
        and not public.conta_teste_admin_estudos(u.email)
    )
  ) into v_resultado;

  return v_resultado;
end;
$function$;

CREATE OR REPLACE FUNCTION public.admin_totais_estudos(p_tipo text, p_dia date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$
declare
  v_dia date := coalesce(
    p_dia,
    (now() at time zone 'America/Sao_Paulo')::date
  );
  v_tipo text := coalesce(nullif(trim(p_tipo), ''), 'cadastrados');
  v_resultado jsonb;
begin
  perform public.exigir_admin_estudos();
  if v_tipo in ('online_5min', 'online_30min') then
    v_tipo := 'online_hoje';
  end if;

  with eventos as (
    select d.user_id, d.dia as evento_dia
    from public.user_daily_activity d
    where v_tipo = 'online_hoje'
    union all
    select u.id,
      (u.created_at at time zone 'America/Sao_Paulo')::date
    from auth.users u
    where v_tipo = 'cadastrados'
    union all
    select e.user_id,
      (e.ocorrido_em at time zone 'America/Sao_Paulo')::date
    from public.admin_eventos_funil_assinatura_estudos() e
    where v_tipo in (
        'viu_planos', 'abriu_checkout', 'preencheu_informacoes',
        'enviou_pagamento', 'plano'
      )
      and e.evento = case when v_tipo = 'plano'
        then 'assinou_ou_teste' else v_tipo end
  ),
  populacao as (
    select distinct e.user_id
    from eventos e
    join auth.users u on u.id = e.user_id
    where e.evento_dia <= v_dia
      and not public.admin_email_estudos(u.email)
        and not public.conta_teste_admin_estudos(u.email)
  ),
  base as (
    select pessoa
    from public.admin_pessoas_base_estudos() pessoa
    join populacao pop on pop.user_id = (pessoa ->> 'id')::uuid
  )
  select jsonb_build_object(
    'tipo', v_tipo,
    'dia', v_dia,
    'total', (select count(*) from populacao),
    'hoje', (
      select count(distinct e.user_id)
      from eventos e join populacao pop on pop.user_id = e.user_id
      where e.evento_dia = v_dia
    ),
    'ultimos_7', (
      select count(distinct e.user_id)
      from eventos e join populacao pop on pop.user_id = e.user_id
      where e.evento_dia between v_dia - 6 and v_dia
    ),
    'ultimos_30', (
      select count(distinct e.user_id)
      from eventos e join populacao pop on pop.user_id = e.user_id
      where e.evento_dia between v_dia - 29 and v_dia
    ),
    'premium', (
      select count(*) from base
      where coalesce((pessoa ->> 'premium')::boolean, false)
    ),
    'com_celular', (
      select count(*) from base
      where nullif(trim(pessoa ->> 'celular'), '') is not null
    ),
    'triagem_concluida', (
      select count(*) from base
      where pessoa ->> 'triagem_em' is not null
    ),
    'provedores', coalesce((
      select jsonb_agg(
        jsonb_build_object('provider', provider, 'total', total)
        order by total desc, provider
      )
      from (
        select coalesce(nullif(pessoa ->> 'provider', ''), 'email') as provider,
          count(*) as total
        from base
        group by 1
      ) agrupado
    ), '[]'::jsonb)
  ) into v_resultado;

  return v_resultado;
end;
$function$
;

revoke all on function public.admin_lista_dia_estudos(text, date)
  from public, anon;
grant execute on function public.admin_lista_dia_estudos(text, date)
  to authenticated, service_role;
revoke all on function public.admin_metricas_dia_estudos(date)
  from public, anon;
grant execute on function public.admin_metricas_dia_estudos(date)
  to authenticated, service_role;
revoke all on function public.admin_totais_estudos(text, date)
  from public, anon;
grant execute on function public.admin_totais_estudos(text, date)
  to authenticated, service_role;

notify pgrst, 'reload schema';
commit;
