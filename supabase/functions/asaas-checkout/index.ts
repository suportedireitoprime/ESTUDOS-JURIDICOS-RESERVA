// Checkout Asaas dos Estudos Juridicos.
// Preco, dono e email vem do servidor e do JWT. O corpo so traz
// plano, forma de pagamento, CPF, telefone e dados do cartao.
// idempotencyKey e obrigatoria, no corpo ou no cabecalho
// Idempotency-Key. A intencao e gravada antes de chamar o Asaas e
// a referencia externa e deterministica por intencao.

import {
  asaas,
  asaasListarTudo,
  carregarPlano,
  clienteAdmin,
  expirarPixSeVencido,
  corsHeaders,
  ErroHttp,
  exigirUsuario,
  garantirCliente,
  hojeIso,
  ipDoCliente,
  Json,
  lerJson,
  responder,
  responderErro,
  upsertAssinaturaAsaas,
  upsertPagamentoAsaas,
  verificarBloqueioCheckout,
} from "../_shared/asaas.ts";
import {
  cartaoValido,
  cepValido,
  cpfCnpjValido,
  emailValido,
  externalReferenceCheckout,
  normalizarPlano,
  pagamentoPago,
  PIX_PRAZO_MINUTOS,
  pixPrazoAte,
  pixVencido,
  sanitizar,
  somenteDigitos,
  telefoneValido,
} from "../_shared/regras.ts";

async function qrPix(paymentId: string): Promise<Json> {
  const qr = await asaas("GET", `/payments/${paymentId}/pixQrCode`);
  return {
    pixQrCode: qr?.encodedImage ?? null,
    encodedImage: qr?.encodedImage ?? null,
    pixCopyPaste: qr?.payload ?? null,
    payload: qr?.payload ?? null,
    pixExpirationDate: qr?.expirationDate ?? null,
  };
}

