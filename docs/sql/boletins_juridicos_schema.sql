-- Schema dos Boletins Jurídicos e de Notícias (paridade com VACATIO-APP)
-- Aplicar no SQL Editor do Supabase Estudos (api-estudos.direitoprime.com.br).

-- 1. Configuração global do gerador (vozes e prompts padrão do VACATIO-APP)
create table if not exists public.boletim_config (
  id integer primary key default 1 check (id = 1),
  voz_id text not null default 'Sulafat',
  prompt_tts_extra text not null default 'Narração jornalística com entusiasmo, ritmo dinâmico e voz clara.',
  noticias_voz_id text not null default 'Kore',
  noticias_prompt_tts_extra text not null default 'Locutor de telejornal jurídico. Tom persuasivo e envolvente, ritmo dinâmico de rádio, ênfase em verbos fortes e nomes próprios.',
  max_normas integer not null default 6 check (max_normas between 1 and 10),
  updated_at timestamptz not null default now()
);

insert into public.boletim_config (id)
values (1)
on conflict (id) do nothing;

-- 2. Imagens e cores padrão por tipo de norma (cores oficiais do Remotion/Boletim.tsx)
create table if not exists public.boletim_tipo_imagens (
  tipo text primary key,
  nome text not null,
  cor_hex text not null,
  imagem_url text not null,
  ativo boolean not null default true,
  updated_at timestamptz not null default now()
);

insert into public.boletim_tipo_imagens (tipo, nome, cor_hex, imagem_url) values
  ('lei', 'Lei', '#1E40AF', 'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/boletins/lei-padrao.webp'),
  ('decreto', 'Decreto', '#7C2D12', 'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/boletins/lei-padrao.webp'),
  ('medida_provisoria', 'Medida Provisória', '#9F1239', 'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/boletins/lei-padrao.webp'),
  ('portaria', 'Portaria', '#065F46', 'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/boletins/lei-padrao.webp'),
  ('resolucao', 'Resolução', '#5B21B6', 'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/boletins/lei-padrao.webp'),
  ('instrucao_normativa', 'Instrução Normativa', '#0E7490', 'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/boletins/lei-padrao.webp'),
  ('generico', 'Norma', '#1F2937', 'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/boletins/lei-padrao.webp')
on conflict (tipo) do nothing;

-- 3. Fonte diária de atos do DOU (usada pelo Boletim Jurídico, Novidades e Radar)
create table if not exists public.resenha_diaria (
  id uuid primary key default gen_random_uuid(),
  tipo_ato text not null,
  numero_ato text not null,
  ementa text,
  texto_completo text,
  url text,
  data_publicacao text,
  data_dou date,
  created_at timestamptz not null default now()
);

create index if not exists idx_resenha_diaria_data_dou
  on public.resenha_diaria (data_dou desc, created_at desc);

create index if not exists idx_resenha_diaria_data_pub
  on public.resenha_diaria (data_publicacao, created_at desc);

-- 4. Boletins publicados (jurídicos e de notícias)
create table if not exists public.boletins_juridicos (
  id uuid primary key default gen_random_uuid(),
  data_ref date not null,
  tipo text not null check (tipo in ('juridico', 'noticias')),
  titulo text not null,
  subtitulo text,
  status text not null default 'gerando' check (status in ('gerando', 'pronto', 'sem_leis', 'erro')),
  erro text,
  duracao_s integer not null default 0,
  roteiro_json jsonb not null default '[]'::jsonb,
  audio_urls text[] not null default '{}',
  video_url text,
  youtube_url text,
  thumbnail_url text,
  gerado_por text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (data_ref, tipo)
);

create index if not exists idx_boletins_tipo_status_data
  on public.boletins_juridicos (tipo, status, data_ref desc);

-- 5. Curtidas por cena
create table if not exists public.boletim_likes (
  id uuid primary key default gen_random_uuid(),
  boletim_id uuid not null references public.boletins_juridicos (id) on delete cascade,
  scene_index integer not null check (scene_index >= 0),
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (boletim_id, scene_index, user_id)
);

create index if not exists idx_boletim_likes_boletim_scene
  on public.boletim_likes (boletim_id, scene_index);

create index if not exists idx_boletim_likes_user
  on public.boletim_likes (user_id);

-- 6. Comentários por cena
create table if not exists public.boletim_comentarios (
  id uuid primary key default gen_random_uuid(),
  boletim_id uuid not null references public.boletins_juridicos (id) on delete cascade,
  scene_index integer not null check (scene_index >= 0),
  user_id uuid not null references auth.users (id) on delete cascade,
  autor_nome text,
  texto text not null check (char_length(btrim(texto)) between 1 and 1000),
  created_at timestamptz not null default now()
);

create index if not exists idx_boletim_comentarios_boletim_scene
  on public.boletim_comentarios (boletim_id, scene_index, created_at desc);

create index if not exists idx_boletim_comentarios_user
  on public.boletim_comentarios (user_id);

-- Row Level Security (RLS)
alter table public.boletim_config enable row level security;
alter table public.boletim_tipo_imagens enable row level security;
alter table public.resenha_diaria enable row level security;
alter table public.boletins_juridicos enable row level security;
alter table public.boletim_likes enable row level security;
alter table public.boletim_comentarios enable row level security;

-- Leitura pública para conteúdo editorial; escrita apenas via service_role
create policy "boletim_tipo_imagens_select_public"
  on public.boletim_tipo_imagens for select
  using (true);

create policy "resenha_diaria_select_public"
  on public.resenha_diaria for select
  using (true);

create policy "boletins_juridicos_select_published"
  on public.boletins_juridicos for select
  using (status in ('pronto', 'sem_leis'));

-- Likes: leitura pública, escrita apenas do próprio usuário autenticado
create policy "boletim_likes_select_public"
  on public.boletim_likes for select
  using (true);

create policy "boletim_likes_insert_own"
  on public.boletim_likes for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "boletim_likes_delete_own"
  on public.boletim_likes for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- Comentários: leitura pública, escrita e remoção apenas do próprio usuário autenticado
create policy "boletim_comentarios_select_public"
  on public.boletim_comentarios for select
  using (true);

create policy "boletim_comentarios_insert_own"
  on public.boletim_comentarios for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "boletim_comentarios_delete_own"
  on public.boletim_comentarios for delete
  to authenticated
  using ((select auth.uid()) = user_id);
