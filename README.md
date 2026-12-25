# Vacatio Flutter

Nova versao do Vacatio em Flutter, Android e iOS do mesmo codigo, mesmo banco Supabase na VPS e mesmo site React intocado.

## Etapas

1. Fundacao e inicio do aplicativo, tema, rodape, Supabase, tela inicial e Leis.
2. Piloto no Galaxy, Feed, Leis, leitura do artigo e Pilulas.
3. Conta e dinheiro, perfil, planos, assinatura, ajustes, lembretes e push.
4. Conteudo, Biblioteca, Blog, Boletins, Radar e jurisprudencia.
5. Estudo, Aprender, flashcards, questoes, chat e audioaulas.
6. Offline, pacote por lei no aparelho, indice leve, hash e tela de mudancas.
7. Aula do artigo e fechamento, auditoria e teste fechado.

## Configuracao

A URL publica da API e https://api.vacatio.com.br. A chave publica anon do Supabase entra por --dart-define=SUPABASE_ANON_KEY, nunca escrita no codigo. Nenhum segredo neste repositorio.

## Estado da etapa 1

Pastas android e ios geradas com Flutter 3.50.3, pacote piloto br.com.vacatio.vacatio_flutter, nome Vacatio Flutter para instalar ao lado do atual. Teste das cinco abas e do catalogo aprovado localmente. APK da etapa 1 compilado pelo workflow Build APK etapa 1 no GitHub Actions. Pacote Android atual, desde 2026-12-18, é o antigo da Play br.com.app.gpu2675756.gpu0e7509bfb7bde52aef412888bb17a456, porque a versão nova é atualização do aplicativo antigo.

## Regra desktop igual ao site (Mason, 2026-12-17)

O Vacatio Flutter em tela de computador e igual ao site do Vacatio. A partir de 1024px entra o menu lateral esquerdo de 248px recolhivel para 76px, com os grupos Navegacao, Estudar, Meu Espaco e Sistema, e nao existe menu de rodape nem dock no desktop. O dock de cinco abas e so do celular. Dia a Dia no desktop tem 8 colunas com cartao de no maximo 74px, Explorar Catalogo em grade completa e Areas do Direito em grade, nos tamanhos do site.

## Regra artigo e Biblioteca instantanea (Mason, 2026-12-17)

Texto do artigo aberto em peso normal, igual ao Vacatio real: so o rotulo Art. em negrito, o corpo nunca negrito. Menu de rodape do artigo elegante e botao de fonte T flutuante fora do rodape, a direita e acima dele, abrindo mais, tamanho e menos, com voltar ao topo acima do T ao rolar.

Biblioteca abre instantanea, sem spinner: cache de memoria da sessao, cache persistido no aparelho, capas embutidas na build e skeleton com a forma das secoes no primeiro quadro quando ainda nao ha cache. Rede atualiza em segundo plano e grava o cache. Colecao, busca e atalhos seguem a mesma regra, skeleton ou cache, nunca spinner.
