// Audioaula pedida pelo Chat Juridico e pelo Horus, decisao de
// Wesley em 2026-12-23. Regras 544 e 545, simulacao aprovada:
// plano mensal ativo tem 5 audioaulas novas por mes, tema ja no
// cache volta pronto na hora e nao gasta limite, tema fora de
// Direito ou pedido de trabalho pronto e recusado por lista
// simples nomeada abaixo. Quem gera e o vigia do Muse, esta
// funcao so confere sessao e plano, conta o uso e enfileira.
// Correcao 2026-12-23, pedidos art 67 CP e art 89 CP presos na
// fila: artigo de codigo ja narrado na Lei Seca, com audio_url
// real gravado em vade_mecum_artigos e provado no R2, volta
// pronto na hora com o player, sem gastar limite e sem gerar
// de novo. A URL nunca e montada por padrao inventado, ela vem
// da linha do artigo no banco. Artigo do codigo ainda sem
// audio entra na fila como tema novo, artigo que nao existe
// no codigo e recusado sem gastar limite.
// JWT obrigatorio, dono vem da sessao, nunca do corpo.
// Service role so no servidor, nenhum segredo neste codigo.
// Body: { tema, origem: "chat" | "horus" }

import { createClient } from "npm:@supabase/supabase-js@2";

// deno-lint-ignore no-explicit-any
type Json = any;

const LIMITE_MENSAL = 5;
const PLANOS_PREMIUM = ["mensal", "anual", "vitalicio", "premium"];

// Lista nomeada de recusa 1: trabalho pronto para entregar.
const TRABALHO_PRONTO = [
  "faca meu trabalho",
  "faz meu trabalho",
  "trabalho pronto",
  "faca meu tcc",
  "tcc pronto",
  "monografia pronta",
  "faca minha redacao",
  "redacao pronta",
  "responda minha prova",
  "respostas da prova",
  "gabarito da prova",
];

