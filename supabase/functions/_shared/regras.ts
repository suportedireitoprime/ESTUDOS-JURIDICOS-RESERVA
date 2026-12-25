// Regras puras do backend Asaas dos Estudos Juridicos.
// Sem import, sem rede e sem segredo: testavel fora do Deno.
// Preco de checkout e de liberacao vem sempre da tabela
// asaas_planos no banco (carregarPlano em asaas.ts). PLANOS abaixo
// e somente referencia de seed e de formato do plano, nunca fonte
// de preco em runtime. Cliente nunca informa valor nem dono.

export type PlanoCodigo = "mensal" | "anual" | "vitalicio";

export interface Plano {
  codigo: PlanoCodigo;
  nome: string;
  valor: number;
  ciclo: "MONTHLY" | "YEARLY" | null;
  recorrente: boolean;
  parcelasMax: number;
}

export const PLANOS: Record<PlanoCodigo, Plano> = {
  mensal: {
    codigo: "mensal",
    nome: "Estudos Juridicos Premium mensal",
    valor: 29.9,
    ciclo: "MONTHLY",
    recorrente: true,
    parcelasMax: 1,
  },
  anual: {
    codigo: "anual",
    nome: "Estudos Juridicos Premium anual",
    valor: 99.9,
    ciclo: "YEARLY",
    recorrente: true,
    parcelasMax: 1,
  },
  vitalicio: {
    codigo: "vitalicio",
    nome: "Estudos Juridicos Premium vitalicio",
    valor: 149.9,
    ciclo: null,
    recorrente: false,
    parcelasMax: 12,
  },
};

export const VALOR_PRESENTE_VITALICIO = 89.9;

// Valores antigos aceitos somente na reconciliacao de pagamento ja
// feito, para nao tirar acesso de quem pagou no preco anterior.
// Checkout novo nunca usa estes valores.
export const VALORES_LEGADO: Record<string, number[]> = {
  mensal: [22.9, 19.9],
  anual: [89.9],
  vitalicio: [89.9, 29.99],
};

export function normalizarPlano(bruto: unknown): PlanoCodigo | null {
  const p = String(bruto ?? "").trim().toLowerCase();
  if (p === "mensal" || p === "monthly" || p === "month") return "mensal";
  // anual_pix era o nome antigo do PIX promocional. O preco oficial
  // atual e o do plano anual, definido no servidor.
  if (p === "anual" || p === "anual_pix" || p === "annual" || p === "yearly") {
    return "anual";
  }
  if (
    p === "vitalicio" || p === "vitalício" || p === "lifetime" ||
    p === "presente_vitalicio"
  ) {
    return "vitalicio";
  }
  return null;
}

export function normalizarEmail(bruto: unknown): string {
  return String(bruto ?? "").trim().toLowerCase();
}

export function somenteDigitos(bruto: unknown): string {
  return String(bruto ?? "").replace(/\D/g, "");
}

export function cpfCnpjValido(bruto: unknown): boolean {
  const d = somenteDigitos(bruto);
  if (d.length === 11) {
    if (/^(\d)\1{10}$/.test(d)) return false;
    const digito = (base: string, pesoInicial: number): number => {
      let soma = 0;
      for (let i = 0; i < base.length; i++) {
        soma += Number(base[i]) * (pesoInicial - i);
      }
      const resto = (soma * 10) % 11;
      return resto === 10 ? 0 : resto;
    };
    return digito(d.slice(0, 9), 10) === Number(d[9]) &&
      digito(d.slice(0, 10), 11) === Number(d[10]);
  }
  if (d.length === 14) {
    if (/^(\d)\1{13}$/.test(d)) return false;
    const digito = (base: string): number => {
      let peso = base.length - 7;
      let soma = 0;
      for (let i = 0; i < base.length; i++) {
        soma += Number(base[i]) * peso;
        peso = peso === 2 ? 9 : peso - 1;
      }
      const resto = soma % 11;
      return resto < 2 ? 0 : 11 - resto;
    };
    return digito(d.slice(0, 12)) === Number(d[12]) &&
      digito(d.slice(0, 13)) === Number(d[13]);
  }
  return false;
}

export function externalReferenceCheckout(
  userId: string,
  plano: PlanoCodigo,
  intencaoId: string,
): string {
  return `estudos|${userId}|${plano}|${intencaoId}`;
}

export interface ExternalReferenceLida {
  userId: string;
  plano: PlanoCodigo;
  intencaoId: string;
}

