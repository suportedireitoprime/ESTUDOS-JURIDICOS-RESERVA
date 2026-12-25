-- Busca universal regra 594, ordem de Wesley em 2026-12-24.
-- Slug canonico por tipo, texto normalizado sem acento, indice
-- GIN de texto completo, RPC paginada com total por categoria.
-- A funcao e security invoker, entao RLS de cada tabela continua
-- valendo para a pessoa logada. Nenhum conteudo e apagado.

create or replace function public.busca_normalizar_estudos(p_texto text)
returns text
language sql
immutable
parallel safe
set search_path = public, pg_catalog
as $$
  select lower(public.unaccent('public.unaccent'::regdictionary, coalesce(p_texto, '')))
$$;

create or replace function public.busca_slug_estudos(p_texto text)
returns text
language sql
immutable
parallel safe
set search_path = public, pg_catalog
as $$
  select trim(both '-' from regexp_replace(
    public.busca_normalizar_estudos(p_texto), '[^a-z0-9]+', '-', 'g'))
$$;

revoke all on function public.busca_normalizar_estudos(text) from public, anon;
revoke all on function public.busca_slug_estudos(text) from public, anon;
grant execute on function public.busca_normalizar_estudos(text) to authenticated, service_role;
grant execute on function public.busca_slug_estudos(text) to authenticated, service_role;

create table if not exists public.busca_funcoes_estudos (
  slug text primary key,
  titulo text not null,
  descricao text not null default '',
  palavras_chave text not null default '',
  rota text not null,
  ordem integer not null default 0,
  ativo boolean not null default true,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint busca_funcoes_slug_formato
    check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  constraint busca_funcoes_rota_formato check (rota like '/%')
);

alter table public.busca_funcoes_estudos enable row level security;

drop policy if exists busca_funcoes_select_logada on public.busca_funcoes_estudos;
create policy busca_funcoes_select_logada
  on public.busca_funcoes_estudos
  for select to authenticated
  using (ativo);

drop policy if exists busca_funcoes_admin_escrita on public.busca_funcoes_estudos;
create policy busca_funcoes_admin_escrita
  on public.busca_funcoes_estudos
  for all to authenticated
  using (public.is_admin_user_estudos())
  with check (public.is_admin_user_estudos());

revoke all on table public.busca_funcoes_estudos from public, anon, authenticated;
grant select on table public.busca_funcoes_estudos to authenticated;
grant select, insert, update, delete on table public.busca_funcoes_estudos to service_role;

insert into public.busca_funcoes_estudos
  (slug, titulo, descricao, palavras_chave, rota, ordem)
