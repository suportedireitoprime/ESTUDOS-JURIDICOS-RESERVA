-- Lei Seca, progresso real e concluido na conta, regra 465.
-- Posicao e duracao vem do player. Concluido aos 95 por cento
-- ou faltando 5 segundos, sem apagar conclusao anterior.
begin;

alter table public.lei_seca_audio_progresso
  add column if not exists posicao_segundos numeric not null default 0
    check (posicao_segundos >= 0),
  add column if not exists duracao_segundos numeric not null default 0
    check (duracao_segundos >= 0),
  add column if not exists concluido boolean not null default false,
  add column if not exists concluido_em timestamptz;

create or replace function public.lei_seca_audio_registrar_progresso(
  p_slug text,
  p_artigo text,
  p_posicao_segundos numeric,
  p_duracao_segundos numeric
)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_posicao numeric := greatest(0, coalesce(p_posicao_segundos, 0));
  v_duracao numeric := greatest(0, coalesce(p_duracao_segundos, 0));
  v_concluido boolean := v_duracao > 0
    and (v_posicao >= v_duracao * 0.95 or v_duracao - v_posicao <= 5);
begin
  if auth.uid() is null then
    raise exception 'sem sessao';
  end if;
  if v_duracao <= 0 then
    return;
  end if;
  v_posicao := least(v_posicao, v_duracao);
  insert into public.lei_seca_audio_progresso (
    user_id, slug, artigo, posicao_segundos, duracao_segundos,
    concluido, concluido_em, updated_at
  ) values (
    auth.uid(), p_slug, p_artigo, v_posicao, v_duracao,
    v_concluido, case when v_concluido then now() end, now()
  )
  on conflict (user_id, slug, artigo) do update
    set posicao_segundos = excluded.posicao_segundos,
        duracao_segundos = excluded.duracao_segundos,
        concluido = public.lei_seca_audio_progresso.concluido
          or excluded.concluido,
        concluido_em = coalesce(
          public.lei_seca_audio_progresso.concluido_em,
          excluded.concluido_em
        ),
        updated_at = now();
end;
$$;
revoke all on function public.lei_seca_audio_registrar_progresso(
  text, text, numeric, numeric
) from public, anon;
grant execute on function public.lei_seca_audio_registrar_progresso(
  text, text, numeric, numeric
) to authenticated;

commit;