const UUID_RE =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function lerExternalReference(
  bruto: unknown,
): ExternalReferenceLida | null {
  const partes = String(bruto ?? "").split("|");
  if (partes.length !== 4 || partes[0] !== "estudos") return null;
  const plano = normalizarPlano(partes[2]);
  if (!UUID_RE.test(partes[1]) || !plano || !partes[3]) return null;
  return { userId: partes[1], plano, intencaoId: partes[3] };
}

// Premium somente com CONFIRMED ou RECEIVED, regra do Wesley.
// RECEIVED_IN_CASH (recebimento manual em dinheiro) nao libera
// sozinho: vai para a fila de conferencia da equipe.
export const STATUS_PAGAMENTO_PAGO = new Set(["CONFIRMED", "RECEIVED"]);

export function pagamentoPago(status: unknown): boolean {
  return STATUS_PAGAMENTO_PAGO.has(String(status ?? "").toUpperCase());
}

export function valorConfere(
  plano: PlanoCodigo,
  valor: unknown,
  aceitarLegado: boolean,
  valorDoBanco?: number | null,
): boolean {
  const v = Number(valor);
  if (!Number.isFinite(v) || v <= 0) return false;
  // Sem valor do banco nao ha preco provado para checkout novo.
  // Legado so entra na reconciliacao, com aceitarLegado ligado.
  if (
    valorDoBanco != null && Number.isFinite(valorDoBanco) &&
    Math.abs(v - valorDoBanco) < 0.005
  ) return true;
  if (!aceitarLegado) return false;
  return (VALORES_LEGADO[plano] ?? []).some(
    (legado) => Math.abs(v - legado) < 0.005,
  );
}

// Plano inferido na reconciliacao quando nao ha externalReference
// nosso. Ciclo manda na recorrencia. Pagamento avulso so vira
// vitalicio com valor conhecido, nunca por chute.
export function inferirPlano(
  ciclo: unknown,
  valor: unknown,
  temAssinatura: boolean,
  valoresDoBanco?: Partial<Record<PlanoCodigo, number>>,
): PlanoCodigo | null {
  const c = String(ciclo ?? "").toUpperCase();
  if (c === "MONTHLY") return "mensal";
  if (c === "YEARLY") return "anual";
  if (
    !temAssinatura &&
    valorConfere("vitalicio", valor, true, valoresDoBanco?.vitalicio)
  ) {
    return "vitalicio";
  }
  return null;
}

export function somarCiclo(baseIso: string, plano: PlanoCodigo): string | null {
  const base = new Date(baseIso);
  if (Number.isNaN(base.getTime())) return null;
  const fim = new Date(base.getTime());
  if (plano === "mensal") fim.setUTCMonth(fim.getUTCMonth() + 1);
  else if (plano === "anual") fim.setUTCFullYear(fim.getUTCFullYear() + 1);
  else return null;
  return fim.toISOString();
}

// Fim do acesso pago de um pagamento de recorrencia: vencimento do
// ciclo pago mais um ciclo, com folga de 3 dias para compensacao.
// Pagamento antecipado nao encurta o acesso.
export function fimDoCicloPago(
  dueDate: unknown,
  paymentDate: unknown,
  plano: PlanoCodigo,
): string | null {
  const vencimento = String(dueDate ?? "").slice(0, 10);
  const base = /^\d{4}-\d{2}-\d{2}$/.test(vencimento)
    ? `${vencimento}T23:59:59.000Z`
    : String(paymentDate ?? "");
  const fim = somarCiclo(base, plano);
  if (!fim) return null;
  const comFolga = new Date(new Date(fim).getTime() + 3 * 24 * 3600 * 1000);
  return comFolga.toISOString();
}

export function comparacaoTempoConstante(a: string, b: string): boolean {
  const ea = new TextEncoder().encode(a);
  const eb = new TextEncoder().encode(b);
  let diferenca = ea.length ^ eb.length;
  const maior = Math.max(ea.length, eb.length);
  for (let i = 0; i < maior; i++) {
    diferenca |= (ea[i % Math.max(ea.length, 1)] ?? 0) ^
      (eb[i % Math.max(eb.length, 1)] ?? 0);
  }
  return diferenca === 0 && ea.length > 0;
}

const CHAVES_SENSIVEIS = new Set([
  "cpfcnpj",
  "cpf",
  "cnpj",
  "email",
  "phone",
  "mobilephone",
  "creditcard",
  "creditcardholderinfo",
  "holdername",
  "number",
  "ccv",
  "cvv",
  "postalcode",
  "addressnumber",
  "addresscomplement",
  "remoteip",
  "name",
  "address",
  "complement",
  "province",
  "city",
  "state",
  "country",
  "birthdate",
]);