values
  ('inicio','Início','Painel principal do aplicativo','inicio painel principal home','/',1),
  ('vade-mecum','Vade Mecum','Constituição, Códigos, Estatutos e Leis','leis codigos artigos constituicao cf cp cc cpc cpp clt','/vade-mecum',2),
  ('biblioteca','Biblioteca Jurídica','Livros, clássicos, concursos e audiobooks','livros pdf biblioteca audiobooks classicos concursos','/biblioteca',3),
  ('resumos','Resumos Jurídicos','Sínteses diretas por matéria e tópico','resumo resumos revisao principios penais constitucional','/resumos-juridicos',4),
  ('mapas-mentais','Mapas Mentais','Esquemas visuais para revisão rápida','mapa mapas mentais esquema visual revisao','/mapas-mentais',5),
  ('audioaulas','Audioaulas','Aprenda ouvindo onde estiver','audio audioaula podcast ouvir','/audioaulas',6),
  ('videoaulas','Videoaulas','Aulas em vídeo organizadas por área','video videoaula aula curso principios penais','/videoaulas',7),
  ('aulas-interativas','Aulas Interativas','Trilhas passo a passo com narração','aulas interativas trilha curso etapas','/aulas',8),
  ('praticar','Praticar','Questões, simulados e flashcards','praticar questoes simulados oab concursos treino','/praticar',9),
  ('questoes','Questões','Questões por segmento, área, matéria e assunto','questoes exercicios concurso oab filtro assunto','/estudos/questoes',10),
  ('flashcards','Flashcards','Cards de revisão por matéria e assunto','flashcards cards revisao memoria assunto','/estudos/flashcards',11),
  ('simulados','Simulados','Provas reais no tempo da prova','simulados provas exame oab concurso tempo','/estudos/simulado',12),
  ('licoes','Lições','Trilhas de artigos, capítulos e desafios','licoes trilha artigos capitulos desafio','/estudos/licoes',13),
  ('professor','Professor','Professor jurídico por voz em tempo real','professor voz aula duvida explicar','/me-explique',14),
  ('pilulas','Pílulas em áudio','Um artigo por vez em áudio curto','pilulas audio artigo curto ouvir','/pilulas',15),
  ('lei-seca','Lei Seca em áudio','Artigos narrados na ordem da lei','lei seca audio artigos narrados ouvir','/lei-seca-audio',16),
  ('sumulas','Súmulas em áudio','Súmulas e vinculantes narradas','sumulas vinculantes audio stf stj tst','/sumulas-audio',17),
  ('questoes-comentadas','Questões Comentadas em áudio','Questões explicadas em áudio','questoes comentadas audio gabarito explicacao','/questoes-comentadas-audio',18),
  ('dicionario','Dicionário Jurídico','Termos e expressões em latim e português','dicionario termo significado latim conceito','/dicionario',19),
  ('horus','Horus','Assistente jurídico inteligente','horus ia assistente duvida pergunta','/horus',20),
  ('chat-juridico','Chat Jurídico','Tire dúvidas jurídicas em conversa','chat conversa ia duvida juridico','/chat-juridico',21),
  ('noticias','Notícias Jurídicas','Atualizações dos tribunais e legislação','noticias stf stj atualidades','/noticias',22),
  ('boletins','Boletins de Leis','Leis novas do dia, explicadas','boletim boletins leis novas diario oficial normas','/boletins',23),
  ('boletins-noticias','Boletins de Notícias','Manchetes jurídicas do dia','boletim boletins noticias manchetes jornal stf stj','/boletins-noticias',24),
  ('boletins-concursos','Boletins de Concursos','Editais e vagas de concurso do dia','boletim boletins concursos edital vagas','/boletins-concursos',25),
  ('radar-juridico','Radar Jurídico','Leis novas publicadas no Diário Oficial','radar juridico leis novas diario oficial dou decreto','/radar-juridico',26),
  ('blog','Blog','Artigos, dicas de estudo e análises','blog artigo dicas estudo casos','/blog',27),
  ('filmes-juridicos','Filmes Jurídicos','Filmes e séries com temas jurídicos','filmes series tematica cinema assistir','/filmes-juridicos',28),
  ('tutoriais','Tutoriais','Passo a passo das funções do aplicativo','tutoriais tutorial ajuda como usar introducao vade','/tutoriais',29),
  ('ferramentas','Ferramentas','Atalhos das ferramentas jurídicas','ferramentas atalhos utilidades','/ferramentas',30),
  ('jurisprudencia','Jurisprudência','Decisões, teses e pesquisas prontas','jurisprudencia decisoes teses stf stj julgados','/jurisprudencia',31),
  ('grafo-artigos','Grafo de Artigos','Ligações entre artigos e temas','grafo artigos ligacoes relacoes mapa','/grafo-artigos',32),
  ('explicacao-lei','Explicação da Lei','Lei explicada em linguagem simples','explicacao lei simples entender artigo','/explicacao-lei',33),
  ('feed','Feed Jurídico','Publicações e posts resumidos','feed publicacoes posts resumidos','/feed',34),
  ('novidades','Novidades','Novidades do aplicativo e do Direito','novidades atualizacoes lancamentos','/novidades',35),
  ('anotacoes','Anotações','Suas anotações de estudo','anotacoes notas caderno apontamentos','/anotacoes',36),
  ('lembretes','Lembretes','Lembretes e preferências de estudo','lembretes avisos estudo rotina','/ajustes/lembretes',37),
  ('meu-espaco','Meu Espaço','Favoritos, grifos e itens salvos','meu espaco favoritos grifos salvos conta','/meu-espaco',38),
  ('perfil','Perfil','Dados e foto da sua conta','perfil conta dados foto usuario','/perfil',39),
  ('configuracoes','Configurações','Preferências do aplicativo','configuracoes preferencias ajustes conta','/configuracoes',40),
  ('planos','Planos e assinatura','Premium, preços e assinatura','planos premium assinatura preco pagamento','/planos',41),
  ('suporte','Suporte','Chamados e ajuda da equipe','suporte ajuda chamado atendimento problema','/suporte',42),
  ('notificacoes','Notificações','Avisos e notificações da conta','notificacoes avisos alertas','/notificacoes',43),
  ('favoritos','Favoritos','Itens favoritados na conta','favoritos salvos marcados','/favoritos',44),
  ('grifos','Grifos','Trechos grifados nos artigos','grifos marcacoes destaques artigos','/pessoal/grifos',45),
  ('meus-artigos','Meus Artigos','Artigos salvos na sua conta','meus artigos salvos favoritos','/pessoal/artigos',46),
  ('minhas-leis','Minhas Leis','Leis salvas na sua conta','minhas leis salvas favoritas','/pessoal/leis',47),
  ('meus-livros','Meus Livros','Livros salvos na sua conta','meus livros salvos biblioteca','/pessoal/livros',48),
  ('meus-filmes','Meus Filmes','Filmes salvos na sua conta','meus filmes salvos favoritos assistir','/pessoal/filmes',49),
  ('offline','Offline','Conteúdos salvos no aparelho','offline downloads salvos sem internet','/modo-offline',50),
  ('locais-juridicos','Locais Jurídicos','Fóruns, tribunais e órgãos próximos','locais forum tribunal mapa endereco','/locais-juridicos',51)
