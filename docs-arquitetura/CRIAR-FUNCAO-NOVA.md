# Como criar função nova do jeito certo

Passo a passo obrigatório antes de criar função, tela, asset, pacote,
animação, consulta ou lista nova no Estudos Jurídicos.
Regra que manda: regra 424 do `AGENTS.md`. Visão geral:
`docs-arquitetura/README.md`.

## Antes de começar

1. Ler o `AGENTS.md` inteiro atual e as regras da frente.
2. Ler a documentação oficial atual e da versão fixada de Flutter,
   Dart, Android, iOS, pacote e API que vai usar.
3. Responder por escrito no relatório da frente:
   - A pessoa vê isso na abertura ou só quando toca?
   - Tem mídia pesada? Quanto pesa, em bytes?
   - Tem animação? Quantas ao mesmo tempo na tela?
   - Tem lista longa? Quantos itens, de onde vêm?
   - Tem consulta? Quais colunas, qual filtro, qual página?
   - Precisa de pacote novo? Motivo, tamanho e alternativa leve?
4. Se a resposta for tela pesada ou rara, ela nasce deferred.
   Se for mídia pesada, nasce no R2. Isso se decide antes do
   código, não depois que pesou.

## Criando tela ou função nova

1. Arquivo próprio, pequeno, uma responsabilidade. Nunca enfiar
   função nova dentro do `main.dart` nem de arquivo gigante.
2. Rota deferred em `lib/rotas_deferred.dart`, com carregamento
   honesto na primeira abertura, indicador e botão Tentar de novo.
3. Nenhum arquivo da abertura importa a tela direto. Peça pequena
   compartilhada, ícone, tipo simples e catálogo leve, fica em
   arquivo leve separado.
4. Lógica fora do widget quando a tela cresce: repositório ou
   serviço cuida de rede, cache, erro e repetição, a tela só mostra.
5. Estado pequeno e perto de quem muda. `const` onde der. Build sem
   conta pesada, sem formatar texto grande e sem montar lista
   inteira.
6. Estados vazio, carregando e erro desenhados desde o começo,
   nunca tela vazia fingindo que está pronta.
7. Conferir restrições, quebra de texto, fonte ampliada, área
   segura, teclado, rolagem e celular, tablet e desktop.

## Criando asset novo

1. Perguntar primeiro: isso pode morar no R2? Capa em massa, áudio,
   vídeo, mapa e imagem premium vão para o R2 com cache.
2. Dentro da build só o essencial visto toda vez: logo, ícone e
   reserva da primeira tela.
3. Imagem nova em WebP, no tamanho que aparece na tela, nunca
   maior que o necessário. Na lista, `cacheWidth` ou `cacheHeight`.
4. Declarar no `pubspec.yaml` só a pasta ou arquivo necessário e
   conferir o peso total dos assets contra o teto de 42 MB.
5. Asset novo ou arquivo novo pede reabrir o preview pelo bat ou
   apertar R maiúsculo. Avisar Mason na hora, botão atualizar não
   funciona nesses casos.

## Adicionando pacote novo

1. Declarar motivo, tamanho aproximado e alternativa leve testada.
2. Conferir se já existe pacote no projeto que resolve.
3. Pacote de uso único carrega junto da tela deferred que usa,
   nunca na abertura. Mapa, câmera, ML Kit, voz e YouTube são os
   exemplos atuais.
4. Versão nova e mantida, nada antigo. Dependência antiga se troca
   por nova com teste, ordem de Mason.
5. Testar em Android, iOS e web quando o pacote toca os três.

## Criando animação nova

1. Só o elemento central anima. Vizinho fica em pose parada bonita.
2. Só anima com a pessoa na tela. Outra aba, folha por cima, rota
   coberta e segundo plano: zero animação e zero timer.
3. Rolando a página, animação decorativa pausa e retoma quando para.
4. Isolar em `RepaintBoundary` o que repinta, para rolar compor
   imagem pronta sem repintar o conteúdo.
5. Opacidade em grupo, blur, sombra e recorte com parcimônia e
   nunca em lista rolando inteira.
6. Respeitar reduzir movimento do aparelho.
7. Contar quantas animações ficam ligadas juntas na tela depois da
   mudança e declarar o número no relatório.

## Criando consulta nova

1. Colunas nomeadas sempre. `select()` sem coluna é proibido em
   código novo.
2. Filtro no servidor, página com `range` ou `limit`, limite baixo.
   Nunca baixar a tabela inteira para filtrar no aparelho.
3. Conferir índice nas colunas de filtro e de RLS antes de culpar o
   aplicativo por lentidão.
4. Cache local mostra primeiro e atualiza depois, abertura nunca
   espera a rede.
5. Erro de rede com reserva honesta e botão de tentar de novo,
   nunca lista vazia fingindo que não há conteúdo.

## Criando lista nova

1. Builder preguiçoso que só monta o visível, com paginação de 50
   em 50 quando a fonte é grande.
2. `shrinkWrap` dentro de rolagem só com justificativa escrita.
3. Imagem da lista com `cacheWidth` e reserva enquanto baixa.
4. Busca e filtro no servidor quando a lista vem do banco.
5. Rolagem começa no topo ao trocar de página e ao voltar comum,
   preservar o meio só em lista ao voltar do item.

## Checklist final, antes de declarar pronto

O relatório da frente declara cada item com número:

1. Deferred: a tela entra na abertura ou só ao tocar? Quantas
   bibliotecas deferred antes e depois?
2. Peso: assets declarados antes e depois, em bytes e arquivos.
   Mídia nova no R2 conferida de volta, quantos objetos?
3. Animação: quantas ligadas juntas na tela, zero fora da tela?
4. Efeito caro: opacidade, blur e sombra novos, quantos e onde?
5. Lista: builder paginado ou encolhida com justificativa?
6. Consulta: colunas nomeadas, filtro e página declarados?
7. Arquivo: linhas do arquivo novo, nenhum gigante cresceu?
8. Pacote: motivo, tamanho e alternativa declarados?
9. Abertura: nada novo esperando rede antes do primeiro quadro?
10. Prova: o que Mason confere no preview reaberto e no Galaxy,
    passo a passo, e o que ainda falta provar?

Produzido, subido, publicado, ativado e chegado são estados
diferentes. Declarar cada um separado, com contagem. Fluidez, FPS,
timbre e sincronia só Mason confirma no aparelho dele.
