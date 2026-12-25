# Praticar do artigo, Código Penal arts. 1º a 5º

Pacote da migration 029 do Estudos Jurídicos.

## O que entra no banco

- 75 questões em `public.questoes`, 15 por artigo, do conceitual ao
  aprofundamento, com comentário da correta e de cada alternativa errada.
- 50 flashcards em `public.flashcards_cards`, 10 por artigo.
- 5 lições Lei Seca em `public.lei_seca_licoes`, 1 por artigo, com
  8 exercícios cada, total 40 exercícios.
- Trilha `codigo-penal-parte-geral` em `public.lei_seca_trilhas`.
- Tabelas de progresso e histórico se ainda não existirem:
  `lei_seca_progresso`, `questoes_sessoes_historico` e
  `flashcards_sessoes_historico`, com RLS do dono e anon sem leitura.
- Catálogo Lei Seca só para usuário autenticado, escrita do cliente
  revogada.

Os IDs são determinísticos e iguais aos da reserva embutida do
aplicativo. Por isso responder no Praticar do artigo grava no mesmo
banco da função Questões, o progresso de flashcard cai no mesmo card
da função Flashcards e a lição aparece também na função Lições.

## Ativação

Rodar somente no Supabase Estudos da VPS, contêiner `estudos-db`,
pela Oracle Run Command. Nunca rodar no `supabase-db`, que é o banco
do Vacatio.

O instalador `instalar-na-vps.sh` confere o contêiner exato, mostra o
esquema real das tabelas tocadas, faz backup de schema e das tabelas
existentes em `/tmp`, aplica a migration 029, confere de volta
75 questões, 50 flashcards, 5 lições e 40 exercícios, confere anon
sem leitura nas tabelas novas e só então imprime
`PRATICAR_CP_1_5_OK`.

Antes de declarar ativado, conferir esse marcador e as contagens no
log da Oracle. Sem isso, o aplicativo continua usando a reserva
embutida com os mesmos IDs e a tela mostra essa fonte com honestidade.