on conflict (slug) do update set
  titulo = excluded.titulo,
  descricao = excluded.descricao,
  palavras_chave = excluded.palavras_chave,
  rota = excluded.rota,
  ordem = excluded.ordem,
  ativo = true,
  atualizado_em = now();

create index concurrently if not exists busca_funcoes_texto_gin_idx
  on public.busca_funcoes_estudos using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(slug,'') || ' ' || coalesce(titulo,'') || ' ' ||
      coalesce(descricao,'') || ' ' || coalesce(palavras_chave,'') || ' ' ||
      coalesce(rota,''))));

create index concurrently if not exists busca_leis_texto_gin_idx
  on public.vade_mecum_leis using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(slug,'') || ' ' || coalesce(nome,'') || ' ' ||
      coalesce(nome_curto,'') || ' ' || coalesce(categoria,'') || ' ' ||
      coalesce(numero_lei,'') || ' ' || coalesce(ano_lei::text,'') || ' ' ||
      coalesce(ementa,''))));

create index concurrently if not exists busca_artigos_texto_gin_idx
  on public.vade_mecum_artigos using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(numero,'') || ' ' || coalesce(epigrafe,'') || ' ' ||
      coalesce(texto,''))));

create index concurrently if not exists busca_licoes_texto_gin_idx
  on public.licoes_catalogo using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(chave,'') || ' ' || coalesce(trilha_slug,'') || ' ' ||
      coalesce(trilha_nome,'') || ' ' || coalesce(lei_slug,'') || ' ' ||
      coalesce(artigo_numero,'') || ' ' || coalesce(titulo,'') || ' ' ||
      coalesce(subtitulo,'') || ' ' || coalesce(capitulo,''))));

create index concurrently if not exists busca_sumulas_texto_gin_idx
  on public.sumulas using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(tribunal,'') || ' ' || coalesce(numero::text,'') || ' ' ||
      coalesce(tipo,'') || ' ' || coalesce(titulo,'') || ' ' ||
      coalesce(ramo,'') || ' ' || coalesce(enunciado,''))));

create index concurrently if not exists busca_dicionario_texto_gin_idx
  on public.dicionario_juridico using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(palavra,'') || ' ' || coalesce(categoria,'') || ' ' ||
      coalesce(traducao_latim,'') || ' ' || coalesce(significado,''))));

create index concurrently if not exists busca_biblioteca_texto_gin_idx
  on public.biblioteca_estudos using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(tema,'') || ' ' || coalesce(area,'') || ' ' ||
      coalesce(editora,'') || ' ' || coalesce(sobre,''))));

create index concurrently if not exists busca_blog_texto_gin_idx
  on public.blog_edicao_posts using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(titulo,'') || ' ' || coalesce(categoria,'') || ' ' ||
      coalesce(resumo,'') || ' ' || coalesce(conteudo_md,''))));

alter table public.mapas_conteudo
  add column if not exists busca_texto tsvector
  generated always as (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(categoria,'') || ' ' || coalesce(item_key,'') || ' ' ||
      coalesce(lei_slug,'') || ' ' || coalesce(artigo_numero,'') || ' ' ||
      coalesce(item_label,'') || ' ' || coalesce(titulo,'') || ' ' ||
      coalesce(tipo,'')))) stored;

