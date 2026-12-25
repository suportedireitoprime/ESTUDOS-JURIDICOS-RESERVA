# Backend Asaas do Estudos Jurídicos

Pacote pronto para revisar e depois instalar na VPS do Estudos.
Nada aqui foi publicado, nenhuma cobrança foi feita e o Flutter não
foi tocado.

## Origem

Reaproveitado e corrigido de
`~/workspace/estudos-juridicos-supabase/asaas/functions`, que já tinha
checkout, processar-pagamento, cancelar-assinatura, webhook,
reconciliação e presente vitalício, mais a migration
`006_asaas_oficial.sql`. Nenhum segredo foi copiado, a fonte não tinha
valor de chave.

Correções feitas neste pacote em relação à fonte:

1. Preço sempre do banco. A fonte cobrava pelo preço fixo em
   `_shared/regras.ts` e a tabela `asaas_planos` era só espelho.
   Agora `carregarPlano` lê valor, ciclo e parcelas de
   `asaas_planos`, e a conferência de pagamento pago compara com o
   valor do banco. Sem linha ativa no banco, a venda bloqueia.
2. Pix com prazo de 10 minutos. A fonte não expirava Pix. Agora o
   checkout devolve `pixExpiresAt`, grava o prazo na intenção e em
   `asaas_pagamentos.pix_expires_at`, e vencido sem pagar o servidor
   confere o status no Asaas e cancela a cobrança e a assinatura
   mensal ou anual nunca paga.
3. Sandbox por padrão. A fonte apontava para produção sem env.
   Agora sem `ASAAS_API_URL` o padrão é
   `https://api-sandbox.asaas.com/v3`, host fora do Asaas é recusado
   e `ASAAS_ENV` divergente da URL bloqueia.
4. Premium somente com `CONFIRMED` ou `RECEIVED`. A fonte também
   liberava com `RECEIVED_IN_CASH`, que agora vai para a fila de
   conferência da equipe.
5. Validação completa de entrada: CPF e CNPJ com dígito
   verificador, telefone brasileiro com DDD, CEP, cartão com Luhn,
   vencimento e CCV, email, parcelas pelo limite do plano no banco
   e `remoteIp` obrigatório no cartão.
6. Erro do Asaas saneado antes de voltar ao aplicativo, sem ecoar
   CPF ou número de cartão, e log interno sem mensagem crua.
7. Mensagens ao usuário em português com acento.

## Arquivos

```text
supabase/functions/_shared/asaas.ts        núcleo, API Asaas, banco, acesso
supabase/functions/_shared/regras.ts       regras puras, sem rede nem segredo
supabase/functions/asaas-checkout/index.ts
supabase/functions/processar-pagamento/index.ts
supabase/functions/cancelar-assinatura/index.ts
supabase/functions/asaas-webhook/index.ts
supabase/migrations/001_asaas_oficial.sql  tabelas, RLS e seed dos planos
supabase/migrations/002_pix_prazo_e_preco_banco.sql
supabase/config.toml                       verify_jwt por função
tests/regras.test.mjs                      node --test
tests/regras.deno.test.ts                  deno test
```

`_shared/regras.ts` é arquivo extra além do pedido, para os testes
puros rodarem sem importar o cliente do Supabase.

Fora deste pacote, existentes na fonte e não copiados:
`asaas-reconciliar` e `asaas-presente-vitalicio`. As funções daqui
leem `asaas_presentes` e gravam em `asaas_reconciliacao_fila`, então
a migration 001 precisa estar aplicada mesmo sem essas duas funções.

## Regras de negócio

| Plano | Valor no banco | Cobrança | Parcelas |
| --- | ---: | --- | --- |
| mensal | R$ 29,90 | assinatura `MONTHLY`, cartão ou Pix | 1 |
| anual | R$ 99,90 | assinatura `YEARLY`, cartão ou Pix | 1 |
| vitalício | R$ 149,90 | pagamento único em `/payments`, cartão ou Pix | até 12 no cartão |

- Valor, dono e email de cobrança nunca vêm do corpo. Dono e email
  vêm do JWT validado no Auth. O `email` que o aplicativo manda é
  só conferido no formato.
- Premium somente com pagamento `CONFIRMED` ou `RECEIVED`, do dono
  provado e com valor igual ao do banco. Valores antigos só são
  aceitos na reconciliação de pagamento já feito, sem referência
  nossa, para não tirar acesso de quem pagou antes.
- Quem manda no Premium é `asaas_assinaturas`: vitalício com status
  `ativa`, ou mensal e anual com status `ativa`,
  `cancel_at_period_end` ou `vencida` e `expires_at` no futuro.
  Status `pendente` não libera nada. A tabela `assinaturas` é
  espelho para o aplicativo, com status `active`, `pending`,
  `overdue`, `cancel_at_period_end` ou `canceled`, e `expires_at`
  nulo no vitalício. `profiles.is_premium` e `profiles.plano`
  também são sincronizados quando as colunas existem.
