// Professor Gemini Live economico, ordem de Wesley em 2026-12-23.
// Documentacao oficial Google consultada nesta data:
// gemini-live-1 estavel, BidiGenerateContent, token efemero,
// thinkingLevel MINIMAL, Charon, pt-BR, compressao de contexto,
// turnCoverage somente atividade e usageMetadata por modalidade.
// Nenhuma chave, texto, audio ou imagem da conversa e registrada.
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type, x-supabase-client-platform, x-supabase-client-platform-version, x-supabase-client-runtime, x-supabase-client-runtime-version',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const ADMIN_EMAILS = new Set(['wn7corporation@gmail.com']);
const MODELO = 'models/gemini-live-1';
const LIMITE_SEGUNDOS = 300;

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

// Chave Gemini somente por ambiente do servidor. Arquivo ao lado da
// funcao nao entra na pasta compilada do Edge Runtime self-hosted e
// gerava erro de leitura no boot, provado no teste real de 2026-12-23.
// Valor da chave nunca e impresso nem devolvido.

function verdade(valor: unknown): boolean {
  if (valor === true || valor === 1) return true;
  if (typeof valor !== 'string') return false;
  return ['true', 't', '1', 'sim', 'yes'].includes(valor.trim().toLowerCase());
}

function planoPremium(valor: unknown): boolean {
  if (typeof valor !== 'string') return false;
  const plano = valor.trim().toLowerCase();
  if (!plano || /(cancel|expir|vencid|free|gratuito|basico|básico)/.test(plano)) {
    return false;
  }
  return /(premium|pro|mensal|anual|vital)/.test(plano);
}

function numeroPositivo(nome: string, padrao: number): number {
  const valor = Number(Deno.env.get(nome));
  return Number.isFinite(valor) && valor > 0 ? valor : padrao;
}

function detalhes(bruto: unknown): Map<string, number> {
  const saida = new Map<string, number>();
  if (!Array.isArray(bruto)) return saida;
  for (const item of bruto) {
    if (!item || typeof item !== 'object') continue;
    const registro = item as Record<string, unknown>;
    const modalidade = String(registro.modality ?? '').trim().toUpperCase();
    const tokens = Math.max(0, Math.floor(Number(registro.tokenCount) || 0));
    if (!modalidade || tokens <= 0) continue;
    saida.set(modalidade, (saida.get(modalidade) ?? 0) + tokens);
  }
  return saida;
}

// Precos oficiais pagos do gemini-live-1 em 2026-12-23, por 1 milhao
// de tokens. Cache implicito tem 95 por cento de desconto.
function custoUsoUsd(uso: Record<string, unknown>): number {
  const entrada: Record<string, number> = {
    TEXT: 0.75,
    AUDIO: 3.00,
    IMAGE: 1.00,
    VIDEO: 1.00,
    DOCUMENT: 0.75,
  };
  const cache: Record<string, number> = {
    TEXT: 0.0375,
    AUDIO: 0.15,
    IMAGE: 0.05,
    VIDEO: 0.05,
    DOCUMENT: 0.0375,
  };
  const saida: Record<string, number> = {
    TEXT: 4.50,
    AUDIO: 12.00,
    IMAGE: 4.50,
    VIDEO: 4.50,
    DOCUMENT: 4.50,
  };
  const prompt = Math.max(0, Math.floor(Number(uso.promptTokenCount) || 0));
  const cacheTokens = Math.max(
    0,
    Math.floor(Number(uso.cachedContentTokenCount) || 0),
  );
  const resposta = Math.max(0, Math.floor(Number(uso.responseTokenCount) || 0));
  const pensamento = Math.max(
    0,
    Math.floor(Number(uso.thoughtsTokenCount) || 0),
  );
  const total = Math.max(0, Math.floor(Number(uso.totalTokenCount) || 0));
  const promptDetalhes = detalhes(uso.promptTokensDetails);
  const cacheDetalhes = detalhes(uso.cacheTokensDetails);
  const respostaDetalhes = detalhes(uso.responseTokensDetails);
  let custo = 0;

  const modalidades = new Set([...promptDetalhes.keys(), ...cacheDetalhes.keys()]);
  if (modalidades.size === 0) {
    custo += Math.max(0, prompt - cacheTokens) * 3.00 / 1000000;
    custo += cacheTokens * 0.15 / 1000000;
  } else {
    for (const modalidade of modalidades) {
      const totalModalidade = promptDetalhes.get(modalidade) ?? 0;
      const emCache = cacheDetalhes.get(modalidade) ?? 0;
      custo += Math.max(0, totalModalidade - emCache) *
        (entrada[modalidade] ?? 0.75) / 1000000;
      custo += emCache * (cache[modalidade] ?? 0.0375) / 1000000;
    }
  }

  if (respostaDetalhes.size === 0) {
    custo += resposta * 12.00 / 1000000;
  } else {
    let detalhado = 0;
    for (const [modalidade, tokens] of respostaDetalhes) {
      detalhado += tokens;
      custo += tokens * (saida[modalidade] ?? 4.50) / 1000000;
    }
    if (resposta > detalhado) {
      custo += (resposta - detalhado) * 4.50 / 1000000;
    }
  }
  if (pensamento > 0 && total >= prompt + resposta + pensamento) {
    custo += pensamento * 4.50 / 1000000;
  }
  return Number(custo.toFixed(8));
}

