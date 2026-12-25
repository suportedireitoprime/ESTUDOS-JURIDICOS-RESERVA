// Parser puro da Resenha Diaria do Portal da Legislacao da
// Presidencia. Sem rede e sem segredo: recebe o HTML do mes e
// devolve os atos. Testado em radar-resenha/tests/parser.test.mjs.
//
// Fonte oficial: portaldalegislacao.presidencia.gov.br, pagina
// mensal com tabela Data de Publicacao no D.O.U. x Atos Publicados.
// Nada aqui inventa ato: linha sem data ou sem tipo conhecido e
// descartada, e dia sem edicao simplesmente nao gera linha.

export interface AtoResenha {
  tipo_ato: string;
  numero_ato: string;
  ementa: string;
  url: string;
  data_publicacao: string;
  data_dou: string;
}

const MESES: Record<string, number> = {
  janeiro: 1,
  fevereiro: 2,
  marco: 3,
  abril: 4,
  maio: 5,
  junho: 6,
  julho: 7,
  agosto: 8,
  setembro: 9,
  outubro: 10,
  novembro: 11,
  dezembro: 12,
};

export const NOMES_MESES = [
  "janeiro", "fevereiro", "marco", "abril", "maio", "junho",
  "julho", "agosto", "setembro", "outubro", "novembro", "dezembro",
];

export function urlResenhaMes(ano: number, mes: number): string {
  const mm = String(mes).padStart(2, "0");
  return `https://portaldalegislacao.presidencia.gov.br/pages/resenha/${ano}-${mm}-${NOMES_MESES[mes - 1]}.html`;
}