- Cancelar mensal ou anual faz `DELETE /subscriptions/{id}` em
  todas as recorrências Estudos da conta, grava
  `cancel_at_period_end`, preserva `expires_at` e o acesso vai até
  o fim do período pago. Vitalício pago e presente nunca são
  cancelados. Repetir o cancelamento não erra.
- Pix do checkout tem 10 minutos para pagar. O Pix dinâmico do
  Asaas não tem expiração em minutos, então o servidor cancela:
  confere `GET /payments/{id}`, se pagou ativa o Premium, se segue
  `PENDING` ou `OVERDUE` faz `DELETE /payments/{id}` e, na
  assinatura nunca paga, `DELETE /subscriptions/{id}`. Fatura de
  renovação não entra nessa regra e segue o vencimento dela.
- Idempotência em três camadas: `idempotencyKey` obrigatória com
  intenção gravada antes de chamar o Asaas, referência externa
  determinística `estudos|userId|plano|intencaoId` consultada antes
  de criar, e webhook idempotente pelo id do evento com trava de
  evento fora de ordem.
- Cliente Asaas deduplicado por cliente principal ligado à conta,
  depois `externalReference` igual ao `userId`, depois email e CPF
  exatos. Múltiplo exato bloqueia e vai para a fila.
- Já tem vitalício, presente ou recorrência ativa: nenhuma cobrança
  nova. Comprar vitalício com recorrência ativa pede cancelar a
  renovação antes.
- Estorno e chargeback cortam o acesso daquela cobrança, salvo
  ciclo mais novo pago. Presente nunca é cortado por evento Asaas.
- CPF só em hash no banco. Payload de webhook e resposta gravada
  passam por saneamento sem CPF, email, telefone, cartão, CEP e IP.
  Cartão nunca é gravado nem logado, só repassado ao Asaas na
  chamada, com `remoteIp` de quem está pagando.

## Contratos

### asaas-checkout, autenticada

Pedido do aplicativo: `plan`, `email`, `cpfCnpj`, `phone`,
`idempotencyKey`, `installmentCount` e, no cartão, `creditCard` e
`creditCardHolderInfo`. Sem cartão é Pix. `billingType` explícito
`PIX` ou `CREDIT_CARD` também é aceito.

Resposta Pix: `paymentId`, `subscriptionId`, `pixQrCode` e
`encodedImage`, `pixCopyPaste` e `payload`, `pixExpiresAt`,
`pixPrazoMinutos` igual a 10, `invoiceUrl`, `valor`, `plano`,
`status` e `premiumAtivo`. Resposta cartão: `status`, `paymentId`,
`subscriptionId` e `premiumAtivo`. `success` só é verdadeiro com a
compra concluída e paga, `ok` e `aguardandoPagamento` indicam a
cobrança criada aguardando. Repetir a mesma `idempotencyKey` com os
mesmos dados devolve o mesmo resultado, Pix vencido devolve
`status` `expirada` e `codigo` `pix_expirado`, sem QR novo.

### processar-pagamento, autenticada

Ação `check-pix-status` com `paymentId`, igual ao polling do
aplicativo. Pagamento de outra conta responde não encontrado. Pix
vencido é conferido e cancelado antes da resposta, que volta com
`status` `EXPIRED` e `pixExpirado` verdadeiro. Pago ativa o Premium
e devolve `status`, `pago`, `premiumAtivo`, `plano` e `expiresAt`.

Ação `expirar-pix-pendentes`, somente service role, para o cron
expirar Pix vencido mesmo com o aplicativo fechado. Devolve
contagens de conferidos, expirados, pagos e falhas.

### cancelar-assinatura, autenticada

Ação `cancelar-renovacao`. `plano` e `email` do corpo são ignorados,
o dono vem do JWT e todas as recorrências da conta são canceladas.
Resposta com `canceled`, `status` `cancel_at_period_end`,
`acessoAte` e `expiresAt` preservados. Falha parcial devolve erro
com a lista, sem fingir sucesso.

### asaas-webhook, pública para o Asaas

Sem JWT do Supabase. Autentica pelo cabeçalho `asaas-access-token`
comparado em tempo constante com `ASAAS_WEBHOOK_TOKEN`, token
separado da chave da API, mínimo de 32 caracteres. Evento é
persistido saneado antes de processar, duplicado devolve sucesso
sem reprocessar, erro devolve 500 para o Asaas tentar de novo.

## Variáveis de ambiente, só no servidor

