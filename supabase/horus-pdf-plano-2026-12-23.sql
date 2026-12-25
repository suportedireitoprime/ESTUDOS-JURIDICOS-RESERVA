-- Horus regra 544, 2026-12-23. PDF convertido uma vez para Markdown
-- limpo e guardado por hash, uso contado por pessoa e dia.
create table if not exists public.horus_pdf_cache (
  hash text primary key,
  markdown text not null,
  paginas integer not null check (paginas between 1 and 100),
  bytes integer not null check (bytes between 1 and 20971520),
  criado_em timestamptz not null default now()
);
create table if not exists public.horus_pdf_uso (
  id bigint generated always as identity primary key,
  phone_e164 text not null,
  hash text references public.horus_pdf_cache(hash),
  criado_em timestamptz not null default now()
);
create index if not exists horus_pdf_uso_phone_dia
  on public.horus_pdf_uso (phone_e164, criado_em desc);
alter table public.horus_pdf_cache enable row level security;
alter table public.horus_pdf_uso enable row level security;
revoke all on public.horus_pdf_cache from anon, authenticated;
revoke all on public.horus_pdf_uso from anon, authenticated;
