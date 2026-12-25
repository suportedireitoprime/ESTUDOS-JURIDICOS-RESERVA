begin;
create extension if not exists pgcrypto;

create or replace function public.tocar_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at := now(); return new; end $$;

create table if not exists public.apresentacoes_narradas (
  id text primary key, titulo text not null, descricao text,
  total_slides integer not null default 0 check (total_slides >= 0),
  livro_tabela text, livro_id text, publicada boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index if not exists apresentacoes_publicada_por_livro
  on public.apresentacoes_narradas(livro_tabela, livro_id)
  where publicada and livro_tabela is not null and livro_id is not null;

create table if not exists public.apresentacao_slides (
  id uuid primary key default gen_random_uuid(),
  apresentacao_id text not null references public.apresentacoes_narradas(id) on delete cascade,
  slide_index integer not null check (slide_index >= 0),
  imagem_url text, audio_url text, roteiro text,
  created_at timestamptz not null default now(),
  unique(apresentacao_id, slide_index)
);

create table if not exists public.apresentacao_likes (
  id uuid primary key default gen_random_uuid(),
  apresentacao_id text not null references public.apresentacoes_narradas(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique(apresentacao_id, user_id)
);

create table if not exists public.apresentacao_favoritos (
  id uuid primary key default gen_random_uuid(),
  apresentacao_id text not null references public.apresentacoes_narradas(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique(apresentacao_id, user_id)
);

create table if not exists public.apresentacao_comentarios (
  id uuid primary key default gen_random_uuid(),
  apresentacao_id text not null references public.apresentacoes_narradas(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  texto text not null check (char_length(btrim(texto)) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index if not exists apresentacao_comentarios_idx
  on public.apresentacao_comentarios(apresentacao_id, created_at desc);

create table if not exists public.posts_resumidos (
  id text primary key, drive_folder_id text, titulo text not null,
  subtitulo text, capa_url text,
  slides jsonb not null default '[]'::jsonb check (jsonb_typeof(slides)='array'),
  total_slides integer not null default 0 check (total_slides >= 0),
  ordem integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.artigo_ai_cache (
  id uuid primary key default gen_random_uuid(),
  tabela_codigo text not null, numero_artigo text not null,
  tipo text not null, conteudo text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(tabela_codigo, numero_artigo, tipo)
);

create or replace function public.contar_cache_por_lei(p_tabela text)
returns table(artigo_numero text, modos_cached text[])
language sql stable security definer set search_path=public, pg_temp as $$
  select numero_artigo, array_agg(tipo order by tipo)
  from public.artigo_ai_cache where tabela_codigo=p_tabela
  group by numero_artigo
$$;
revoke all on function public.contar_cache_por_lei(text) from public, anon;
grant execute on function public.contar_cache_por_lei(text) to authenticated, service_role;

create table if not exists public.artigos_anotacoes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  tabela_codigo text not null, numero_artigo text not null,
  artigo_id text not null, anotacao text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists artigos_anotacoes_dono_idx on public.artigos_anotacoes(user_id, updated_at desc);
create index if not exists artigos_anotacoes_artigo_idx on public.artigos_anotacoes(user_id, tabela_codigo, numero_artigo);

create table if not exists public.artigos_favoritos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  tabela_codigo text not null, numero_artigo text not null,
  artigo_id text not null, conteudo_preview text,
  created_at timestamptz not null default now(),
  unique(user_id, tabela_codigo, numero_artigo)
);

create table if not exists public.artigos_grifos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  tabela_codigo text not null, numero_artigo text not null,
  artigo_id text not null,
  highlights jsonb not null default '[]'::jsonb check (jsonb_typeof(highlights)='array'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(user_id, tabela_codigo, numero_artigo)
);

create table if not exists public.artigos_visualizacoes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  tabela_codigo text not null, numero_artigo text not null, origem text,
  visualizado_em timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index if not exists artigos_visualizacoes_dono_idx on public.artigos_visualizacoes(user_id, visualizado_em desc);
create index if not exists artigos_visualizacoes_lei_idx on public.artigos_visualizacoes(user_id, tabela_codigo, visualizado_em desc);

create table if not exists public.biblioteca_favoritos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  livro_key text not null, categoria text,
  created_at timestamptz not null default now(),
  unique(user_id, livro_key)
);

create table if not exists public.biblioteca_leitura_progresso (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  livro_key text, livro_tabela text, livro_id text, titulo text,
  pagina_atual integer not null default 0 check (pagina_atual >= 0),
  total_paginas integer not null default 0 check (total_paginas >= 0),
  percentual numeric not null default 0 check (percentual >= 0 and percentual <= 100),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index if not exists biblioteca_leitura_progresso_user_livro_key
  on public.biblioteca_leitura_progresso(user_id, livro_key) where livro_key is not null;
create unique index if not exists biblioteca_leitura_progresso_user_tabela_id
  on public.biblioteca_leitura_progresso(user_id, livro_tabela, livro_id)
  where livro_tabela is not null and livro_id is not null;

create table if not exists public.newsletter_subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  email text not null, ativo boolean not null default false,
  preferencias jsonb not null default '{}'::jsonb check (jsonb_typeof(preferencias)='object'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.posts_resumidos_vistos (
  user_id uuid not null references auth.users(id) on delete cascade,
  post_id text not null references public.posts_resumidos(id) on delete cascade,
  visto boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key(user_id, post_id)
);

create table if not exists public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  token text not null unique, platform text not null,
  invalidated_at timestamptz, invalid_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists device_tokens_dono_idx on public.device_tokens(user_id) where invalidated_at is null;

create or replace function public.registrar_device_token(p_token text, p_platform text)
returns void language plpgsql security definer set search_path=public, pg_temp as $$
begin
  if auth.uid() is null then raise exception 'auth_required' using errcode='42501'; end if;
  if length(btrim(coalesce(p_token,''))) < 10 then raise exception 'token_invalido' using errcode='22023'; end if;
  insert into public.device_tokens(user_id, token, platform, invalidated_at, invalid_reason)
  values(auth.uid(), btrim(p_token), coalesce(nullif(btrim(p_platform),''),'desconhecida'), null, null)
  on conflict(token) do update
    set user_id=excluded.user_id, platform=excluded.platform,
        invalidated_at=null, invalid_reason=null, updated_at=now();
end $$;
revoke all on function public.registrar_device_token(text,text) from public, anon;
grant execute on function public.registrar_device_token(text,text) to authenticated, service_role;

create table if not exists public.mensagens_suporte (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  email text not null,
  assunto text not null check (char_length(assunto) between 1 and 100),
  mensagem text not null check (char_length(mensagem) between 1 and 1000),
  created_at timestamptz not null default now()
);

create table if not exists public.noticias_comentarios (
  id uuid primary key default gen_random_uuid(),
  noticia_ref text not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  autor_nome text not null,
  comentario text not null check (char_length(btrim(comentario)) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index if not exists noticias_comentarios_idx on public.noticias_comentarios(noticia_ref, created_at desc);

do $$ declare t text; begin
 foreach t in array array[
  'apresentacoes_narradas','apresentacao_slides','apresentacao_likes',
  'apresentacao_favoritos','apresentacao_comentarios','posts_resumidos',
  'artigo_ai_cache','artigos_anotacoes','artigos_favoritos','artigos_grifos',
  'artigos_visualizacoes','biblioteca_favoritos','biblioteca_leitura_progresso',
  'newsletter_subscriptions','posts_resumidos_vistos','device_tokens',
  'mensagens_suporte','noticias_comentarios'
 ] loop
  execute format('alter table public.%I enable row level security', t);
  execute format('revoke all on public.%I from anon, authenticated', t);
  execute format('grant all on public.%I to service_role', t);
 end loop;
end $$;

drop policy if exists apresentacoes_select_publicada on public.apresentacoes_narradas;
create policy apresentacoes_select_publicada on public.apresentacoes_narradas
 for select to anon, authenticated using(publicada);
grant select on public.apresentacoes_narradas to anon, authenticated;

drop policy if exists slides_select_publicada on public.apresentacao_slides;
create policy slides_select_publicada on public.apresentacao_slides
 for select to anon, authenticated using(exists(
  select 1 from public.apresentacoes_narradas a
  where a.id=apresentacao_id and a.publicada));
grant select on public.apresentacao_slides to anon, authenticated;

drop policy if exists posts_select_publico on public.posts_resumidos;
create policy posts_select_publico on public.posts_resumidos
 for select to anon, authenticated using(true);
grant select on public.posts_resumidos to anon, authenticated;

drop policy if exists apresentacao_comentarios_select_publico on public.apresentacao_comentarios;
create policy apresentacao_comentarios_select_publico on public.apresentacao_comentarios
 for select to anon, authenticated using(exists(
  select 1 from public.apresentacoes_narradas a
  where a.id=apresentacao_id and a.publicada));
drop policy if exists apresentacao_comentarios_insert_dono on public.apresentacao_comentarios;
create policy apresentacao_comentarios_insert_dono on public.apresentacao_comentarios
 for insert to authenticated with check(user_id=(select auth.uid()));
grant select on public.apresentacao_comentarios to anon, authenticated;
grant insert on public.apresentacao_comentarios to authenticated;

drop policy if exists noticias_comentarios_select_publico on public.noticias_comentarios;
create policy noticias_comentarios_select_publico on public.noticias_comentarios
 for select to anon, authenticated using(true);
drop policy if exists noticias_comentarios_insert_dono on public.noticias_comentarios;
create policy noticias_comentarios_insert_dono on public.noticias_comentarios
 for insert to authenticated with check(user_id=(select auth.uid()));
grant select on public.noticias_comentarios to anon, authenticated;
grant insert on public.noticias_comentarios to authenticated;

drop policy if exists apresentacao_likes_select_publico on public.apresentacao_likes;
create policy apresentacao_likes_select_publico on public.apresentacao_likes
 for select to anon, authenticated using(true);
drop policy if exists apresentacao_likes_insert_dono on public.apresentacao_likes;
create policy apresentacao_likes_insert_dono on public.apresentacao_likes
 for insert to authenticated with check(user_id=(select auth.uid()));
drop policy if exists apresentacao_likes_delete_dono on public.apresentacao_likes;
create policy apresentacao_likes_delete_dono on public.apresentacao_likes
 for delete to authenticated using(user_id=(select auth.uid()));
grant select(apresentacao_id) on public.apresentacao_likes to anon;
grant select, insert, delete on public.apresentacao_likes to authenticated;

do $$ declare t text; begin
 foreach t in array array[
  'apresentacao_favoritos','artigos_anotacoes','artigos_favoritos',
  'artigos_grifos','artigos_visualizacoes','biblioteca_favoritos',
  'biblioteca_leitura_progresso','newsletter_subscriptions',
  'posts_resumidos_vistos'
 ] loop
  execute format('drop policy if exists %I on public.%I', t||'_select_dono', t);
  execute format('drop policy if exists %I on public.%I', t||'_insert_dono', t);
  execute format('drop policy if exists %I on public.%I', t||'_update_dono', t);
  execute format('drop policy if exists %I on public.%I', t||'_delete_dono', t);
  execute format('create policy %I on public.%I for select to authenticated using(user_id=(select auth.uid()))', t||'_select_dono', t);
  execute format('create policy %I on public.%I for insert to authenticated with check(user_id=(select auth.uid()))', t||'_insert_dono', t);
  execute format('create policy %I on public.%I for update to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()))', t||'_update_dono', t);
  execute format('create policy %I on public.%I for delete to authenticated using(user_id=(select auth.uid()))', t||'_delete_dono', t);
  execute format('grant select, insert, update, delete on public.%I to authenticated', t);
 end loop;
end $$;

drop policy if exists artigo_ai_cache_admin on public.artigo_ai_cache;
create policy artigo_ai_cache_admin on public.artigo_ai_cache
 for all to authenticated
 using(public.is_admin_user_estudos())
 with check(public.is_admin_user_estudos());
grant select, insert, update, delete on public.artigo_ai_cache to authenticated;

drop policy if exists mensagens_suporte_insert_dono on public.mensagens_suporte;
create policy mensagens_suporte_insert_dono on public.mensagens_suporte
 for insert to authenticated with check(user_id=(select auth.uid()));
grant insert on public.mensagens_suporte to authenticated;

drop policy if exists device_tokens_insert_dono on public.device_tokens;
create policy device_tokens_insert_dono on public.device_tokens
 for insert to authenticated with check(user_id=(select auth.uid()));
drop policy if exists device_tokens_update_dono on public.device_tokens;
create policy device_tokens_update_dono on public.device_tokens
 for update to authenticated
 using(user_id=(select auth.uid()))
 with check(user_id=(select auth.uid()));
drop policy if exists device_tokens_delete_dono on public.device_tokens;
create policy device_tokens_delete_dono on public.device_tokens
 for delete to authenticated using(user_id=(select auth.uid()));
grant insert, update, delete on public.device_tokens to authenticated;

notify pgrst, 'reload schema';
commit;
