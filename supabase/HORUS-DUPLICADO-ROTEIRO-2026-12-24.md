# Horus duplicado, roteiro para desligar o aviso curto do Supabase Cloud

Data: 2026-12-24. Preparado sem abrir navegador logado, sem enviar teste, sem apagar nada e sem valor de chave neste documento.

## Causa conhecida

1. Existem dois sistemas avisando o mesmo cadastro novo.
2. Aviso curto e imediato: vem do Supabase Cloud de produção. É este que falta desligar ou substituir.
3. Aviso completo: vem da fila admin_alertas do Vacatio na VPS, já corrigido com título único NOVO CADASTRO NO DIREITO PRIME, deduplicação idempotente e assinatura 💎💎💎💎💎, com backup antes e contêineres saudáveis, sem teste enviado.
4. Enquanto o aviso curto do Cloud continuar ligado, produção ainda pode mandar curto mais completo.

## Regras da execução

1. Só agente com navegador logado executa. Usar o login salvo, sem pedir senha no chat.
2. Não criar cadastro falso, não enviar mensagem de teste e não disparar função na mão. Teste só com ordem expressa de Wesley.
3. Não abrir nem copiar dado pessoal. Nada de nome, e-mail, telefone ou documento em print, relatório ou chat. Só nomes técnicos de função, webhook, trigger, tabela, evento e contagens.
4. Não mostrar valor de chave, segredo de webhook, cabeçalho de autorização ou variável de ambiente. Só o nome da variável ou do cabeçalho, se precisar.
5. Não apagar função, webhook, trigger ou tabela. Primeiro desligar de forma reversível. Apagar só com ordem nova e depois de provar que o aviso completo sozinho funciona.
6. Antes de mexer, anotar o estado atual: nome técnico, onde estava, tabela e evento que disparam, destino só pelo domínio e pela rota, e como religar. Guardar essa anotação fora do chat se tiver qualquer segredo, e no relatório só a versão sem segredo.

## Passo a passo no painel Supabase Cloud

### 1. Confirmar o projeto certo

1. Abrir o painel do Supabase Cloud com o login salvo.
2. Confirmar que o projeto aberto é o de produção do Vacatio e do APP.PRIME, o mesmo que manda o aviso curto. Não é a VPS do Estudos e não é projeto de teste.
3. Se aparecer mais de um projeto e não der para ter certeza de qual é produção, parar e perguntar a Wesley antes de tocar em qualquer coisa.
4. Se o painel pedir pagamento, reativação ou qualquer gasto, parar. Nada de pagar nesta frente.

### 2. Procurar primeiro nos Database Webhooks

1. No menu do projeto, abrir Database e depois Webhooks.
2. Procurar na lista por nomes com estas palavras, uma de cada vez: admin, alerta, alert, horus, cadastro, signup, novo, whatsapp, notify, notificacao.
3. Para cada candidato, abrir só a configuração e anotar: nome do webhook, tabela, evento (INSERT, UPDATE ou DELETE), e o destino só pelo domínio e pelo nome final da rota. Não copiar cabeçalho nem segredo.
4. O candidato certo é o que dispara em cadastro novo, por exemplo INSERT em tabela de perfil, conta ou usuário, e chama função ou endereço ligado a aviso de WhatsApp ou Horus.
5. Se achar um candidato claro, ir direto para a parte Desligar de forma reversível. Se achar mais de um, não desligar todos de uma vez: anotar todos e desligar só o que bate com cadastro novo e aviso curto.

### 3. Procurar nas Edge Functions

1. No menu do projeto, abrir Edge Functions.
2. Buscar pelas mesmas palavras: admin, alerta, alert, horus, cadastro, signup, novo, whatsapp, notify, notificacao.
3. Para cada função candidata, olhar só: nome, data da última implantação, se exige JWT, e os logs recentes só por horário e código de resposta. Não abrir corpo de requisição com dado pessoal.
4. Sinal forte do aviso curto: a função é chamada no mesmo minuto de um cadastro novo e o texto que ela manda é o curto, sem a assinatura de cinco diamantes.
5. Não apagar a função e não implantar por cima sem backup do código atual guardado em local privado. Se o webhook do passo 2 chama esta função, desligar o webhook já resolve e a função fica intacta para religar.

### 4. Procurar triggers e cron, só leitura primeiro

1. Abrir SQL Editor e rodar só consultas de leitura, uma de cada vez, sem selecionar dado pessoal.

