-- Migration 002, prazo do PIX do checkout e preco no banco.
-- Rodar depois da 001, somente no banco do Estudos, nunca no Vacatio.
-- Idempotente.
begin;

-- Prazo de 10 minutos para pagar o PIX do checkout. Quem cancela a
-- cobranca vencida e o servidor, depois de conferir o status no
-- Asaas, porque o PIX dinamico nao expira em minutos.
alter table public.asaas_pagamentos
  add column if not exists pix_expires_at timestamptz;

create index if not exists asaas_pagamentos_pix_prazo_idx
  on public.asaas_pagamentos (pix_expires_at)
  where billing_type = 'PIX' and status = 'PENDING';

create index if not exists asaas_intencoes_pix_aguardando_idx
  on public.asaas_checkout_intencoes (created_at)
  where billing_type = 'PIX' and status = 'aguardando_pagamento';

comment on table public.asaas_planos is
  'Fonte unica de preco, ciclo e parcelas do checkout Asaas. '
  'As Edge Functions leem daqui, nunca do cliente nem de preco fixo no codigo.';
comment on column public.asaas_pagamentos.pix_expires_at is
  'Prazo do servidor para pagar o PIX do checkout, 10 minutos. '
  'Vencido sem pagamento, o servidor cancela cobranca e assinatura nao paga.';

commit;
notify pgrst, 'reload schema';