| Variável | Uso |
| --- | --- |
| `ASAAS_API_KEY` | chave da API, cabeçalho `access_token` |
| `ASAAS_API_URL` | `https://api-sandbox.asaas.com/v3` ou `https://api.asaas.com/v3` |
| `ASAAS_API_BASE_URL` | nome antigo, aceito se `ASAAS_API_URL` faltar |
| `ASAAS_ENV` | opcional, `sandbox` ou `production`, trava divergência |
| `ASAAS_WEBHOOK_TOKEN` | token do webhook, separado da chave |
| `ASAAS_USER_AGENT` | opcional, identificação nas chamadas |
| `ASAAS_ADMIN_EMAILS` | opcional, admins para funções da fonte |
| `SUPABASE_URL` | stack do Estudos |
| `SUPABASE_SERVICE_ROLE_KEY` | escrita nas tabelas `asaas_*` |
| `SUPABASE_ANON_KEY` | validação do JWT do usuário no Auth |

Chave nenhuma vai para o aplicativo, chat, relatório ou Git. Sem
`ASAAS_API_KEY`, checkout responde pagamento indisponível e nenhuma
cobrança nasce.

## VERIFY_JWT e o webhook

Investigação no código e no pacote da fonte: as funções
autenticadas validam o usuário dentro do código, com
`auth.getUser(token)` no Auth, e o webhook valida o
`asaas-access-token`. O problema é anterior às funções: no
self-hosted, o roteador `main/index.ts` com `VERIFY_JWT=true`
global barra o webhook do Asaas, que não tem JWT do Supabase e não
consegue mandar cabeçalho `Authorization`, só o token próprio.

Exceção segura, sem desligar o global:

1. Manter `VERIFY_JWT=true` para tudo.
2. No `main/index.ts`, dispensar JWT somente quando o caminho
   termina em `/asaas-webhook`. O script `instalar-na-vps.sh` da
   fonte já faz exatamente isso, com backup, e para se o padrão do
   `main` não for reconhecido:

   ```ts
   if (VERIFY_JWT && !new URL(req.url).pathname.endsWith("/asaas-webhook")) {
     // verificação de JWT existente, sem mudança
   }
   ```

3. O webhook continua exigindo `asaas-access-token` válido dentro
   da função, então a exceção não abre a função, só troca a
   autenticação do Supabase pela do Asaas naquela rota.
4. `supabase/config.toml` deste pacote declara `verify_jwt = false`
   só no webhook, para CLI e hospedado. No self-hosted ele pode ser
   ignorado pelo roteador, por isso o passo 2 é o que vale na VPS.
5. Alternativa equivalente, se preferir não tocar no `main`: proxy
   reverso só na rota do webhook injetando um JWT anon no
   `Authorization` antes do roteador. A função continua validando o
   token do Asaas, então o JWT injetado não libera nada sozinho.

Nunca desligar `VERIFY_JWT` global por causa do webhook. Mesmo com
ele ligado, as funções autenticadas seguem validando o usuário no
Auth, defesa em profundidade.

## Cron de expiração do Pix

Sem cron, o Pix vencido é cancelado no polling do aplicativo e na
repetição do checkout. Com o aplicativo fechado, a cobrança fica
pendente no Asaas até alguém conferir. Agendar a cada 5 minutos uma
chamada com service role:

```sql
-- Exemplo com pg_cron e pg_net no banco do Estudos.
-- A chave vai no cofre do banco, nunca escrita neste arquivo.
select cron.schedule(
  'asaas-expirar-pix',
  '*/5 * * * *',
  $$ select net.http_post(
       url := 'https://api-estudos.direitoprime.com.br/functions/v1/processar-pagamento',
       headers := jsonb_build_object(
         'Content-Type', 'application/json',
         'Authorization', 'Bearer ' || (select decrypted_secret
           from vault.decrypted_secrets where name = 'service_role_key')),
       body := '{"action":"expirar-pix-pendentes"}'::jsonb) $$);
```

Conferir antes se `pg_cron`, `pg_net` e o cofre existem nesse stack.
Cron do sistema chamando o mesmo endereço serve igual.

## Checklist de instalação, quando o Wesley mandar

1. Conferir o schema real das tabelas `asaas_*`, `assinaturas` e
   `profiles` no banco do Estudos, sem presumir coluna.
2. Backup do banco, do compose e das funções atuais.
3. Aplicar `001_asaas_oficial.sql` e depois
   `002_pix_prazo_e_preco_banco.sql`, somente no banco do Estudos,
   nunca no do Vacatio. Conferir `asaas_planos` com mensal 29,90
   `MONTHLY`, anual 99,90 `YEARLY`, vitalício 149,90 com 12
   parcelas, todos ativos.
4. Gravar no `.env` do stack, permissão 600, sem imprimir:
   `ASAAS_API_KEY` de sandbox, `ASAAS_API_URL` de sandbox,
   `ASAAS_ENV=sandbox` e `ASAAS_WEBHOOK_TOKEN` gerado no servidor.
