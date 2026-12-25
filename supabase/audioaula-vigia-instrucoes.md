# Vigia da fila de audioaulas pedidas

Decisão de Wesley em 2026-12-23, Chat Jurídico e Horus, regras 544 e 545. Build 174 congelada, este backend não muda interface. Banco é o estudos-db da VPS Oracle, nunca o supabase-db do Vacatio.

## Como o cron do Muse acorda

Cron do Muse a cada 5 minutos, criado em 2026-12-23 depois dos pedidos art 67 CP e art 89 CP presos em recebido, porque o cache do aplicativo só conhecia 2 temas fixos e nenhum vigia pegava a fila. Instrução do cron:

"Rode `python3 ~/workspace/estudos-juridicos-flutter/supabase/audioaula-vigia-fila.py listar`. Se a fila estiver vazia, silêncio, nada de mensagem. Se houver pedido em recebido ou verificando, para cada um rode primeiro `fechar-cache <pedido_id>` no mesmo script, ele entrega pelo cache ou pelo áudio Lei Seca já narrado do artigo, sem gerar e sem gastar limite. Se sobrar tema novo sem áudio pronto, avise o Wesley e gere pela fila do Muse seguindo este arquivo, um por vez, o mais antigo primeiro. Nunca gaste a API do Wesley, conteúdo e narração pelo caminho do Muse. Relate contagem, tema, URL provada no R2 e estado final de cada pedido."

## Passo a passo por pedido

1. Listar a fila com o script, anotar id, tema, origem e posição.
2. Rodar `fechar-cache <pedido_id>` para cada pedido recebido ou verificando. Ele entrega pelo audioaula_cache ou pelo artigo de código já narrado na Lei Seca, com audio_url real de vade_mecum_artigos, marcando pronto com gastou_limite false. Pedido fechado assim não gera nada e não gasta limite. A função audioaula-pedido também reconhece artigo de código na hora do pedido, o fechar-cache é a rede de segurança para pedido que entrou antes ou por outro caminho.
3. Sobrou tema novo sem áudio pronto, marcar verificando, etapa verificando_tema. Conferir tema de Direito de verdade, sem trabalho pronto, sem dado pessoal de terceiro. Fora disso, recusar com motivo simples, o script devolve o limite sozinho ao recusar.
4. Marcar gerando, etapa roteiro. Escrever roteiro leigo total, uma ideia por vez, exemplo concreto, pegadinha clássica, fechamento com resumo em uma frase. Sem travessão em texto autoral.
5. Etapa narracao. Narrar na voz padrão Droll Barge pelo caminho de narração do Muse já usado nas súmulas, nunca pela API do Wesley. Conferir o áudio gerado, duração e começo e fim sem corte.
6. Etapa transcricao. Transcrição cena a cena do áudio final, estudo em JSON com ideia central, pontos, exemplo e pegadinhas.
7. Etapa upload_r2. Subir o MP3 ao Cloudflare R2 no padrão audioaulas/pedidas/, provar a URL com range 206 antes de gravar no banco.
8. Concluir com o script, ele grava audioaula_cache, marca o pedido pronto com pronto_em e avisa se existir tabela de Minhas Audioaulas. Em 2026-12-23 não existia tabela com esse nome no estudos-db, a lista da pessoa sai de audioaula_pedidos com estado pronto. Se um dia existir, conferir as colunas reais antes de gravar nela.
9. Ler de volta pedido e cache, contar prontos e faltando na fila, relatar. Erro em qualquer etapa, marcar erro com motivo, nunca deixar pedido preso em gerando sem aviso.

## Limite e cache

Plano mensal ativo, 5 temas novos por mês, simulação aprovada. Cache não gasta limite. Recusa devolve o gasto. A contagem mora em audioaula_pedidos, coluna gastou_limite, sem tabela de uso separada.

## Seed do cache

Tema seed nomeado pelo áudio real: Usucapião de bem público, súmula 340 do STF, áudio já existente no R2 das audioaulas de súmulas, range 206 provado em 2026-12-23. Não é aula geral de usucapião, pedido de usucapião em geral entra na fila como tema novo.
