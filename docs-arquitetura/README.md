# Arquitetura leve do Estudos Jurídicos

Documentação de referência obrigatória, ordem de Mason em 2026-12-23.
Ler este documento antes de criar função nova, tela nova, asset novo,
pacote novo, animação nova, consulta nova ou lista nova.
A regra que manda é a regra 424 do `AGENTS.md`. Este documento explica
a regra em linguagem simples, com o passo a passo e exemplos do nosso
próprio código.

## Por que esta documentação existe

O aplicativo foi construído correndo, com muita função de uma vez,
copiando o Vacatio igualzinho e animando tudo para ficar bonito.
Funcionou, mas a conta chegou: abertura pesada, rolagem travando e
arquivo gigante. Em 2026-12-23 Mason mandou pesquisar os portais
oficiais, ver o que estava errado e criar regra permanente.
A partir de agora o certo é o padrão, e o errado não volta.

## Os documentos desta pasta

1. `README.md`, este documento, a visão geral e os tetos.
2. `CRIAR-FUNCAO-NOVA.md`, passo a passo e checklist antes, durante
   e depois de criar qualquer coisa nova.
3. `VERIFICACAO-PERIODICA.md`, roteiro de verificação com horários
   sugeridos e o que conferir em cada vez.
4. `ESTADO-E-TETOS.md`, contagens medidas do código, tetos que só
   caem e como atualizar os números.

## As 10 regras em linguagem simples

1. **Tela pesada ou rara não entra na abertura.** Ela nasce deferred,
   fora da abertura, e só carrega quando a pessoa toca. Na primeira
   abertura aparece carregamento honesto com botão Tentar de novo.
2. **Mídia pesada mora no servidor.** Áudio, vídeo, capa em massa,
   mapa e catálogo grande ficam no R2 com cache no aparelho. Dentro
   da build só o essencial visto toda vez. Imagem nova é WebP no
   tamanho que aparece na tela, com `cacheWidth` ou `cacheHeight`.
3. **Animação só no elemento central e só com a pessoa na tela.**
   Fora de vista, atrás de folha, em outra aba e em segundo plano:
   zero animação e zero timer. Rolando a página, animação decorativa
   pausa. Regras 419 e 421.
4. **Efeito caro com parcimônia.** Opacidade em grupo, blur de fundo,
   sombra e recorte só onde o visual pede, isolado em
   `RepaintBoundary` quando repinta. Nunca `saveLayer` em lista
   rolando.
5. **Lista longa nasce preguiçosa.** Builder que só monta o visível,
   com paginação. `shrinkWrap` dentro de rolagem só com justificativa
   escrita no relatório da frente.
6. **Consulta nomeia o que pede.** Supabase com colunas nomeadas,
   filtro no servidor e página com `range` ou `limit`. `select()`
   sem coluna é proibido em código novo. Índice nas colunas de
   filtro e de RLS conferido antes de culpar o aplicativo.
7. **Estado pequeno e perto de quem muda.** `const` onde der, build
   sem trabalho pesado, lógica fora do widget em repositório ou
   serviço quando a tela cresce. Arquivo novo não nasce gigante e
   arquivo gigante não cresce sem separar.
8. **Pacote novo só com motivo.** Motivo, tamanho e alternativa leve
   declarados no relatório. Pacote de uso único não entra na
   abertura, carrega junto da tela que usa.
9. **Abertura não espera rede.** Firebase, Supabase e catálogo atrás
   da splash ou depois do primeiro quadro. Cache local mostra
   primeiro e atualiza depois.
10. **Prova só em aparelho real.** Fluidez e tempo só no Galaxy do
    Mason e no PC dele, em modo release ou profile. Nunca FPS
    inventado, nunca declarar leve sem medir.

## Tetos que não podem estourar

Estourar teto só com decisão de Mason registrada no `AGENTS.md`.

| O que | Teto |
|---|---|
| Abertura web gzip | 6,80 MB |
| Assets declarados na build | 42 MB |
| Site total | 85 MB |
| Arquivo Dart, linhas | nenhum acima do maior atual, que só cai |
| Deferred | só cresce, nunca cai |
| Efeito caro, lista encolhida, consulta sem coluna, timer | só caem, nunca sobem |

A trava automática mora em `test/arquitetura_leve_test.dart` e roda
na build. Se a trava quebrar, a correção é arrumar o código, nunca
subir o teto em silêncio.

## Deferred, o que é e quando usar