5. Injetar as variáveis no serviço `functions` do compose e
   validar o compose antes de recriar o contêiner.
6. Copiar as quatro funções e `_shared` para o volume de funções,
   recriar o contêiner e conferir `OPTIONS` 200 em cada uma.
7. Aplicar a exceção do webhook no `main/index.ts` mantendo
   `VERIFY_JWT=true`, reiniciar e conferir o ping do webhook com o
   token voltando 200 e sem token voltando 401.
8. Cadastrar o webhook no Asaas sandbox apontando para
   `/functions/v1/asaas-webhook`, com o mesmo token e os eventos de
   pagamento, assinatura e checkout da lista em `_shared/regras.ts`.
9. Testar em sandbox, sem cobrança real: Pix mensal pagando dentro
   dos 10 minutos, Pix vencendo e sendo cancelado no Asaas, cartão
   mensal aprovado e recusado, vitalício parcelado em 12 vezes,
   cancelamento mantendo acesso até `expires_at`, webhook repetido
   sem duplicar Premium e checkout repetido com a mesma
   `idempotencyKey` sem cobrar duas vezes.
10. Conferir no banco a cada teste: `asaas_assinaturas`,
    `assinaturas`, `asaas_pagamentos`, intenção e fila de
    reconciliação, e o Premium no aparelho.
11. Agendar o cron `expirar-pix-pendentes` a cada 5 minutos.
12. Só depois do sandbox aprovado, trocar chave, URL e
    `ASAAS_ENV` para produção, cadastrar o webhook de produção e
    repetir um teste controlado com o ok do Wesley.

## Testes rodados aqui

- `node --test tests/regras.test.mjs`: 12 de 12.
- `tests/regras.deno.test.ts`: 4 de 4, rodado com shim de
  `Deno.test` no Bun porque não há Deno nesta máquina. Na VPS ou
  com Deno instalado, `deno test tests/regras.deno.test.ts` e
  `deno check` em cada função.
- `tsc` estrito com stubs de Deno e supabase-js: sem erro.
- `bun build` nas 6 fontes TypeScript: sem erro.
- Nenhuma chamada ao Asaas, ao banco ou à VPS foi feita.

## Lacunas e decisões para conferir

1. `asaas-reconciliar` e `asaas-presente-vitalicio` ficaram fora
   deste pacote, como pedido. Sem reconciliação, pagamento antigo
   sem referência nossa e duplicidade histórica não são importados
   nem limpos automaticamente, só caem na fila quando um evento
   novo aparece.
2. O nome do cliente no Asaas cai para a parte do email antes do
   arroba quando o aplicativo não manda nome no Pix. Funciona, mas
   o ideal é o aplicativo mandar `name`.
3. `success` falso com Pix aguardando pagamento é o contrato da
   fonte. Se o aplicativo tratar `success` falso como erro e não
   mostrar o QR, ajustar o aplicativo ou o contrato, decisão do
   Wesley. Os campos `ok`, `aguardandoPagamento` e o QR vão junto.
4. Vitalício grava `expires_at` nulo em `asaas_assinaturas` e no
   espelho `assinaturas`. Se alguma tela do aplicativo exigir data,
   ela precisa tratar vitalício pelo plano e status, como o
   servidor faz.
5. Cartão em análise de risco volta aguardando, sem Premium, e só o
   webhook ou a conferência de status libera depois.
6. A migration 001 derruba e recria políticas das tabelas `asaas_*`
   e mexe em privilégio de coluna de `profiles`. Revisar contra o
   schema real antes de aplicar, principalmente se `profiles` tiver
   outro desenho.
7. Preço alterado em `asaas_planos` vale para checkout novo em até
   60 segundos, pelo cache curto no servidor. Pagamento já criado
   com o preço anterior e referência nossa não confere com o preço
   novo e cai na fila sem liberar, então mudar preço com Pix
   pendente exige conferência manual desses casos.


## Checkout mínimo, regra 504

Cartão pede só os 8 campos que a pessoa precisa digitar: número,
nome no cartão, validade, CVV, CPF do titular, telefone com DDD,
CEP do titular e número do endereço. Nome do titular é o nome no
cartão e e-mail vem da conta logada, sem campo repetido. O Asaas
exige `name`, `email`, `cpfCnpj`, `postalCode`, `addressNumber` e
`phone` em `creditCardHolderInfo`, mais `remoteIp` do aparelho,
então tirar CPF, telefone, CEP ou número arrisca recusa e
antifraude. Nada de inventar `S/N`, complemento ou telefone
duplicado em `mobilePhone`.

Pix pede só CPF. Telefone, CEP e endereço saíram da aba Pix e o
servidor aceita Pix sem telefone, validando telefone só se vier.
