// Parte de pilulas.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar pilulas.dart.

part of 'pilulas.dart';

/// Catálogo de 138 leis, gerado de lib/catalogo_leis.dart, que veio
/// do LEIS_CATALOG real. Não editar à mão, gerar de novo da fonte.
const catalogoLeisPilulas = <LeiPilulas>[
  LeiPilulas(
      id: "cf88",
      nome: "Constituição Federal de 1988",
      sigla: "CF/88",
      descricao: "Constituição Cidadã de 1988",
      tipo: "constituicao",
      cor: Color(0xFFFACC15),
      tags: [
        "constituição",
        "carta magna",
        "direitos fundamentais",
        "CRFB",
        "garantias",
        "emenda constitucional",
        "república federativa"
      ]),
  LeiPilulas(
      id: "cf1969",
      nome: "Constituição de 1967 (EC 01/1969)",
      sigla: "EC 01/69",
      descricao: "Constituição da República com redação da EC nº 1/1969",
      tipo: "constituicao",
      cor: Color(0xFFD97706),
      tags: ["constituição", "histórica", "1969", "regime militar"]),
  LeiPilulas(
      id: "cf1967",
      nome: "Constituição de 1967",
      sigla: "CF/1967",
      descricao: "Constituição do Brasil de 1967",
      tipo: "constituicao",
      cor: Color(0xFFD97706),
      tags: ["constituição", "histórica", "1967", "regime militar"]),
  LeiPilulas(
      id: "cf1946",
      nome: "Constituição de 1946",
      sigla: "CF/1946",
      descricao: "Constituição dos Estados Unidos do Brasil de 1946",
      tipo: "constituicao",
      cor: Color(0xFFB45309),
      tags: ["constituição", "histórica", "1946", "redemocratização"]),
  LeiPilulas(
      id: "cf1937",
      nome: "Constituição de 1937 (Polaca)",
      sigla: "CF/1937",
      descricao: "Constituição de 1937 (Estado Novo / Getúlio Vargas)",
      tipo: "constituicao",
      cor: Color(0xFFB45309),
      tags: [
        "constituição",
        "histórica",
        "1937",
        "estado novo",
        "getulio vargas"
      ]),
  LeiPilulas(
      id: "cf1934",
      nome: "Constituição de 1934",
      sigla: "CF/1934",
      descricao: "Constituição dos Estados Unidos do Brasil de 1934",
      tipo: "constituicao",
      cor: Color(0xFF92400E),
      tags: [
        "constituição",
        "histórica",
        "1934",
        "voto feminino",
        "direitos sociais"
      ]),
  LeiPilulas(
      id: "cf1891",
      nome: "Constituição de 1891",
      sigla: "CF/1891",
      descricao: "Primeira Constituição Republicana do Brasil",
      tipo: "constituicao",
      cor: Color(0xFF92400E),
      tags: [
        "constituição",
        "histórica",
        "1891",
        "primeira república",
        "república velha"
      ]),
  LeiPilulas(
      id: "cf1824",
      nome: "Constituição Imperial de 1824",
      sigla: "CF/1824",
      descricao: "Constituição Política do Império do Brasil de 1824",
      tipo: "constituicao",
      cor: Color(0xFF78350F),
      tags: [
        "constituição",
        "histórica",
        "1824",
        "império",
        "dom pedro i",
        "poder moderador"
      ]),
  LeiPilulas(
      id: "cp",
      nome: "Código Penal",
      sigla: "CP",
      descricao: "Decreto-Lei nº 2.848/1940",
      tipo: "codigo",
      cor: Color(0xFFEF4444),
      tags: [
        "crime",
        "pena",
        "homicídio",
        "furto",
        "roubo",
        "estelionato",
        "penal"
      ]),
  LeiPilulas(
      id: "cc",
      nome: "Código Civil",
      sigla: "CC",
      descricao: "Lei nº 10.406/2002",
      tipo: "codigo",
      cor: Color(0xFFF59E0B),
      tags: [
        "contrato",
        "família",
        "herança",
        "propriedade",
        "obrigações",
        "casamento",
        "divórcio",
        "civil"
      ]),
  LeiPilulas(
      id: "cpc",
      nome: "Código de Processo Civil",
      sigla: "CPC",
      descricao: "Lei nº 13.105/2015",
      tipo: "codigo",
      cor: Color(0xFF3B82F6),
      tags: [
        "processo",
        "recurso",
        "sentença",
        "citação",
        "petição",
        "audiência",
        "processual civil"
      ]),
  LeiPilulas(
      id: "cpp",
      nome: "Código de Processo Penal",
      sigla: "CPP",
      descricao: "Decreto-Lei nº 3.689/1941",
      tipo: "codigo",
      cor: Color(0xFFEC4899),
      tags: [
        "inquérito",
        "prisão",
        "flagrante",
        "habeas corpus",
        "processual penal",
        "delegado"
      ]),
  LeiPilulas(
      id: "ctn",
      nome: "Código Tributário Nacional",
      sigla: "CTN",
      descricao: "Lei nº 5.172/1966",
      tipo: "codigo",
      cor: Color(0xFF10B981),
      tags: [
        "tributo",
        "imposto",
        "taxa",
        "contribuição",
        "fiscal",
        "tributário",
        "ICMS",
        "ISS"
      ]),
  LeiPilulas(
      id: "cdc",
      nome: "Código de Defesa do Consumidor",
      sigla: "CDC",
      descricao: "Lei nº 8.078/1990",
      tipo: "codigo",
      cor: Color(0xFFF97316),
      tags: [
        "consumidor",
        "defeito",
        "propaganda enganosa",
        "recall",
        "produto",
        "fornecedor",
        "procon"
      ]),
  LeiPilulas(
      id: "clt",
      nome: "Consolidação das Leis do Trabalho",
      sigla: "CLT",
      descricao: "Decreto-Lei nº 5.452/1943",
      tipo: "codigo",
      cor: Color(0xFF8B5CF6),
      tags: [
        "trabalhista",
        "trabalho",
        "emprego",
        "férias",
        "FGTS",
        "demissão",
        "jornada",
        "salário"
      ]),
  LeiPilulas(
      id: "ctb",
      nome: "Código de Trânsito Brasileiro",
      sigla: "CTB",
      descricao: "Lei nº 9.503/1997",
      tipo: "codigo",
      cor: Color(0xFF0EA5E9),
      tags: [
        "trânsito",
        "multa",
        "habilitação",
        "CNH",
        "infração",
        "veículo",
        "motorista"
      ]),
  LeiPilulas(
      id: "ce",
      nome: "Código Eleitoral",
      sigla: "CE",
      descricao: "Lei nº 4.737/1965",
      tipo: "codigo",
      cor: Color(0xFF16A34A),
      tags: [
        "eleição",
        "voto",
        "candidato",
        "partido",
        "campanha",
        "eleitoral",
        "urna"
      ]),
  LeiPilulas(
      id: "cpm",
      nome: "Código Penal Militar",
      sigla: "CPM",
      descricao: "Decreto-Lei nº 1.001/1969",
      tipo: "codigo",
      cor: Color(0xFFDC2626),
      tags: [
        "militar",
        "crime militar",
        "deserção",
        "insubordinação",
        "penal militar"
      ]),
  LeiPilulas(
      id: "cppm",
      nome: "Código de Processo Penal Militar",
      sigla: "CPPM",
      descricao: "Decreto-Lei nº 1.002/1969",
      tipo: "codigo",
      cor: Color(0xFFB91C1C),
      tags: ["processo militar", "justiça militar", "conselho de guerra"]),
  LeiPilulas(
      id: "cflor",
      nome: "Código Florestal",
      sigla: "CF/2012",
      descricao: "Lei nº 12.651/2012",
      tipo: "codigo",
      cor: Color(0xFF16A34A),
      tags: [
        "meio ambiente",
        "floresta",
        "APP",
        "reserva legal",
        "desmatamento",
        "ambiental"
      ]),
  LeiPilulas(
      id: "ccom",
      nome: "Código Comercial",
      sigla: "CCom",
      descricao: "Lei nº 556/1850",
      tipo: "codigo",
      cor: Color(0xFFA16207),
      tags: ["comércio", "comercial", "mercantil", "navegação"]),
  LeiPilulas(
      id: "cba",
      nome: "Código Brasileiro de Aeronáutica",
      sigla: "CBA",
      descricao: "Lei nº 7.565/1986",
      tipo: "codigo",
      cor: Color(0xFF0284C7),
      tags: ["aviação", "aeronave", "aeroporto", "voo", "aeronáutica"]),
  LeiPilulas(
      id: "cagua",
      nome: "Código de Águas",
      sigla: "CAgua",
      descricao: "Decreto nº 24.643/1934",
      tipo: "codigo",
      cor: Color(0xFF0891B2),
      tags: ["água", "recursos hídricos", "hidrelétrica", "nascente"]),
  LeiPilulas(
      id: "cmin",
      nome: "Código de Minas",
      sigla: "CMin",
      descricao: "Decreto-Lei nº 227/1967",
      tipo: "codigo",
      cor: Color(0xFF78716C),
      tags: ["mineração", "minas", "minério", "lavra", "subsolo"]),
  LeiPilulas(
      id: "ctel",
      nome: "Código Brasileiro de Telecomunicações",
      sigla: "CTel",
      descricao: "Lei nº 4.117/1962",
      tipo: "codigo",
      cor: Color(0xFF7C3AED),
      tags: [
        "telecomunicações",
        "rádio",
        "televisão",
        "radiodifusão",
        "comunicação"
      ]),
  LeiPilulas(
      id: "eca",
      nome: "Estatuto da Criança e do Adolescente",
      sigla: "ECA",
      descricao: "Lei nº 8.069/1990",
      tipo: "estatuto",
      cor: Color(0xFFF43F5E),
      tags: [
        "criança",
        "adolescente",
        "menor",
        "infância",
        "adoção",
        "guarda",
        "tutela"
      ]),
  LeiPilulas(
      id: "ei",
      nome: "Estatuto do Idoso",
      sigla: "EI",
      descricao: "Lei nº 10.741/2003",
      tipo: "estatuto",
      cor: Color(0xFF8B5CF6),
      tags: [
        "idoso",
        "terceira idade",
        "aposentado",
        "pessoa idosa",
        "60 anos"
      ]),
  LeiPilulas(
      id: "epd",
      nome: "Estatuto da Pessoa com Deficiência",
      sigla: "PCD",
      descricao: "Lei nº 13.146/2015",
      tipo: "estatuto",
      cor: Color(0xFF06B6D4),
      tags: [
        "deficiência",
        "acessibilidade",
        "inclusão",
        "PCD",
        "pessoa com deficiência"
      ]),
  LeiPilulas(
      id: "eir",
      nome: "Estatuto da Igualdade Racial",
      sigla: "EIR",
      descricao: "Lei nº 12.288/2010",
      tipo: "estatuto",
      cor: Color(0xFFF59E0B),
      tags: [
        "igualdade racial",
        "racismo",
        "discriminação",
        "quilombo",
        "ações afirmativas"
      ]),
  LeiPilulas(
      id: "ec",
      nome: "Estatuto da Cidade",
      sigla: "EC",
      descricao: "Lei nº 10.257/2001",
      tipo: "estatuto",
      cor: Color(0xFF10B981),
      tags: [
        "urbanismo",
        "cidade",
        "plano diretor",
        "IPTU progressivo",
        "usucapião urbana"
      ]),
  LeiPilulas(
      id: "ed",
      nome: "Estatuto do Desarmamento",
      sigla: "ED",
      descricao: "Lei nº 10.826/2003",
      tipo: "estatuto",
      cor: Color(0xFFEF4444),
      tags: [
        "arma",
        "arma de fogo",
        "porte",
        "posse",
        "desarmamento",
        "munição"
      ]),
  LeiPilulas(
      id: "eoab",
      nome: "Estatuto da OAB",
      sigla: "EOAB",
      descricao: "Estatuto da Advocacia e da OAB · Lei 8.906/94",
      tipo: "estatuto",
      cor: Color(0xFF2563EB),
      tags: [
        "advogado",
        "OAB",
        "advocacia",
        "honorários",
        "ética profissional"
      ]),
  LeiPilulas(
      id: "et",
      nome: "Estatuto do Torcedor",
      sigla: "ET",
      descricao: "Lei nº 10.671/2003",
      tipo: "estatuto",
      cor: Color(0xFF16A34A),
      tags: ["torcedor", "futebol", "estádio", "esporte", "torcida"]),
  LeiPilulas(
      id: "ej",
      nome: "Estatuto da Juventude",
      sigla: "EJ",
      descricao: "Lei nº 12.852/2013",
      tipo: "estatuto",
      cor: Color(0xFFD946EF),
      tags: ["jovem", "juventude", "meia-entrada", "15 a 29 anos"]),
  LeiPilulas(
      id: "em",
      nome: "Estatuto dos Militares",
      sigla: "EM",
      descricao: "Lei nº 6.880/1980",
      tipo: "estatuto",
      cor: Color(0xFF475569),
      tags: [
        "militar",
        "forças armadas",
        "exército",
        "marinha",
        "aeronáutica"
      ]),
  LeiPilulas(
      id: "eind",
      nome: "Estatuto do Índio",
      sigla: "EInd",
      descricao: "Lei nº 6.001/1973",
      tipo: "estatuto",
      cor: Color(0xFFB45309),
      tags: [
        "índio",
        "indígena",
        "terra indígena",
        "FUNAI",
        "povos originários"
      ]),
  LeiPilulas(
      id: "eterra",
      nome: "Estatuto da Terra",
      sigla: "ETerra",
      descricao: "Lei nº 4.504/1964",
      tipo: "estatuto",
      cor: Color(0xFF65A30D),
      tags: [
        "reforma agrária",
        "terra",
        "rural",
        "propriedade rural",
        "INCRA"
      ]),
  LeiPilulas(
      id: "emig",
      nome: "Estatuto da Migração",
      sigla: "EMig",
      descricao: "Lei nº 13.445/2017",
      tipo: "estatuto",
      cor: Color(0xFF0891B2),
      tags: [
        "migração",
        "imigrante",
        "estrangeiro",
        "visto",
        "refúgio",
        "deportação"
      ]),
  LeiPilulas(
      id: "eref",
      nome: "Estatuto do Refugiado",
      sigla: "ERef",
      descricao: "Lei nº 9.474/1997",
      tipo: "estatuto",
      cor: Color(0xFF7C3AED),
      tags: ["refugiado", "asilo", "refúgio", "perseguição", "CONARE"]),
  LeiPilulas(
      id: "emet",
      nome: "Estatuto da Metrópole",
      sigla: "EMet",
      descricao: "Lei nº 13.089/2015",
      tipo: "estatuto",
      cor: Color(0xFF64748B),
      tags: [
        "metrópole",
        "região metropolitana",
        "governança interfederativa"
      ]),
  LeiPilulas(
      id: "emus",
      nome: "Estatuto dos Museus",
      sigla: "EMus",
      descricao: "Lei nº 11.904/2009",
      tipo: "estatuto",
      cor: Color(0xFFA855F7),
      tags: ["museu", "patrimônio cultural", "acervo", "cultura"]),
  LeiPilulas(
      id: "eme",
      nome: "Estatuto Nacional da Microempresa",
      sigla: "EME",
      descricao: "LC nº 123/2006",
      tipo: "estatuto",
      cor: Color(0xFFEA580C),
      tags: [
        "microempresa",
        "MEI",
        "simples nacional",
        "EPP",
        "pequena empresa"
      ]),
  LeiPilulas(
      id: "epc",
      nome: "Estatuto da Pessoa com Câncer",
      sigla: "EPC",
      descricao: "Lei nº 14.238/2021",
      tipo: "estatuto",
      cor: Color(0xFFE11D48),
      tags: ["câncer", "oncologia", "paciente", "tratamento", "quimioterapia"]),
  LeiPilulas(
      id: "lep",
      nome: "Lei de Execução Penal",
      sigla: "LEP",
      descricao: "Lei nº 7.210/1984",
      tipo: "lei-especial",
      cor: Color(0xFFDC2626),
      tags: [
        "preso",
        "presídio",
        "execução penal",
        "regime",
        "progressão",
        "livramento condicional"
      ]),
  LeiPilulas(
      id: "lmp",
      nome: "Lei Maria da Penha",
      sigla: "LMP",
      descricao: "Lei nº 11.340/2006",
      tipo: "lei-especial",
      cor: Color(0xFFE11D48),
      tags: [
        "maria da penha",
        "violência doméstica",
        "mulher",
        "medida protetiva",
        "agressão"
      ]),
  LeiPilulas(
      id: "ld",
      nome: "Lei de Drogas",
      sigla: "LD",
      descricao: "Lei nº 11.343/2006",
      tipo: "lei-especial",
      cor: Color(0xFFB91C1C),
      tags: [
        "drogas",
        "tráfico",
        "entorpecentes",
        "lei antidrogas",
        "usuário",
        "narcóticos"
      ]),
  LeiPilulas(
      id: "loc",
      nome: "Lei de Organização Criminosa",
      sigla: "LOC",
      descricao: "Lei nº 12.850/2013",
      tipo: "lei-especial",
      cor: Color(0xFF991B1B),
      tags: [
        "organização criminosa",
        "delação premiada",
        "colaboração premiada",
        "milícia",
        "facção"
      ]),
  LeiPilulas(
      id: "laa",
      nome: "Lei de Abuso de Autoridade",
      sigla: "LAA",
      descricao: "Lei nº 13.869/2019",
      tipo: "lei-especial",
      cor: Color(0xFF9F1239),
      tags: ["abuso de autoridade", "agente público", "excesso", "poder"]),
  LeiPilulas(
      id: "lit",
      nome: "Lei de Interceptação Telefônica",
      sigla: "LIT",
      descricao: "Lei nº 9.296/1996",
      tipo: "lei-especial",
      cor: Color(0xFF7C3AED),
      tags: ["interceptação", "grampo", "escuta", "telefone", "sigilo"]),
  LeiPilulas(
      id: "l8112",
      nome: "Estatuto dos Servidores Federais",
      sigla: "L8112",
      descricao: "Lei nº 8.112/1990",
      tipo: "lei-especial",
      cor: Color(0xFF2563EB),
      tags: [
        "servidor público",
        "concurso",
        "estabilidade",
        "PAD",
        "funcionalismo"
      ]),
  LeiPilulas(
      id: "lia",
      nome: "Lei de Improbidade Administrativa",
      sigla: "LIA",
      descricao: "Lei nº 8.429/1992",
      tipo: "lei-especial",
      cor: Color(0xFF1D4ED8),
      tags: [
        "improbidade",
        "corrupção",
        "enriquecimento ilícito",
        "agente público"
      ]),
  LeiPilulas(
      id: "nll",
      nome: "Nova Lei de Licitações",
      sigla: "NLL",
      descricao: "Lei nº 14.133/2021",
      tipo: "lei-especial",
      cor: Color(0xFF0369A1),
      tags: [
        "licitação",
        "pregão",
        "contrato público",
        "compras públicas",
        "edital"
      ]),
  LeiPilulas(
      id: "lms",
      nome: "Lei do Mandado de Segurança",
      sigla: "LMS",
      descricao: "Lei nº 12.016/2009",
      tipo: "lei-especial",
      cor: Color(0xFF4338CA),
      tags: [
        "mandado de segurança",
        "direito líquido e certo",
        "liminar",
        "writ"
      ]),
  LeiPilulas(
      id: "lacp",
      nome: "Lei da Ação Civil Pública",
      sigla: "LACP",
      descricao: "Lei nº 7.347/1985",
      tipo: "lei-especial",
      cor: Color(0xFF6D28D9),
      tags: [
        "ação civil pública",
        "ministério público",
        "interesse difuso",
        "coletivo"
      ]),
  LeiPilulas(
      id: "lje",
      nome: "Lei dos Juizados Especiais",
      sigla: "LJE",
      descricao: "Lei nº 9.099/1995",
      tipo: "lei-especial",
      cor: Color(0xFF059669),
      tags: [
        "juizado especial",
        "pequenas causas",
        "conciliação",
        "JEC",
        "jecrim"
      ]),
  LeiPilulas(
      id: "lgpd",
      nome: "Lei Geral de Proteção de Dados",
      sigla: "LGPD",
      descricao: "Lei nº 13.709/2018",
      tipo: "lei-especial",
      cor: Color(0xFF0891B2),
      tags: [
        "dados pessoais",
        "privacidade",
        "proteção de dados",
        "ANPD",
        "consentimento"
      ]),
  LeiPilulas(
      id: "mci",
      nome: "Marco Civil da Internet",
      sigla: "MCI",
      descricao: "Lei nº 12.965/2014",
      tipo: "lei-especial",
      cor: Color(0xFF0E7490),
      tags: [
        "internet",
        "neutralidade de rede",
        "provedor",
        "redes sociais",
        "digital"
      ]),
  LeiPilulas(
      id: "lf",
      nome: "Lei de Falências e Recuperação",
      sigla: "LF",
      descricao: "Lei nº 11.101/2005",
      tipo: "lei-especial",
      cor: Color(0xFFA16207),
      tags: [
        "falência",
        "recuperação judicial",
        "credor",
        "insolvência",
        "empresa"
      ]),
  LeiPilulas(
      id: "la",
      nome: "Lei de Arbitragem",
      sigla: "LA",
      descricao: "Lei nº 9.307/1996",
      tipo: "lei-especial",
      cor: Color(0xFFCA8A04),
      tags: ["arbitragem", "árbitro", "sentença arbitral", "mediação"]),
  LeiPilulas(
      id: "li",
      nome: "Lei do Inquilinato",
      sigla: "LI",
      descricao: "Lei nº 8.245/1991",
      tipo: "lei-especial",
      cor: Color(0xFFEA580C),
      tags: ["aluguel", "inquilino", "locação", "despejo", "fiador", "imóvel"]),
  LeiPilulas(
      id: "lrp",
      nome: "Lei de Registros Públicos",
      sigla: "LRP",
      descricao: "Lei nº 6.015/1973",
      tipo: "lei-especial",
      cor: Color(0xFF78716C),
      tags: [
        "registro",
        "cartório",
        "matrícula",
        "certidão",
        "nascimento",
        "óbito"
      ]),
  LeiPilulas(
      id: "loman",
      nome: "Lei Orgânica da Magistratura",
      sigla: "LOMAN",
      descricao: "LC nº 35/1979",
      tipo: "lei-especial",
      cor: Color(0xFF475569),
      tags: ["juiz", "magistrado", "magistratura", "tribunal", "judiciário"]),
  LeiPilulas(
      id: "lat",
      nome: "Lei Antiterrorismo",
      sigla: "LAT",
      descricao: "Lei nº 13.260/2016",
      tipo: "lei-especial",
      cor: Color(0xFFBE123C),
      tags: ["terrorismo", "terror", "explosivo", "segurança nacional"]),
  LeiPilulas(
      id: "lindb",
      nome: "Lei de Introdução às Normas do Direito Brasileiro",
      sigla: "LINDB",
      descricao: "Decreto-Lei nº 4.657/1942",
      tipo: "lei-especial",
      cor: Color(0xFF6366F1),
      tags: [
        "LINDB",
        "introdução",
        "normas",
        "vigência",
        "eficácia",
        "aplicação da lei",
        "direito intertemporal"
      ]),
  LeiPilulas(
      id: "lch",
      nome: "Lei de Crimes Hediondos",
      sigla: "LCH",
      descricao: "Lei nº 8.072/1990",
      tipo: "lei-especial",
      cor: Color(0xFF991B1B),
      tags: [
        "hediondo",
        "latrocínio",
        "estupro",
        "homicídio qualificado",
        "inafiançável"
      ]),
  LeiPilulas(
      id: "ltort",
      nome: "Lei de Tortura",
      sigla: "LTort",
      descricao: "Lei nº 9.455/1997",
      tipo: "lei-especial",
      cor: Color(0xFF7F1D1D),
      tags: [
        "tortura",
        "sofrimento",
        "tratamento desumano",
        "crime inafiançável"
      ]),
  LeiPilulas(
      id: "lca",
      nome: "Lei de Crimes Ambientais",
      sigla: "LCA",
      descricao: "Lei nº 9.605/1998",
      tipo: "lei-especial",
      cor: Color(0xFF166534),
      tags: [
        "crime ambiental",
        "meio ambiente",
        "poluição",
        "desmatamento",
        "fauna",
        "flora"
      ]),
  LeiPilulas(
      id: "lrac",
      nome: "Lei de Racismo",
      sigla: "LRac",
      descricao: "Lei nº 7.716/1989",
      tipo: "lei-especial",
      cor: Color(0xFF92400E),
      tags: [
        "racismo",
        "preconceito",
        "discriminação racial",
        "injúria racial",
        "inafiançável"
      ]),
  LeiPilulas(
      id: "llav",
      nome: "Lei de Lavagem de Dinheiro",
      sigla: "LLav",
      descricao: "Lei nº 9.613/1998",
      tipo: "lei-especial",
      cor: Color(0xFF4C1D95),
      tags: [
        "lavagem de dinheiro",
        "ocultação de bens",
        "COAF",
        "branqueamento",
        "crime financeiro"
      ]),
  LeiPilulas(
      id: "lpaf",
      nome: "Lei de Processo Administrativo Federal",
      sigla: "LPAF",
      descricao: "Lei nº 9.784/1999",
      tipo: "lei-especial",
      cor: Color(0xFF1E40AF),
      tags: [
        "processo administrativo",
        "administração pública",
        "recurso administrativo",
        "devido processo"
      ]),
  LeiPilulas(
      id: "lrf",
      nome: "Lei de Responsabilidade Fiscal",
      sigla: "LRF",
      descricao: "LC nº 101/2000",
      tipo: "lei-especial",
      cor: Color(0xFF065F46),
      tags: [
        "responsabilidade fiscal",
        "gasto público",
        "orçamento",
        "dívida pública",
        "LRF"
      ]),
  LeiPilulas(
      id: "lai",
      nome: "Lei de Acesso à Informação",
      sigla: "LAI",
      descricao: "Lei nº 12.527/2011",
      tipo: "lei-especial",
      cor: Color(0xFF0E7490),
      tags: [
        "acesso à informação",
        "transparência",
        "sigilo",
        "dados públicos",
        "LAI"
      ]),
  LeiPilulas(
      id: "lap",
      nome: "Lei da Ação Popular",
      sigla: "LAP",
      descricao: "Lei nº 4.717/1965",
      tipo: "lei-especial",
      cor: Color(0xFF7C3AED),
      tags: [
        "ação popular",
        "cidadão",
        "patrimônio público",
        "moralidade administrativa"
      ]),
  LeiPilulas(
      id: "lcp",
      nome: "Lei de Contravenções Penais",
      sigla: "LCP",
      descricao: "Decreto-Lei nº 3.688/1941",
      tipo: "lei-especial",
      cor: Color(0xFFB91C1C),
      tags: [
        "contravenção",
        "vadiagem",
        "perturbação",
        "jogo do bicho",
        "porte de arma branca"
      ]),
  LeiPilulas(
      id: "ldb",
      nome: "Lei de Diretrizes e Bases da Educação",
      sigla: "LDB",
      descricao: "Lei nº 9.394/1996",
      tipo: "lei-especial",
      cor: Color(0xFF0369A1),
      tags: [
        "educação",
        "ensino",
        "escola",
        "universidade",
        "LDB",
        "professor",
        "currículo"
      ]),
  LeiPilulas(
      id: "lomp",
      nome: "Lei Orgânica do Ministério Público",
      sigla: "LOMP",
      descricao: "Lei nº 8.625/1993",
      tipo: "lei-especial",
      cor: Color(0xFF4338CA),
      tags: ["ministério público", "promotor", "procurador", "MP", "parquet"]),
  LeiPilulas(
      id: "lsa",
      nome: "Lei das Sociedades por Ações",
      sigla: "LSA",
      descricao: "Lei nº 6.404/1976",
      tipo: "lei-especial",
      cor: Color(0xFFA16207),
      tags: [
        "sociedade anônima",
        "ações",
        "S.A.",
        "acionista",
        "assembleia",
        "dividendo",
        "empresarial"
      ]),
  LeiPilulas(
      id: "lpi",
      nome: "Lei de Propriedade Industrial",
      sigla: "LPI",
      descricao: "Lei nº 9.279/1996",
      tipo: "lei-especial",
      cor: Color(0xFFCA8A04),
      tags: [
        "patente",
        "marca",
        "propriedade industrial",
        "INPI",
        "invenção",
        "modelo de utilidade"
      ]),
  LeiPilulas(
      id: "lda",
      nome: "Lei de Direitos Autorais",
      sigla: "LDA",
      descricao: "Lei nº 9.610/1998",
      tipo: "lei-especial",
      cor: Color(0xFFD97706),
      tags: [
        "direito autoral",
        "copyright",
        "obra intelectual",
        "plágio",
        "autor",
        "reprodução"
      ]),
  LeiPilulas(
      id: "lace",
      nome: "Lei Anticorrupção Empresarial",
      sigla: "LACE",
      descricao: "Lei nº 12.846/2013",
      tipo: "lei-especial",
      cor: Color(0xFFDC2626),
      tags: [
        "anticorrupção",
        "compliance",
        "pessoa jurídica",
        "leniência",
        "suborno"
      ]),
  LeiPilulas(
      id: "lcon",
      nome: "Lei de Concessões",
      sigla: "LCon",
      descricao: "Lei nº 8.987/1995",
      tipo: "lei-especial",
      cor: Color(0xFF0284C7),
      tags: [
        "concessão",
        "serviço público",
        "permissão",
        "tarifa",
        "concessionária"
      ]),
  LeiPilulas(
      id: "lppp",
      nome: "Lei de PPPs",
      sigla: "LPPP",
      descricao: "Lei nº 11.079/2004",
      tipo: "lei-especial",
      cor: Color(0xFF0369A1),
      tags: [
        "PPP",
        "parceria público-privada",
        "concessão administrativa",
        "concessão patrocinada"
      ]),
  LeiPilulas(
      id: "lhd",
      nome: "Lei do Habeas Data",
      sigla: "LHD",
      descricao: "Lei nº 9.507/1997",
      tipo: "lei-especial",
      cor: Color(0xFF6D28D9),
      tags: [
        "habeas data",
        "dados pessoais",
        "registro",
        "retificação",
        "banco de dados"
      ]),
  LeiPilulas(
      id: "lmi",
      nome: "Lei do Mandado de Injunção",
      sigla: "LMI",
      descricao: "Lei nº 13.300/2016",
      tipo: "lei-especial",
      cor: Color(0xFF7C3AED),
      tags: [
        "mandado de injunção",
        "omissão legislativa",
        "direito constitucional",
        "regulamentação"
      ]),
  LeiPilulas(
      id: "lpp",
      nome: "Lei dos Partidos Políticos",
      sigla: "LPP",
      descricao: "Lei nº 9.096/1995",
      tipo: "lei-especial",
      cor: Color(0xFF6366F1),
      tags: [
        "partido político",
        "fundo partidário",
        "filiação",
        "convenção",
        "eleitoral"
      ]),
  LeiPilulas(
      id: "lele",
      nome: "Lei das Eleições",
      sigla: "LEle",
      descricao: "Lei nº 9.504/1997",
      tipo: "lei-especial",
      cor: Color(0xFF4F46E5),
      tags: [
        "eleição",
        "candidatura",
        "propaganda eleitoral",
        "pesquisa",
        "urna",
        "voto"
      ]),
  LeiPilulas(
      id: "lfl",
      nome: "Lei da Ficha Limpa",
      sigla: "LFL",
      descricao: "LC nº 135/2010",
      tipo: "lei-especial",
      cor: Color(0xFF059669),
      tags: [
        "ficha limpa",
        "inelegibilidade",
        "vida pregressa",
        "candidato",
        "impugnação"
      ]),
  LeiPilulas(
      id: "lcsf",
      nome: "Lei de Crimes contra o Sistema Financeiro",
      sigla: "LCSF",
      descricao: "Lei nº 7.492/1986",
      tipo: "lei-especial",
      cor: Color(0xFFB45309),
      tags: [
        "crime financeiro",
        "gestão fraudulenta",
        "câmbio",
        "sistema financeiro",
        "colarinho branco"
      ]),
  LeiPilulas(
      id: "lpt",
      nome: "Lei de Proteção de Testemunhas",
      sigla: "LPT",
      descricao: "Lei nº 9.807/1999",
      tipo: "lei-especial",
      cor: Color(0xFF475569),
      tags: [
        "proteção de testemunha",
        "delação",
        "réu colaborador",
        "programa de proteção"
      ]),
  LeiPilulas(
      id: "lpsu",
      nome: "Lei de Parcelamento do Solo Urbano",
      sigla: "LPSU",
      descricao: "Lei nº 6.766/1979",
      tipo: "lei-especial",
      cor: Color(0xFF65A30D),
      tags: [
        "parcelamento",
        "loteamento",
        "desmembramento",
        "solo urbano",
        "urbanismo"
      ]),
  LeiPilulas(
      id: "lalp",
      nome: "Lei de Alienação Parental",
      sigla: "LAlP",
      descricao: "Lei nº 12.318/2010",
      tipo: "lei-especial",
      cor: Color(0xFFE11D48),
      tags: ["alienação parental", "guarda", "criança", "família", "genitor"]),
  LeiPilulas(
      id: "lalim",
      nome: "Lei de Alimentos",
      sigla: "LAlim",
      descricao: "Lei nº 5.478/1968",
      tipo: "lei-especial",
      cor: Color(0xFFF43F5E),
      tags: [
        "alimentos",
        "pensão alimentícia",
        "prestação alimentícia",
        "família"
      ]),
  LeiPilulas(
      id: "lcade",
      nome: "Lei do CADE / Antitruste",
      sigla: "LCADE",
      descricao: "Lei nº 12.529/2011",
      tipo: "lei-especial",
      cor: Color(0xFF1D4ED8),
      tags: [
        "CADE",
        "antitruste",
        "concorrência",
        "cartel",
        "monopólio",
        "concentração econômica"
      ]),
  LeiPilulas(
      id: "lsus",
      nome: "Lei do SUS",
      sigla: "LSUS",
      descricao: "Lei nº 8.080/1990",
      tipo: "lei-especial",
      cor: Color(0xFF0D9488),
      tags: [
        "SUS",
        "saúde",
        "sistema único",
        "vigilância sanitária",
        "atendimento público"
      ]),
  LeiPilulas(
      id: "lbio",
      nome: "Lei de Biossegurança",
      sigla: "LBio",
      descricao: "Lei nº 11.105/2005",
      tipo: "lei-especial",
      cor: Color(0xFF15803D),
      tags: [
        "biossegurança",
        "transgênico",
        "OGM",
        "células-tronco",
        "CTNBio"
      ]),
  LeiPilulas(
      id: "lci",
      nome: "Lei de Crimes Informáticos",
      sigla: "LCI",
      descricao: "Lei nº 12.737/2012",
      tipo: "lei-especial",
      cor: Color(0xFF0E7490),
      tags: [
        "crime informático",
        "hacker",
        "invasão de dispositivo",
        "Carolina Dieckmann",
        "cibercrime"
      ]),
  LeiPilulas(
      id: "line",
      nome: "Lei de Inelegibilidades",
      sigla: "LIne",
      descricao: "LC nº 64/1990",
      tipo: "lei-especial",
      cor: Color(0xFF7C3AED),
      tags: [
        "inelegibilidade",
        "candidato",
        "registro de candidatura",
        "impedimento eleitoral"
      ]),
  LeiPilulas(
      id: "lotcu",
      nome: "Lei Orgânica do TCU",
      sigla: "LOTCU",
      descricao: "Lei nº 8.443/1992",
      tipo: "lei-especial",
      cor: Color(0xFF1E3A8A),
      tags: [
        "TCU",
        "tribunal de contas",
        "controle externo",
        "fiscalização",
        "contas públicas"
      ]),
  LeiPilulas(
      id: "lle",
      nome: "Lei de Liberdade Econômica",
      sigla: "LLE",
      descricao: "Lei nº 13.874/2019",
      tipo: "lei-especial",
      cor: Color(0xFFCA8A04),
      tags: [
        "liberdade econômica",
        "desburocratização",
        "livre iniciativa",
        "empresa",
        "alvará"
      ]),
  LeiPilulas(
      id: "ces",
      nome: "Código de Ética do Servidor Público",
      sigla: "CES",
      descricao: "Decreto nº 1.171/1994",
      tipo: "lei-especial",
      cor: Color(0xFF475569),
      tags: [
        "ética",
        "servidor público",
        "conduta",
        "moralidade",
        "probidade"
      ]),
  LeiPilulas(
      id: "lmls",
      nome: "Marco Legal das Startups",
      sigla: "LMLS",
      descricao: "LC nº 182/2021",
      tipo: "lei-especial",
      cor: Color(0xFFEA580C),
      tags: [
        "startup",
        "inovação",
        "investidor-anjo",
        "sandbox regulatório",
        "empreendedorismo"
      ]),
  LeiPilulas(
      id: "lrt",
      nome: "Reforma Tributária",
      sigla: "LRT",
      descricao: "LC nº 214/2025",
      tipo: "lei-especial",
      cor: Color(0xFF065F46),
      tags: [
        "reforma tributária",
        "IBS",
        "CBS",
        "imposto seletivo",
        "IVA",
        "consumo"
      ]),
  LeiPilulas(
      id: "lei-desapropriacao",
      nome: "Lei de Desapropriação",
      sigla: "LDES",
      descricao: "Decreto-Lei nº 3.365/1941",
      tipo: "lei-especial",
      cor: Color(0xFFD97706),
      tags: [
        "desapropriação",
        "utilidade pública",
        "indenização",
        "imóvel",
        "poder público"
      ]),
  LeiPilulas(
      id: "lei-identificacao-criminal",
      nome: "Lei de Identificação Criminal",
      sigla: "LIC",
      descricao: "Lei nº 12.037/2009",
      tipo: "lei-especial",
      cor: Color(0xFF4F46E5),
      tags: [
        "identificação criminal",
        "perfil genético",
        "DNA",
        "papiloscopia",
        "processo penal"
      ]),
  LeiPilulas(
      id: "lei-adpf",
      nome: "Lei da ADPF",
      sigla: "ADPF",
      descricao: "Lei nº 9.882/1999",
      tipo: "lei-especial",
      cor: Color(0xFF2563EB),
      tags: [
        "ADPF",
        "preceito fundamental",
        "controle de constitucionalidade",
        "STF"
      ]),
  LeiPilulas(
      id: "lei-adi-adc",
      nome: "Lei da ADI e ADC",
      sigla: "ADI/ADC",
      descricao: "Lei nº 9.868/1999",
      tipo: "lei-especial",
      cor: Color(0xFF1D4ED8),
      tags: [
        "ADI",
        "ADC",
        "ação direta de inconstitucionalidade",
        "ação declaratória",
        "STF",
        "constitucional"
      ]),
  LeiPilulas(
      id: "lei-juizados-fazenda",
      nome: "Juizados Especiais da Fazenda Pública",
      sigla: "JEFP",
      descricao: "Lei nº 12.153/2009",
      tipo: "lei-especial",
      cor: Color(0xFF059669),
      tags: [
        "juizado da fazenda pública",
        "fazenda pública",
        "60 salários mínimos",
        "processo civil"
      ]),
  LeiPilulas(
      id: "lei-juizados-federais",
      nome: "Juizados Especiais Federais",
      sigla: "JEF",
      descricao: "Lei nº 10.259/2001",
      tipo: "lei-especial",
      cor: Color(0xFF0D9488),
      tags: [
        "juizado especial federal",
        "JEF",
        "justiça federal",
        "turma recursal"
      ]),
  LeiPilulas(
      id: "lei-crimes-responsabilidade",
      nome: "Crimes de Responsabilidade",
      sigla: "LCR",
      descricao: "Lei nº 1.079/1950",
      tipo: "lei-especial",
      cor: Color(0xFFB91C1C),
      tags: [
        "crime de responsabilidade",
        "impeachment",
        "presidente",
        "ministro",
        "governador"
      ]),
  LeiPilulas(
      id: "lei-crimes-tributario",
      nome: "Crimes contra a Ordem Tributária",
      sigla: "LCOT",
      descricao: "Lei nº 8.137/1990",
      tipo: "lei-especial",
      cor: Color(0xFFB45309),
      tags: [
        "crime tributário",
        "sonegação fiscal",
        "ordem tributária",
        "tributo",
        "fraude fiscal"
      ]),
  LeiPilulas(
      id: "lei-defensoria",
      nome: "Lei Orgânica da Defensoria Pública",
      sigla: "LODP",
      descricao: "LC nº 80/1994",
      tipo: "lei-especial",
      cor: Color(0xFF0369A1),
      tags: [
        "defensoria pública",
        "defensor público",
        "assistência jurídica gratuita",
        "DPU",
        "DPE"
      ]),
  LeiPilulas(
      id: "lei-governo-digital",
      nome: "Lei do Governo Digital",
      sigla: "LGD",
      descricao: "Lei nº 14.129/2021",
      tipo: "lei-especial",
      cor: Color(0xFF0891B2),
      tags: [
        "governo digital",
        "serviços públicos digitais",
        "desburocratização",
        "tecnologia"
      ]),
  LeiPilulas(
      id: "lei-residuos-solidos",
      nome: "Política Nacional de Resíduos Sólidos",
      sigla: "PNRS",
      descricao: "Lei nº 12.305/2010",
      tipo: "lei-especial",
      cor: Color(0xFF16A34A),
      tags: [
        "resíduos sólidos",
        "lixo",
        "reciclagem",
        "logística reversa",
        "meio ambiente"
      ]),
  LeiPilulas(
      id: "lei-superendividamento",
      nome: "Lei do Superendividamento",
      sigla: "LSUPER",
      descricao: "Lei nº 14.181/2021",
      tipo: "lei-especial",
      cor: Color(0xFFF97316),
      tags: [
        "superendividamento",
        "consumidor",
        "crédito",
        "repactuação de dívidas",
        "mínimo existencial"
      ]),
  LeiPilulas(
      id: "lei-greve",
      nome: "Lei de Greve",
      sigla: "LGREV",
      descricao: "Lei nº 7.783/1989",
      tipo: "lei-especial",
      cor: Color(0xFFDC2626),
      tags: [
        "greve",
        "direito de greve",
        "serviços essenciais",
        "trabalhador",
        "paralisação"
      ]),
  LeiPilulas(
      id: "lei-prisao-temporaria",
      nome: "Lei de Prisão Temporária",
      sigla: "LPTEMP",
      descricao: "Lei nº 7.960/1989",
      tipo: "lei-especial",
      cor: Color(0xFF991B1B),
      tags: [
        "prisão temporária",
        "inquérito policial",
        "prazo",
        "processo penal"
      ]),
  LeiPilulas(
      id: "lei-pacote-anticrime",
      nome: "Pacote Anticrime",
      sigla: "PAC",
      descricao: "Lei nº 13.964/2019",
      tipo: "lei-especial",
      cor: Color(0xFF7F1D1D),
      tags: [
        "pacote anticrime",
        "juiz das garantias",
        "acordo de não persecução",
        "ANPP",
        "penal"
      ]),
  LeiPilulas(
      id: "lei-meio-ambiente",
      nome: "Política Nacional do Meio Ambiente",
      sigla: "PNMA",
      descricao: "Lei nº 6.938/1981",
      tipo: "lei-especial",
      cor: Color(0xFF15803D),
      tags: [
        "meio ambiente",
        "poluidor-pagador",
        "licenciamento ambiental",
        "SISNAMA",
        "CONAMA"
      ]),
  LeiPilulas(
      id: "lei-recursos-hidricos",
      nome: "Política Nacional de Recursos Hídricos",
      sigla: "PNRH",
      descricao: "Lei nº 9.433/1997",
      tipo: "lei-especial",
      cor: Color(0xFF0284C7),
      tags: [
        "recursos hídricos",
        "água",
        "bacia hidrográfica",
        "outorga",
        "meio ambiente"
      ]),
  LeiPilulas(
      id: "lei-mediacao",
      nome: "Lei de Mediação",
      sigla: "LMED",
      descricao: "Lei nº 13.140/2015",
      tipo: "lei-especial",
      cor: Color(0xFF4338CA),
      tags: ["mediação", "mediador", "autocomposição", "conflitos", "acordo"]),
  LeiPilulas(
      id: "lei-execucao-fiscal",
      nome: "Lei de Execução Fiscal",
      sigla: "LEF",
      descricao: "Lei nº 6.830/1980",
      tipo: "lei-especial",
      cor: Color(0xFF047857),
      tags: [
        "execução fiscal",
        "dívida ativa",
        "certidão de dívida ativa",
        "CDA",
        "penhora",
        "tributário"
      ]),
  LeiPilulas(
      id: "lei-henry-borel",
      nome: "Lei Henry Borel",
      sigla: "LHB",
      descricao: "Lei nº 14.344/2022",
      tipo: "lei-especial",
      cor: Color(0xFFE11D48),
      tags: [
        "henry borel",
        "violência doméstica contra criança",
        "medida protetiva",
        "menor"
      ]),
  LeiPilulas(
      id: "lei-escuta-protegida",
      nome: "Lei da Escuta Protegida",
      sigla: "LEPPROT",
      descricao: "Lei nº 13.431/2017",
      tipo: "lei-especial",
      cor: Color(0xFFBE123C),
      tags: [
        "escuta protegida",
        "depoimento especial",
        "criança",
        "adolescente",
        "vítima de violência"
      ]),
  LeiPilulas(
      id: "lei-sinase",
      nome: "SINASE",
      sigla: "SINASE",
      descricao: "Lei nº 12.594/2012",
      tipo: "lei-especial",
      cor: Color(0xFF8B5CF6),
      tags: [
        "SINASE",
        "medida socioeducativa",
        "internação",
        "adolescente em conflito com a lei"
      ]),
  LeiPilulas(
      id: "lei-oscip",
      nome: "Lei das OSCIP",
      sigla: "LOSCIP",
      descricao: "Lei nº 9.790/1999",
      tipo: "lei-especial",
      cor: Color(0xFF6366F1),
      tags: [
        "OSCIP",
        "terceiro setor",
        "termo de parceria",
        "sociedade civil",
        "entidade sem fins lucrativos"
      ]),
  LeiPilulas(
      id: "lbps",
      nome: "Lei de Benefícios da Previdência",
      sigla: "LBPS",
      descricao: "Lei nº 8.213/1991",
      tipo: "previdenciario",
      cor: Color(0xFF0D9488),
      tags: [
        "aposentadoria",
        "INSS",
        "pensão",
        "auxílio-doença",
        "previdência",
        "benefício"
      ]),
  LeiPilulas(
      id: "lcss",
      nome: "Lei do Custeio da Seguridade Social",
      sigla: "LCSS",
      descricao: "Lei nº 8.212/1991",
      tipo: "previdenciario",
      cor: Color(0xFF14B8A6),
      tags: [
        "contribuição",
        "seguridade social",
        "INSS",
        "custeio",
        "folha de pagamento"
      ]),
  LeiPilulas(
      id: "lpc",
      nome: "Lei da Previdência Complementar",
      sigla: "LPC",
      descricao: "LC nº 109/2001",
      tipo: "previdenciario",
      cor: Color(0xFF2DD4BF),
      tags: [
        "previdência complementar",
        "fundo de pensão",
        "PREVIC",
        "aposentadoria privada"
      ]),
  LeiPilulas(
      id: "loas",
      nome: "Lei Orgânica da Assistência Social",
      sigla: "LOAS",
      descricao: "Lei nº 8.742/1993",
      tipo: "previdenciario",
      cor: Color(0xFF0D9488),
      tags: [
        "assistência social",
        "LOAS",
        "BPC",
        "benefício assistencial",
        "CRAS",
        "CREAS",
        "SUAS"
      ]),
  LeiPilulas(
      id: "ced2015",
      nome: "Código de Ética e Disciplina da OAB",
      sigla: "CED/2015",
      descricao: "Código de Ética e Disciplina (Resolução 02/2015)",
      tipo: "oab",
      cor: Color(0xFFEF4444),
      tags: [
        "oab",
        "código de ética",
        "advocacia",
        "deontologia",
        "honorários",
        "sigilo",
        "disciplina"
      ]),
  LeiPilulas(
      id: "ced1995",
      nome: "Código de Ética Histórico de 1995",
      sigla: "CED/1995",
      descricao: "Código de Ética e Disciplina da OAB (Histórico 1995)",
      tipo: "oab",
      cor: Color(0xFFEF4444),
      tags: ["oab", "código de ética 1995", "histórico", "ética"]),
  LeiPilulas(
      id: "reg_oab",
      nome: "Regulamento Geral da OAB",
      sigla: "RG/OAB",
      descricao: "Regulamento Geral do Estatuto da Advocacia e da OAB",
      tipo: "oab",
      cor: Color(0xFF10B981),
      tags: [
        "oab",
        "regulamento geral",
        "conselho federal",
        "seccionais",
        "inscrição"
      ]),
  LeiPilulas(
      id: "prov205",
      nome: "Marketing e Publicidade na Internet",
      sigla: "PROV. 205/21",
      descricao: "Marketing e Publicidade Jurídica na Internet",
      tipo: "oab",
      cor: Color(0xFFF59E0B),
      tags: [
        "oab",
        "marketing jurídico",
        "publicidade",
        "redes sociais",
        "provimento 205"
      ]),
  LeiPilulas(
      id: "prov188",
      nome: "Investigação Defensiva do Advogado",
      sigla: "PROV. 188/18",
      descricao: "Regulamenta o Exercício da Investigação Defensiva",
      tipo: "oab",
      cor: Color(0xFFF59E0B),
      tags: [
        "oab",
        "investigação defensiva",
        "processo penal",
        "provimento 188"
      ]),
  LeiPilulas(
      id: "prov112",
      nome: "Sociedades de Advogados",
      sigla: "PROV. 112/06",
      descricao: "Sociedades Simples e Unipessoais de Advocacia",
      tipo: "oab",
      cor: Color(0xFFF59E0B),
      tags: ["oab", "sociedade de advogados", "sociedade unipessoal"]),
  LeiPilulas(
      id: "prov144",
      nome: "Exame de Ordem Unificado",
      sigla: "PROV. 144/11",
      descricao: "Normas do Exame de Ordem Unificado Nacional",
      tipo: "oab",
      cor: Color(0xFFF59E0B),
      tags: ["oab", "exame de ordem", "prova oab"]),
  LeiPilulas(
      id: "res02",
      nome: "Aprovação do Código de Ética",
      sigla: "RES. 02/15",
      descricao: "Aprova o Código de Ética e Disciplina da OAB",
      tipo: "oab",
      cor: Color(0xFF8B5CF6),
      tags: ["oab", "resolução 02", "cfoab"]),
  LeiPilulas(
      id: "res01",
      nome: "Regimento Interno do CFOAB",
      sigla: "RES. 01/11",
      descricao: "Regimento Interno do Conselho Federal da OAB",
      tipo: "oab",
      cor: Color(0xFF8B5CF6),
      tags: ["oab", "regimento interno", "cfoab"]),
];