// Lista nomeada de recusa 2: tema de Direito precisa casar com
// pelo menos um termo juridico. Sem casamento, fora de Direito.
const TERMOS_DIREITO = [
  "direito", "lei", "leis", "artigo", "crime", "criminal", "penal",
  "civil", "contrato", "processo", "processual", "constituicao",
  "constitucional", "codigo", "sumula", "jurisprudencia", "tribunal",
  "juiz", "advogado", "advocacia", "pena", "prisao", "indenizacao",
  "trabalhista", "trabalho", "tributo", "imposto", "familia",
  "heranca", "posse", "propriedade", "usucapiao", "legitima defesa",
  "boa fe", "responsabilidade", "licitacao", "administrativo",
  "consumidor", "previdenciario", "eleitoral", "oab", "concurso",
  "mandado", "habeas", "liminar", "recurso", "sentenca", "acordao",
  "dano moral", "dano material", "guarda", "pensao", "divorcio",
  "inventario", "testamento", "fianca", "flagrante", "inquerito",
  "denuncia", "reclamacao", "verbas", "ferias", "salario", "fgts",
  "aposentadoria", "beneficio", "inss", "empresa", "sociedade",
  "falencia", "recuperacao judicial", "imovel", "aluguel", "condominio",
  "transito", "multa", "detran", "ambiental", "urbanistico",
  "estatuto", "decreto", "medida provisoria", "emenda", "principio",
  "excludente", "culpa", "dolo", "prescricao", "decadencia",
  "obrigacao", "credito", "divida", "execucao", "penhora",
];

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function responder(corpo: Json, status = 200): Response {
  return new Response(JSON.stringify(corpo), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function env(nome: string): string {
  return (Deno.env.get(nome) ?? "").trim();
}

/// Chave normalizada do tema, mesma regra do cache e do vigia:
/// minusculas, sem acento, so letra numero e espaco simples.
export function temaChave(tema: string): string {
  return tema
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, " ")
    .trim()
    .replace(/\s+/g, " ")
    .slice(0, 200);
}

/// Codigos com audio Lei Seca no banco, conferidos em
/// 2026-12-23 em vade_mecum_leis e vade_mecum_artigos, 22
/// codigos, CP com 429 artigos narrados e os demais de 3 a
/// 205. Slug e o da lei no banco, apelidos ja normalizados
/// sem acento. Quem decide se o artigo esta pronto e o
/// audio_url da linha do artigo, nunca esta lista sozinha.
const CODIGOS_LEI_SECA: Record<string, { nome: string; apelidos: string[] }> =
  {
    cp: { nome: "Código Penal", apelidos: ["codigo penal", "cp"] },
    cpp: {
      nome: "Código de Processo Penal",
      apelidos: ["codigo de processo penal", "processo penal", "cpp"],
    },
    cpc: {
      nome: "Código de Processo Civil",
      apelidos: ["codigo de processo civil", "processo civil", "cpc"],
    },
    cc: { nome: "Código Civil", apelidos: ["codigo civil", "cc"] },
    cf: {
      nome: "Constituição Federal",
      apelidos: ["constituicao federal", "constituicao", "cf88", "cf"],
    },
    clt: {
      nome: "Consolidação das Leis do Trabalho",
      apelidos: ["consolidacao das leis do trabalho", "clt"],
    },
    cdc: {
      nome: "Código de Defesa do Consumidor",
      apelidos: [
        "codigo de defesa do consumidor",
        "defesa do consumidor",
        "cdc",
      ],
    },
    ctn: {
      nome: "Código Tributário Nacional",
      apelidos: ["codigo tributario nacional", "codigo tributario", "ctn"],
    },
    ctb: {
      nome: "Código de Trânsito Brasileiro",
      apelidos: [
        "codigo de transito brasileiro",
        "codigo de transito",
        "ctb",
      ],
    },
    ce: { nome: "Código Eleitoral", apelidos: ["codigo eleitoral", "ce"] },
    cba: {
      nome: "Código Brasileiro de Aeronáutica",
      apelidos: ["codigo brasileiro de aeronautica", "cba"],
    },
    ccom: { nome: "Código Comercial", apelidos: ["codigo comercial", "ccom"] },
    cpm: {
      nome: "Código Penal Militar",
      apelidos: ["codigo penal militar", "cpm"],
    },
    cppm: {
      nome: "Código de Processo Penal Militar",
      apelidos: [
        "codigo de processo penal militar",
        "processo penal militar",
        "cppm",
      ],
    },
    cpi: {
      nome: "Código de Propriedade Industrial",
      apelidos: ["codigo de propriedade industrial", "cpi"],
    },
    ca: { nome: "Código de Águas", apelidos: ["codigo de aguas", "ca"] },
    cbt: {
      nome: "Código Brasileiro de Telecomunicações",
      apelidos: ["codigo brasileiro de telecomunicacoes", "cbt"],
    },
    cdm: { nome: "Código de Minas", apelidos: ["codigo de minas", "cdm"] },
    cflorestal: {
      nome: "Código Florestal",
      apelidos: ["codigo florestal", "cflorestal"],
    },
    cpesca: { nome: "Código de Pesca", apelidos: ["codigo de pesca", "cpesca"] },
    ccaca: { nome: "Código de Caça", apelidos: ["codigo de caca", "ccaca"] },
    cdus: {
      nome: "Código de Defesa do Usuário",
      apelidos: ["codigo de defesa do usuario", "cdus"],
    },
  };

export interface ArtigoCodigoPedido {
  slug: string;
  nomeCodigo: string;
  numero: string;
  numeroBase: string;
  variantes: string[];
  chaveCanonica: string;
}

/// Reconhece pedido de artigo de codigo, padroes reais do
/// Wesley e variacoes: art 67 cp, quero sobre art 89 cp,
/// artigo 121-A do Codigo Penal, art. 5 da Constituicao,
/// cp artigo 25. Apelido mais longo vence, codigo penal
/// militar nunca vira codigo penal. Sem art ou artigo e sem
/// codigo nomeado, nao e pedido de artigo e volta null.
export function artigoDeCodigoDoTema(
  chave: string,
): ArtigoCodigoPedido | null {
  const m = chave.match(
    /\b(?:art|artigo)\s*(\d{1,4})(?:\s+([a-z]))?(?=\s|$)/,
  );
  if (!m) return null;
  const comEspacos = " " + chave + " ";
  let achado: { slug: string; apelido: string } | null = null;
  for (const [slug, codigo] of Object.entries(CODIGOS_LEI_SECA)) {
    for (const apelido of codigo.apelidos) {
      if (!comEspacos.includes(" " + apelido + " ")) continue;
      if (!achado || apelido.length > achado.apelido.length) {
        achado = { slug, apelido };
      }
    }
  }
  if (!achado) return null;
  const base = String(parseInt(m[1], 10));
  const letra = (m[2] ?? "").toUpperCase();
  const numero = letra ? `${base}-${letra}` : base;
  // Variantes reais do numero no banco: puro, com letra e
  // milhar com ponto, como 1.000 no Codigo Civil.
  const comPonto = base.length === 4
    ? base[0] + "." + base.slice(1)
    : base;
  const variantes = [...new Set([
    numero,
    base,
    comPonto,
    letra ? `${comPonto}-${letra}` : comPonto,
  ])];
  return {
    slug: achado.slug,
    nomeCodigo: CODIGOS_LEI_SECA[achado.slug].nome,
    numero,
    numeroBase: base,
    variantes,
    chaveCanonica: `art ${numero.toLowerCase().replace("-", " ")} ${achado.slug}`,
  };
}

/// Inicio do mes corrente em America/Sao_Paulo, UTC menos 3.
function inicioDoMes(): string {
  const agoraSp = new Date(Date.now() - 3 * 60 * 60 * 1000);
  const ano = agoraSp.getUTCFullYear();
  const mes = agoraSp.getUTCMonth();
  return new Date(Date.UTC(ano, mes, 1, 3, 0, 0)).toISOString();
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return responder({ erro: "metodo_nao_permitido" }, 405);
  }
  try {
    const chaveServico = env("SUPABASE_SERVICE_ROLE_KEY") ||
      env("SERVICE_ROLE_KEY");
    const tokenSessao = (req.headers.get("authorization") ?? "")
      .replace(/^Bearer\s+/i, "").trim();
    if (!chaveServico || !tokenSessao) {
      return responder({ erro: "sem_sessao" }, 401);
    }
    const supa = createClient(env("SUPABASE_URL"), chaveServico, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: quem, error: erroQuem } = await supa.auth.getUser(
      tokenSessao,
    );
    const userId = quem?.user?.id ?? "";
    if (erroQuem || !userId) {
      return responder({ erro: "sem_sessao" }, 401);
    }

    const corpo: Json = await req.json().catch(() => ({}));
    const tema = String(corpo?.tema ?? "").trim().slice(0, 300);
    const origem = corpo?.origem === "horus" ? "horus" : "chat";
    const chave = temaChave(tema);
    if (tema.length < 3 || chave.length < 3) {
      return responder({ erro: "tema_curto" }, 400);
    }

    // Plano: profiles is_premium e plano, ou admin.
    const { data: perfil } = await supa
      .from("profiles")
      .select("is_premium, plano, perfil_tipos, categoria_perfil")
      .eq("id", userId)
      .maybeSingle();
    const tipos: string[] = Array.isArray(perfil?.perfil_tipos)
      ? perfil.perfil_tipos.map((t: unknown) => String(t).toLowerCase())
      : [];
    const admin = tipos.includes("admin") ||
      String(perfil?.categoria_perfil ?? "").toLowerCase() === "admin";
    const premium = perfil?.is_premium === true &&
      PLANOS_PREMIUM.includes(
        String(perfil?.plano ?? "").trim().toLowerCase(),
      );
    if (!admin && !premium) {
      return responder(
        { erro: "sem_plano", mensagem: "Audioaula pedida e do plano pago." },
        403,
      );
    }
    const limite = admin ? null : LIMITE_MENSAL;

    // Uso do mes: pedidos novos que gastaram limite. Cache nao gasta.
    const { count: usadosBruto, error: erroUso } = await supa
      .from("audioaula_pedidos")
      .select("id", { count: "exact", head: true })
      .eq("user_id", userId)
      .eq("gastou_limite", true)
      .gte("criado_em", inicioDoMes());
    if (erroUso) throw erroUso;
    const usados = usadosBruto ?? 0;

    // Artigo de codigo ja narrado na Lei Seca volta pronto na
    // hora, sem gastar limite, correcao dos pedidos art 67 CP
    // e art 89 CP presos na fila em 2026-12-23. O audio_url
    // vem da linha real do artigo em vade_mecum_artigos,
    // provado no R2, nunca de padrao de URL montado aqui.
    const artigoCodigo = artigoDeCodigoDoTema(chave);
    if (artigoCodigo) {
      const { data: lei } = await supa
        .from("vade_mecum_leis")
        .select("id, nome")
        .eq("slug", artigoCodigo.slug)
        .maybeSingle();
      if (lei?.id) {
        const { data: linhas } = await supa
          .from("vade_mecum_artigos")
          .select(
            "numero, epigrafe, audio_url, audio_roteiro, " +
              "audio_ideia_central, audio_exemplo",
          )
          .eq("lei_id", lei.id)
          .in("numero", artigoCodigo.variantes)
          .limit(10);
        const doArtigo = (linhas ?? []).filter(
          (l: Json) =>
            String(l.numero).replace(".", "") === artigoCodigo.numero ||
            (!artigoCodigo.numero.includes("-") &&
              String(l.numero).replace(".", "") ===
                artigoCodigo.numeroBase),
        );
        const comAudio = doArtigo.find(
          (l: Json) => String(l.audio_url ?? "").startsWith("https://"),
        );
        if (comAudio) {
          const epigrafe = String(comAudio.epigrafe ?? "").trim();
          const temaPronto =
            `Artigo ${artigoCodigo.numero} do ${artigoCodigo.nomeCodigo}` +
            (epigrafe ? `, ${epigrafe}` : "");
          const estudo = {
            fonte: "lei_seca",
            slug: artigoCodigo.slug,
            numero: artigoCodigo.numero,
            epigrafe,
            ideia_central: String(comAudio.audio_ideia_central ?? ""),
          };
          // Cache canonico para o vigia e pedidos seguintes
          // acharem pelo tema_chave, sem gerar de novo.
          await supa.from("audioaula_cache").upsert({
            tema_chave: artigoCodigo.chaveCanonica,
            tema: temaPronto,
            audio_url: comAudio.audio_url,
            transcricao: String(comAudio.audio_roteiro ?? ""),
            estudo,
          }, { onConflict: "tema_chave" });
          const { data: pronto, error: erroPronto } = await supa
            .from("audioaula_pedidos")
            .insert({
              user_id: userId,
              tema: temaPronto,
              tema_chave: artigoCodigo.chaveCanonica,
              origem,
              estado: "pronto",
              etapa: "pronto",
              audio_url: comAudio.audio_url,
              transcricao: String(comAudio.audio_roteiro ?? "") || null,
              estudo,
              gastou_limite: false,
              pronto_em: new Date().toISOString(),
            })
            .select("id, estado, audio_url")
            .maybeSingle();
          if (erroPronto) throw erroPronto;
          return responder({
            ok: true,
            id: pronto?.id,
            estado: "pronto",
            posicao: 0,
            cache: true,
            fonte: "lei_seca",
            tema: temaPronto,
            audio_url: pronto?.audio_url,
            transcricao: String(comAudio.audio_roteiro ?? ""),
            estudo,
            limite,
            usados,
          });
        }
        if (doArtigo.length === 0) {
          // Artigo nao existe neste codigo, recusa honesta
          // registrada sem gastar limite, sem entrar na fila.
          const motivo =
            `Artigo ${artigoCodigo.numero} nao encontrado no ${artigoCodigo.nomeCodigo}. Confira o numero e o codigo e peca de novo.`;
          const { data: recusado } = await supa
            .from("audioaula_pedidos")
            .insert({
              user_id: userId,
              tema,
              tema_chave: artigoCodigo.chaveCanonica,
              origem,
              estado: "recusado",
              etapa: "recusado",
              motivo_recusa: motivo,
              gastou_limite: false,
            })
            .select("id, estado")
            .maybeSingle();
          return responder({
            ok: false,
            erro: "artigo_nao_encontrado",
            id: recusado?.id ?? null,
            estado: "recusado",
            posicao: 0,
            limite,
            usados,
            motivo,
          }, 422);
        }
        // Artigo existe e ainda nao tem audio, cai no fluxo
        // normal abaixo como tema novo da fila do vigia, com
        // tema canonico para nao duplicar variacoes do pedido.
      }
    }

    // Recusa por lista nomeada, registrada sem gastar limite.
    const trabalhoPronto = TRABALHO_PRONTO.some((t) => chave.includes(t));
    // Artigo de codigo reconhecido e tema de Direito mesmo
    // escrito curto, como art 67 cp, sem termo da lista.
    const chavePedido = artigoCodigo?.chaveCanonica ?? chave;
    const temaPedido = artigoCodigo
      ? `Artigo ${artigoCodigo.numero} do ${artigoCodigo.nomeCodigo}`
      : tema;
    const temaDireito = artigoCodigo !== null ||
      TERMOS_DIREITO.some((t) =>
        (" " + chave + " ").includes(" " + t) || chave.includes(t)
      );
    if (trabalhoPronto || !temaDireito) {
      const motivo = trabalhoPronto
        ? "Nao faco trabalho pronto para entregar, mas explico o tema em audioaula."
        : "Tema fora de Direito, audioaula pedida e so de tema juridico.";
      const { data: recusado } = await supa
        .from("audioaula_pedidos")
        .insert({
          user_id: userId,
          tema: temaPedido,
          tema_chave: chavePedido,
          origem,
          estado: "recusado",
          etapa: "recusado",
          motivo_recusa: motivo,
          gastou_limite: false,
        })
        .select("id, estado")
        .maybeSingle();
      return responder({
        ok: false,
        erro: trabalhoPronto ? "trabalho_pronto" : "fora_de_direito",
        id: recusado?.id ?? null,
        estado: "recusado",
        posicao: 0,
        limite,
        usados,
        motivo,
      }, 422);
    }

    // Cache: tema pronto volta na hora, sem gastar limite.
    const { data: cache } = await supa
      .from("audioaula_cache")
      .select("tema, audio_url, transcricao, estudo")
      .eq("tema_chave", chavePedido)
      .maybeSingle();
    if (cache?.audio_url) {
      const { data: pronto, error: erroPronto } = await supa
        .from("audioaula_pedidos")
        .insert({
          user_id: userId,
          tema: cache.tema || temaPedido,
          tema_chave: chavePedido,
          origem,
          estado: "pronto",
          etapa: "pronto",
          audio_url: cache.audio_url,
          transcricao: cache.transcricao || null,
          estudo: cache.estudo ?? null,
          gastou_limite: false,
          pronto_em: new Date().toISOString(),
        })
        .select("id, estado, audio_url")
        .maybeSingle();
      if (erroPronto) throw erroPronto;
      return responder({
        ok: true,
        id: pronto?.id,
        estado: "pronto",
        posicao: 0,
        cache: true,
        tema: cache.tema || temaPedido,
        audio_url: pronto?.audio_url,
        transcricao: cache.transcricao || "",
        estudo: cache.estudo ?? null,
        limite,
        usados,
      });
    }

    // Pedido ativo do mesmo tema nao duplica nem gasta de novo.
    const { data: ativo } = await supa
      .from("audioaula_pedidos")
      .select("id, estado, criado_em")
      .eq("user_id", userId)
      .eq("tema_chave", chavePedido)
      .in("estado", ["recebido", "verificando", "gerando"])
      .order("criado_em", { ascending: true })
      .limit(1)
      .maybeSingle();
    if (ativo?.id) {
      const { count: naFrente } = await supa
        .from("audioaula_pedidos")
        .select("id", { count: "exact", head: true })
        .in("estado", ["recebido", "verificando", "gerando"])
        .lt("criado_em", ativo.criado_em);
      return responder({
        ok: true,
        id: ativo.id,
        estado: ativo.estado,
        posicao: (naFrente ?? 0) + 1,
        ja_na_fila: true,
        limite,
        usados,
      });
    }

    // Limite mensal de temas novos, simulacao de 5 no mensal ativo.
    if (limite !== null && usados >= limite) {
      return responder({
        ok: false,
        erro: "limite_mensal",
        estado: null,
        posicao: 0,
        limite,
        usados,
        mensagem:
          "Limite de 5 audioaulas novas neste mes atingido, tema ja pronto continua liberado.",
      }, 429);
    }

    const { data: novo, error: erroNovo } = await supa
      .from("audioaula_pedidos")
      .insert({
        user_id: userId,
        tema: temaPedido,
        tema_chave: chavePedido,
        origem,
        estado: "recebido",
        etapa: "recebido",
        gastou_limite: true,
      })
      .select("id, estado, criado_em")
      .maybeSingle();
    if (erroNovo) {
      if (String(erroNovo.code) === "23505") {
        return responder({ ok: true, ja_na_fila: true, limite, usados });
      }
      throw erroNovo;
    }
    const { count: naFrente } = await supa
      .from("audioaula_pedidos")
      .select("id", { count: "exact", head: true })
      .in("estado", ["recebido", "verificando", "gerando"])
      .lt("criado_em", novo.criado_em);
    return responder({
      ok: true,
      id: novo.id,
      estado: novo.estado,
      posicao: (naFrente ?? 0) + 1,
      limite,
      usados: usados + 1,
      restantes: limite === null ? null : limite - usados - 1,
    }, 201);
  } catch (e) {
    console.error("audioaula-pedido erro", String(e).slice(0, 300));
    return responder({ erro: "erro_interno" }, 500);
  }
});