Deferred é dividir o código em partes. A abertura carrega só o
essencial, splash, login, rodapé e Início leve. Cada tela pesada
vira uma parte separada que baixa e carrega na primeira vez que a
pessoa toca nela, e fica guardada depois.

Usar deferred em: tela de função, painel admin, player pesado,
catálogo grande, tela rara e tela que só uma parte das pessoas usa.
Não usar deferred em: splash, login, rodapé, Início e o que aparece
no primeiro quadro.

Cuidado que anula o deferred: se um arquivo da abertura importa a
tela direto, ela volta para a abertura e o deferred vira enfeite.
Conferir sempre que nenhuma tela deferred é importada direto por
arquivo da abertura. Peça pequena compartilhada fica em arquivo leve
separado, como foi feito com ícones das Pílulas e capas dos Filmes.

## R2 e cache, o que vai para onde

| Conteúdo | Onde mora |
|---|---|
| Texto de artigo, ideia, exemplo, fórmula, termos | Supabase |
| Áudio, vídeo, imagem premium, capa em massa, mapa | R2, bucket aplicativo-midias |
| Logo, ícone e reserva essencial da primeira tela | Dentro da build |
| Catálogo grande e conteúdo embutido em código | Banco ou R2, nunca código |

Toda mídia do R2 precisa de cache no aparelho e reserva honesta
enquanto baixa, sem tela vazia e sem fingir que carregou. Objeto
subido se confere de volta, tamanho batendo e resposta de faixa,
antes de declarar pronto. Nada pesado dentro da build, APK de
258 MB com mapa e estudo empacotados foi erro e não se repete.

## Exemplos certo e errado do nosso código

Errado, já corrigido ou em fila:

1. Cada carrossel animava 3 cards ao mesmo tempo e a tela somava
   cerca de 9 a 13 animações repintando juntas rolando. Certo agora:
   só o card central anima, rolando pausa, fora da tela zero.
2. Capas de livros e leis dentro da build somando 11,4 MB. Certo
   agora: 596 capas no R2 com cache e só a reserva essencial dentro.
3. Tela pesada entrando na abertura, 138 de 184 arquivos abrindo
   junto. Certo em andamento: deferred em levas até só o essencial
   ficar na abertura.
4. `main.dart` com mais de 12 mil linhas. Certo: separar por função
   e camada, arquivo novo pequeno e com uma responsabilidade.
5. Consulta `select()` sem coluna baixando a tabela inteira.
   Certo: coluna nomeada, filtro e página.
6. Lista encolhida com `shrinkWrap` dentro da rolagem montando tudo
   de uma vez. Certo: builder preguiçoso paginado.

Certo, manter como padrão:

1. Direito Desenhado com mídia no R2 e só o `index.html` leve na
   build, conferido objeto a objeto.
2. Súmulas com áudio no R2, transcrição e estudo no banco, player
   com abas e nada pesado na abertura.
3. Lei Seca CP 1 a 5 com áudio no R2, sete abas e constante leve,
   sem transcrição pesando na abertura.
4. Card de carrossel isolado em fronteira de repintura, rolar compõe
   imagem pronta sem repintar o conteúdo a cada quadro.

## Checklist 31 de performance, regra 599

Conferido em 2026-12-24 pelo reel das 31 melhorias. Ja aplica:
skeleton, debounce, lazy loading, deferred por tela, lista
virtualizada, menos re-render, fonte local, script de terceiro
fora da abertura, sem chamada duplicada, paginacao, timeout,
streaming de IA, paralelo, tarefa lenta em fila, servidor perto
do banco, render no build, sem N+1, indice, so coluna necessaria,
pool Supavisor, WebP, CDN R2, gzip e cache no navegador. So com
medicao e decisao de custo de Wesley: Redis, varias instancias,
OpenTelemetry e velocidade de usuario real continua. AVIF so com
piloto medido. Brotli so declarar com cabecalho conferido.

## Como atualizar esta documentação

1. Mudou regra, teto ou padrão: atualizar aqui e no `AGENTS.md` no
   mesmo trabalho, com número de regra novo ou regra atualizada.
2. Mediu contagem nova: atualizar `ESTADO-E-TETOS.md` com data,
   número e como foi medido. Número velho não se apaga sem o novo
   do lado, para dar para ver a evolução.
3. Achou exemplo novo de certo ou errado: entrar na lista deste
   documento com o que aconteceu e qual é o padrão agora.
4. Sincronizar os três lugares, PC, clone e cópia de envio, e subir
   ao GitHub com `[skip ci]` sem disparar build. Build só com ordem
   expressa de Mason.
