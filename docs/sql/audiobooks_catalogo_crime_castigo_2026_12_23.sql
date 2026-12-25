-- Capa de Crime e Castigo, ordem de Wesley em 2026-12-23.
-- A imagem mora no R2 aplicativo-midias. O banco guarda
-- somente o link da capa, nunca o arquivo da imagem.
begin;

create table if not exists public.audiobooks_catalogo (
  slug text primary key check (slug ~ '^[a-z0-9][a-z0-9-]{0,120}$'),
  titulo text not null,
  autor text not null default '',
  editora text not null default '',
  capa_url text not null check (capa_url like 'https://%'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Backup do estado anterior antes de gravar ou trocar a capa.
create table if not exists public.audiobooks_catalogo_bkp_20261223_crime_castigo as
select * from public.audiobooks_catalogo;

alter table public.audiobooks_catalogo enable row level security;

drop policy if exists audiobooks_catalogo_select on public.audiobooks_catalogo;
create policy audiobooks_catalogo_select on public.audiobooks_catalogo
  for select to authenticated using (true);

revoke all on public.audiobooks_catalogo from anon;
grant select on public.audiobooks_catalogo to authenticated;
grant all on public.audiobooks_catalogo to service_role;

insert into public.audiobooks_catalogo (
  slug, titulo, autor, editora, capa_url, updated_at
) values (
  'crime-e-castigo',
  'Crime e Castigo',
  'Fiódor Dostoiévski',
  'Editora 34',
  'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/capas/audiobooks/crime-e-castigo-editora34.webp',
  now()
)
on conflict (slug) do update set
  titulo = excluded.titulo,
  autor = excluded.autor,
  editora = excluded.editora,
  capa_url = excluded.capa_url,
  updated_at = now();

commit;