drop index concurrently if exists public.busca_mapas_texto_gin_idx;
create index concurrently if not exists busca_mapas_texto_gin_idx
  on public.mapas_conteudo using gin (busca_texto)
  where ativo;

create index concurrently if not exists busca_audiobooks_texto_gin_idx
  on public.audiobooks_catalogo using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(slug,'') || ' ' || coalesce(titulo,'') || ' ' ||
      coalesce(autor,'') || ' ' || coalesce(editora,''))));

create index concurrently if not exists busca_videoaulas_texto_gin_idx
  on public.videoaula_conteudo using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(video_id,'') || ' ' || coalesce(titulo,'') || ' ' ||
      coalesce(canal,'') || ' ' || coalesce(artigo_numero,'') || ' ' ||
      coalesce(tabela_nome,'') || ' ' || coalesce(resumo_md,''))));

create index concurrently if not exists busca_filmes_texto_gin_idx
  on public.tematica_juridica_obras using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(titulo,'') || ' ' || coalesce(titulo_original,'') || ' ' ||
      coalesce(categoria,'') || ' ' || coalesce(generos::text,'') || ' ' ||
      coalesce(categorias_juridicas::text,'') || ' ' || coalesce(temas_estudo::text,'') || ' ' ||
      coalesce(sinopse,''))));

alter table public.questoes
  add column if not exists busca_texto tsvector
  generated always as (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(disciplina,'') || ' ' || coalesce(area,'') || ' ' ||
      coalesce(tema_central,'') || ' ' || coalesce(tema,'') || ' ' ||
      coalesce(assunto,'') || ' ' || coalesce(subtema,'') || ' ' ||
      coalesce(base_legal,'')))) stored;

drop index concurrently if exists public.busca_questoes_tema_gin_idx;
create index concurrently if not exists busca_questoes_tema_gin_idx
  on public.questoes using gin (busca_texto)
  where coalesce(ativo, true);

create index concurrently if not exists busca_flashcards_tema_gin_idx
  on public.flashcards_cards using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(area,'') || ' ' || coalesce(tema,'') || ' ' ||
      coalesce(subtema,'') || ' ' || coalesce(base_legal,'') || ' ' ||
      coalesce(lei_slug,'') || ' ' || coalesce(artigo_numero,''))));

create index concurrently if not exists busca_resumos_tema_gin_idx
  on public.resumos_juridicos using gin (
    to_tsvector('simple', public.busca_normalizar_estudos(
      coalesce(area,'') || ' ' || coalesce(tema,'') || ' ' ||
      coalesce(subtema,''))));

create or replace function public.busca_universal_estudos(
  p_termo text,
  p_categoria text default 'tudo',
  p_limite integer default 24,
  p_deslocamento integer default 0
)
returns table (
  categoria text,
  slug text,
  tipo text,
  titulo text,
  subtitulo text,
  destino text,
  trecho text,
  lei_slug text,
  artigo_numero text,
  total_categoria bigint,
  relevancia double precision
)
language plpgsql
stable
security invoker
set search_path = public, pg_catalog
as $$
declare
  v_termo text := public.busca_normalizar_estudos(p_termo);
  v_categoria text := lower(coalesce(nullif(trim(p_categoria), ''), 'tudo'));
  v_limite integer := least(greatest(coalesce(p_limite, 24), 1), 100);
  v_deslocamento integer := greatest(coalesce(p_deslocamento, 0), 0);
  v_tokens text[];
  v_query tsquery;
  v_lei_slugs text[];
  v_tokens_artigos text[];
  v_query_artigos tsquery;