/// Decodifica pelo charset declarado no cabecalho ou no meta da
/// pagina. Pagina antiga do Planalto pode vir em windows-1252:
/// ler como UTF-8 quebra numero, acento e o sinal ordinal, e o
/// upsert ignorando duplicado nunca corrigia o registro quebrado.
/// Se UTF-8 produzir caractere de substituicao, tenta windows-1252.
export function decodificarHtmlResenha(
  bytes: Uint8Array,
  contentType = "",
): string {
  const inicio = new TextDecoder("ascii").decode(bytes.slice(0, 4096));
  const declarado =
    contentType.match(/charset\s*=\s*["']?([a-z0-9._-]+)/i)?.[1] ??
      inicio.match(/charset\s*=\s*["']?([a-z0-9._-]+)/i)?.[1] ??
      "utf-8";
  const normalizado = declarado.toLowerCase()
    .replace(/^iso-8859-1$/, "windows-1252")
    .replace(/^latin1$/, "windows-1252");
  let texto: string;
  try {
    texto = new TextDecoder(normalizado).decode(bytes);
  } catch (_) {
    texto = new TextDecoder("windows-1252").decode(bytes);
  }
  if (texto.includes("\uFFFD") && normalizado !== "windows-1252") {
    const reserva = new TextDecoder("windows-1252").decode(bytes);
    if (!reserva.includes("\uFFFD")) return reserva;
  }
  return texto;
}

function semAcento(texto: string): string {
  return texto.normalize("NFD").replace(/[\u0300-\u036f]/g, "");
}

export function decodificarEntidades(texto: string): string {
  return texto
    .replace(/&nbsp;/gi, " ")
    .replace(/&amp;/gi, "&")
    .replace(/&lt;/gi, "<")
    .replace(/&gt;/gi, ">")
    .replace(/&quot;/gi, '"')
    .replace(/&#0?39;|&apos;/gi, "'")
    .replace(/&#(\d+);/g, (_, n) => String.fromCodePoint(Number(n)))
    .replace(/&#x([0-9a-f]+);/gi, (_, n) =>
      String.fromCodePoint(parseInt(n, 16)));
}

export function textoLimpo(html: string): string {
  return decodificarEntidades(
    html
      .replace(/<script[\s\S]*?<\/script>/gi, " ")
      .replace(/<style[\s\S]*?<\/style>/gi, " ")
      .replace(/<[^>]+>/g, " "),
  ).replace(/\s+/g, " ").trim();
}

/// "28 de novembro de 2025 - Edicao extra" vira "2025-11-28".
export function dataDouDeTexto(texto: string): string | null {
  const m = semAcento(texto.toLowerCase()).match(
    /(\d{1,2})\s+de\s+([a-z]+)\s+de\s+(\d{4})/,
  );
  if (!m) return null;
  const mes = MESES[m[2]];
  if (!mes) return null;
  return `${m[3]}-${String(mes).padStart(2, "0")}-${
    String(Number(m[1])).padStart(2, "0")
  }`;
}

const TIPOS = [
  "Emenda Constitucional",
  "Lei Complementar",
  "Medida Provisoria",
  "Decreto-Lei",
  "Lei",
  "Decreto",
  "Mensagem de Veto Total",
  "Mensagem de Veto",
  "Portaria",
  "Resolucao",
  "Instrucao Normativa",
];

const TIPO_CANONICO: Record<string, string> = {
  "Medida Provisoria": "Medida Provisória",
  "Resolucao": "Resolução",
  "Instrucao Normativa": "Instrução Normativa",
};

/// Um ato da celula: "Lei nº 15.275, de 26.11.2025 - Cria a Rota...".
export function atoDeTexto(
  texto: string,
  dataDou: string,
  url: string,
): AtoResenha | null {
  const limpo = texto.replace(/\s+/g, " ").trim();
  const sem = semAcento(limpo);
  for (const tipo of TIPOS) {
    if (!sem.startsWith(tipo + " ")) continue;
    const resto = limpo.slice(tipo.length).trim();
    const m = resto.match(
      /^n[ºo°.]?\s*([\d.]+(?:-[A-Za-z])?)(?:,\s*de\s+(\d{1,2})\.(\d{1,2})\.(\d{4}))?\s*[-–—]\s*(.+)$/,
    );
    if (!m) return null;
    const tipoCanonico = TIPO_CANONICO[tipo] ?? tipo;
    const dataAto = m[2]
      ? `${m[4]}-${m[3].padStart(2, "0")}-${m[2].padStart(2, "0")}`
      : dataDou;
    // A fonte ja publicou numero com digito a mais, Decreto
    // 13.2112 apontando para d13212.htm em 2026-12-23. O link
    // oficial manda: numero divergente do arquivo vira o do link.
    let numeroLimpo = m[1];
    const numeroUrl = url.match(/\/[a-z]+(\d+)\.htm/i)?.[1] ?? "";
    if (numeroUrl && numeroLimpo.replace(/\D/g, "") !== numeroUrl) {
      numeroLimpo = numeroUrl.replace(/\B(?=(\d{3})+(?!\d))/g, ".");
    }
    const numero = m[2]
      ? `${tipoCanonico} nº ${numeroLimpo}, de ${m[2]}.${m[3]}.${m[4]}`
      : `${tipoCanonico} nº ${numeroLimpo}`;
    return {
      tipo_ato: tipoCanonico,
      numero_ato: numero,
      ementa: m[5].trim(),
      url,
      data_publicacao: dataAto,
      data_dou: dataDou,
    };
  }
  return null;
}

export function parseResenhaHtml(html: string, baseUrl: string): AtoResenha[] {
  const atos: AtoResenha[] = [];
  const vistos = new Set<string>();
  const linhas = html.match(/<tr[\s\S]*?<\/tr>/gi) ?? [];
  for (const linha of linhas) {
    const celulas = [...linha.matchAll(/<td[^>]*>([\s\S]*?)<\/td>/gi)]
      .map((m) => m[1]);
    if (celulas.length < 2) continue;
    const dataDou = dataDouDeTexto(textoLimpo(celulas[0]));
    if (!dataDou) continue;
    // Portal novo separa atos com <br>, Planalto classico com <p>
    // e fonte aninhada. Os dois formatos sao a mesma resenha.
    for (const trecho of celulas[1].split(/<br\s*\/?>|<p[\s>]/i)) {
      const href = trecho.match(/href\s*=\s*"([^"]+)"/i)?.[1] ?? "";
      let url = "";
      if (href) {
        try {
          url = new URL(decodificarEntidades(href), baseUrl).href;
        } catch (_) {
          url = "";
        }
      }
      const ato = atoDeTexto(textoLimpo(trecho), dataDou, url);
      if (!ato) continue;
      const chave = `${ato.numero_ato}|${ato.data_dou}`;
      if (vistos.has(chave)) continue;
      vistos.add(chave);
      atos.push(ato);
    }
  }
  return atos;
}
