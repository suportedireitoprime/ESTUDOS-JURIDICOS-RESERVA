// Nucleo compartilhado das Edge Functions Asaas dos Estudos.
// Roda no stack Estudos da VPS, conteiner estudos-functions, banco
// estudos-db. Nunca aponta para o Vacatio.
// Segredos vem so do ambiente: ASAAS_API_KEY para a API do Asaas e
// ASAAS_WEBHOOK_TOKEN para validar webhook. Um nunca substitui o
// outro. Nenhum valor de segredo, cartao ou CPF e gravado ou logado.

import { createClient } from "npm:@supabase/supabase-js@2";
import {
  AssinaturaLocal,
  comparacaoTempoConstante,
  decidirAcesso,
  fimDoCicloPago,
  inferirPlano,
  lerExternalReference,
  limparDescricaoAsaas,
  normalizarEmail,
  pagamentoPago,
  pixPrazoAte,
  pixVencido,
  Plano,
  PlanoCodigo,
  sanitizar,
  somenteDigitos,
  valorConfere,
} from "./regras.ts";

// deno-lint-ignore no-explicit-any
export type Json = any;

export const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, idempotency-key, x-idempotency-key",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

export class ErroHttp extends Error {
  status: number;
  codigo: string;
  detalhes?: Json;
  constructor(status: number, codigo: string, mensagem: string, detalhes?: Json) {
    super(mensagem);
    this.status = status;
    this.codigo = codigo;
    this.detalhes = detalhes;
  }
}