begin
  select array_agg(token order by pos)
    into v_tokens
  from regexp_split_to_table(v_termo, '[^a-z0-9]+') with ordinality as t(token, pos)
  where token <> '' and (length(token) >= 2 or token ~ '^[0-9]$');

  if v_tokens is null or cardinality(v_tokens) = 0 then
    return;
  end if;

  select to_tsquery('simple', string_agg(token || ':*', ' & '))
    into v_query
  from unnest(v_tokens) as token;

  select array_agg(l.slug)
    into v_lei_slugs
  from public.vade_mecum_leis l
  where public.busca_normalizar_estudos(l.slug) = any(v_tokens)
     or public.busca_slug_estudos(l.nome_curto) = any(v_tokens);

  select array_agg(token order by pos)
    into v_tokens_artigos
  from unnest(v_tokens) with ordinality as t(token, pos)
  where not exists (
    select 1
    from public.vade_mecum_leis l
    where l.slug = any(coalesce(v_lei_slugs, array[]::text[]))
      and token in (
        public.busca_normalizar_estudos(l.slug),
        public.busca_slug_estudos(l.nome_curto)
      )
  );

  if v_tokens_artigos is not null and cardinality(v_tokens_artigos) > 0 then
    select to_tsquery('simple', string_agg(token || ':*', ' & '))
      into v_query_artigos
    from unnest(v_tokens_artigos) as token;
  end if;

  return query
  with resultados as (
    select
      'funcoes'::text as categoria,
      ('funcao/' || f.slug)::text as slug,
      'Função'::text as tipo,
      f.titulo,
      f.descricao as subtitulo,
      f.rota as destino,
      ''::text as trecho,
      null::text as lei_slug,
      null::text as artigo_numero,
      (ts_rank_cd(
        to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(f.slug,'') || ' ' || coalesce(f.titulo,'') || ' ' ||
          coalesce(f.descricao,'') || ' ' || coalesce(f.palavras_chave,'') || ' ' ||
          coalesce(f.rota,''))), v_query)
       + case when f.slug = public.busca_slug_estudos(p_termo) then 10 else 0 end
       - f.ordem / 10000.0)::double precision as relevancia
    from public.busca_funcoes_estudos f
    where f.ativo
      and to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(f.slug,'') || ' ' || coalesce(f.titulo,'') || ' ' ||
        coalesce(f.descricao,'') || ' ' || coalesce(f.palavras_chave,'') || ' ' ||
        coalesce(f.rota,''))) @@ v_query

    union all

    select
      'leis',
      'lei/' || l.slug,
      'Lei',
      l.nome,
      trim(both ' · ' from coalesce(l.nome_curto,'') || ' · ' || coalesce(l.categoria,'')),
      '/lei/' || l.slug,
      left(coalesce(l.ementa,''), 240),
      l.slug,
      null,
      (ts_rank_cd(
        to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(l.slug,'') || ' ' || coalesce(l.nome,'') || ' ' ||
          coalesce(l.nome_curto,'') || ' ' || coalesce(l.categoria,'') || ' ' ||
          coalesce(l.numero_lei,'') || ' ' || coalesce(l.ano_lei::text,'') || ' ' ||
          coalesce(l.ementa,''))), v_query)
       + case when l.slug = public.busca_slug_estudos(p_termo) then 10 else 0 end)::double precision
    from public.vade_mecum_leis l
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(l.slug,'') || ' ' || coalesce(l.nome,'') || ' ' ||
        coalesce(l.nome_curto,'') || ' ' || coalesce(l.categoria,'') || ' ' ||
        coalesce(l.numero_lei,'') || ' ' || coalesce(l.ano_lei::text,'') || ' ' ||
        coalesce(l.ementa,''))) @@ v_query

    union all

    select
      'artigos',
      'artigo/' || l.slug || '/' || public.busca_slug_estudos(a.numero),
      'Artigo',
      trim(coalesce(a.numero,'') || ' ' || coalesce(a.epigrafe,'')),
      coalesce(l.nome_curto, l.nome),
      '/lei/' || l.slug || '/art-' || a.numero,
      left(coalesce(a.texto,''), 280),
      l.slug,
      a.numero,
      (case
         when v_query_artigos is null then 2
         else ts_rank_cd(
           to_tsvector('simple', public.busca_normalizar_estudos(
             coalesce(a.numero,'') || ' ' || coalesce(a.epigrafe,'') || ' ' ||
             coalesce(a.texto,''))), v_query_artigos)
       end
       + case when public.busca_slug_estudos(a.numero) = any(v_tokens) then 5 else 0 end
       + case when public.busca_normalizar_estudos(a.epigrafe) like '%' || v_tokens[1] || '%' then 1 else 0 end
      )::double precision
    from public.vade_mecum_artigos a
    join public.vade_mecum_leis l on l.id = a.lei_id
    where a.numero ~ '^[0-9]'
      and (v_lei_slugs is null or l.slug = any(v_lei_slugs))
      and (v_query_artigos is null or
        to_tsvector('simple', public.busca_normalizar_estudos(
          coalesce(a.numero,'') || ' ' || coalesce(a.epigrafe,'') || ' ' ||
          coalesce(a.texto,''))) @@ v_query_artigos)

    union all

    select
      'conteudos',
      'licao/' || public.busca_slug_estudos(c.chave),
      'Lição',
      c.titulo,
      trim(both ' · ' from coalesce(c.trilha_nome,'') || ' · ' || coalesce(c.subtitulo,'')),
      '/estudos/licoes',
      left(coalesce(c.subtitulo,''), 240),
      c.lei_slug,
      c.artigo_numero,
      ts_rank_cd(to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(c.chave,'') || ' ' || coalesce(c.trilha_slug,'') || ' ' ||
        coalesce(c.trilha_nome,'') || ' ' || coalesce(c.lei_slug,'') || ' ' ||
        coalesce(c.artigo_numero,'') || ' ' || coalesce(c.titulo,'') || ' ' ||
        coalesce(c.subtitulo,'') || ' ' || coalesce(c.capitulo,''))), v_query)::double precision
    from public.licoes_catalogo c
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(c.chave,'') || ' ' || coalesce(c.trilha_slug,'') || ' ' ||
        coalesce(c.trilha_nome,'') || ' ' || coalesce(c.lei_slug,'') || ' ' ||
        coalesce(c.artigo_numero,'') || ' ' || coalesce(c.titulo,'') || ' ' ||
        coalesce(c.subtitulo,'') || ' ' || coalesce(c.capitulo,''))) @@ v_query

    union all

    select
      'conteudos',
      'sumula/' || public.busca_slug_estudos(coalesce(s.tribunal,'') || '-' || coalesce(s.numero::text,'')),
      'Súmula',
      coalesce(nullif(s.titulo,''), 'Súmula ' || coalesce(s.numero::text,'')),
      trim(both ' · ' from coalesce(s.tribunal,'') || ' · ' || coalesce(s.ramo,'')),
      '/sumulas-audio',
      left(coalesce(s.enunciado,''), 280),
      null,
      null,
      ts_rank_cd(to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(s.tribunal,'') || ' ' || coalesce(s.numero::text,'') || ' ' ||
        coalesce(s.tipo,'') || ' ' || coalesce(s.titulo,'') || ' ' ||
        coalesce(s.ramo,'') || ' ' || coalesce(s.enunciado,''))), v_query)::double precision
    from public.sumulas s
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(s.tribunal,'') || ' ' || coalesce(s.numero::text,'') || ' ' ||
        coalesce(s.tipo,'') || ' ' || coalesce(s.titulo,'') || ' ' ||
        coalesce(s.ramo,'') || ' ' || coalesce(s.enunciado,''))) @@ v_query

    union all

    select
      'conteudos',
      'termo/' || public.busca_slug_estudos(d.palavra),
      'Termo',
      d.palavra,
      'Dicionário Jurídico',
      '/dicionario/' || public.busca_slug_estudos(d.palavra),
      left(coalesce(d.significado,''), 280),
      null,
      null,
      ts_rank_cd(to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(d.palavra,'') || ' ' || coalesce(d.categoria,'') || ' ' ||
        coalesce(d.traducao_latim,'') || ' ' || coalesce(d.significado,''))), v_query)::double precision
    from public.dicionario_juridico d
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(d.palavra,'') || ' ' || coalesce(d.categoria,'') || ' ' ||
        coalesce(d.traducao_latim,'') || ' ' || coalesce(d.significado,''))) @@ v_query

    union all

    select
      'conteudos',
      'livro/' || b.id::text,
      'Livro',
      b.tema,
      trim(both ' · ' from coalesce(b.area,'') || ' · Biblioteca'),
      '/biblioteca?livro=' || b.id::text,
      left(coalesce(b.sobre,''), 280),
      null,
      null,
      ts_rank_cd(to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(b.tema,'') || ' ' || coalesce(b.area,'') || ' ' ||
        coalesce(b.editora,'') || ' ' || coalesce(b.sobre,''))), v_query)::double precision
    from public.biblioteca_estudos b
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(b.tema,'') || ' ' || coalesce(b.area,'') || ' ' ||
        coalesce(b.editora,'') || ' ' || coalesce(b.sobre,''))) @@ v_query

    union all

    select
      'conteudos',
      'blog/' || p.id::text,
      'Blog',
      p.titulo,
      coalesce(p.categoria, 'Blog'),
      '/blog',
      left(coalesce(p.resumo,''), 280),
      null,
      null,
      ts_rank_cd(to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(p.titulo,'') || ' ' || coalesce(p.categoria,'') || ' ' ||
        coalesce(p.resumo,'') || ' ' || coalesce(p.conteudo_md,''))), v_query)::double precision
    from public.blog_edicao_posts p
    where p.publicado
      and to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(p.titulo,'') || ' ' || coalesce(p.categoria,'') || ' ' ||
        coalesce(p.resumo,'') || ' ' || coalesce(p.conteudo_md,''))) @@ v_query

    union all

    select
      'conteudos',
      'mapa/' || coalesce(m.lei_slug,'geral') || '/' ||
        public.busca_slug_estudos(coalesce(m.artigo_numero, m.id::text)),
      'Mapa mental',
      coalesce(nullif(m.titulo,''), m.item_label),
      trim(both ' · ' from coalesce(m.categoria,'') || ' · ' || coalesce(m.item_label,'')),
      '/mapas-mentais',
      '',
      m.lei_slug,
      m.artigo_numero,
      ts_rank_cd(m.busca_texto, v_query)::double precision
    from public.mapas_conteudo m
    where m.ativo
      and m.busca_texto @@ v_query

    union all

    select
      'conteudos',
      'audiobook/' || a.slug,
      'Audiobook',
      a.titulo,
      trim(both ' · ' from coalesce(a.autor,'') || ' · Biblioteca'),
      '/biblioteca',
      '',
      null,
      null,
      ts_rank_cd(to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(a.slug,'') || ' ' || coalesce(a.titulo,'') || ' ' ||
        coalesce(a.autor,'') || ' ' || coalesce(a.editora,''))), v_query)::double precision
    from public.audiobooks_catalogo a
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(a.slug,'') || ' ' || coalesce(a.titulo,'') || ' ' ||
        coalesce(a.autor,'') || ' ' || coalesce(a.editora,''))) @@ v_query

    union all

    select
      'conteudos',
      'videoaula/' || v.video_id,
      'Videoaula',
      v.titulo,
      trim(both ' · ' from coalesce(v.canal,'') || ' · Videoaulas'),
      '/videoaulas',
      left(coalesce(v.resumo_md,''), 280),
      null,
      v.artigo_numero,
      ts_rank_cd(to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(v.video_id,'') || ' ' || coalesce(v.titulo,'') || ' ' ||
        coalesce(v.canal,'') || ' ' || coalesce(v.artigo_numero,'') || ' ' ||
        coalesce(v.tabela_nome,'') || ' ' || coalesce(v.resumo_md,''))), v_query)::double precision
    from public.videoaula_conteudo v
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(v.video_id,'') || ' ' || coalesce(v.titulo,'') || ' ' ||
        coalesce(v.canal,'') || ' ' || coalesce(v.artigo_numero,'') || ' ' ||
        coalesce(v.tabela_nome,'') || ' ' || coalesce(v.resumo_md,''))) @@ v_query

    union all

    select
      'conteudos',
      'filme/' || f.id::text,
      'Filme',
      f.titulo,
      trim(both ' · ' from coalesce(f.categoria,'') || ' · Filmes Jurídicos'),
      '/filmes-juridicos?id=' || f.id::text,
      left(coalesce(f.sinopse,''), 280),
      null,
      null,
      ts_rank_cd(to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(f.titulo,'') || ' ' || coalesce(f.titulo_original,'') || ' ' ||
        coalesce(f.categoria,'') || ' ' || coalesce(f.generos::text,'') || ' ' ||
        coalesce(f.categorias_juridicas::text,'') || ' ' || coalesce(f.temas_estudo::text,'') || ' ' ||
        coalesce(f.sinopse,''))), v_query)::double precision
    from public.tematica_juridica_obras f
    where coalesce(f.ativo, true)
      and to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(f.titulo,'') || ' ' || coalesce(f.titulo_original,'') || ' ' ||
        coalesce(f.categoria,'') || ' ' || coalesce(f.generos::text,'') || ' ' ||
        coalesce(f.categorias_juridicas::text,'') || ' ' || coalesce(f.temas_estudo::text,'') || ' ' ||
        coalesce(f.sinopse,''))) @@ v_query

    union all

    select
      'conteudos',
      'tema-questoes/' || public.busca_slug_estudos(q.disciplina) || '/' ||
        public.busca_slug_estudos(q.tema_central) || '/' ||
        public.busca_slug_estudos(q.assunto),
      'Tema de Questões',
      q.assunto,
      trim(both ' · ' from coalesce(q.disciplina,'') || ' · ' ||
        coalesce(q.tema_central,'') || ' · ' || count(*)::text || ' questões'),
      '/estudos/questoes',
      '',
      null,
      null,
      (max(ts_rank_cd(q.busca_texto, v_query)) + ln(count(*) + 1) / 20.0)::double precision
    from public.questoes q
    where coalesce(q.ativo, true)
      and q.busca_texto @@ v_query
    group by q.disciplina, q.tema_central, q.assunto

    union all

    select
      'conteudos',
      'tema-flashcards/' || public.busca_slug_estudos(c.area) || '/' ||
        public.busca_slug_estudos(c.tema) || '/' ||
        public.busca_slug_estudos(c.subtema),
      'Tema de Flashcards',
      c.subtema,
      trim(both ' · ' from coalesce(c.area,'') || ' · ' ||
        coalesce(c.tema,'') || ' · ' || count(*)::text || ' cards'),
      '/estudos/flashcards',
      '',
      c.lei_slug,
      c.artigo_numero,
      (max(ts_rank_cd(to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(c.area,'') || ' ' || coalesce(c.tema,'') || ' ' ||
        coalesce(c.subtema,'') || ' ' || coalesce(c.base_legal,'') || ' ' ||
        coalesce(c.lei_slug,'') || ' ' || coalesce(c.artigo_numero,''))), v_query))
       + ln(count(*) + 1) / 20.0)::double precision
    from public.flashcards_cards c
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(c.area,'') || ' ' || coalesce(c.tema,'') || ' ' ||
        coalesce(c.subtema,'') || ' ' || coalesce(c.base_legal,'') || ' ' ||
        coalesce(c.lei_slug,'') || ' ' || coalesce(c.artigo_numero,''))) @@ v_query
    group by c.area, c.tema, c.subtema, c.lei_slug, c.artigo_numero

    union all

    select
      'conteudos',
      'tema-resumos/' || public.busca_slug_estudos(r.area) || '/' ||
        public.busca_slug_estudos(r.tema) || '/' ||
        public.busca_slug_estudos(r.subtema),
      'Tema de Resumos',
      r.subtema,
      trim(both ' · ' from coalesce(r.area,'') || ' · ' || coalesce(r.tema,'')),
      '/resumos-juridicos',
      '',
      null,
      null,
      max(ts_rank_cd(to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(r.area,'') || ' ' || coalesce(r.tema,'') || ' ' ||
        coalesce(r.subtema,''))), v_query))::double precision
    from public.resumos_juridicos r
    where to_tsvector('simple', public.busca_normalizar_estudos(
        coalesce(r.area,'') || ' ' || coalesce(r.tema,'') || ' ' ||
        coalesce(r.subtema,''))) @@ v_query
    group by r.area, r.tema, r.subtema
  ),
  filtrados as (
    select r.*
    from resultados r
    where v_categoria = 'tudo' or r.categoria = v_categoria
  ),
  numerados as (
    select
      f.*,
      count(*) over (partition by f.categoria) as total,
      row_number() over (
        partition by f.categoria
        order by f.relevancia desc, f.titulo asc, f.slug asc
      ) as posicao
    from filtrados f
  )
  select
    n.categoria,
    n.slug,
    n.tipo,
    n.titulo,
    n.subtitulo,
    n.destino,
    n.trecho,
    n.lei_slug,
    n.artigo_numero,
    n.total,
    n.relevancia
  from numerados n
  where n.posicao > v_deslocamento
    and n.posicao <= v_deslocamento + v_limite
  order by
    case n.categoria
      when 'funcoes' then 1
      when 'leis' then 2
      when 'artigos' then 3
      else 4
    end,
    n.relevancia desc,
    n.titulo asc,
    n.slug asc;
end;
$$;

revoke all on function public.busca_universal_estudos(text, text, integer, integer)
  from public, anon;
grant execute on function public.busca_universal_estudos(text, text, integer, integer)
  to authenticated, service_role;

comment on table public.busca_funcoes_estudos is
  'Catalogo de funcoes da busca universal, slug canonico e rota real.';
comment on function public.busca_universal_estudos(text, text, integer, integer) is
  'Busca universal paginada por categoria, texto sem acento e slug por tipo.';