// Payload de webhook e respostas gravadas passam por aqui antes de
// ir para o banco. Identificadores do Asaas ficam, PII sai.
export function sanitizar(valor: unknown): unknown {
  if (Array.isArray(valor)) return valor.map(sanitizar);
  if (valor && typeof valor === "object") {
    const saida: Record<string, unknown> = {};
    for (const [chave, item] of Object.entries(valor as Record<string, unknown>)) {
      if (CHAVES_SENSIVEIS.has(chave.toLowerCase())) continue;
      saida[chave] = sanitizar(item);
    }
    return saida;
  }
  return valor;
}

export interface AssinaturaLocal {
  plano_codigo: string;
  origem: string;
  status: string;
  expires_at: string | null;
  start_time?: string | null;
  asaas_subscription_id?: string | null;
}

export interface AcessoDecidido {
  premium: boolean;
  plano: PlanoCodigo | null;
  origem: string | null;
  expiresAt: string | null;
}

// Decisao central de acesso. Presente e vitalicio pago vencem
// qualquer evento de recorrencia. Recorrencia vale ate expires_at,
// inclusive cancelada no fim do periodo e vencida dentro do prazo
// ja pago. Sem pagamento confirmado nao ha linha ativa, entao
// assinatura criada e nao paga nunca libera Premium.
export function decidirAcesso(
  assinaturas: AssinaturaLocal[],
  temPresenteAtivo: boolean,
  agora: Date = new Date(),
): AcessoDecidido {
  if (temPresenteAtivo) {
    return {
      premium: true,
      plano: "vitalicio",
      origem: "presente",
      expiresAt: null,
    };
  }
  const vitalicio = assinaturas.find(
    (a) => a.plano_codigo === "vitalicio" && a.status === "ativa",
  );
  if (vitalicio) {
    return {
      premium: true,
      plano: "vitalicio",
      origem: vitalicio.origem,
      expiresAt: null,
    };
  }
  const recorrentes = assinaturas
    .filter((a) =>
      (a.plano_codigo === "mensal" || a.plano_codigo === "anual") &&
      ["ativa", "cancel_at_period_end", "vencida"].includes(a.status) &&
      a.expires_at !== null &&
      new Date(a.expires_at).getTime() > agora.getTime()
    )
    .sort((a, b) =>
      new Date(b.expires_at as string).getTime() -
      new Date(a.expires_at as string).getTime()
    );
  const melhor = recorrentes[0];
  if (melhor) {
    return {
      premium: true,
      plano: melhor.plano_codigo as PlanoCodigo,
      origem: melhor.origem,
      expiresAt: melhor.expires_at,
    };
  }
  return { premium: false, plano: null, origem: null, expiresAt: null };
}

export type ClasseEvento =
  | "pagamento_pago"
  | "pagamento_estorno"
  | "pagamento_chargeback"
  | "pagamento_vencido"
  | "pagamento_outro"
  | "assinatura"
  | "checkout"
  | "desconhecido";

export function classificarEvento(evento: string): ClasseEvento {
  const e = evento.toUpperCase();
  if (e === "PAYMENT_CONFIRMED" || e === "PAYMENT_RECEIVED") {
    return "pagamento_pago";
  }
  if (
    e === "PAYMENT_REFUNDED" || e === "PAYMENT_PARTIALLY_REFUNDED" ||
    e === "PAYMENT_REFUND_IN_PROGRESS" ||
    e === "PAYMENT_RECEIVED_IN_CASH_UNDONE"
  ) return "pagamento_estorno";
  if (e.startsWith("PAYMENT_CHARGEBACK") ||
      e === "PAYMENT_AWAITING_CHARGEBACK_REVERSAL") {
    return "pagamento_chargeback";
  }
  if (e === "PAYMENT_OVERDUE") return "pagamento_vencido";
  if (e.startsWith("PAYMENT_")) return "pagamento_outro";
  if (e.startsWith("SUBSCRIPTION_")) return "assinatura";
  if (e.startsWith("CHECKOUT_")) return "checkout";
  return "desconhecido";
}

