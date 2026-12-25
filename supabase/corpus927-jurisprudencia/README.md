# Corpus927 jurisprudência no Supabase Estudos

Pacote da VPS para a Jurisprudência do artigo buscar de verdade
no Corpus927 da Enfam com o STJ, com login obrigatório.

## Erro conferido em 2026-12-20

Mason abriu Jurisprudência no CP art. 4 e a tela mostrou o
cartão de portal oficial instável, com atalhos STF, STJ e
Jusbrasil, sem buscar nada. A causa não é a Enfam fora do ar:
o catálogo `https://corpus927.enfam.jus.br/api/normas` respondeu
200 com 190 normas e a busca do CP art. 4 respondeu 200 com
posicionamentos do STJ. A causa é que `corpus927-fetch` e
`corpus927-descobrir` só existiam no Supabase Cloud do Vacatio.
No Supabase Estudos, `api-estudos.direitoprime.com.br`, as duas
responderam OPTIONS 404 NOT_FOUND, e as tabelas
`jurisprudencia_leis_map` e `jurisprudencia_cache` não estavam
provadas no `estudos-db`. A tela chama as funções no Estudos,
então caía no erro genérico. No Cloud, além disso, as funções
eram públicas sem login, com `apply` gravando mapa e `force`
furando cache para qualquer pessoa com o endereço.

## Correção preparada

- `functions/corpus927-fetch`: exige login, lê cache de 30 dias
  em `jurisprudencia_cache`, busca na Enfam em
  `/jurisprudencia/nrm:<id>|art:<numero>`, normaliza nas
  categorias que a tela já lê, na ordem do art. 927 do CPC,
  súmula vinculante, controle concentrado, repercussão geral,
  repetitivos, súmulas, jurisprudência em tese, agrupados e
  isolados do STJ, e grava o cache. `force` de usuário comum
  respeita cache de 1 hora; serviço e admin forçam de verdade.
  Enfam fora do ar com cache velho devolve o cache marcado
  desatualizado; sem cache devolve 502 honesto.
- `functions/corpus927-descobrir`: exige login, pontua o
  catálogo da Enfam por nome, slug, número e ano, aceita com
  nota 55 ou mais e vantagem de 25 sobre a segunda, e com
  `apply=true` grava o mapa somente se o slug ainda não existir.
  Nunca sobrescreve mapa existente.
- `corpus.ts` igual nas duas pastas: login conferido no
  `/auth/v1/user`, serviço pelo instalador, admin pela RPC
  `is_admin_user_estudos`, limpeza de HTML, número de artigo
  seguro e filtro de relevância ligado, item que cita outro
  artigo e nunca cita o pedido sai, como tema do art. 91 que
  aparecia no CP art. 4.
- `migrations/028_corpus927_jurisprudencia.sql`: cria mapa,
  cache e favoritos se faltarem, sementes conferidas CP 20,
  CC 19, CPC 4, CPP 3, CDC 1, CLT 111 e Constituição -1 não
  indexada, RLS com mapa só leitura de autenticado, cache só
  service role e favoritos só do dono, anon sem leitura.
- `instalar-na-vps.sh`: roda como `ocarun` pela Oracle Run
  Command, backup de schema em `/tmp`, migration somente no
  `estudos-db`, publica as duas funções por `docker cp` no
  volume de `estudos-functions`, reinicia só esse contêiner,
  prova OPTIONS 200 e POST sem login 401 nas duas, prova de
  serviço com descoberta do CP apontando para o id 20 e busca
  do CP art. 4 com total maior que zero, e conferência de
  cache e permissão no banco. Sucesso só com
  `CORPUS927_JURISPRUDENCIA_OK`.
- `tests/corpus.test.mjs`: número seguro, relevância,
  normalização na ordem vinculante e descoberta confiante,
  sem rede e sem segredo.

## Estado

Preparado local, ainda não ativado na VPS nesta frente. Não
declarar publicado nem jurisprudência buscando antes de rodar o
instalador pela Oracle Run Command, com aprovação no Galaxy se
pedir, e ver `CORPUS927_JURISPRUDENCIA_OK` com total do CP
art. 4 maior que zero e anon sem leitura. Depois Mason confere
Jurisprudência no preview e no Galaxy, por exemplo CP art. 4 e
art. 121, com precedentes reais e link abrindo, e o cartão de
portal instável só se a Enfam cair de verdade.
