-- Capa de 50 Discursos que Marcaram o Mundo Moderno, ordem de Wesley em 2026-12-23.
-- Edicao conferida pelo ISBN 9788525436832, L&PM, Andrew Burnet.
-- A imagem mora no R2 aplicativo-midias. O banco guarda somente o link.
begin;

create table if not exists public.audiobooks_catalogo_bkp_20261223_50_discursos as
select * from public.audiobooks_catalogo;

insert into public.audiobooks_catalogo (
  slug, titulo, autor, editora, capa_url, updated_at
) values (
  '50-discursos-que-marcaram-o-mundo-moderno',
  '50 Discursos que Marcaram o Mundo Moderno',
  'Andrew Burnet',
  'L&PM',
  'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/capas/audiobooks/50-discursos-lpm.webp',
  now()
)
on conflict (slug) do update set
  titulo = excluded.titulo,
  autor = excluded.autor,
  editora = excluded.editora,
  capa_url = excluded.capa_url,
  updated_at = now();

commit;

select count(*) as backup
from public.audiobooks_catalogo_bkp_20261223_50_discursos;
select slug, titulo, autor, editora, capa_url
from public.audiobooks_catalogo
order by slug;