const setupEconomico = {
  model: MODELO,
  generationConfig: {
    responseModalities: ['AUDIO'],
    // Cerca de 50 segundos de audio no teto de um turno. A instrucao
    // pede 20 a 40 segundos, o teto so impede resposta longa cobrada.
    maxOutputTokens: 1250,
    thinkingConfig: { thinkingLevel: 'MINIMAL' },
    speechConfig: {
      languageCode: 'pt-BR',
      voiceConfig: {
        prebuiltVoiceConfig: { voiceName: 'Charon' },
      },
    },
  },
  systemInstruction: {
    parts: [{
      text:
        'Você é o Professor Jurídico do Estudos Jurídicos. Fale sempre em português do Brasil, com voz masculina, linguagem simples e direta. Responda normalmente em 20 a 40 segundos: ideia central, exemplo curto e uma pergunta ou fechamento. Só alongue se o aluno pedir. Não invente lei, artigo, súmula ou julgado; se não souber, diga que precisa conferir. Em imagem de estudo, diga o tema e explique o que está visível; se não for estudo, peça com bom humor para apontar para livro, slide, caderno ou tela.',
    }],
  },
  inputAudioTranscription: { languageCodes: ['pt-BR'] },
  outputAudioTranscription: { languageCodes: ['pt-BR'] },
  contextWindowCompression: {
    triggerTokens: '10000',
    slidingWindow: { targetTokens: '5000' },
  },
  realtimeInputConfig: {
    automaticActivityDetection: {
      disabled: false,
      startOfSpeechSensitivity: 'START_SENSITIVITY_HIGH',
      endOfSpeechSensitivity: 'END_SENSITIVITY_LOW',
      prefixPaddingMs: 200,
      silenceDurationMs: 800,
    },
    activityHandling: 'START_OF_ACTIVITY_INTERRUPTS',
    turnCoverage: 'TURN_INCLUDES_ONLY_ACTIVITY',
  },
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return json({ error: 'Método não permitido.' }, 405);

  const authorization = req.headers.get('Authorization') ?? '';
  if (!authorization.toLowerCase().startsWith('bearer ')) {
    return json({ error: 'Entre na sua conta para conversar com o Professor.' }, 401);
  }

  const supabaseUrl = (Deno.env.get('SUPABASE_URL') ?? '').replace(/\/$/, '');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? '';
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
  if (!supabaseUrl || !anonKey || !serviceKey) {
    console.error('professor_token etapa=config_auth_custo');
    return json({
      error: 'Servidor do Professor sem configuração completa.',
      codigo: 'config_auth_custo',
    }, 500);
  }
  const cabService = {
    Authorization: `Bearer ${serviceKey}`,
    apikey: serviceKey,
    'Content-Type': 'application/json',
  };

  const userResponse = await fetch(`${supabaseUrl}/auth/v1/user`, {
    headers: { Authorization: authorization, apikey: anonKey },
  });
  if (!userResponse.ok) {
    return json({ error: 'Sua sessão não foi autorizada para o Professor ao vivo.' }, 401);
  }
  const user = await userResponse.json();
  const email = String(user?.email ?? '').trim().toLowerCase();
  const userId = String(user?.id ?? '').trim();
  if (!userId) {
    return json({ error: 'Sua sessão não foi autorizada para o Professor ao vivo.' }, 401);
  }

  let corpo: Record<string, unknown> = {};
  try {
    const bruto = await req.json();
    if (bruto && typeof bruto === 'object') corpo = bruto as Record<string, unknown>;
  } catch (_) {
    corpo = {};
  }
  const acao = String(corpo.acao ?? 'token').trim().toLowerCase();

  if (acao === 'uso') {
    const sessaoId = String(corpo.sessaoId ?? '').trim();
    const uso = corpo.uso && typeof corpo.uso === 'object'
      ? corpo.uso as Record<string, unknown>
      : {};
    const motivo = String(corpo.motivo ?? 'turno').trim().slice(0, 80);
    const custo = custoUsoUsd(uso);
    const rpcRes = await fetch(
      `${supabaseUrl}/rest/v1/rpc/professor_live_registrar_uso`,
      {
        method: 'POST',
        headers: cabService,
        body: JSON.stringify({
          p_sessao_id: sessaoId,
          p_user_id: userId,
          p_prompt_tokens: Math.max(0, Math.floor(Number(uso.promptTokenCount) || 0)),
          p_cache_tokens: Math.max(0, Math.floor(Number(uso.cachedContentTokenCount) || 0)),
          p_resposta_tokens: Math.max(0, Math.floor(Number(uso.responseTokenCount) || 0)),
          p_pensamento_tokens: Math.max(0, Math.floor(Number(uso.thoughtsTokenCount) || 0)),
          p_total_tokens: Math.max(0, Math.floor(Number(uso.totalTokenCount) || 0)),
          p_detalhes: {
            promptTokensDetails: uso.promptTokensDetails ?? [],
            cacheTokensDetails: uso.cacheTokensDetails ?? [],
            responseTokensDetails: uso.responseTokensDetails ?? [],
          },
          p_custo_usd: custo,
          p_duracao_segundos: Math.min(
            3600,
            Math.max(0, Math.floor(Number(corpo.duracaoSegundos) || 0)),
          ),
          p_motivo: motivo,
        }),
      },
    );
    if (!rpcRes.ok) {
      console.error('professor_uso etapa=rpc_registrar', rpcRes.status);
      return json({ error: 'Uso do Professor não registrado.', codigo: 'rpc_uso' }, 503);
    }
    const registro = await rpcRes.json();
    if (!registro?.ok) {
      return json({ error: 'Sessão do Professor não encontrada.', codigo: 'sessao_uso' }, 404);
    }
    if (registro.alerta) {
      console.warn(
        `professor_live_alerta sessao=${sessaoId} custo_usd=${registro.custo_usd} status=${registro.status}`,
      );
    }
    if (registro.deve_logar) {
      const logRes = await fetch(`${supabaseUrl}/rest/v1/ai_usage_log`, {
        method: 'POST',
        headers: cabService,
        body: JSON.stringify({
          function_name: 'me-explique-token',
          kind: 'live',
          model: 'gemini-live-1',
          trigger_type: 'manual',
          input_units: registro.prompt_tokens ?? 0,
          output_units: registro.resposta_tokens ?? 0,
          cost_usd: registro.custo_usd ?? custo,
          duration_ms: (registro.duracao_segundos ?? 0) * 1000,
          success: registro.status !== 'teto',
          error: registro.status === 'teto' ? 'teto_custo_sessao' : null,
          user_id: userId,
          ref_id: sessaoId,
        }),
      });
      if (!logRes.ok) {
        console.error('professor_uso etapa=ai_usage_log', logRes.status);
      }
    }
    return json({
      ok: true,
      custoUsd: registro.custo_usd,
      alerta: registro.alerta === true,
      teto: registro.teto === true,
      status: registro.status,
    });
  }

  if (acao !== 'token') {
    return json({ error: 'Ação não reconhecida.' }, 400);
  }

  let liberado = ADMIN_EMAILS.has(email);
  if (!liberado) {
    const profileResponse = await fetch(
      `${supabaseUrl}/rest/v1/profiles?id=eq.${encodeURIComponent(userId)}&select=*&limit=10`,
      { headers: cabService },
    );
    if (profileResponse.ok) {
      const rows = await profileResponse.json();
      // profiles nao tem chave primaria no banco atual. Se houver linha
      // duplicada do mesmo id, qualquer linha Premium libera, nunca so
      // a primeira linha sem ordem.
      liberado = Array.isArray(rows) && rows.some((profile) =>
        verdade(profile?.is_premium) || planoPremium(profile?.plano) ||
        planoPremium(profile?.plan) || planoPremium(profile?.assinatura_plano));
    }
    if (!liberado) {
      const id = encodeURIComponent(userId);
      const [assinaturasRes, presentesRes] = await Promise.all([
        fetch(`${supabaseUrl}/rest/v1/asaas_assinaturas?user_id=eq.${id}&select=plano_codigo,status,expires_at`, { headers: cabService }),
        fetch(`${supabaseUrl}/rest/v1/asaas_presentes?user_id=eq.${id}&revogado_em=is.null&select=id&limit=1`, { headers: cabService }),
      ]);
      const assinaturas = assinaturasRes.ok ? await assinaturasRes.json() : [];
      const presentes = presentesRes.ok ? await presentesRes.json() : [];
      const agora = Date.now();
      liberado = (Array.isArray(presentes) && presentes.length > 0) ||
        (Array.isArray(assinaturas) && assinaturas.some((a: Record<string, unknown>) =>
          (a.plano_codigo === 'vitalicio' && a.status === 'ativa') ||
          ((a.plano_codigo === 'mensal' || a.plano_codigo === 'anual') &&
            ['ativa', 'cancel_at_period_end', 'vencida'].includes(String(a.status)) &&
            a.expires_at != null &&
            new Date(String(a.expires_at)).getTime() > agora)));
    }
  }
  if (!liberado) {
    return json({ error: 'O Professor ao vivo é um recurso Premium.' }, 403);
  }

  const alertaCustoUsd = numeroPositivo('PROFESSOR_LIVE_ALERTA_USD', 0.10);
  const tetoCustoUsd = Math.max(
    alertaCustoUsd,
    numeroPositivo('PROFESSOR_LIVE_TETO_SESSAO_USD', 0.15),
  );
  const tetoUsuario24hUsd = numeroPositivo(
    'PROFESSOR_LIVE_TETO_USUARIO_24H_USD',
    1.80,
  );
  const tetoTotal24hUsd = numeroPositivo(
    'PROFESSOR_LIVE_TETO_TOTAL_24H_USD',
    5.00,
  );

  // Teto de gasto antes de reivindicar cota e antes do token nascer.
  // Admin tambem entra na medicao, mas nao e barrado pelo teto diario
  // para Wesley conseguir provar a voz. O teto da sessao vale para ele.
  const gastoRes = await fetch(
    `${supabaseUrl}/rest/v1/rpc/professor_live_gasto_24h`,
    {
      method: 'POST',
      headers: cabService,
      body: JSON.stringify({ p_user_id: userId }),
    },
  );
  if (!gastoRes.ok) {
    console.error('professor_token etapa=rpc_gasto', gastoRes.status);
    return json({
      error: 'Controle de custo do Professor indisponível no servidor.',
      codigo: 'rpc_gasto',
    }, 503);
  }
  const gasto = await gastoRes.json();
  const gastoUsuario = Number(gasto?.usuario_usd) || 0;
  const gastoTotal = Number(gasto?.total_usd) || 0;
  if (!ADMIN_EMAILS.has(email) &&
      (gastoUsuario >= tetoUsuario24hUsd || gastoTotal >= tetoTotal24hUsd)) {
    console.warn(
      `professor_live_teto_dia usuario_usd=${gastoUsuario} total_usd=${gastoTotal}`,
    );
    return json({
      error: 'O teto de custo do Professor foi atingido por hoje. Tente de novo amanhã.',
      codigo: 'teto_custo_dia',
    }, 429);
  }

  if (!ADMIN_EMAILS.has(email)) {
    const limiteBruto = Number(Deno.env.get('IA_LIMITE_PROFESSOR'));
    const limite = Number.isFinite(limiteBruto) && limiteBruto > 0
      ? Math.floor(limiteBruto)
      : 12;
    let coube: unknown = null;
    try {
      const cotaRes = await fetch(`${supabaseUrl}/rest/v1/rpc/reivindicar_ia`, {
        method: 'POST',
        headers: cabService,
        body: JSON.stringify({
          p_user_id: userId,
          p_recurso: 'professor',
          p_limite: limite,
        }),
      });
      if (cotaRes.ok) coube = await cotaRes.json();
    } catch (_) {}
    if (coube === false) {
      return json({ error: 'Limite de conversas de hoje atingido.' }, 429);
    }
    if (coube !== true) {
      console.error('professor_token etapa=rpc_reivindicar_ia');
      return json({ error: 'Cota do Professor indisponível no servidor.', codigo: 'rpc_reivindicar_ia' }, 503);
    }
  }

  const geminiKey = (Deno.env.get('GEMINI_API_KEY') ??
    Deno.env.get('GEMINI_LIVE_API_KEY') ??
    Deno.env.get('GEMINI_API_LIVE_PROFESSOR') ??
    '').trim().replace(/^"|"$/g, '');
  if (!geminiKey) {
    console.error('professor_token etapa=chave_gemini_ausente');
    return json({ error: 'Chave do Gemini Live não configurada no servidor.', codigo: 'chave_gemini_ausente' }, 500);
  }

  const sessaoId = crypto.randomUUID();
  const sessaoRes = await fetch(`${supabaseUrl}/rest/v1/professor_live_sessoes`, {
    method: 'POST',
    headers: { ...cabService, Prefer: 'return=minimal' },
    body: JSON.stringify({
      id: sessaoId,
      user_id: userId,
      modelo: 'gemini-live-1',
      status: 'aberta',
      limite_segundos: LIMITE_SEGUNDOS,
      alerta_usd: alertaCustoUsd,
      teto_usd: tetoCustoUsd,
    }),
  });
  if (!sessaoRes.ok) {
    console.error('professor_token etapa=sessao_custo', sessaoRes.status);
    return json({
      error: 'Controle de custo do Professor indisponível no servidor.',
      codigo: 'sessao_custo',
    }, 503);
  }

  const agora = Date.now();
  const tokenResponse = await fetch(
    'https://generativelanguage.googleapis.com/v1beta/auth_tokens',
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': geminiKey,
      },
      body: JSON.stringify({
        uses: 1,
        expireTime: new Date(agora + LIMITE_SEGUNDOS * 1000).toISOString(),
        newSessionExpireTime: new Date(agora + 2 * 60 * 1000).toISOString(),
        bidiGenerateContentSetup: setupEconomico,
      }),
    },
  );

  if (!tokenResponse.ok) {
    console.error('Gemini auth_tokens recusou', tokenResponse.status);
    await fetch(
      `${supabaseUrl}/rest/v1/professor_live_sessoes?id=eq.${sessaoId}`,
      {
        method: 'PATCH',
        headers: { ...cabService, Prefer: 'return=minimal' },
        body: JSON.stringify({
          status: 'falha_token',
          motivo: `gemini_auth_tokens_${tokenResponse.status}`,
          encerrada_em: new Date().toISOString(),
          atualizado_em: new Date().toISOString(),
        }),
      },
    ).catch(() => null);
    return json({ error: 'Não foi possível autorizar a sessão ao vivo agora.', codigo: 'gemini_auth_tokens' }, 502);
  }
  const tokenData = await tokenResponse.json();
  const token = String(tokenData?.name ?? '').trim();
  if (!token) {
    return json({ error: 'Não foi possível autorizar a sessão ao vivo agora.', codigo: 'gemini_auth_tokens' }, 502);
  }

  return json({
    token,
    modelo: MODELO,
    ephemeral: true,
    setup: setupEconomico,
    sessaoId,
    limiteSegundos: LIMITE_SEGUNDOS,
    alertaCustoUsd,
    tetoCustoUsd,
  });
});