Consulta A, triggers que podem disparar em cadastro:

```sql
select event_object_schema, event_object_table, trigger_name, event_manipulation, action_timing
from information_schema.triggers
where event_object_schema in ('public', 'auth')
order by event_object_schema, event_object_table, trigger_name;
```

Consulta B, jobs agendados, se a extensão existir:

```sql
select jobid, jobname, schedule, active
from cron.job
order by jobname;
```

Consulta C, webhooks do banco, se a tabela existir:

```sql
select id, name, enabled
from supabase_functions.hooks
order by name;
```

2. Se alguma consulta der erro de tabela ou extensão inexistente, anotar o erro e seguir. Erro aqui não é motivo para criar nada.
3. Anotar só trigger ou job com nome ligado a admin, alerta, horus, cadastro, signup, whatsapp ou notify, e a tabela dele. Não rodar consulta em tabela de usuário.

### 5. Desligar de forma reversível, conforme o que foi achado

Caso A, é Database Webhook com botão de desligar:

1. Desligar só esse webhook, no interruptor de ativado para desativado.
2. Recarregar a página e conferir que ele continua listado e desativado. Listado e desativado é a prova de que dá para religar.

Caso B, é Database Webhook sem botão de desligar, só com apagar:

1. Não apagar ainda. Anotar nome, tabela, evento e destino sem segredo.
2. Parar e pedir decisão a Wesley, porque apagar sem ter o segredo do cabeçalho pode impedir religar igual depois.
3. Alternativa reversível para apresentar a Wesley: implantar na função chamada uma versão que só responde ok e não envia nada, com backup do código atual guardado antes em local privado. Religião é reimplantar o backup.

Caso C, é trigger:

1. Anotar esquema, tabela e nome exato do trigger.
2. Desligar sem apagar, trocando os nomes pelos anotados:

```sql
alter table public.NOME_DA_TABELA disable trigger NOME_DO_TRIGGER;
```

3. Para religar, o comando contrário é o mesmo com enable no lugar de disable. Não usar drop trigger.
4. Se o trigger for na tabela auth.users, parar e pedir decisão a Wesley antes, porque mexer no esquema auth é mais sensível.

Caso D, é job do cron:

1. Anotar jobid e jobname.
2. Desligar sem apagar, trocando o número pelo jobid anotado:

```sql
select cron.alter_job(job_id := NUMERO_DO_JOB, active := false);
```

3. Para religar, repetir com active := true. Não usar cron.unschedule.

Caso E, não achou nada no Cloud:

1. Não inventar e não desligar outra coisa no escuro.
2. Relatar o que foi procurado, em quais telas, com quais palavras, e que o aviso curto não foi localizado.
3. Próxima decisão de Wesley: conferir se o aviso curto vem de outro projeto do Cloud, de outro serviço, ou esperar o próximo cadastro real e comparar o horário do aviso curto com logs de função e de webhook daquele minuto, sem abrir dado pessoal.

### 6. Provar sem enviar teste

1. Recarregar a tela onde desligou e conferir o estado desativado. Tirar print só dessa tela técnica, sem dado pessoal e sem segredo.
2. Rodar de novo a consulta de leitura do passo 4 que mostrar o item, e conferir o estado desligado na resposta.
3. Conferir nos logs da função candidata que não houve chamada nova depois do horário em que desligou. Isso prova o desligamento, não prova sozinho que o próximo cadastro vem certo.
4. A prova final é o próximo cadastro real: deve chegar só o aviso completo da VPS, com título NOVO CADASTRO NO DIREITO PRIME e assinatura 💎💎💎💎💎, uma vez só, sem o curto antes.
5. No relatório, separar: desligado e conferido no painel, de um lado. Prova no próximo cadastro real, do outro. Não declarar resolvido por completo antes dessa prova.
6. Se o aviso curto continuar chegando depois do desligamento, religar nada por conta própria. Anotar horário do aviso e voltar ao passo 2 procurando o segundo caminho, porque pode existir webhook e trigger ao mesmo tempo.

## O que relatar para Wesley

1. Onde estava o aviso curto: webhook, função, trigger ou cron, com nome técnico.
2. O que foi desligado e como religar, em uma frase.
3. Prova do estado desligado, sem dado pessoal e sem segredo.
4. O que falta: o próximo cadastro real chegar só com o aviso completo.
5. Decisão pendente, se houver: apagar de vez depois da prova, ou manter desligado como reserva.