export function responder(corpo: Json, status = 200): Response {
  return new Response(JSON.stringify(corpo), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

export function responderErro(erro: unknown): Response {
  if (erro instanceof ErroHttp) {
    return responder(
      {
        success: false,
        error: erro.message,
        codigo: erro.codigo,
        ...(erro.detalhes ?? {}),
      },
      erro.status,
    );
  }
  // Log sem PII: so nome e codigo do erro, nunca a mensagem crua,
  // que pode ecoar dado da linha ou do pedido.
  const codigoErro = (erro as Json)?.code ?? (erro as Error)?.name ??
    "desconhecido";
  console.error("erro interno asaas", String(codigoErro).slice(0, 80));
  return responder(
    { success: false, error: "Erro interno. Tente de novo.", codigo: "erro_interno" },
    500,
  );
}

export async function lerJson(req: Request): Promise<Record<string, Json>> {
  const texto = await req.text();
  if (!texto.trim()) return {};
  try {
    const dados = JSON.parse(texto);
    if (!dados || typeof dados !== "object" || Array.isArray(dados)) {
      throw new Error("formato");
    }
    return dados;
  } catch {
    throw new ErroHttp(400, "json_invalido", "Corpo da requisição inválido.");
  }
}

function env(nome: string): string {
  return (Deno.env.get(nome) ?? "").trim();
}

export function clienteAdmin(): Json {
  const url = env("SUPABASE_URL");
  const chave = env("SUPABASE_SERVICE_ROLE_KEY") || env("SERVICE_ROLE_KEY");
  if (!url || !chave) {
    throw new ErroHttp(500, "configuracao", "Backend sem configuração do Supabase.");
  }
  return createClient(url, chave, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

function clienteAnon(): Json {
  const url = env("SUPABASE_URL");
  const chave = env("SUPABASE_ANON_KEY") || env("ANON_KEY");
  if (!url || !chave) {
    throw new ErroHttp(500, "configuracao", "Backend sem configuração do Supabase.");
  }
  return createClient(url, chave, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

export interface UsuarioAutenticado {
  userId: string | null;
  email: string;
  appMetadata: Record<string, Json>;
  serviceRole: boolean;
}

// Dono e email vem do JWT validado no Auth, nunca do corpo.
// Service role so e aceito com a chave exata do ambiente do stack,
// comparada em tempo constante, para script e reconciliacao.
export async function autenticar(req: Request): Promise<UsuarioAutenticado> {
  const cabecalho = req.headers.get("authorization") ?? "";
  const token = cabecalho.replace(/^Bearer\s+/i, "").trim();
  if (!token) {
    throw new ErroHttp(401, "sem_login", "Faça login para continuar.");
  }
  const chaveServico = env("SUPABASE_SERVICE_ROLE_KEY") || env("SERVICE_ROLE_KEY");
  if (chaveServico && comparacaoTempoConstante(token, chaveServico)) {
    return { userId: null, email: "", appMetadata: {}, serviceRole: true };
  }
  const { data, error } = await clienteAnon().auth.getUser(token);
  if (error || !data?.user) {
    throw new ErroHttp(401, "sessao_invalida", "Sessão inválida. Entre de novo.");
  }
  const usuario = data.user;
  return {
    userId: usuario.id,
    email: normalizarEmail(usuario.email),
    appMetadata: usuario.app_metadata ?? {},
    serviceRole: false,
  };
}

export async function exigirUsuario(
  req: Request,
): Promise<UsuarioAutenticado & { userId: string }> {
  const auth = await autenticar(req);
  if (!auth.userId) {
    throw new ErroHttp(403, "sem_usuario", "Esta ação exige uma conta logada.");
  }
  if (!auth.email) {
    throw new ErroHttp(422, "conta_sem_email", "Conta sem email confirmado.");
  }
  return auth as UsuarioAutenticado & { userId: string };
}

// Admin: service role, app_metadata marcado pelo servidor, lista do
// ambiente ASAAS_ADMIN_EMAILS ou profiles is_admin, admin ou role.
// user_metadata nunca conta, porque a propria pessoa edita.
export async function exigirAdmin(req: Request): Promise<UsuarioAutenticado> {
  const auth = await autenticar(req);
  if (auth.serviceRole) return auth;
  const meta = auth.appMetadata;
  if (
    meta.admin === true || meta.is_admin === true ||
    String(meta.role ?? "").toLowerCase() === "admin"
  ) {
    return auth;
  }
  const lista = env("ASAAS_ADMIN_EMAILS")
    .split(",")
    .map((e) => normalizarEmail(e))
    .filter(Boolean);
  if (auth.email && lista.includes(auth.email)) return auth;
  if (auth.userId) {
    const admin = clienteAdmin();
    const { data } = await admin
      .from("profiles")
      .select("*")
      .eq("id", auth.userId)
      .maybeSingle();
    if (
      data &&
      (data.is_admin === true || data.admin === true ||
        String(data.role ?? "").toLowerCase() === "admin" ||
        String(data.tipo ?? "").toLowerCase() === "admin")
    ) {
      return auth;
    }
  }
  throw new ErroHttp(403, "somente_admin", "Ação restrita à equipe.");
}

// ------------------------------------------------------------------
// Cliente da API do Asaas
// ------------------------------------------------------------------

const TIMEOUT_MS = 60_000;

// Sandbox ou producao somente pelo ambiente. ASAAS_API_URL e o nome
// oficial, ASAAS_API_BASE_URL e aceito por compatibilidade com o
// pacote anterior. Sem env, o padrao e SANDBOX, nunca producao,
// para nenhum teste cobrar de verdade por acidente. Host fora do
// Asaas e recusado, para a chave nunca ir para outro servidor.
export function baseUrlAsaas(): string {
  const bruta = (env("ASAAS_API_URL") || env("ASAAS_API_BASE_URL") ||
    "https://api-sandbox.asaas.com/v3").replace(/\/$/, "");
  let url: URL;
  try {
    url = new URL(bruta);
  } catch {
    throw new ErroHttp(500, "configuracao", "Endereco do Asaas invalido no servidor.");
  }
  const sandbox = url.hostname === "api-sandbox.asaas.com";
  const producao = url.hostname === "api.asaas.com";
  if (url.protocol !== "https:" || (!sandbox && !producao)) {
    throw new ErroHttp(500, "configuracao", "Endereco do Asaas invalido no servidor.");
  }
  const ambiente = env("ASAAS_ENV").toLowerCase();
  if (
    (ambiente === "production" || ambiente === "producao") && sandbox ||
    (ambiente === "sandbox" || ambiente === "teste") && producao
  ) {
    throw new ErroHttp(
      500,
      "configuracao",
      "Ambiente do Asaas divergente no servidor. Pagamento nao iniciado.",
    );
  }
  return bruta;
}

export function ambienteAsaas(): "sandbox" | "producao" {
  return baseUrlAsaas().includes("api-sandbox") ? "sandbox" : "producao";
}

export async function asaas(
  metodo: string,
  caminho: string,
  corpo?: Json,
): Promise<Json> {
  const chave = env("ASAAS_API_KEY");
  if (!chave) {
    throw new ErroHttp(
      503,
      "asaas_sem_chave",
      "Pagamento indisponível no momento. Fale com o suporte.",
    );
  }
  const controle = new AbortController();
  const relogio = setTimeout(() => controle.abort(), TIMEOUT_MS);
  let resposta: Response;
  try {
    resposta = await fetch(`${baseUrlAsaas()}${caminho}`, {
      method: metodo,
      headers: {
        "Content-Type": "application/json",
        "access_token": chave,
        "User-Agent":
          env("ASAAS_USER_AGENT") ||
          "EstudosJuridicos/1.0 (+https://direitoprime.com.br)",
      },
      body: corpo === undefined ? undefined : JSON.stringify(corpo),
      signal: controle.signal,
    });
  } catch (erro) {
    const abortado = String(erro).includes("AbortError") ||
      (erro as Error)?.name === "AbortError";
    throw new ErroHttp(
      504,
      abortado ? "asaas_timeout" : "asaas_rede",
      "O Asaas demorou para responder. Tente de novo com a mesma chave de idempotencia.",
    );
  } finally {
    clearTimeout(relogio);
  }
  const texto = await resposta.text();
  let dados: Json = null;
  try {
    dados = texto ? JSON.parse(texto) : null;
  } catch {
    dados = null;
  }
  if (!resposta.ok) {
    const descricao = Array.isArray(dados?.errors)
      ? limparDescricaoAsaas(
        dados.errors.map((e: Json) => e?.description).filter(Boolean).join(" "),
      )
      : "";
    if (resposta.status === 429) {
      throw new ErroHttp(
        429,
        "asaas_limite",
        "Muitas tentativas no Asaas. Aguarde e tente de novo.",
      );
    }
    if (resposta.status === 404) {
      throw new ErroHttp(404, "asaas_nao_encontrado", descricao || "Registro não encontrado no Asaas.");
    }
    if (resposta.status >= 500) {
      throw new ErroHttp(502, "asaas_indisponivel", "O Asaas está indisponível. Tente de novo.");
    }
    throw new ErroHttp(
      422,
      "asaas_recusou",
      descricao || "O Asaas recusou a operação.",
    );
  }
  return dados;
}

export async function asaasListarTudo(
  caminhoBase: string,
  limitePaginas = 200,
): Promise<{ itens: Json[]; truncado: boolean }> {
  const itens: Json[] = [];
  let offset = 0;
  for (let pagina = 0; pagina < limitePaginas; pagina++) {
    const separador = caminhoBase.includes("?") ? "&" : "?";
    const dados = await asaas(
      "GET",
      `${caminhoBase}${separador}limit=100&offset=${offset}`,
    );
    const lote: Json[] = Array.isArray(dados?.data) ? dados.data : [];
    itens.push(...lote);
    if (!dados?.hasMore || lote.length === 0) {
      return { itens, truncado: false };
    }
    offset += lote.length;
  }
  return { itens, truncado: true };
}

export async function sha256Hex(texto: string): Promise<string> {
  const resumo = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(texto),
  );
  return Array.from(new Uint8Array(resumo))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

export function hojeIso(): string {
  return new Date().toISOString().slice(0, 10);
}

export function ipDoCliente(req: Request): string | undefined {
  const bruto = req.headers.get("cf-connecting-ip") ??
    req.headers.get("x-forwarded-for") ??
    req.headers.get("x-real-ip") ?? "";
  const ip = bruto.split(",")[0].trim();
  return /^[0-9a-fA-F:.]+$/.test(ip) ? ip : undefined;
}

// ------------------------------------------------------------------
// Banco local
// ------------------------------------------------------------------

let cacheSchema: Record<string, string[]> | null = null;

export async function schemaInfo(
  admin: Json,
): Promise<Record<string, string[]>> {
  if (cacheSchema) return cacheSchema;
  const { data, error } = await admin.rpc("asaas_schema_info");
  cacheSchema = !error && data && typeof data === "object"
    ? data as Record<string, string[]>
    : {};
  return cacheSchema;
}

function filtrarColunas(
  linha: Record<string, Json>,
  colunas: string[] | undefined,
): Record<string, Json> {
  if (!colunas || colunas.length === 0) return linha;
  const permitidas = new Set(colunas);
  const saida: Record<string, Json> = {};
  for (const [chave, valor] of Object.entries(linha)) {
    if (permitidas.has(chave)) saida[chave] = valor;
  }
  return saida;
}

// Preco sempre do banco. asaas_planos e a fonte unica de valor,
// ciclo e parcelas do checkout e da conferencia de pagamento pago.
// Plano ausente, inativo ou divergente do formato esperado bloqueia
// a venda, sem cair para preco fixo no codigo.
const cachePlanos = new Map<string, { plano: Plano; ate: number }>();

export async function carregarPlano(
  admin: Json,
  codigo: PlanoCodigo,
): Promise<Plano> {
  const guardado = cachePlanos.get(codigo);
  if (guardado && guardado.ate > Date.now()) return guardado.plano;
  const { data, error } = await admin
    .from("asaas_planos")
    .select("*")
    .eq("codigo", codigo)
    .maybeSingle();
  const valor = Number(data?.valor);
  const ciclo = data?.ciclo ? String(data.ciclo).toUpperCase() : null;
  const cicloEsperado = codigo === "mensal"
    ? "MONTHLY"
    : codigo === "anual"
    ? "YEARLY"
    : null;
  if (
    error || !data || data.ativo !== true || !Number.isFinite(valor) ||
    valor <= 0 || ciclo !== cicloEsperado
  ) {
    throw new ErroHttp(
      503,
      "plano_indisponivel",
      "Plano indisponível no momento. Fale com o suporte.",
    );
  }
  const plano: Plano = {
    codigo,
    nome: String(data.nome ?? `Estudos Jurídicos Premium ${codigo}`),
    valor: Math.round(valor * 100) / 100,
    ciclo: ciclo as Plano["ciclo"],
    recorrente: codigo !== "vitalicio",
    parcelasMax: Math.min(
      12,
      Math.max(1, Number(data.parcelas_max ?? 1) || 1),
    ),
  };
  cachePlanos.set(codigo, { plano, ate: Date.now() + 60_000 });
  return plano;
}

export async function valoresPlanosDoBanco(
  admin: Json,
): Promise<Partial<Record<PlanoCodigo, number>>> {
  const saida: Partial<Record<PlanoCodigo, number>> = {};
  for (const codigo of ["mensal", "anual", "vitalicio"] as PlanoCodigo[]) {
    try {
      saida[codigo] = (await carregarPlano(admin, codigo)).valor;
    } catch {
      // Sem preco provado no banco, pagamento novo nao libera.
      // O caso cai na fila em upsertPagamentoAsaas.
    }
  }
  return saida;
}

export async function registrarFila(
  admin: Json,
  item: {
    tipo: string;
    chave: string;
    motivo: string;
    userId?: string | null;
    customerId?: string | null;
    subscriptionId?: string | null;
    paymentId?: string | null;
    externalReference?: string | null;
    detalhes?: Json;
    prioridade?: number;
  },
): Promise<boolean> {
  const { error } = await admin.from("asaas_reconciliacao_fila").insert({
    tipo: item.tipo,
    chave_dedupe: item.chave.slice(0, 300),
    motivo: item.motivo,
    user_id: item.userId ?? null,
    asaas_customer_id: item.customerId ?? null,
    asaas_subscription_id: item.subscriptionId ?? null,
    asaas_payment_id: item.paymentId ?? null,
    external_reference: item.externalReference ?? null,
    detalhes: sanitizar(item.detalhes ?? {}),
    prioridade: item.prioridade ?? 5,
  });
  // Duplicata pendente e o comportamento esperado da fila.
  return !error;
}

// Espelho na tabela assinaturas que o aplicativo le.
export async function sincronizarCompat(
  admin: Json,
  assinatura: Json,
): Promise<void> {
  if (!assinatura?.user_id) return;
  const schema = await schemaInfo(admin);
  const statusApp =
    assinatura.status === "ativa"
      ? "active"
      : assinatura.status === "cancel_at_period_end"
      ? "cancel_at_period_end"
      : assinatura.status === "vencida"
      ? "overdue"
      : assinatura.status === "pendente"
      ? "pending"
      : "canceled";
  const linha = filtrarColunas(
    {
      user_id: assinatura.user_id,
      plano: assinatura.plano_codigo,
      status: statusApp,
      expires_at: assinatura.plano_codigo === "vitalicio"
        ? null
        : assinatura.expires_at,
      start_time: assinatura.start_time ?? assinatura.created_at ?? null,
      asaas_subscription_id: assinatura.asaas_subscription_id ?? null,
      asaas_customer_id: assinatura.asaas_customer_id ?? null,
      external_reference: assinatura.external_reference ?? null,
      origem: assinatura.origem,
      cancel_at_period_end: assinatura.cancel_at_period_end === true,
      updated_at: new Date().toISOString(),
    },
    schema.assinaturas,
  );
  let existente: Json = null;
  if (assinatura.asaas_subscription_id) {
    const { data } = await admin
      .from("assinaturas")
      .select("*")
      .eq("asaas_subscription_id", assinatura.asaas_subscription_id)
      .maybeSingle();
    existente = data;
  }
  if (!existente && assinatura.external_reference) {
    const { data } = await admin
      .from("assinaturas")
      .select("*")
      .eq("external_reference", assinatura.external_reference)
      .maybeSingle();
    existente = data;
  }
  if (existente) {
    const colunaChave = existente.id
      ? "id"
      : assinatura.asaas_subscription_id
      ? "asaas_subscription_id"
      : "external_reference";
    const valorChave = existente.id ??
      assinatura.asaas_subscription_id ?? assinatura.external_reference;
    await admin
      .from("assinaturas")
      .update(linha)
      .eq(colunaChave, valorChave);
  } else {
    const { error } = await admin.from("assinaturas").insert(linha);
    if (error) {
      await registrarFila(admin, {
        tipo: "compat_assinaturas_falhou",
        chave: `compat|${assinatura.id}`,
        motivo: "Nao foi possivel espelhar a assinatura na tabela do aplicativo.",
        userId: assinatura.user_id,
        subscriptionId: assinatura.asaas_subscription_id,
        detalhes: { erro: String(error.message ?? error).slice(0, 200) },
        prioridade: 2,
      });
    }
  }
}

// Recalcula Premium da pessoa a partir das fontes oficiais e grava
// em profiles, se as colunas existirem. Acesso manual antigo marcado
// so no perfil, sem linha nossa, nunca e apagado aqui: vai para a
// fila para conferencia, porque pode ser vitalicio importado.
export async function sincronizarAcesso(
  admin: Json,
  userId: string,
): Promise<{ premium: boolean; plano: string | null; expiresAt: string | null }> {
  const [{ data: assinaturas }, { data: presentes }] = await Promise.all([
    admin.from("asaas_assinaturas").select("*").eq("user_id", userId),
    admin
      .from("asaas_presentes")
      .select("id")
      .eq("user_id", userId)
      .is("revogado_em", null),
  ]);
  const lista: AssinaturaLocal[] = assinaturas ?? [];
  const acesso = decidirAcesso(lista, (presentes ?? []).length > 0);
  for (const assinatura of assinaturas ?? []) {
    await sincronizarCompat(admin, assinatura);
  }
  const schema = await schemaInfo(admin);
  const colunasProfiles = schema.profiles ?? [];
  if (colunasProfiles.length > 0) {
    const chave = colunasProfiles.includes("id")
      ? "id"
      : colunasProfiles.includes("user_id")
      ? "user_id"
      : null;
    if (chave) {
      const { data: perfil } = await admin
        .from("profiles")
        .select("*")
        .eq(chave, userId)
        .maybeSingle();
      const planoPerfil = String(perfil?.plano ?? "").toLowerCase();
      const legadoSemLinhaNossa = !acesso.premium && perfil &&
        (perfil.is_premium === true || planoPerfil.includes("vital")) &&
        lista.length === 0 && (presentes ?? []).length === 0;
      const legadoVitalicio = !acesso.premium && perfil &&
        planoPerfil.includes("vital") &&
        !lista.some((a) => a.plano_codigo === "vitalicio");
      if (legadoSemLinhaNossa || legadoVitalicio) {
        await registrarFila(admin, {
          tipo: "premium_legado_perfil",
          chave: `legado-perfil|${userId}`,
          motivo:
            "Premium marcado so no perfil, sem linha Asaas. Mantido e aguardando conferencia.",
          userId,
          detalhes: { planoPerfil: planoPerfil.slice(0, 40) },
          prioridade: 4,
        });
        return { premium: true, plano: planoPerfil || "vitalicio", expiresAt: null };
      }
      const linha = filtrarColunas(
        {
          [chave]: userId,
          is_premium: acesso.premium,
          plano: acesso.premium ? acesso.plano : null,
        },
        colunasProfiles,
      );
      if (perfil) {
        const atualizacao = { ...linha };
        delete atualizacao[chave];
        if (Object.keys(atualizacao).length > 0) {
          await admin.from("profiles").update(atualizacao).eq(chave, userId);
        }
      } else if (Object.keys(linha).length > 1) {
        await admin.from("profiles").insert(linha);
      }
    }
  }
  return {
    premium: acesso.premium,
    plano: acesso.plano,
    expiresAt: acesso.expiresAt,
  };
}

// Dono de um recurso do Asaas, na ordem: externalReference nosso,
// cliente ja ligado, email exato unico em profiles.
export async function resolverDono(
  admin: Json,
  opcoes: {
    externalReference?: string | null;
    customerId?: string | null;
    email?: string | null;
  },
): Promise<string | null> {
  const lida = lerExternalReference(opcoes.externalReference);
  if (lida) return lida.userId;
  if (opcoes.customerId) {
    const { data } = await admin
      .from("asaas_clientes")
      .select("user_id")
      .eq("asaas_customer_id", opcoes.customerId)
      .maybeSingle();
    if (data?.user_id) return data.user_id;
    const { data: assinatura } = await admin
      .from("asaas_assinaturas")
      .select("user_id")
      .eq("asaas_customer_id", opcoes.customerId)
      .not("user_id", "is", null)
      .limit(1)
      .maybeSingle();
    if (assinatura?.user_id) return assinatura.user_id;
  }
  const email = normalizarEmail(opcoes.email);
  if (email) {
    const schema = await schemaInfo(admin);
    const colunas = schema.profiles ?? [];
    if (colunas.includes("email") && colunas.includes("id")) {
      const { data } = await admin
        .from("profiles")
        .select("id")
        .ilike("email", email)
        .limit(2);
      if (data && data.length === 1) return data[0].id;
    }
  }
  return null;
}

export async function ligarCliente(
  admin: Json,
  userId: string,
  customer: Json,
  origem: string,
): Promise<void> {
  const cpf = somenteDigitos(customer?.cpfCnpj);
  const linha = {
    user_id: userId,
    asaas_customer_id: customer.id,
    email_normalizado: normalizarEmail(customer?.email) || null,
    cpf_cnpj_hash: cpf ? await sha256Hex(cpf) : null,
    external_reference: customer?.externalReference ?? null,
    origem,
    updated_at: new Date().toISOString(),
  };
  const { data: existente } = await admin
    .from("asaas_clientes")
    .select("id, user_id, principal")
    .eq("asaas_customer_id", customer.id)
    .maybeSingle();
  if (existente) {
    if (existente.user_id !== userId) {
      await registrarFila(admin, {
        tipo: "cliente_outro_dono",
        chave: `cliente-dono|${customer.id}`,
        motivo: "Cliente Asaas ja ligado a outra conta.",
        userId,
        customerId: customer.id,
        prioridade: 1,
      });
      return;
    }
    await admin.from("asaas_clientes").update(linha).eq("id", existente.id);
    return;
  }
  const { data: principal } = await admin
    .from("asaas_clientes")
    .select("id")
    .eq("user_id", userId)
    .eq("principal", true)
    .maybeSingle();
  await admin.from("asaas_clientes").insert({
    ...linha,
    principal: !principal,
  });
}

// Dono legado sem mapeamento local: busca o cliente no Asaas e
// resolve pela referencia da conta ou por email exato unico em
// profiles. Sem prova, devolve nulo e o caso vai para a fila.
export async function resolverDonoComCliente(
  admin: Json,
  customerId: string | null | undefined,
): Promise<string | null> {
  if (!customerId) return null;
  let customer: Json;
  try {
    customer = await asaas("GET", `/customers/${customerId}`);
  } catch (erro) {
    if (erro instanceof ErroHttp && erro.status === 404) return null;
    throw erro;
  }
  if (!customer || customer.deleted === true) return null;
  const referencia = String(customer.externalReference ?? "");
  const userId = /^[0-9a-f-]{36}$/i.test(referencia)
    ? referencia
    : await resolverDono(admin, { email: customer.email });
  if (userId) await ligarCliente(admin, userId, customer, "reconciliacao");
  return userId;
}

// Assinatura de outra marca na mesma conta Asaas nao entra no
// Estudos. Sem marca clara, valor conhecido de plano conta como
// legado e a reconciliacao mostra na fila quando houver duvida.
export function ehAssinaturaEstudos(sub: Json): boolean {
  if (lerExternalReference(sub?.externalReference)) return true;
  const descricao = String(sub?.description ?? "").toLowerCase();
  if (
    descricao.includes("estudos") || descricao.includes("direito prime") ||
    descricao.includes("direito premium")
  ) return true;
  if (descricao.includes("vacatio")) return false;
  const valor = Number(sub?.value);
  const ciclo = String(sub?.cycle ?? "").toUpperCase();
  return (ciclo === "MONTHLY" || ciclo === "YEARLY") &&
    [29.9, 99.9, 22.9, 89.9, 19.9].some((v) => Math.abs(v - valor) < 0.005);
}

export async function upsertAssinaturaAsaas(
  admin: Json,
  sub: Json,
  opcoes: { userIdHint?: string | null; eventoEm?: string | null } = {},
): Promise<Json> {
  const { data: existente } = await admin
    .from("asaas_assinaturas")
    .select("*")
    .eq("asaas_subscription_id", sub.id)
    .maybeSingle();
  const lida = lerExternalReference(sub.externalReference);
  const userId = opcoes.userIdHint ?? lida?.userId ?? existente?.user_id ??
    await resolverDono(admin, {
      externalReference: sub.externalReference,
      customerId: sub.customer,
    }) ??
    await resolverDonoComCliente(admin, sub.customer);
  const plano = lida?.plano ??
    inferirPlano(sub.cycle, sub.value, true) ??
    existente?.plano_codigo ?? "mensal";
  const asaasStatus = String(sub.status ?? "").toUpperCase();
  const removida = sub.deleted === true || asaasStatus === "INACTIVE" ||
    asaasStatus === "EXPIRED";
  let status = existente?.status ?? "pendente";
  let cancelAtPeriodEnd = existente?.cancel_at_period_end === true;
  let canceladoEm = existente?.cancelado_em ?? null;
  if (removida) {
    const expires = existente?.expires_at;
    if (expires && new Date(expires).getTime() > Date.now() &&
        ["ativa", "cancel_at_period_end", "vencida"].includes(status)) {
      status = "cancel_at_period_end";
      cancelAtPeriodEnd = true;
    } else if (status !== "estornada" && status !== "chargeback") {
      status = "cancelada";
    }
    canceladoEm = canceladoEm ?? new Date().toISOString();
  } else if (asaasStatus === "ACTIVE") {
    if (["cancelada", "inativa", "expirada"].includes(status)) {
      // Reativacao so com pagamento confirmado depois. Criacao ou
      // atualizacao fora de ordem nao ressuscita acesso cancelado.
      status = "pendente";
      cancelAtPeriodEnd = false;
    }
  }
  const linha = {
    user_id: userId ?? null,
    plano_codigo: plano,
    origem: existente?.origem ?? "asaas",
    asaas_subscription_id: sub.id,
    asaas_customer_id: sub.customer ?? existente?.asaas_customer_id ?? null,
    external_reference: sub.externalReference ??
      existente?.external_reference ?? null,
    status,
    asaas_status: asaasStatus || null,
    billing_type: sub.billingType ?? existente?.billing_type ?? null,
    cycle: sub.cycle ?? existente?.cycle ?? null,
    valor: sub.value ?? existente?.valor ?? null,
    next_due_date: sub.nextDueDate ?? existente?.next_due_date ?? null,
    start_time: existente?.start_time ?? sub.dateCreated ?? null,
    expires_at: existente?.expires_at ?? null,
    cancel_at_period_end: cancelAtPeriodEnd,
    cancelado_em: canceladoEm,
    ultimo_pagamento_id: existente?.ultimo_pagamento_id ?? null,
    ultimo_evento_em: opcoes.eventoEm ?? existente?.ultimo_evento_em ?? null,
    dados: sanitizar(sub),
    updated_at: new Date().toISOString(),
  };
  let salva: Json;
  if (existente) {
    const { data } = await admin
      .from("asaas_assinaturas")
      .update(linha)
      .eq("id", existente.id)
      .select("*")
      .single();
    salva = data ?? { ...existente, ...linha };
  } else {
    const { data, error } = await admin
      .from("asaas_assinaturas")
      .insert(linha)
      .select("*")
      .single();
    if (error) throw error;
    salva = data;
  }
  if (userId && sub.customer) {
    await ligarCliente(admin, userId, { id: sub.customer }, "assinatura");
  }
  if (userId) await sincronizarCompat(admin, salva);
  return salva;
}

function valorTotalPagamento(pay: Json): number {
  const total = Number(pay?.totalValue);
  if (Number.isFinite(total) && total > 0) return total;
  const valor = Number(pay?.value);
  const parcelas = Number(pay?.installmentCount);
  if (Number.isFinite(valor) && Number.isFinite(parcelas) && parcelas > 1) {
    return Math.round(valor * parcelas * 100) / 100;
  }
  return valor;
}

export async function upsertPagamentoAsaas(
  admin: Json,
  pay: Json,
  opcoes: {
    userIdHint?: string | null;
    eventoEm?: string | null;
    buscarAssinatura?: boolean;
  } = {},
): Promise<{ pagamento: Json; assinatura: Json | null; userId: string | null }> {
  const { data: existente } = await admin
    .from("asaas_pagamentos")
    .select("*")
    .eq("asaas_payment_id", pay.id)
    .maybeSingle();
  const lida = lerExternalReference(pay.externalReference);
  let assinatura: Json = null;
  if (pay.subscription) {
    const { data } = await admin
      .from("asaas_assinaturas")
      .select("*")
      .eq("asaas_subscription_id", pay.subscription)
      .maybeSingle();
    assinatura = data;
    if (!assinatura && opcoes.buscarAssinatura !== false) {
      try {
        const sub = await asaas("GET", `/subscriptions/${pay.subscription}`);
        if (ehAssinaturaEstudos(sub)) {
          assinatura = await upsertAssinaturaAsaas(admin, sub, {
            userIdHint: opcoes.userIdHint ?? lida?.userId ?? null,
          });
        }
      } catch (erro) {
        if (!(erro instanceof ErroHttp && erro.status === 404)) throw erro;
      }
    }
  }
  const userId = opcoes.userIdHint ?? lida?.userId ??
    assinatura?.user_id ?? existente?.user_id ??
    await resolverDono(admin, {
      externalReference: pay.externalReference,
      customerId: pay.customer,
    }) ??
    await resolverDonoComCliente(admin, pay.customer);
  const valoresBanco = await valoresPlanosDoBanco(admin);
  const plano: PlanoCodigo | null = lida?.plano ??
    (assinatura?.plano_codigo as PlanoCodigo | undefined) ??
    existente?.plano_codigo ??
    inferirPlano(
      null,
      valorTotalPagamento(pay),
      Boolean(pay.subscription),
      valoresBanco,
    );
  const linha = {
    user_id: userId ?? null,
    asaas_payment_id: pay.id,
    asaas_subscription_id: pay.subscription ?? null,
    asaas_customer_id: pay.customer ?? null,
    plano_codigo: plano,
    external_reference: pay.externalReference ?? null,
    status: String(pay.status ?? existente?.status ?? "PENDING").toUpperCase(),
    billing_type: pay.billingType ?? null,
    valor: pay.value ?? null,
    valor_liquido: pay.netValue ?? null,
    due_date: pay.dueDate ?? null,
    payment_date: pay.paymentDate ?? null,
    confirmed_date: pay.confirmedDate ?? null,
    installment_count: pay.installmentCount ?? null,
    installment_number: pay.installmentNumber ?? null,
    invoice_url: pay.invoiceUrl ?? null,
    deleted: pay.deleted === true,
    ultimo_evento_em: opcoes.eventoEm ?? existente?.ultimo_evento_em ?? null,
    dados: sanitizar(pay),
    updated_at: new Date().toISOString(),
  };
  let pagamento: Json;
  if (existente) {
    const { data } = await admin
      .from("asaas_pagamentos")
      .update(linha)
      .eq("id", existente.id)
      .select("*")
      .single();
    pagamento = data ?? { ...existente, ...linha };
  } else {
    const { data, error } = await admin
      .from("asaas_pagamentos")
      .insert(linha)
      .select("*")
      .single();
    if (error) throw error;
    pagamento = data;
  }

  const status = linha.status;
  const aceitarLegado = !lida;
  // Parcelado nao volta installmentCount nem totalValue em cada
  // parcela, so o grupo em pay.installment. Somar as parcelas do
  // grupo para conferir o total do plano, senao vitalicio em 12x
  // parece pagamento de 12,49 e nunca libera o Premium.
  let valorTotal = valorTotalPagamento(pay);
  if (pay.installment && plano === "vitalicio") {
    try {
      const { itens } = await asaasListarTudo(
        `/installments/${pay.installment}/payments`,
        30,
      );
      if (itens.length > 1) {
        valorTotal = Math.round(
          itens.reduce((soma, item) => soma + Number(item.value ?? 0), 0) *
            100,
        ) / 100;
        linha.installment_count = itens.length;
        await admin
          .from("asaas_pagamentos")
          .update({ installment_count: itens.length })
          .eq("id", pagamento.id);
      }
    } catch {
      // Sem a soma do grupo, valor nao confere e cai na fila.
    }
  }
  const valorOk = plano
    ? valorConfere(plano, valorTotal, aceitarLegado, valoresBanco[plano])
    : false;

  if (pagamentoPago(status) && userId && plano && valorOk && !linha.deleted) {
    if (plano === "vitalicio" && !pay.subscription) {
      const referencia = pay.externalReference ??
        `estudos|${userId}|vitalicio|${pay.id}`;
      const { data: atual } = await admin
        .from("asaas_assinaturas")
        .select("*")
        .eq("external_reference", referencia)
        .maybeSingle();
      const dadosVitalicio = {
        user_id: userId,
        plano_codigo: "vitalicio",
        origem: "vitalicio_pagamento",
        asaas_subscription_id: null,
        asaas_customer_id: pay.customer ?? null,
        external_reference: referencia,
        status: "ativa",
        asaas_status: null,
        billing_type: pay.billingType ?? null,
        cycle: null,
        valor: valorTotal,
        start_time: atual?.start_time ?? pay.confirmedDate ??
          pay.paymentDate ?? new Date().toISOString(),
        expires_at: null,
        cancel_at_period_end: false,
        ultimo_pagamento_id: pay.id,
        ultimo_evento_em: opcoes.eventoEm ?? null,
        dados: sanitizar({ paymentId: pay.id }),
        updated_at: new Date().toISOString(),
      };
      if (atual) {
        const { data } = await admin
          .from("asaas_assinaturas")
          .update(dadosVitalicio)
          .eq("id", atual.id)
          .select("*")
          .single();
        assinatura = data ?? atual;
      } else {
        const { data } = await admin
          .from("asaas_assinaturas")
          .insert(dadosVitalicio)
          .select("*")
          .single();
        assinatura = data;
      }
    } else if (assinatura) {
      const fim = fimDoCicloPago(pay.dueDate, pay.paymentDate ?? pay.confirmedDate, plano);
      const expiresAtual = assinatura.expires_at
        ? new Date(assinatura.expires_at).getTime()
        : 0;
      const expiresNovo = fim && new Date(fim).getTime() > expiresAtual
        ? fim
        : assinatura.expires_at;
      const manterFimPeriodo = assinatura.cancel_at_period_end === true ||
        ["INACTIVE", "EXPIRED"].includes(
          String(assinatura.asaas_status ?? "").toUpperCase(),
        );
      const { data } = await admin
        .from("asaas_assinaturas")
        .update({
          user_id: userId,
          plano_codigo: plano,
          status: manterFimPeriodo ? "cancel_at_period_end" : "ativa",
          expires_at: expiresNovo,
          start_time: assinatura.start_time ?? pay.confirmedDate ??
            pay.paymentDate ?? new Date().toISOString(),
          ultimo_pagamento_id: pay.id,
          ultimo_evento_em: opcoes.eventoEm ??
            assinatura.ultimo_evento_em ?? null,
          updated_at: new Date().toISOString(),
        })
        .eq("id", assinatura.id)
        .select("*")
        .single();
      assinatura = data ?? assinatura;
    }
    if (pay.externalReference) {
      await admin
        .from("asaas_checkout_intencoes")
        .update({
          status: "concluida",
          asaas_payment_id: pay.id,
          asaas_subscription_id: pay.subscription ?? null,
          updated_at: new Date().toISOString(),
        })
        .eq("external_reference", pay.externalReference);
    }
  } else if (pagamentoPago(status) && (!userId || !plano || !valorOk)) {
    await registrarFila(admin, {
      tipo: "pagamento_pago_sem_prova",
      chave: `pago-sem-prova|${pay.id}`,
      motivo:
        "Pagamento confirmado sem dono, plano ou valor provado. Premium nao liberado.",
      userId,
      customerId: pay.customer,
      subscriptionId: pay.subscription,
      paymentId: pay.id,
      externalReference: pay.externalReference,
      detalhes: { plano, valor: valorTotal, status },
      prioridade: 1,
    });
  }

  if (
    ["REFUNDED", "CHARGEBACK_REQUESTED", "CHARGEBACK_DISPUTE"].includes(status)
  ) {
    const alvo = assinatura ??
      (await admin
        .from("asaas_assinaturas")
        .select("*")
        .eq("ultimo_pagamento_id", pay.id)
        .maybeSingle()).data;
    if (alvo && alvo.origem !== "presente") {
      const { data: outrosPagos } = await admin
        .from("asaas_pagamentos")
        .select("asaas_payment_id, due_date, status")
        .eq("asaas_subscription_id", pay.subscription ?? "")
        .in("status", ["CONFIRMED", "RECEIVED"])
        .neq("asaas_payment_id", pay.id);
      const temCicloMaisNovo = (outrosPagos ?? []).some((p: Json) =>
        String(p.due_date ?? "") > String(pay.due_date ?? pay.dueDate ?? "")
      );
      if (!temCicloMaisNovo) {
        const { data } = await admin
          .from("asaas_assinaturas")
          .update({
            status: status === "REFUNDED" ? "estornada" : "chargeback",
            ultimo_evento_em: opcoes.eventoEm ?? alvo.ultimo_evento_em,
            updated_at: new Date().toISOString(),
          })
          .eq("id", alvo.id)
          .select("*")
          .single();
        assinatura = data ?? alvo;
      }
      await registrarFila(admin, {
        tipo: status === "REFUNDED" ? "estorno" : "chargeback",
        chave: `${status.toLowerCase()}|${pay.id}`,
        motivo: status === "REFUNDED"
          ? "Pagamento estornado. Acesso da recorrencia ou do vitalicio pago cortado, presente preservado."
          : "Chargeback recebido. Acesso cortado e contestacao para a equipe, presente preservado.",
        userId,
        customerId: pay.customer,
        subscriptionId: pay.subscription,
        paymentId: pay.id,
        prioridade: 1,
      });
    }
  }

  if (status === "OVERDUE" && assinatura && assinatura.origem !== "presente") {
    const { data } = await admin
      .from("asaas_assinaturas")
      .update({
        status: "vencida",
        ultimo_evento_em: opcoes.eventoEm ?? assinatura.ultimo_evento_em,
        updated_at: new Date().toISOString(),
      })
      .eq("id", assinatura.id)
      .select("*")
      .single();
    assinatura = data ?? assinatura;
  }

  if (userId) await sincronizarAcesso(admin, userId);
  else if (assinatura) await sincronizarCompat(admin, assinatura);
  return { pagamento, assinatura, userId };
}

export async function clientesConhecidos(
  admin: Json,
  userId: string,
): Promise<string[]> {
  const ids = new Set<string>();
  const [{ data: clientes }, { data: assinaturas }, { data: pagamentos }] =
    await Promise.all([
      admin.from("asaas_clientes").select("asaas_customer_id").eq("user_id", userId),
      admin
        .from("asaas_assinaturas")
        .select("asaas_customer_id")
        .eq("user_id", userId)
        .not("asaas_customer_id", "is", null),
      admin
        .from("asaas_pagamentos")
        .select("asaas_customer_id")
        .eq("user_id", userId)
        .not("asaas_customer_id", "is", null),
    ]);
  for (const linha of [...(clientes ?? []), ...(assinaturas ?? []), ...(pagamentos ?? [])]) {
    if (linha.asaas_customer_id) ids.add(linha.asaas_customer_id);
  }
  return [...ids];
}

// Cliente Asaas sem duplicar: principal local, depois
// externalReference igual ao userId, depois email mais CPF exatos.
// Multiplo exato vai para a fila e bloqueia, sem escolher no chute.
export async function garantirCliente(
  admin: Json,
  usuario: { userId: string; email: string },
  dados: { nome: string; cpfCnpj: string; telefone?: string },
): Promise<Json> {
  const cpf = somenteDigitos(dados.cpfCnpj);
  const atualizar = async (customer: Json): Promise<Json> => {
    const atualizado = await asaas("PUT", `/customers/${customer.id}`, {
      name: dados.nome,
      email: usuario.email,
      cpfCnpj: cpf,
      mobilePhone: somenteDigitos(dados.telefone) || undefined,
      externalReference: usuario.userId,
    });
    await ligarCliente(admin, usuario.userId, atualizado, "checkout");
    return atualizado;
  };

  const { data: principal } = await admin
    .from("asaas_clientes")
    .select("*")
    .eq("user_id", usuario.userId)
    .eq("principal", true)
    .maybeSingle();
  if (principal) {
    try {
      const customer = await asaas(
        "GET",
        `/customers/${principal.asaas_customer_id}`,
      );
      if (customer && customer.deleted !== true) return atualizar(customer);
    } catch (erro) {
      if (!(erro instanceof ErroHttp && erro.status === 404)) throw erro;
    }
    await admin
      .from("asaas_clientes")
      .update({ principal: false, updated_at: new Date().toISOString() })
      .eq("id", principal.id);
  }

  const porReferencia = await asaasListarTudo(
    `/customers?externalReference=${encodeURIComponent(usuario.userId)}`,
    5,
  );
  const vivosReferencia = porReferencia.itens.filter(
    (c) => c.deleted !== true,
  );
  if (vivosReferencia.length === 1) return atualizar(vivosReferencia[0]);
  if (vivosReferencia.length > 1) {
    const exatos = vivosReferencia.filter(
      (c) =>
        normalizarEmail(c.email) === usuario.email &&
        somenteDigitos(c.cpfCnpj) === cpf,
    );
    await registrarFila(admin, {
      tipo: "cliente_duplicado_referencia",
      chave: `cliente-ref|${usuario.userId}`,
      motivo: "Mais de um cliente Asaas com a mesma referencia da conta.",
      userId: usuario.userId,
      detalhes: { quantidade: vivosReferencia.length },
      prioridade: 1,
    });
    if (exatos.length === 1) return atualizar(exatos[0]);
    throw new ErroHttp(
      409,
      "cliente_duplicado",
      "Encontramos cadastro duplicado no pagamento. Fale com o suporte para liberar.",
    );
  }

  const porEmail = await asaasListarTudo(
    `/customers?email=${encodeURIComponent(usuario.email)}`,
    5,
  );
  const vivosEmail = porEmail.itens.filter((c) => c.deleted !== true);
  const exatos = vivosEmail.filter(
    (c) =>
      normalizarEmail(c.email) === usuario.email &&
      somenteDigitos(c.cpfCnpj) === cpf,
  );
  if (exatos.length === 1) {
    const referenciaAtual = String(exatos[0].externalReference ?? "");
    if (referenciaAtual && referenciaAtual !== usuario.userId) {
      await registrarFila(admin, {
        tipo: "cliente_outra_referencia",
        chave: `cliente-outra-ref|${exatos[0].id}`,
        motivo: "Cliente com email e CPF exatos ja ligado a outra referencia.",
        userId: usuario.userId,
        customerId: exatos[0].id,
        prioridade: 1,
      });
      throw new ErroHttp(
        409,
        "cliente_duplicado",
        "Encontramos cadastro duplicado no pagamento. Fale com o suporte para liberar.",
      );
    }
    return atualizar(exatos[0]);
  }
  if (exatos.length > 1) {
    await registrarFila(admin, {
      tipo: "cliente_duplicado_email_cpf",
      chave: `cliente-email-cpf|${usuario.userId}`,
      motivo: "Mais de um cliente Asaas com o mesmo email e CPF.",
      userId: usuario.userId,
      detalhes: { quantidade: exatos.length },
      prioridade: 1,
    });
    throw new ErroHttp(
      409,
      "cliente_duplicado",
      "Encontramos cadastro duplicado no pagamento. Fale com o suporte para liberar.",
    );
  }
  if (vivosEmail.length > 0) {
    await registrarFila(admin, {
      tipo: "cliente_email_outro_cpf",
      chave: `cliente-email|${usuario.userId}`,
      motivo: "Ja existe cliente com o email da conta e outro CPF. Novo cliente criado sem adotar o antigo.",
      userId: usuario.userId,
      detalhes: { quantidade: vivosEmail.length },
      prioridade: 4,
    });
  }

  const criado = await asaas("POST", "/customers", {
    name: dados.nome,
    email: usuario.email,
    cpfCnpj: cpf,
    mobilePhone: somenteDigitos(dados.telefone) || undefined,
    externalReference: usuario.userId,
  });
  await ligarCliente(admin, usuario.userId, criado, "checkout");
  return criado;
}

async function pagamentoPendenteDaAssinatura(
  subscriptionId: string,
): Promise<Json | null> {
  const { itens } = await asaasListarTudo(
    `/subscriptions/${subscriptionId}/payments`,
    3,
  );
  const pendentes = itens
    .filter((p) => ["PENDING", "OVERDUE"].includes(String(p.status)))
    .sort((a, b) => String(a.dueDate).localeCompare(String(b.dueDate)));
  return pendentes[0] ?? null;
}

// Bloqueio de duplicidade antes de criar qualquer cobranca nova.
// Assinatura ativa local ou no Asaas, mensal ou anual, barra outra
// recorrencia. Pendente vencida e sem pagamento e limpa no Asaas
// para nao acumular assinatura morta.
export async function verificarBloqueioCheckout(
  admin: Json,
  usuario: { userId: string; email: string },
  planoNovo: PlanoCodigo,
  customerId: string,
  referenciaPropria?: string,
): Promise<void> {
  const acesso = await sincronizarAcesso(admin, usuario.userId);
  const { data: vitalicioProprio } = referenciaPropria
    ? await admin
      .from("asaas_assinaturas")
      .select("id")
      .eq("user_id", usuario.userId)
      .eq("external_reference", referenciaPropria)
      .maybeSingle()
    : { data: null };
  if (acesso.plano === "vitalicio" && !vitalicioProprio) {
    throw new ErroHttp(
      409,
      "ja_vitalicio",
      "Você já tem Premium vitalício. Nenhuma cobrança nova foi criada.",
    );
  }
  const { data: locais } = await admin
    .from("asaas_assinaturas")
    .select("*")
    .eq("user_id", usuario.userId)
    .in("plano_codigo", ["mensal", "anual"]);
  const agora = Date.now();
  const localAtiva = (locais ?? []).find((a: Json) =>
    a.external_reference !== referenciaPropria &&
    ["ativa", "cancel_at_period_end", "vencida"].includes(a.status) &&
    a.expires_at && new Date(a.expires_at).getTime() > agora
  );
  if (localAtiva) {
    throw new ErroHttp(
      409,
      planoNovo === "vitalicio" ? "cancele_antes" : "assinatura_ativa",
      planoNovo === "vitalicio"
        ? "Cancele a renovação atual antes de comprar o vitalício, para não cobrar duas vezes."
        : "Você já tem assinatura ativa. Nenhuma cobrança nova foi criada.",
      {
        assinaturaExistente: {
          plano: localAtiva.plano_codigo,
          status: localAtiva.status,
          expiresAt: localAtiva.expires_at,
          asaasSubscriptionId: localAtiva.asaas_subscription_id,
        },
      },
    );
  }

  const customerIds = new Set(await clientesConhecidos(admin, usuario.userId));
  customerIds.add(customerId);
  const ativas: Json[] = [];
  for (const cid of customerIds) {
    const { itens } = await asaasListarTudo(
      `/subscriptions?customer=${encodeURIComponent(cid)}&status=ACTIVE`,
      5,
    );
    for (const sub of itens) {
      if (!ehAssinaturaEstudos(sub)) continue;
      if (referenciaPropria && sub.externalReference === referenciaPropria) {
        continue;
      }
      const local = await upsertAssinaturaAsaas(admin, sub, {
        userIdHint: usuario.userId,
      });
      const { itens: pagamentos } = await asaasListarTudo(
        `/subscriptions/${sub.id}/payments`,
        3,
      );
      const temPago = pagamentos.some((p) => pagamentoPago(p.status));
      const vencidaSemPagamento = !temPago && sub.nextDueDate &&
        String(sub.nextDueDate) < hojeIso();
      if (vencidaSemPagamento) {
        try {
          await asaas("DELETE", `/subscriptions/${sub.id}`);
        } catch (erro) {
          if (!(erro instanceof ErroHttp && erro.status === 404)) throw erro;
        }
        await admin
          .from("asaas_assinaturas")
          .update({
            status: "cancelada",
            asaas_status: "INACTIVE",
            cancelado_em: new Date().toISOString(),
            updated_at: new Date().toISOString(),
          })
          .eq("id", local.id);
        continue;
      }
      ativas.push({ sub, local, pagamentos });
    }
  }
  if (ativas.length > 0) {
    if (ativas.length > 1) {
      await registrarFila(admin, {
        tipo: "recorrencia_duplicada",
        chave: `recorrencia-dup|${usuario.userId}`,
        motivo: "Mais de uma recorrencia ativa no Asaas para a mesma conta.",
        userId: usuario.userId,
        detalhes: {
          quantidade: ativas.length,
          assinaturas: ativas.map((a) => a.sub.id),
        },
        prioridade: 1,
      });
    }
    const primeira = ativas[0];
    const pendente = primeira.pagamentos.find((p: Json) =>
      ["PENDING", "OVERDUE"].includes(String(p.status))
    );
    throw new ErroHttp(
      409,
      planoNovo === "vitalicio" ? "cancele_antes" : "assinatura_ativa",
      planoNovo === "vitalicio"
        ? "Cancele a renovação atual antes de comprar o vitalício, para não cobrar duas vezes."
        : "Você já tem assinatura ativa ou aguardando pagamento. Nenhuma cobrança nova foi criada.",
      {
        assinaturaExistente: {
          plano: primeira.local.plano_codigo,
          status: primeira.local.status,
          asaasSubscriptionId: primeira.sub.id,
          paymentId: pendente?.id ?? null,
          invoiceUrl: pendente?.invoiceUrl ?? null,
          duplicadas: ativas.length,
        },
      },
    );
  }
}

// Cancela todas as recorrencias Estudos da pessoa no Asaas, uma a
// uma, idempotente. Acesso pago continua ate expires_at. Vitalicio
// pago e presente nunca sao cancelados aqui.
export async function cancelarRecorrencias(
  admin: Json,
  usuario: { userId: string; email: string },
  motivo: string,
): Promise<{
  canceladas: string[];
  jaCanceladas: number;
  falhas: { subscriptionId: string; erro: string }[];
  acessoAte: string | null;
  vitalicioPreservado: boolean;
}> {
  const ids = new Map<string, Json>();
  const { data: locais } = await admin
    .from("asaas_assinaturas")
    .select("*")
    .eq("user_id", usuario.userId)
    .in("plano_codigo", ["mensal", "anual"])
    .not("asaas_subscription_id", "is", null);
  for (const local of locais ?? []) ids.set(local.asaas_subscription_id, local);

  const customerIds = new Set(await clientesConhecidos(admin, usuario.userId));
  if (customerIds.size === 0 && usuario.email) {
    const { itens } = await asaasListarTudo(
      `/customers?email=${encodeURIComponent(usuario.email)}`,
      5,
    );
    for (const customer of itens) {
      if (
        customer.deleted !== true &&
        normalizarEmail(customer.email) === usuario.email
      ) {
        customerIds.add(customer.id);
      }
    }
  }
  for (const cid of customerIds) {
    for (const status of ["ACTIVE", "INACTIVE"]) {
      const { itens } = await asaasListarTudo(
        `/subscriptions?customer=${encodeURIComponent(cid)}&status=${status}`,
        5,
      );
      for (const sub of itens) {
        if (!ehAssinaturaEstudos(sub)) continue;
        if (!ids.has(sub.id)) {
          const local = await upsertAssinaturaAsaas(admin, sub, {
            userIdHint: usuario.userId,
          });
          ids.set(sub.id, local);
        }
      }
    }
  }

  const canceladas: string[] = [];
  const falhas: { subscriptionId: string; erro: string }[] = [];
  let jaCanceladas = 0;
  for (const [subscriptionId, local] of ids) {
    if (local.origem === "presente" || local.plano_codigo === "vitalicio") {
      continue;
    }
    let sub: Json = null;
    try {
      sub = await asaas("GET", `/subscriptions/${subscriptionId}`);
    } catch (erro) {
      if (erro instanceof ErroHttp && erro.status === 404) {
        jaCanceladas++;
        sub = { id: subscriptionId, status: "INACTIVE", deleted: true };
      } else {
        falhas.push({
          subscriptionId,
          erro: erro instanceof Error ? erro.message : "falha ao consultar",
        });
        continue;
      }
    }
    const jaInativa = sub.deleted === true ||
      ["INACTIVE", "EXPIRED"].includes(String(sub.status ?? "").toUpperCase());
    if (!jaInativa) {
      try {
        await asaas("DELETE", `/subscriptions/${subscriptionId}`);
        canceladas.push(subscriptionId);
      } catch (erro) {
        if (erro instanceof ErroHttp && erro.status === 404) {
          jaCanceladas++;
        } else {
          falhas.push({
            subscriptionId,
            erro: erro instanceof Error ? erro.message : "falha ao cancelar",
          });
          continue;
        }
      }
    } else {
      jaCanceladas++;
    }
    const expires = local.expires_at;
    const mantemAcesso = expires &&
      new Date(expires).getTime() > Date.now() &&
      ["ativa", "cancel_at_period_end", "vencida"].includes(local.status);
    await admin
      .from("asaas_assinaturas")
      .update({
        status: mantemAcesso ? "cancel_at_period_end" : "cancelada",
        asaas_status: "INACTIVE",
        cancel_at_period_end: true,
        cancelado_em: local.cancelado_em ?? new Date().toISOString(),
        updated_at: new Date().toISOString(),
      })
      .eq("asaas_subscription_id", subscriptionId);
  }

  const schema = await schemaInfo(admin);
  const linhaCancelamento = filtrarColunas(
    {
      user_id: usuario.userId,
      canceled_at: new Date().toISOString(),
      updated_at: new Date().toISOString(),
    },
    schema.assinatura_cancelamentos,
  );
  if (linhaCancelamento.user_id) {
    const { data: existente } = await admin
      .from("assinatura_cancelamentos")
      .select("*")
      .eq("user_id", usuario.userId)
      .maybeSingle();
    if (existente) {
      await admin
        .from("assinatura_cancelamentos")
        .update(linhaCancelamento)
        .eq("user_id", usuario.userId);
    } else {
      await admin.from("assinatura_cancelamentos").insert(linhaCancelamento);
    }
  }
  await registrarFila(admin, {
    tipo: "cancelamento_registrado",
    chave: `cancelamento|${usuario.userId}|${new Date().toISOString().slice(0, 10)}`,
    motivo,
    userId: usuario.userId,
    detalhes: {
      canceladas: canceladas.length,
      jaCanceladas,
      falhas: falhas.length,
    },
    prioridade: 5,
  }).catch(() => false);
  const acesso = await sincronizarAcesso(admin, usuario.userId);
  return {
    canceladas,
    jaCanceladas,
    falhas,
    acessoAte: acesso.expiresAt,
    vitalicioPreservado: acesso.plano === "vitalicio",
  };
}

// ------------------------------------------------------------------
// Processamento de evento de webhook, usado pela funcao de webhook
// e pelo reprocessamento da reconciliacao. Evento mais antigo que o
// ultimo aplicado no mesmo recurso e ignorado, para entrega fora de
// ordem nao reativar assinatura cancelada nem cortar acesso novo.
// ------------------------------------------------------------------
export async function processarEventoWebhook(
  admin: Json,
  evento: string,
  payload: Json,
): Promise<{ resultado: string; userId: string | null }> {
  const nome = String(evento ?? "").toUpperCase();
  const eventoEm = payload?.dateCreated
    ? new Date(payload.dateCreated).toISOString()
    : new Date().toISOString();
  const payment = payload?.payment;
  const subscription = payload?.subscription;
  const checkout = payload?.checkout;

  const foraDeOrdem = async (
    tabela: string,
    coluna: string,
    id: string,
  ): Promise<boolean> => {
    const { data } = await admin
      .from(tabela)
      .select("ultimo_evento_em")
      .eq(coluna, id)
      .maybeSingle();
    return Boolean(
      data?.ultimo_evento_em &&
        new Date(eventoEm).getTime() <
          new Date(data.ultimo_evento_em).getTime(),
    );
  };

  if (payment?.id) {
    if (await foraDeOrdem("asaas_pagamentos", "asaas_payment_id", payment.id)) {
      return { resultado: "ignorado_fora_de_ordem", userId: null };
    }
    if (
      nome === "PAYMENT_RECEIVED_IN_CASH" ||
      nome === "PAYMENT_PARTIALLY_REFUNDED" ||
      nome === "PAYMENT_REFUND_IN_PROGRESS" ||
      nome === "PAYMENT_REFUND_DENIED" ||
      nome === "PAYMENT_AWAITING_CHARGEBACK_REVERSAL" ||
      nome === "PAYMENT_RECEIVED_IN_CASH_UNDONE"
    ) {
      const { userId } = await upsertPagamentoAsaas(admin, payment, {
        eventoEm,
      });
      await registrarFila(admin, {
        tipo: nome.toLowerCase(),
        chave: `${nome.toLowerCase()}|${payment.id}`,
        motivo: nome === "PAYMENT_RECEIVED_IN_CASH"
          ? "Recebimento em dinheiro nao libera Premium sozinho. Conferir e liberar manualmente se for o caso."
          : nome === "PAYMENT_RECEIVED_IN_CASH_UNDONE"
          ? "Recebimento em dinheiro desfeito. Conferir acesso manualmente, presente preservado."
          : "Evento financeiro que exige conferencia da equipe. Presente preservado.",
        userId,
        customerId: payment.customer,
        subscriptionId: payment.subscription,
        paymentId: payment.id,
        prioridade: 2,
      });
      if (nome === "PAYMENT_RECEIVED_IN_CASH_UNDONE" && userId) {
        const { data: alvo } = await admin
          .from("asaas_assinaturas")
          .select("*")
          .eq("ultimo_pagamento_id", payment.id)
          .maybeSingle();
        if (alvo && alvo.origem !== "presente") {
          await admin
            .from("asaas_assinaturas")
            .update({
              status: "estornada",
              updated_at: new Date().toISOString(),
            })
            .eq("id", alvo.id);
          await sincronizarAcesso(admin, userId);
        }
      }
      return { resultado: "processado_com_fila", userId };
    }
    const { userId } = await upsertPagamentoAsaas(admin, payment, {
      eventoEm,
    });
    if (!userId && pagamentoPago(payment.status)) {
      await registrarFila(admin, {
        tipo: "pagamento_sem_dono",
        chave: `sem-dono|${payment.id}`,
        motivo: "Pagamento confirmado sem dono provado no webhook.",
        customerId: payment.customer,
        subscriptionId: payment.subscription,
        paymentId: payment.id,
        externalReference: payment.externalReference,
        prioridade: 1,
      });
    }
    return { resultado: "processado", userId };
  }

  if (subscription?.id) {
    if (
      await foraDeOrdem(
        "asaas_assinaturas",
        "asaas_subscription_id",
        subscription.id,
      )
    ) {
      return { resultado: "ignorado_fora_de_ordem", userId: null };
    }
    if (!ehAssinaturaEstudos(subscription)) {
      return { resultado: "ignorado_outra_marca", userId: null };
    }
    const local = await upsertAssinaturaAsaas(admin, subscription, {
      eventoEm,
    });
    if (local.user_id) await sincronizarAcesso(admin, local.user_id);
    return { resultado: "processado", userId: local.user_id ?? null };
  }

  if (checkout?.id || nome.startsWith("CHECKOUT_")) {
    const referencia = checkout?.externalReference ?? null;
    const lida = lerExternalReference(referencia);
    if (referencia) {
      const statusIntencao = nome === "CHECKOUT_PAID"
        ? "aguardando_pagamento"
        : nome === "CHECKOUT_CANCELED" || nome === "CHECKOUT_EXPIRED"
        ? "expirada"
        : "processando";
      await admin
        .from("asaas_checkout_intencoes")
        .update({
          status: statusIntencao,
          updated_at: new Date().toISOString(),
        })
        .eq("external_reference", referencia)
        .neq("status", "concluida");
    }
    if (nome === "CHECKOUT_PAID" && referencia) {
      // Checkout pago sozinho nao libera Premium. O pagamento e
      // buscado e so ele, confirmado e do dono, ativa o acesso.
      const { itens } = await asaasListarTudo(
        `/payments?externalReference=${encodeURIComponent(referencia)}`,
        3,
      );
      let userId: string | null = lida?.userId ?? null;
      for (const pay of itens) {
        const resultado = await upsertPagamentoAsaas(admin, pay, {
          userIdHint: userId,
          eventoEm,
        });
        userId = resultado.userId ?? userId;
      }
      if (itens.length === 0) {
        await registrarFila(admin, {
          tipo: "checkout_pago_sem_pagamento",
          chave: `checkout-pago|${checkout?.id ?? referencia}`,
          motivo: "Checkout pago sem pagamento localizado pela referencia.",
          userId,
          externalReference: referencia,
          prioridade: 1,
        });
      }
      return { resultado: "processado", userId };
    }
    return { resultado: "processado", userId: lida?.userId ?? null };
  }

  return { resultado: "ignorado_desconhecido", userId: null };
}

// ------------------------------------------------------------------
// Expiracao do PIX do checkout: prazo de 10 minutos para pagar.
// O PIX dinamico do Asaas nao expira em minutos, entao o servidor
// confere o status no Asaas e so cancela se continuar sem pagar.
// Vale somente para a cobranca da intencao de checkout. Fatura de
// renovacao de assinatura nao entra aqui e segue o vencimento dela.
// ------------------------------------------------------------------
export async function expirarPixSeVencido(
  admin: Json,
  paymentId: string,
): Promise<{
  expirado: boolean;
  pago: boolean;
  status: string | null;
  prazoAte: string | null;
}> {
  const { data: intencao } = await admin
    .from("asaas_checkout_intencoes")
    .select("*")
    .eq("asaas_payment_id", paymentId)
    .eq("billing_type", "PIX")
    .maybeSingle();
  if (!intencao || intencao.status !== "aguardando_pagamento") {
    return { expirado: false, pago: false, status: null, prazoAte: null };
  }
  const prazoAte = String(
    intencao.resposta?.pixExpiresAt ??
      pixPrazoAte(new Date(intencao.created_at)),
  );
  if (!pixVencido(prazoAte)) {
    return { expirado: false, pago: false, status: "PENDING", prazoAte };
  }

  // Conferir o status real antes de cancelar qualquer coisa.
  const pagamento = await asaas("GET", `/payments/${paymentId}`);
  if (pagamentoPago(pagamento.status)) {
    await upsertPagamentoAsaas(admin, pagamento, {
      userIdHint: intencao.user_id,
    });
    return { expirado: false, pago: true, status: pagamento.status, prazoAte };
  }
  const statusAtual = String(pagamento.status ?? "").toUpperCase();
  if (["PENDING", "OVERDUE"].includes(statusAtual)) {
    try {
      await asaas("DELETE", `/payments/${paymentId}`);
    } catch (erro) {
      if (!(erro instanceof ErroHttp && erro.status === 404)) {
        // Pode ter pago entre a conferencia e o cancelamento.
        const reconferido = await asaas("GET", `/payments/${paymentId}`);
        if (pagamentoPago(reconferido.status)) {
          await upsertPagamentoAsaas(admin, reconferido, {
            userIdHint: intencao.user_id,
          });
          return {
            expirado: false,
            pago: true,
            status: reconferido.status,
            prazoAte,
          };
        }
        throw erro;
      }
    }
  }

  // Assinatura mensal ou anual criada para este PIX e nunca paga
  // tambem e cancelada, para nao gerar cobranca depois do prazo.
  const subscriptionId = intencao.asaas_subscription_id ??
    pagamento.subscription ?? null;
  if (subscriptionId) {
    const { data: local } = await admin
      .from("asaas_assinaturas")
      .select("*")
      .eq("asaas_subscription_id", subscriptionId)
      .maybeSingle();
    const nuncaPaga = local && local.status === "pendente" &&
      !local.ultimo_pagamento_id;
    if (nuncaPaga) {
      try {
        await asaas("DELETE", `/subscriptions/${subscriptionId}`);
      } catch (erro) {
        if (!(erro instanceof ErroHttp && erro.status === 404)) throw erro;
      }
      await admin
        .from("asaas_assinaturas")
        .update({
          status: "cancelada",
          asaas_status: "INACTIVE",
          cancelado_em: new Date().toISOString(),
          updated_at: new Date().toISOString(),
        })
        .eq("id", local.id);
    }
  }

  await admin
    .from("asaas_pagamentos")
    .update({
      status: "DELETED",
      deleted: true,
      updated_at: new Date().toISOString(),
    })
    .eq("asaas_payment_id", paymentId);
  await admin
    .from("asaas_checkout_intencoes")
    .update({
      status: "expirada",
      erro_codigo: "pix_expirado",
      erro_mensagem: "Prazo de 10 minutos do PIX encerrado sem pagamento.",
      updated_at: new Date().toISOString(),
    })
    .eq("id", intencao.id)
    .eq("status", "aguardando_pagamento");
  await sincronizarAcesso(admin, intencao.user_id);
  return { expirado: true, pago: false, status: "EXPIRED", prazoAte };
}

// Varredura para cron: expira todo PIX de checkout vencido, mesmo
// com o aplicativo fechado. Chamada pela acao de servico do
// processar-pagamento, nunca pelo cliente.
export async function expirarPixPendentes(
  admin: Json,
  limite = 50,
): Promise<{ conferidos: number; expirados: number; pagos: number; falhas: number }> {
  const corte = new Date(Date.now() - 10 * 60 * 1000).toISOString();
  const { data: intencoes } = await admin
    .from("asaas_checkout_intencoes")
    .select("asaas_payment_id, resposta, created_at")
    .eq("billing_type", "PIX")
    .eq("status", "aguardando_pagamento")
    .not("asaas_payment_id", "is", null)
    .lt("created_at", corte)
    .order("created_at", { ascending: true })
    .limit(limite);
  let expirados = 0;
  let pagos = 0;
  let falhas = 0;
  for (const intencao of intencoes ?? []) {
    try {
      const r = await expirarPixSeVencido(admin, intencao.asaas_payment_id);
      if (r.expirado) expirados++;
      if (r.pago) pagos++;
    } catch {
      falhas++;
    }
  }
  return {
    conferidos: (intencoes ?? []).length,
    expirados,
    pagos,
    falhas,
  };
}

export function tokenWebhookValido(req: Request): boolean {
  const esperado = env("ASAAS_WEBHOOK_TOKEN");
  const recebido = req.headers.get("asaas-access-token") ?? "";
  if (!esperado || esperado.length < 32) return false;
  return comparacaoTempoConstante(recebido, esperado);
}