async function respostaDaIntencao(
  admin: Json,
  intencao: Json,
): Promise<Response> {
  const pixExpiresAt = intencao.resposta?.pixExpiresAt ?? null;
  const base = {
    success: intencao.status === "concluida",
    ok: true,
    status: intencao.status,
    plano: intencao.plano_codigo,
    valor: Number(intencao.valor),
    billingType: intencao.billing_type,
    paymentId: intencao.asaas_payment_id,
    subscriptionId: intencao.asaas_subscription_id,
    invoiceUrl: intencao.resposta?.invoiceUrl ?? null,
    premiumAtivo: intencao.status === "concluida",
    aguardandoPagamento: intencao.status === "aguardando_pagamento",
    idempotencyKey: intencao.idempotency_key,
    ...(intencao.billing_type === "PIX"
      ? { pixExpiresAt, pixPrazoMinutos: PIX_PRAZO_MINUTOS }
      : {}),
  };
  if (
    intencao.billing_type === "PIX" && intencao.asaas_payment_id &&
    intencao.status === "aguardando_pagamento"
  ) {
    // PIX vencido nao devolve QR de novo: confere no Asaas, cancela
    // se nao pagou e responde expirado.
    if (pixExpiresAt && pixVencido(pixExpiresAt)) {
      const expiracao = await expirarPixSeVencido(
        admin,
        intencao.asaas_payment_id,
      );
      if (expiracao.expirado) {
        return responder({
          ...base,
          status: "expirada",
          aguardandoPagamento: false,
          pixExpirado: true,
          error: "O prazo de 10 minutos do PIX acabou. Gere um novo PIX.",
          codigo: "pix_expirado",
        });
      }
      if (expiracao.pago) {
        return responder({
          ...base,
          success: true,
          status: "concluida",
          premiumAtivo: true,
          aguardandoPagamento: false,
        });
      }
    }
    try {
      const qr = await qrPix(intencao.asaas_payment_id);
      // O prazo que vale e o do servidor, 10 minutos, nao a data
      // longa que o PIX dinamico do Asaas possa trazer.
      return responder({
        ...base,
        ...qr,
        pixExpirationDate: pixExpiresAt ?? qr.pixExpirationDate,
      });
    } catch {
      return responder(base);
    }
  }
  return responder(base);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return responder({ success: false, error: "Método não aceito." }, 405);
  }
  const admin = clienteAdmin();
  let intencao: Json = null;
  try {
    const usuario = await exigirUsuario(req);
    const corpo = await lerJson(req);
    const plano = normalizarPlano(corpo.plan ?? corpo.plano);
    if (!plano) {
      throw new ErroHttp(422, "plano_invalido", "Plano inválido.");
    }
    // Preco, ciclo e parcelas sempre da tabela asaas_planos.
    const definicao = await carregarPlano(admin, plano);
    const idempotencyKey = String(
      corpo.idempotencyKey ?? corpo.idempotency_key ??
        req.headers.get("idempotency-key") ??
        req.headers.get("x-idempotency-key") ?? "",
    ).trim();
    if (!/^[A-Za-z0-9._:-]{8,200}$/.test(idempotencyKey)) {
      throw new ErroHttp(
        422,
        "idempotencia_obrigatoria",
        "Envie idempotencyKey unica por tentativa de compra.",
      );
    }
    const cartao = corpo.creditCard ?? corpo.cartao ?? null;
    const billingType = String(
      corpo.billingType ?? corpo.metodo ?? corpo.formaPagamento ??
        (cartao ? "CREDIT_CARD" : "PIX"),
    ).toUpperCase();
    if (!["CREDIT_CARD", "PIX"].includes(billingType)) {
      throw new ErroHttp(422, "forma_invalida", "Forma de pagamento inválida.");
    }
    const parcelas = Number(
      corpo.installmentCount ?? corpo.parcelas ?? 1,
    );
    if (
      !Number.isInteger(parcelas) || parcelas < 1 ||
      parcelas > definicao.parcelasMax
    ) {
      throw new ErroHttp(
        422,
        "parcelas_invalidas",
        `Parcelas inválidas para este plano. Máximo de ${definicao.parcelasMax}.`,
      );
    }
    if (corpo.email != null && !emailValido(corpo.email)) {
      throw new ErroHttp(422, "email_invalido", "Email inválido.");
    }
    if (plano !== "vitalicio" && parcelas > 1) {
      throw new ErroHttp(
        422,
        "recorrencia_sem_parcelas",
        "Mensal e anual são cobrança recorrente única no ciclo, sem parcelamento. Parcelamento até 12 vezes é só no vitalício.",
      );
    }
    if (billingType === "PIX" && parcelas > 1) {
      throw new ErroHttp(422, "pix_sem_parcelas", "PIX é pagamento único.");
    }
    const titular = corpo.creditCardHolderInfo ?? {};
    const cpfCnpj = somenteDigitos(
      corpo.cpfCnpj ?? corpo.cpf ?? titular.cpfCnpj,
    );
    if (!cpfCnpjValido(cpfCnpj)) {
      throw new ErroHttp(422, "cpf_invalido", "CPF ou CNPJ inválido.");
    }
    const telefoneBruto = corpo.phone ?? corpo.telefone ?? titular.phone ??
      titular.mobilePhone;
    // Cartão exige telefone do titular no Asaas. Pix não exige:
    // sem telefone ele segue, com telefone ele precisa ser válido.
    const telefoneInformado = String(telefoneBruto ?? "").trim().length > 0;
    if (
      (billingType === "CREDIT_CARD" || telefoneInformado) &&
      !telefoneValido(telefoneBruto)
    ) {
      throw new ErroHttp(
        422,
        "telefone_invalido",
        "Telefone inválido. Informe DDD e número.",
      );
    }
    const telefone = telefoneInformado
      ? somenteDigitos(telefoneBruto).replace(/^55(?=\d{10,11}$)/, "")
      : "";
    const nome = String(
      titular.name ?? corpo.name ?? corpo.nome ?? cartao?.holderName ??
        usuario.email.split("@")[0],
    ).trim().slice(0, 120);
    if (billingType === "CREDIT_CARD") {
      if (!cartaoValido(cartao)) {
        throw new ErroHttp(
          422,
          "cartao_invalido",
          "Dados do cartão inválidos ou cartão vencido. Confira e tente de novo.",
        );
      }
      if (!cepValido(titular.postalCode)) {
        throw new ErroHttp(422, "cep_invalido", "CEP do titular inválido.");
      }
      if (!String(titular.addressNumber ?? "").trim()) {
        throw new ErroHttp(
          422,
          "endereco_incompleto",
          "Informe o número do endereço do titular do cartão.",
        );
      }
      if (!nome) {
        throw new ErroHttp(
          422,
          "titular_incompleto",
          "Informe o nome do titular do cartão.",
        );
      }
    }

    // Intencao persistida antes de qualquer chamada ao Asaas.
    const intencaoId = crypto.randomUUID();
    const referencia = externalReferenceCheckout(
      usuario.userId,
      plano,
      intencaoId,
    );
    const insercao = await admin
      .from("asaas_checkout_intencoes")
      .insert({
        id: intencaoId,
        user_id: usuario.userId,
        idempotency_key: idempotencyKey,
        plano_codigo: plano,
        billing_type: billingType,
        installment_count: parcelas,
        valor: definicao.valor,
        external_reference: referencia,
        status: "criada",
      })
      .select("*")
      .single();
    if (insercao.error) {
      if (insercao.error.code !== "23505") throw insercao.error;
      const { data: existente } = await admin
        .from("asaas_checkout_intencoes")
        .select("*")
        .eq("user_id", usuario.userId)
        .eq("idempotency_key", idempotencyKey)
        .maybeSingle();
      if (!existente) throw insercao.error;
      if (
        existente.plano_codigo !== plano ||
        existente.billing_type !== billingType ||
        existente.installment_count !== parcelas
      ) {
        throw new ErroHttp(
          409,
          "idempotencia_divergente",
          "A mesma idempotencyKey ja foi usada com outros dados de compra.",
        );
      }
      intencao = existente;
      if (
        ["concluida", "aguardando_pagamento", "recusada", "bloqueada"]
          .includes(intencao.status)
      ) {
        if (intencao.status === "recusada") {
          throw new ErroHttp(
            402,
            intencao.erro_codigo ?? "pagamento_recusado",
            intencao.erro_mensagem ?? "Pagamento recusado. Use uma nova tentativa.",
          );
        }
        return respostaDaIntencao(admin, intencao);
      }
    } else {
      intencao = insercao.data;
    }

    // Trava: uma intencao processando por pessoa. Processo morto ha
    // mais de 10 minutos volta para erro transitorio e pode retomar
    // com a mesma chave, consultando a referencia antes de criar.
    await admin
      .from("asaas_checkout_intencoes")
      .update({ status: "erro_transitorio", updated_at: new Date().toISOString() })
      .eq("user_id", usuario.userId)
      .eq("status", "processando")
      .lt(
        "processando_desde",
        new Date(Date.now() - 10 * 60 * 1000).toISOString(),
      );
    const reivindicacao = await admin
      .from("asaas_checkout_intencoes")
      .update({
        status: "processando",
        processando_desde: new Date().toISOString(),
        tentativas: (intencao.tentativas ?? 0) + 1,
        updated_at: new Date().toISOString(),
      })
      .eq("id", intencao.id)
      .in("status", ["criada", "erro_transitorio"])
      .select("*")
      .maybeSingle();
    if (reivindicacao.error) {
      if (reivindicacao.error.code === "23505") {
        throw new ErroHttp(
          409,
          "checkout_em_andamento",
          "Já existe um checkout em andamento para a sua conta. Aguarde e confira o resultado.",
        );
      }
      throw reivindicacao.error;
    }
    if (!reivindicacao.data) {
      const { data: atual } = await admin
        .from("asaas_checkout_intencoes")
        .select("*")
        .eq("id", intencao.id)
        .maybeSingle();
      if (atual) return respostaDaIntencao(admin, atual);
      throw new ErroHttp(409, "checkout_em_andamento", "Checkout em andamento.");
    }
    intencao = reivindicacao.data;

    const cliente = await garantirCliente(admin, usuario, {
      nome,
      cpfCnpj,
      telefone,
    });
    await admin
      .from("asaas_checkout_intencoes")
      .update({ asaas_customer_id: cliente.id })
      .eq("id", intencao.id);

    await verificarBloqueioCheckout(
      admin,
      usuario,
      plano,
      cliente.id,
      intencao.external_reference,
    );

    // Antes de criar, consultar a referencia deterministica. Se uma
    // tentativa anterior criou no Asaas e caiu antes de gravar aqui,
    // o recurso existente e adotado e nada novo nasce.
    const referenciaExistente = intencao.external_reference;
    const assinaturasExistentes = plano === "vitalicio"
      ? { itens: [] as Json[] }
      : await asaasListarTudo(
        `/subscriptions?externalReference=${encodeURIComponent(referenciaExistente)}`,
        2,
      );
    const pagamentosExistentes = await asaasListarTudo(
      `/payments?externalReference=${encodeURIComponent(referenciaExistente)}`,
      2,
    );
    let assinaturaAsaas: Json = assinaturasExistentes.itens[0] ?? null;
    let pagamentoAsaas: Json = pagamentosExistentes.itens[0] ?? null;

    const holderInfo = {
      name: String(titular.name ?? nome).trim(),
      email: usuario.email,
      cpfCnpj,
      postalCode: somenteDigitos(titular.postalCode) || undefined,
      addressNumber: String(titular.addressNumber ?? "").trim() || undefined,
      phone: telefone || undefined,
    };
    const dadosCartao = cartao
      ? {
        holderName: String(cartao.holderName).trim(),
        number: somenteDigitos(cartao.number),
        expiryMonth: String(cartao.expiryMonth).padStart(2, "0"),
        expiryYear: String(cartao.expiryYear).length === 2
          ? `20${cartao.expiryYear}`
          : String(cartao.expiryYear),
        ccv: somenteDigitos(cartao.ccv),
      }
      : undefined;
    const remoteIp = ipDoCliente(req);
    if (billingType === "CREDIT_CARD" && !remoteIp) {
      // O Asaas exige o IP de quem esta pagando no cartao.
      throw new ErroHttp(
        422,
        "ip_nao_identificado",
        "Não foi possível identificar a conexão para o pagamento com cartão. Tente de novo.",
      );
    }

    if (plano !== "vitalicio" && !assinaturaAsaas) {
      assinaturaAsaas = await asaas("POST", "/subscriptions", {
        customer: cliente.id,
        billingType,
        value: definicao.valor,
        nextDueDate: hojeIso(),
        cycle: definicao.ciclo,
        description: definicao.nome,
        externalReference: referenciaExistente,
        ...(billingType === "CREDIT_CARD"
          ? {
            creditCard: dadosCartao,
            creditCardHolderInfo: holderInfo,
            remoteIp,
          }
          : {}),
      });
    }
    if (assinaturaAsaas) {
      await upsertAssinaturaAsaas(admin, assinaturaAsaas, {
        userIdHint: usuario.userId,
      });
      if (!pagamentoAsaas) {
        const { itens } = await asaasListarTudo(
          `/subscriptions/${assinaturaAsaas.id}/payments`,
          2,
        );
        pagamentoAsaas = itens
          .sort((a, b) => String(a.dueDate).localeCompare(String(b.dueDate)))[0] ??
          null;
      }
    }
    if (plano === "vitalicio" && !pagamentoAsaas) {
      pagamentoAsaas = await asaas("POST", "/payments", {
        customer: cliente.id,
        billingType,
        dueDate: hojeIso(),
        description: definicao.nome,
        externalReference: referenciaExistente,
        ...(parcelas > 1
          ? { installmentCount: parcelas, totalValue: definicao.valor }
          : { value: definicao.valor }),
        ...(billingType === "CREDIT_CARD"
          ? {
            creditCard: dadosCartao,
            creditCardHolderInfo: holderInfo,
            remoteIp,
          }
          : {}),
      });
    }

    let statusIntencao = "aguardando_pagamento";
    if (pagamentoAsaas) {
      const resultado = await upsertPagamentoAsaas(admin, pagamentoAsaas, {
        userIdHint: usuario.userId,
      });
      if (pagamentoPago(pagamentoAsaas.status)) statusIntencao = "concluida";
      if (
        ["OVERDUE", "REFUNDED", "CHARGEBACK_REQUESTED"].includes(
          String(pagamentoAsaas.status),
        ) && billingType === "CREDIT_CARD"
      ) {
        statusIntencao = "recusada";
      }
      void resultado;
    } else if (billingType === "CREDIT_CARD" && assinaturaAsaas) {
      statusIntencao = "aguardando_pagamento";
    }

    if (billingType === "PIX" && !pagamentoAsaas) {
      throw new ErroHttp(
        502,
        "pix_sem_cobranca",
        "A cobrança PIX ainda não foi gerada. Tente de novo com a mesma chave.",
      );
    }
    const pixExpiresAt = billingType === "PIX" &&
        statusIntencao === "aguardando_pagamento"
      ? (intencao.resposta?.pixExpiresAt ?? pixPrazoAte(new Date()))
      : null;
    if (pixExpiresAt && pagamentoAsaas?.id) {
      // Coluna nova da migration 002. Se ainda nao existir no banco,
      // o prazo continua valendo pela resposta da intencao.
      await admin
        .from("asaas_pagamentos")
        .update({ pix_expires_at: pixExpiresAt })
        .eq("asaas_payment_id", pagamentoAsaas.id);
    }
    const { data: atualizada } = await admin
      .from("asaas_checkout_intencoes")
      .update({
        status: statusIntencao,
        asaas_customer_id: cliente.id,
        asaas_subscription_id: assinaturaAsaas?.id ?? null,
        asaas_payment_id: pagamentoAsaas?.id ?? null,
        resposta: sanitizar({
          invoiceUrl: pagamentoAsaas?.invoiceUrl ?? null,
          paymentStatus: pagamentoAsaas?.status ?? null,
          subscriptionStatus: assinaturaAsaas?.status ?? null,
          pixExpiresAt,
          pixPrazoMinutos: billingType === "PIX" ? PIX_PRAZO_MINUTOS : null,
        }),
        erro_codigo: null,
        erro_mensagem: null,
        updated_at: new Date().toISOString(),
      })
      .eq("id", intencao.id)
      .select("*")
      .single();
    intencao = atualizada ?? intencao;

    if (statusIntencao === "recusada") {
      throw new ErroHttp(
        402,
        "pagamento_recusado",
        "Pagamento não aprovado. Confira o cartão ou use PIX.",
      );
    }
    return respostaDaIntencao(admin, intencao);
  } catch (erro) {
    if (intencao?.id && intencao.status === "processando") {
      const recusado = erro instanceof ErroHttp &&
        (erro.status === 402 || erro.codigo === "asaas_recusou");
      const bloqueado = erro instanceof ErroHttp && erro.status === 409;
      await admin
        .from("asaas_checkout_intencoes")
        .update({
          status: recusado
            ? "recusada"
            : bloqueado
            ? "bloqueada"
            : "erro_transitorio",
          erro_codigo: erro instanceof ErroHttp ? erro.codigo : "erro_interno",
          erro_mensagem: erro instanceof Error
            ? erro.message.slice(0, 300)
            : "Erro interno.",
          updated_at: new Date().toISOString(),
        })
        .eq("id", intencao.id)
        .eq("status", "processando");
    }
    return responderErro(erro);
  }
});