export const EVENTOS_WEBHOOK = [
  "PAYMENT_CREATED",
  "PAYMENT_AWAITING_RISK_ANALYSIS",
  "PAYMENT_APPROVED_BY_RISK_ANALYSIS",
  "PAYMENT_REPROVED_BY_RISK_ANALYSIS",
  "PAYMENT_CONFIRMED",
  "PAYMENT_RECEIVED",
  "PAYMENT_OVERDUE",
  "PAYMENT_DELETED",
  "PAYMENT_RESTORED",
  "PAYMENT_REFUNDED",
  "PAYMENT_PARTIALLY_REFUNDED",
  "PAYMENT_REFUND_IN_PROGRESS",
  "PAYMENT_REFUND_DENIED",
  "PAYMENT_RECEIVED_IN_CASH_UNDONE",
  "PAYMENT_CHARGEBACK_REQUESTED",
  "PAYMENT_CHARGEBACK_DISPUTE",
  "PAYMENT_AWAITING_CHARGEBACK_REVERSAL",
  "SUBSCRIPTION_CREATED",
  "SUBSCRIPTION_UPDATED",
  "SUBSCRIPTION_INACTIVATED",
  "SUBSCRIPTION_DELETED",
  "CHECKOUT_CREATED",
  "CHECKOUT_PAID",
  "CHECKOUT_CANCELED",
  "CHECKOUT_EXPIRED",
];

// ------------------------------------------------------------------
// Validacoes puras de entrada do checkout
// ------------------------------------------------------------------

export function emailValido(bruto: unknown): boolean {
  const e = normalizarEmail(bruto);
  return e.length <= 254 && /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(e);
}

// Telefone brasileiro com DDD: 10 digitos fixo ou 11 com 9 inicial
// no numero. Aceita mascara e codigo do pais 55.
export function telefoneValido(bruto: unknown): boolean {
  let d = somenteDigitos(bruto);
  if ((d.length === 12 || d.length === 13) && d.startsWith("55")) {
    d = d.slice(2);
  }
  if (d.length !== 10 && d.length !== 11) return false;
  const ddd = Number(d.slice(0, 2));
  if (ddd < 11 || ddd > 99) return false;
  if (d.length === 11 && d[2] !== "9") return false;
  if (/^(\d)\1+$/.test(d)) return false;
  return true;
}

export function cepValido(bruto: unknown): boolean {
  const d = somenteDigitos(bruto);
  return d.length === 8 && !/^(\d)\1{7}$/.test(d);
}

export function luhnValido(bruto: unknown): boolean {
  const d = somenteDigitos(bruto);
  if (d.length < 13 || d.length > 19) return false;
  let soma = 0;
  let dobrar = false;
  for (let i = d.length - 1; i >= 0; i--) {
    let n = Number(d[i]);
    if (dobrar) {
      n *= 2;
      if (n > 9) n -= 9;
    }
    soma += n;
    dobrar = !dobrar;
  }
  return soma % 10 === 0;
}

export interface CartaoEntrada {
  holderName?: unknown;
  number?: unknown;
  expiryMonth?: unknown;
  expiryYear?: unknown;
  ccv?: unknown;
}

// Cartao completo e nao vencido. Nao guarda nem devolve o numero.
export function cartaoValido(
  cartao: CartaoEntrada | null | undefined,
  agora: Date = new Date(),
): boolean {
  if (!cartao) return false;
  if (String(cartao.holderName ?? "").trim().length < 2) return false;
  if (!luhnValido(cartao.number)) return false;
  const mes = Number(somenteDigitos(cartao.expiryMonth));
  let ano = Number(somenteDigitos(cartao.expiryYear));
  if (ano > 0 && ano < 100) ano += 2000;
  if (mes < 1 || mes > 12 || ano < 2000 || ano > 2100) return false;
  // Valido ate o fim do mes de vencimento.
  const fimDoMes = new Date(Date.UTC(ano, mes, 1));
  if (fimDoMes.getTime() <= agora.getTime()) return false;
  const ccv = somenteDigitos(cartao.ccv);
  return ccv.length === 3 || ccv.length === 4;
}

// Prazo de pagamento do PIX do checkout, em minutos. O PIX dinamico
// do Asaas nao tem expiracao em minutos: quem cancela a cobranca
// vencida e o servidor, depois de conferir o status no Asaas.
export const PIX_PRAZO_MINUTOS = 10;

export function pixPrazoAte(desde: Date, minutos = PIX_PRAZO_MINUTOS): string {
  return new Date(desde.getTime() + minutos * 60 * 1000).toISOString();
}

export function pixVencido(
  prazoIso: unknown,
  agora: Date = new Date(),
): boolean {
  const prazo = new Date(String(prazoIso ?? ""));
  return !Number.isNaN(prazo.getTime()) &&
    prazo.getTime() <= agora.getTime();
}

// Descricao de erro do Asaas pode ecoar dado enviado. Sequencias
// longas de digitos, como CPF e numero de cartao, nunca voltam
// para o aplicativo nem para log.
export function limparDescricaoAsaas(bruto: unknown): string {
  return String(bruto ?? "")
    .replace(/[\d][\d .\-]{9,}\d/g, "[removido]")
    .slice(0, 300)
    .trim();
}
