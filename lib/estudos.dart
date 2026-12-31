// Estudos e Mapa Mental, convertidos do Vacatio real:
// EstudosHub.tsx (/estudos sem parametros), Estudar.tsx (menu e
// seletores de lei e artigo) e MindMapSimple.tsx (arvore hierarquica
// expansivel). No real o MindMapView do Estudar e um stub
// indisponivel; aqui a tela monta o mapa da estrutura do proprio
// artigo (caput, paragrafos, incisos e alineas) no visual do
// MindMapSimple, sem inventar conteudo fora da lei seca.
//
// Mesmo Supabase: study_sessions, rpc estatisticas_estudo, tabela da
// lei (numero, rotulo, caput, paragrafos, incisos, alineas) e o gate
// feature_limits e feature_usage com a chave mapa_mental, igual ao
// usePremiumUsage real. Sem Aprender e sem Legislacao Estadual.
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'estudos_dados.dart';
export 'estudos_dados.dart';
import 'constituicoes_antigas.dart';
import 'conta_planos.dart';
import 'estudar.dart' show TelaEstudarVacatio;
import 'main.dart'
    show
        abrirCatalogoLegislacaoEstudos,
        abrirCategoriaLegislacaoEstudos,
        contagensCatalogoVade;
import 'resumos.dart' show TelaResumosJuridicos;
import 'rotas_deferred.dart' show TelaVideoaulasDeferred;

const leisEstudoVacatio = <LeiEstudoVacatio>[
  LeiEstudoVacatio(
      id: 'cf88',
      nome: 'Constituição Federal de 1988',
      sigla: 'CF/88',
      tabela: 'cf'),
  LeiEstudoVacatio(
      id: 'cf1969',
      nome: 'Constituição de 1967 (EC 01/1969)',
      sigla: 'EC 01/69',
      tabela: 'constituicao-1969'),
  LeiEstudoVacatio(
      id: 'cf1967',
      nome: 'Constituição de 1967',
      sigla: 'CF/1967',
      tabela: 'constituicao-1967'),
  LeiEstudoVacatio(
      id: 'cf1946',
      nome: 'Constituição de 1946',
      sigla: 'CF/1946',
      tabela: 'constituicao-1946'),
  LeiEstudoVacatio(
      id: 'cf1937',
      nome: 'Constituição de 1937 (Polaca)',
      sigla: 'CF/1937',
      tabela: 'constituicao-1937'),
  LeiEstudoVacatio(
      id: 'cf1934',
      nome: 'Constituição de 1934',
      sigla: 'CF/1934',
      tabela: 'constituicao-1934'),
  LeiEstudoVacatio(
      id: 'cf1891',
      nome: 'Constituição de 1891',
      sigla: 'CF/1891',
      tabela: 'constituicao-1891'),
  LeiEstudoVacatio(
      id: 'cf1824',
      nome: 'Constituição Imperial de 1824',
      sigla: 'CF/1824',
      tabela: 'constituicao-1824'),
  LeiEstudoVacatio(
      id: 'cp', nome: 'Código Penal', sigla: 'CP', tabela: 'CP_CODIGO_PENAL'),
  LeiEstudoVacatio(
      id: 'cc', nome: 'Código Civil', sigla: 'CC', tabela: 'CC_CODIGO_CIVIL'),
  LeiEstudoVacatio(
      id: 'cpc',
      nome: 'Código de Processo Civil',
      sigla: 'CPC',
      tabela: 'CPC_CODIGO_PROCESSO_CIVIL'),
  LeiEstudoVacatio(
      id: 'cpp',
      nome: 'Código de Processo Penal',
      sigla: 'CPP',
      tabela: 'CPP_CODIGO_PROCESSO_PENAL'),
  LeiEstudoVacatio(
      id: 'ctn',
      nome: 'Código Tributário Nacional',
      sigla: 'CTN',
      tabela: 'CTN_CODIGO_TRIBUTARIO_NACIONAL'),
  LeiEstudoVacatio(
      id: 'cdc',
      nome: 'Código de Defesa do Consumidor',
      sigla: 'CDC',
      tabela: 'CDC_CODIGO_DEFESA_CONSUMIDOR'),
  LeiEstudoVacatio(
      id: 'clt',
      nome: 'Consolidação das Leis do Trabalho',
      sigla: 'CLT',
      tabela: 'CLT_CONSOLIDACAO_LEIS_TRABALHO'),
  LeiEstudoVacatio(
      id: 'ctb',
      nome: 'Código de Trânsito Brasileiro',
      sigla: 'CTB',
      tabela: 'CTB_CODIGO_TRANSITO_BRASILEIRO'),
  LeiEstudoVacatio(
      id: 'ce',
      nome: 'Código Eleitoral',
      sigla: 'CE',
      tabela: 'CE_CODIGO_ELEITORAL'),
  LeiEstudoVacatio(
      id: 'cpm',
      nome: 'Código Penal Militar',
      sigla: 'CPM',
      tabela: 'CPM_CODIGO_PENAL_MILITAR'),
  LeiEstudoVacatio(
      id: 'cppm',
      nome: 'Código de Processo Penal Militar',
      sigla: 'CPPM',
      tabela: 'CPPM_CODIGO_PROCESSO_PENAL_MILITAR'),
  LeiEstudoVacatio(
      id: 'cflor',
      nome: 'Código Florestal',
      sigla: 'CF/2012',
      tabela: 'CFLOR_CODIGO_FLORESTAL'),
  LeiEstudoVacatio(
      id: 'ccom',
      nome: 'Código Comercial',
      sigla: 'CCom',
      tabela: 'CCOM_CODIGO_COMERCIAL'),
  LeiEstudoVacatio(
      id: 'cba',
      nome: 'Código Brasileiro de Aeronáutica',
      sigla: 'CBA',
      tabela: 'CBA_CODIGO_BRASILEIRO_AERONAUTICA'),
  LeiEstudoVacatio(
      id: 'cagua',
      nome: 'Código de Águas',
      sigla: 'CAgua',
      tabela: 'CAGUA_CODIGO_AGUAS'),
  LeiEstudoVacatio(
      id: 'cmin',
      nome: 'Código de Minas',
      sigla: 'CMin',
      tabela: 'CMIN_CODIGO_MINAS'),
  LeiEstudoVacatio(
      id: 'ctel',
      nome: 'Código Brasileiro de Telecomunicações',
      sigla: 'CTel',
      tabela: 'CTEL_CODIGO_TELECOMUNICACOES'),
  LeiEstudoVacatio(
      id: 'eca',
      nome: 'Estatuto da Criança e do Adolescente',
      sigla: 'ECA',
      tabela: 'ECA_ESTATUTO_CRIANCA_ADOLESCENTE'),
  LeiEstudoVacatio(
      id: 'ei',
      nome: 'Estatuto do Idoso',
      sigla: 'EI',
      tabela: 'EI_ESTATUTO_IDOSO'),
  LeiEstudoVacatio(
      id: 'epd',
      nome: 'Estatuto da Pessoa com Deficiência',
      sigla: 'PCD',
      tabela: 'EPD_ESTATUTO_PESSOA_DEFICIENCIA'),
  LeiEstudoVacatio(
      id: 'eir',
      nome: 'Estatuto da Igualdade Racial',
      sigla: 'EIR',
      tabela: 'EIR_ESTATUTO_IGUALDADE_RACIAL'),
  LeiEstudoVacatio(
      id: 'ec',
      nome: 'Estatuto da Cidade',
      sigla: 'EC',
      tabela: 'EC_ESTATUTO_CIDADE'),
  LeiEstudoVacatio(
      id: 'ed',
      nome: 'Estatuto do Desarmamento',
      sigla: 'ED',
      tabela: 'ED_ESTATUTO_DESARMAMENTO'),
  LeiEstudoVacatio(
      id: 'eoab',
      nome: 'Estatuto da OAB',
      sigla: 'EOAB',
      tabela: 'EOAB_ESTATUTO_OAB'),
  LeiEstudoVacatio(
      id: 'et',
      nome: 'Estatuto do Torcedor',
      sigla: 'ET',
      tabela: 'ET_ESTATUTO_TORCEDOR'),
  LeiEstudoVacatio(
      id: 'ej',
      nome: 'Estatuto da Juventude',
      sigla: 'EJ',
      tabela: 'EJ_ESTATUTO_JUVENTUDE'),
  LeiEstudoVacatio(
      id: 'em',
      nome: 'Estatuto dos Militares',
      sigla: 'EM',
      tabela: 'EM_ESTATUTO_MILITARES'),
  LeiEstudoVacatio(
      id: 'eind',
      nome: 'Estatuto do Índio',
      sigla: 'EInd',
      tabela: 'EIND_ESTATUTO_INDIO'),
  LeiEstudoVacatio(
      id: 'eterra',
      nome: 'Estatuto da Terra',
      sigla: 'ETerra',
      tabela: 'ETERRA_ESTATUTO_TERRA'),
  LeiEstudoVacatio(
      id: 'emig',
      nome: 'Estatuto da Migração',
      sigla: 'EMig',
      tabela: 'EMIG_ESTATUTO_MIGRACAO'),
  LeiEstudoVacatio(
      id: 'eref',
      nome: 'Estatuto do Refugiado',
      sigla: 'ERef',
      tabela: 'EREF_ESTATUTO_REFUGIADO'),
  LeiEstudoVacatio(
      id: 'emet',
      nome: 'Estatuto da Metrópole',
      sigla: 'EMet',
      tabela: 'EMET_ESTATUTO_METROPOLE'),
  LeiEstudoVacatio(
      id: 'emus',
      nome: 'Estatuto dos Museus',
      sigla: 'EMus',
      tabela: 'EMUS_ESTATUTO_MUSEUS'),
  LeiEstudoVacatio(
      id: 'eme',
      nome: 'Estatuto Nacional da Microempresa',
      sigla: 'EME',
      tabela: 'EME_ESTATUTO_MICROEMPRESA'),
  LeiEstudoVacatio(
      id: 'epc',
      nome: 'Estatuto da Pessoa com Câncer',
      sigla: 'EPC',
      tabela: 'EPC_ESTATUTO_PESSOA_CANCER'),
  LeiEstudoVacatio(
      id: 'lep',
      nome: 'Lei de Execução Penal',
      sigla: 'LEP',
      tabela: 'LEP_EXECUCAO_PENAL'),
  LeiEstudoVacatio(
      id: 'lmp',
      nome: 'Lei Maria da Penha',
      sigla: 'LMP',
      tabela: 'LMP_MARIA_PENHA'),
  LeiEstudoVacatio(
      id: 'ld', nome: 'Lei de Drogas', sigla: 'LD', tabela: 'LD_LEI_DROGAS'),
  LeiEstudoVacatio(
      id: 'loc',
      nome: 'Lei de Organização Criminosa',
      sigla: 'LOC',
      tabela: 'LOC_ORGANIZACAO_CRIMINOSA'),
  LeiEstudoVacatio(
      id: 'laa',
      nome: 'Lei de Abuso de Autoridade',
      sigla: 'LAA',
      tabela: 'LAA_ABUSO_AUTORIDADE'),
  LeiEstudoVacatio(
      id: 'lit',
      nome: 'Lei de Interceptação Telefônica',
      sigla: 'LIT',
      tabela: 'LIT_INTERCEPTACAO_TELEFONICA'),
  LeiEstudoVacatio(
      id: 'l8112',
      nome: 'Estatuto dos Servidores Federais',
      sigla: 'L8112',
      tabela: 'L8112_SERVIDORES_FEDERAIS'),
  LeiEstudoVacatio(
      id: 'lia',
      nome: 'Lei de Improbidade Administrativa',
      sigla: 'LIA',
      tabela: 'LIA_IMPROBIDADE_ADMINISTRATIVA'),
  LeiEstudoVacatio(
      id: 'nll',
      nome: 'Nova Lei de Licitações',
      sigla: 'NLL',
      tabela: 'NLL_LICITACOES'),
  LeiEstudoVacatio(
      id: 'lms',
      nome: 'Lei do Mandado de Segurança',
      sigla: 'LMS',
      tabela: 'LMS_MANDADO_SEGURANCA'),
  LeiEstudoVacatio(
      id: 'lacp',
      nome: 'Lei da Ação Civil Pública',
      sigla: 'LACP',
      tabela: 'LACP_ACAO_CIVIL_PUBLICA'),
  LeiEstudoVacatio(
      id: 'lje',
      nome: 'Lei dos Juizados Especiais',
      sigla: 'LJE',
      tabela: 'LJE_JUIZADOS_ESPECIAIS'),
  LeiEstudoVacatio(
      id: 'lgpd',
      nome: 'Lei Geral de Proteção de Dados',
      sigla: 'LGPD',
      tabela: 'LGPD_PROTECAO_DADOS'),
  LeiEstudoVacatio(
      id: 'mci',
      nome: 'Marco Civil da Internet',
      sigla: 'MCI',
      tabela: 'MCI_MARCO_CIVIL_INTERNET'),
  LeiEstudoVacatio(
      id: 'lf',
      nome: 'Lei de Falências e Recuperação',
      sigla: 'LF',
      tabela: 'LF_FALENCIAS'),
  LeiEstudoVacatio(
      id: 'la',
      nome: 'Lei de Arbitragem',
      sigla: 'LA',
      tabela: 'LA_ARBITRAGEM'),
  LeiEstudoVacatio(
      id: 'li',
      nome: 'Lei do Inquilinato',
      sigla: 'LI',
      tabela: 'LI_INQUILINATO'),
  LeiEstudoVacatio(
      id: 'lrp',
      nome: 'Lei de Registros Públicos',
      sigla: 'LRP',
      tabela: 'LRP_REGISTROS_PUBLICOS'),
  LeiEstudoVacatio(
      id: 'loman',
      nome: 'Lei Orgânica da Magistratura',
      sigla: 'LOMAN',
      tabela: 'LOMAN_LEI_ORGANICA_MAGISTRATURA'),
  LeiEstudoVacatio(
      id: 'lat',
      nome: 'Lei Antiterrorismo',
      sigla: 'LAT',
      tabela: 'LAT_ANTITERRORISMO'),
  LeiEstudoVacatio(
      id: 'lindb',
      nome: 'Lei de Introdução às Normas do Direito Brasileiro',
      sigla: 'LINDB',
      tabela: 'LINDB_INTRODUCAO_NORMAS'),
  LeiEstudoVacatio(
      id: 'lch',
      nome: 'Lei de Crimes Hediondos',
      sigla: 'LCH',
      tabela: 'LCH_CRIMES_HEDIONDOS'),
  LeiEstudoVacatio(
      id: 'ltort',
      nome: 'Lei de Tortura',
      sigla: 'LTort',
      tabela: 'LTORT_TORTURA'),
  LeiEstudoVacatio(
      id: 'lca',
      nome: 'Lei de Crimes Ambientais',
      sigla: 'LCA',
      tabela: 'LCA_CRIMES_AMBIENTAIS'),
  LeiEstudoVacatio(
      id: 'lrac',
      nome: 'Lei de Racismo',
      sigla: 'LRac',
      tabela: 'LRAC_RACISMO'),
  LeiEstudoVacatio(
      id: 'llav',
      nome: 'Lei de Lavagem de Dinheiro',
      sigla: 'LLav',
      tabela: 'LLAV_LAVAGEM_DINHEIRO'),
  LeiEstudoVacatio(
      id: 'lpaf',
      nome: 'Lei de Processo Administrativo Federal',
      sigla: 'LPAF',
      tabela: 'LPAF_PROCESSO_ADMINISTRATIVO'),
  LeiEstudoVacatio(
      id: 'lrf',
      nome: 'Lei de Responsabilidade Fiscal',
      sigla: 'LRF',
      tabela: 'LRF_RESPONSABILIDADE_FISCAL'),
  LeiEstudoVacatio(
      id: 'lai',
      nome: 'Lei de Acesso à Informação',
      sigla: 'LAI',
      tabela: 'LAI_ACESSO_INFORMACAO'),
  LeiEstudoVacatio(
      id: 'lap',
      nome: 'Lei da Ação Popular',
      sigla: 'LAP',
      tabela: 'LAP_ACAO_POPULAR'),
  LeiEstudoVacatio(
      id: 'lcp',
      nome: 'Lei de Contravenções Penais',
      sigla: 'LCP',
      tabela: 'LCP_CONTRAVENCOES_PENAIS'),
  LeiEstudoVacatio(
      id: 'ldb',
      nome: 'Lei de Diretrizes e Bases da Educação',
      sigla: 'LDB',
      tabela: 'LDB_DIRETRIZES_EDUCACAO'),
  LeiEstudoVacatio(
      id: 'lomp',
      nome: 'Lei Orgânica do Ministério Público',
      sigla: 'LOMP',
      tabela: 'LOMP_ORGANICA_MP'),
  LeiEstudoVacatio(
      id: 'lsa',
      nome: 'Lei das Sociedades por Ações',
      sigla: 'LSA',
      tabela: 'LSA_SOCIEDADES_ACOES'),
  LeiEstudoVacatio(
      id: 'lpi',
      nome: 'Lei de Propriedade Industrial',
      sigla: 'LPI',
      tabela: 'LPI_PROPRIEDADE_INDUSTRIAL'),
  LeiEstudoVacatio(
      id: 'lda',
      nome: 'Lei de Direitos Autorais',
      sigla: 'LDA',
      tabela: 'LDA_DIREITOS_AUTORAIS'),
  LeiEstudoVacatio(
      id: 'lace',
      nome: 'Lei Anticorrupção Empresarial',
      sigla: 'LACE',
      tabela: 'LACE_ANTICORRUPCAO'),
  LeiEstudoVacatio(
      id: 'lcon',
      nome: 'Lei de Concessões',
      sigla: 'LCon',
      tabela: 'LCON_CONCESSOES'),
  LeiEstudoVacatio(
      id: 'lppp',
      nome: 'Lei de PPPs',
      sigla: 'LPPP',
      tabela: 'LPPP_PARCERIAS_PUBLICO_PRIVADAS'),
  LeiEstudoVacatio(
      id: 'lhd',
      nome: 'Lei do Habeas Data',
      sigla: 'LHD',
      tabela: 'LHD_HABEAS_DATA'),
  LeiEstudoVacatio(
      id: 'lmi',
      nome: 'Lei do Mandado de Injunção',
      sigla: 'LMI',
      tabela: 'LMI_MANDADO_INJUNCAO'),
  LeiEstudoVacatio(
      id: 'lpp',
      nome: 'Lei dos Partidos Políticos',
      sigla: 'LPP',
      tabela: 'LPP_PARTIDOS_POLITICOS'),
  LeiEstudoVacatio(
      id: 'lele',
      nome: 'Lei das Eleições',
      sigla: 'LEle',
      tabela: 'LELE_ELEICOES'),
  LeiEstudoVacatio(
      id: 'lfl',
      nome: 'Lei da Ficha Limpa',
      sigla: 'LFL',
      tabela: 'LFL_FICHA_LIMPA'),
  LeiEstudoVacatio(
      id: 'lcsf',
      nome: 'Lei de Crimes contra o Sistema Financeiro',
      sigla: 'LCSF',
      tabela: 'LCSF_CRIMES_SISTEMA_FINANCEIRO'),
  LeiEstudoVacatio(
      id: 'lpt',
      nome: 'Lei de Proteção de Testemunhas',
      sigla: 'LPT',
      tabela: 'LPT_PROTECAO_TESTEMUNHAS'),
  LeiEstudoVacatio(
      id: 'lpsu',
      nome: 'Lei de Parcelamento do Solo Urbano',
      sigla: 'LPSU',
      tabela: 'LPSU_PARCELAMENTO_SOLO'),
  LeiEstudoVacatio(
      id: 'lalp',
      nome: 'Lei de Alienação Parental',
      sigla: 'LAlP',
      tabela: 'LALP_ALIENACAO_PARENTAL'),
  LeiEstudoVacatio(
      id: 'lalim',
      nome: 'Lei de Alimentos',
      sigla: 'LAlim',
      tabela: 'LALIM_ALIMENTOS'),
  LeiEstudoVacatio(
      id: 'lcade',
      nome: 'Lei do CADE / Antitruste',
      sigla: 'LCADE',
      tabela: 'LCADE_ANTITRUSTE'),
  LeiEstudoVacatio(
      id: 'lsus',
      nome: 'Lei do SUS',
      sigla: 'LSUS',
      tabela: 'LSUS_SISTEMA_UNICO_SAUDE'),
  LeiEstudoVacatio(
      id: 'lbio',
      nome: 'Lei de Biossegurança',
      sigla: 'LBio',
      tabela: 'LBIO_BIOSSEGURANCA'),
  LeiEstudoVacatio(
      id: 'lci',
      nome: 'Lei de Crimes Informáticos',
      sigla: 'LCI',
      tabela: 'LCI_CRIMES_INFORMATICOS'),
  LeiEstudoVacatio(
      id: 'line',
      nome: 'Lei de Inelegibilidades',
      sigla: 'LIne',
      tabela: 'LINE_INELEGIBILIDADES'),
  LeiEstudoVacatio(
      id: 'lotcu',
      nome: 'Lei Orgânica do TCU',
      sigla: 'LOTCU',
      tabela: 'LOTCU_ORGANICA_TCU'),
  LeiEstudoVacatio(
      id: 'lle',
      nome: 'Lei de Liberdade Econômica',
      sigla: 'LLE',
      tabela: 'LLE_LIBERDADE_ECONOMICA'),
  LeiEstudoVacatio(
      id: 'ces',
      nome: 'Código de Ética do Servidor Público',
      sigla: 'CES',
      tabela: 'CES_CODIGO_ETICA_SERVIDOR'),
  LeiEstudoVacatio(
      id: 'lmls',
      nome: 'Marco Legal das Startups',
      sigla: 'LMLS',
      tabela: 'LMLS_MARCO_LEGAL_STARTUPS'),
  LeiEstudoVacatio(
      id: 'lrt',
      nome: 'Reforma Tributária',
      sigla: 'LRT',
      tabela: 'LRT_REFORMA_TRIBUTARIA'),
  LeiEstudoVacatio(
      id: 'lei-desapropriacao',
      nome: 'Lei de Desapropriação',
      sigla: 'LDES',
      tabela: 'lei-desapropriacao'),
  LeiEstudoVacatio(
      id: 'lei-identificacao-criminal',
      nome: 'Lei de Identificação Criminal',
      sigla: 'LIC',
      tabela: 'lei-identificacao-criminal'),
  LeiEstudoVacatio(
      id: 'lei-adpf', nome: 'Lei da ADPF', sigla: 'ADPF', tabela: 'lei-adpf'),
  LeiEstudoVacatio(
      id: 'lei-adi-adc',
      nome: 'Lei da ADI e ADC',
      sigla: 'ADI/ADC',
      tabela: 'lei-adi-adc'),
  LeiEstudoVacatio(
      id: 'lei-juizados-fazenda',
      nome: 'Juizados Especiais da Fazenda Pública',
      sigla: 'JEFP',
      tabela: 'lei-juizados-fazenda'),
  LeiEstudoVacatio(
      id: 'lei-juizados-federais',
      nome: 'Juizados Especiais Federais',
      sigla: 'JEF',
      tabela: 'lei-juizados-federais'),
  LeiEstudoVacatio(
      id: 'lei-crimes-responsabilidade',
      nome: 'Crimes de Responsabilidade',
      sigla: 'LCR',
      tabela: 'lei-crimes-responsabilidade'),
  LeiEstudoVacatio(
      id: 'lei-crimes-tributario',
      nome: 'Crimes contra a Ordem Tributária',
      sigla: 'LCOT',
      tabela: 'lei-crimes-tributario'),
  LeiEstudoVacatio(
      id: 'lei-defensoria',
      nome: 'Lei Orgânica da Defensoria Pública',
      sigla: 'LODP',
      tabela: 'lei-defensoria'),
  LeiEstudoVacatio(
      id: 'lei-governo-digital',
      nome: 'Lei do Governo Digital',
      sigla: 'LGD',
      tabela: 'lei-governo-digital'),
  LeiEstudoVacatio(
      id: 'lei-residuos-solidos',
      nome: 'Política Nacional de Resíduos Sólidos',
      sigla: 'PNRS',
      tabela: 'lei-residuos-solidos'),
  LeiEstudoVacatio(
      id: 'lei-superendividamento',
      nome: 'Lei do Superendividamento',
      sigla: 'LSUPER',
      tabela: 'lei-superendividamento'),
  LeiEstudoVacatio(
      id: 'lei-greve',
      nome: 'Lei de Greve',
      sigla: 'LGREV',
      tabela: 'lei-greve'),
  LeiEstudoVacatio(
      id: 'lei-prisao-temporaria',
      nome: 'Lei de Prisão Temporária',
      sigla: 'LPTEMP',
      tabela: 'lei-prisao-temporaria'),
  LeiEstudoVacatio(
      id: 'lei-pacote-anticrime',
      nome: 'Pacote Anticrime',
      sigla: 'PAC',
      tabela: 'lei-pacote-anticrime'),
  LeiEstudoVacatio(
      id: 'lei-meio-ambiente',
      nome: 'Política Nacional do Meio Ambiente',
      sigla: 'PNMA',
      tabela: 'lei-meio-ambiente'),
  LeiEstudoVacatio(
      id: 'lei-recursos-hidricos',
      nome: 'Política Nacional de Recursos Hídricos',
      sigla: 'PNRH',
      tabela: 'lei-recursos-hidricos'),
  LeiEstudoVacatio(
      id: 'lei-mediacao',
      nome: 'Lei de Mediação',
      sigla: 'LMED',
      tabela: 'lei-mediacao'),
  LeiEstudoVacatio(
      id: 'lei-execucao-fiscal',
      nome: 'Lei de Execução Fiscal',
      sigla: 'LEF',
      tabela: 'lei-execucao-fiscal'),
  LeiEstudoVacatio(
      id: 'lei-henry-borel',
      nome: 'Lei Henry Borel',
      sigla: 'LHB',
      tabela: 'lei-henry-borel'),
  LeiEstudoVacatio(
      id: 'lei-escuta-protegida',
      nome: 'Lei da Escuta Protegida',
      sigla: 'LEPPROT',
      tabela: 'lei-escuta-protegida'),
  LeiEstudoVacatio(
      id: 'lei-sinase', nome: 'SINASE', sigla: 'SINASE', tabela: 'lei-sinase'),
  LeiEstudoVacatio(
      id: 'lei-oscip',
      nome: 'Lei das OSCIP',
      sigla: 'LOSCIP',
      tabela: 'lei-oscip'),
  LeiEstudoVacatio(
      id: 'lbps',
      nome: 'Lei de Benefícios da Previdência',
      sigla: 'LBPS',
      tabela: 'LBPS_BENEFICIOS_PREVIDENCIA'),
  LeiEstudoVacatio(
      id: 'lcss',
      nome: 'Lei do Custeio da Seguridade Social',
      sigla: 'LCSS',
      tabela: 'LCSS_CUSTEIO_SEGURIDADE'),
  LeiEstudoVacatio(
      id: 'lpc',
      nome: 'Lei da Previdência Complementar',
      sigla: 'LPC',
      tabela: 'LPC_PREVIDENCIA_COMPLEMENTAR'),
  LeiEstudoVacatio(
      id: 'loas',
      nome: 'Lei Orgânica da Assistência Social',
      sigla: 'LOAS',
      tabela: 'LOAS_ASSISTENCIA_SOCIAL'),
  LeiEstudoVacatio(
      id: 'ced2015',
      nome: 'Código de Ética e Disciplina da OAB',
      sigla: 'CED/2015',
      tabela: 'codigo-etica-oab-2015'),
  LeiEstudoVacatio(
      id: 'ced1995',
      nome: 'Código de Ética Histórico de 1995',
      sigla: 'CED/1995',
      tabela: 'codigo-etica-oab-1995'),
  LeiEstudoVacatio(
      id: 'reg_oab',
      nome: 'Regulamento Geral da OAB',
      sigla: 'RG/OAB',
      tabela: 'regulamento-geral-oab'),
  LeiEstudoVacatio(
      id: 'prov205',
      nome: 'Marketing e Publicidade na Internet',
      sigla: 'PROV. 205/21',
      tabela: 'provimento-205-2021-oab'),
  LeiEstudoVacatio(
      id: 'prov188',
      nome: 'Investigação Defensiva do Advogado',
      sigla: 'PROV. 188/18',
      tabela: 'provimento-188-2018-oab'),
  LeiEstudoVacatio(
      id: 'prov112',
      nome: 'Sociedades de Advogados',
      sigla: 'PROV. 112/06',
      tabela: 'provimento-112-2006-oab'),
  LeiEstudoVacatio(
      id: 'prov144',
      nome: 'Exame de Ordem Unificado',
      sigla: 'PROV. 144/11',
      tabela: 'provimento-144-2011-oab'),
  LeiEstudoVacatio(
      id: 'res02',
      nome: 'Aprovação do Código de Ética',
      sigla: 'RES. 02/15',
      tabela: 'resolucao-02-2015-oab'),
  LeiEstudoVacatio(
      id: 'res01',
      nome: 'Regimento Interno do CFOAB',
      sigla: 'RES. 01/11',
      tabela: 'resolucao-01-2011-oab'),
];

class TelaEstudosVacatio extends StatefulWidget {
  const TelaEstudosVacatio({
    super.key,
    this.gateway,
    this.sessoesInjetadas,
    this.estatisticasInjetadas,
    this.agora,
    this.onQuestoes,
    this.onFlashcards,
    this.onResumos,
    this.onDesempenho,
    this.onRevisar,
  });

  final EstudosGateway? gateway;
  final List<SessaoEstudoVacatio>? sessoesInjetadas;
  final List<EstatisticaLeiEstudoVacatio>? estatisticasInjetadas;
  final DateTime? agora;
  final VoidCallback? onQuestoes;
  final VoidCallback? onFlashcards;
  final VoidCallback? onResumos;
  final VoidCallback? onDesempenho;
  final void Function(String tabela, String artigo)? onRevisar;

  @override
  State<TelaEstudosVacatio> createState() => _TelaEstudosVacatioState();
}

class _TelaEstudosVacatioState extends State<TelaEstudosVacatio> {
  List<SessaoEstudoVacatio> _sessoes = const [];
  List<EstatisticaLeiEstudoVacatio> _lawStats = const [];
  bool _carregando = true;

  EstudosGateway get _gateway => widget.gateway ?? SupabaseEstudosGateway();
  DateTime get _hoje => widget.agora ?? DateTime.now();

  static const _metaDiaria = 5;
  static final _proximaProva = DateTime(2026, 7, 20);

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    final sessoes = widget.sessoesInjetadas ?? await _gateway.sessoes();
    final stats =
        widget.estatisticasInjetadas ?? await _gateway.estatisticasLeis();
    if (!mounted) return;
    setState(() {
      _sessoes = sessoes;
      _lawStats = stats;
      _carregando = false;
    });
  }

  String _chaveDia(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _abrirEstudar() {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => const TelaEstudarVacatio()));
  }

  @override
  Widget build(BuildContext context) {
    final hoje = _hoje;
    final hojeKey = _chaveDia(hoje);
    final porDia = <String, int>{};
    for (final s in _sessoes) {
      final k = _chaveDia(s.createdAt.toLocal());
      porDia[k] = (porDia[k] ?? 0) + 1;
    }
    final hojeCount = porDia[hojeKey] ?? 0;
    final metaPct = (hojeCount / _metaDiaria * 100).round().clamp(0, 100);

    var streak = 0;
    var cursor = DateTime(hoje.year, hoje.month, hoje.day);
    if (!porDia.containsKey(_chaveDia(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (porDia.containsKey(_chaveDia(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final inicioSemana = DateTime(hoje.year, hoje.month, hoje.day)
        .subtract(Duration(days: hoje.weekday % 7));
    const rotulosSemana = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];
    final semana = [
      for (var i = 0; i < 7; i++)
        (
          data: inicioSemana.add(Duration(days: i)),
          rotulo: rotulosSemana[i],
          count: porDia[_chaveDia(inicioSemana.add(Duration(days: i)))] ?? 0,
        ),
    ];

    final diasProva = _proximaProva.difference(hoje).inDays;
    final totalSessoes = _sessoes.length;
    final totalQuestoes = _sessoes.fold<int>(0, (s, x) => s + x.total);
    final totalCorretas = _sessoes.fold<int>(0, (s, x) => s + x.correct);
    final avgPct =
        totalQuestoes > 0 ? (totalCorretas / totalQuestoes * 100).round() : 0;

    final fracosMapa =
        <String, ({int total, int correct, String tabela, String artigo})>{};
    for (final s in _sessoes.where((s) => s.mode == 'questoes')) {
      final chave = '${s.tabelaNome}:${s.artigoNumero}';
      final atual = fracosMapa[chave];
      fracosMapa[chave] = (
        total: (atual?.total ?? 0) + s.total,
        correct: (atual?.correct ?? 0) + s.correct,
        tabela: s.tabelaNome,
        artigo: s.artigoNumero,
      );
    }
    final fracos = fracosMapa.values
        .where((v) => v.total >= 3)
        .map((v) => (
              tabela: v.tabela,
              artigo: v.artigo,
              pct: (v.correct / v.total * 100).round(),
            ))
        .toList()
      ..sort((a, b) => a.pct.compareTo(b.pct));

    final saudacao = hoje.hour < 12
        ? 'Bom dia'
        : (hoje.hour < 18 ? 'Boa tarde' : 'Boa noite');

    final features = <({
      String id,
      String label,
      IconData icone,
      Color cor,
      VoidCallback? onTap,
    })>[
      (
        id: 'questoes',
        label: 'Questões',
        icone: Icons.help_outline,
        cor: const Color(0xFF10B981),
        onTap: widget.onQuestoes ?? _abrirEstudar,
      ),
      (
        id: 'flashcards',
        label: 'Flashcards',
        icone: Icons.layers_outlined,
        cor: const Color(0xFFA855F7),
        onTap: widget.onFlashcards ?? _abrirEstudar,
      ),
      (
        id: 'resumos',
        label: 'Resumos Jurídicos',
        icone: Icons.description_outlined,
        cor: const Color(0xFFF59E0B),
        onTap: widget.onResumos ??
            () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => TelaResumosJuridicos(
                          contagensLegislacao: contagensCatalogoVade,
                          onAbrirLegislacao: (categoria) =>
                              abrirCategoriaLegislacaoEstudos(
                                  context, categoria),
                          onVerTodaLegislacao: () =>
                              abrirCatalogoLegislacaoEstudos(context),
                        ))),
      ),
      (
        id: 'videoaulas',
        label: 'Videoaulas',
        icone: Icons.videocam_outlined,
        cor: const Color(0xFFEF4444),
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const TelaVideoaulasDeferred())),
      ),
      (
        id: 'plano',
        label: 'Plano',
        icone: Icons.event_available_outlined,
        cor: const Color(0xFF3B82F6),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const TelaPlanosVacatio())),
      ),
    ];

    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          CabecalhoAreaVacatio(
            titulo: 'Estudos',
            subtitulo:
                'Sua central OAB${streak > 0 ? ' · $streak dias de sequência' : ''}',
            icone: Icons.school_outlined,
            cor: const Color(0xFFBE123C),
          ),
          Expanded(
            child: ListView(
              padding:
                  const EdgeInsets.fromLTRB(margemConta, 20, margemConta, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [corPrincipalConta, Color(0xFFB31235)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome,
                              size: 16, color: Colors.white),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text('$saudacao, futuro(a) advogado(a)!',
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xE6FFFFFF))),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        diasProva > 0
                            ? 'Faltam $diasProva dias para a OAB'
                            : 'Continue firme nos estudos',
                        style: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hojeCount > 0
                            ? 'Você já completou $hojeCount ${hojeCount == 1 ? 'sessão' : 'sessões'} hoje'
                            : 'Comece o dia com uma prática rápida',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xCCFFFFFF)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                CartaoVacatio(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0x26E61942),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.gps_fixed_outlined,
                                size: 16, color: corPrincipalConta),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Meta diária',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w400)),
                                Text('$hojeCount/$_metaDiaria atividades',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: corMutedTextoConta)),
                              ],
                            ),
                          ),
                          Text('$metaPct%',
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: corPrincipalConta)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                          value: metaPct / 100,
                          minHeight: 10,
                          backgroundColor: const Color(0xFF242424),
                          color: corPrincipalConta,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      if (metaPct >= 100)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Meta concluída! Excelente trabalho.',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w400,
                                    color: Color(0xFF10B981))),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                CartaoVacatio(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Esta semana',
                                style: TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w400)),
                          ),
                          Text(
                              '${semana.where((d) => d.count > 0).length}/7 dias ativos',
                              style: const TextStyle(
                                  fontSize: 11, color: corMutedTextoConta)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (final dia in semana)
                            Expanded(
                              child: Opacity(
                                opacity: dia.data.isAfter(DateTime(
                                        hoje.year, hoje.month, hoje.day))
                                    ? 0.4
                                    : 1,
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: _chaveDia(dia.data) == hojeKey
                                        ? const Color(0x1AE61942)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    border: _chaveDia(dia.data) == hojeKey
                                        ? Border.all(
                                            color: const Color(0x4DE61942))
                                        : null,
                                  ),
                                  child: Column(
                                    children: [
                                      Text(dia.rotulo,
                                          style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w400,
                                              color: corMutedTextoConta)),
                                      const SizedBox(height: 6),
                                      Text('${dia.data.day}',
                                          style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w400,
                                              color:
                                                  _chaveDia(dia.data) == hojeKey
                                                      ? corPrincipalConta
                                                      : Colors.white)),
                                      const SizedBox(height: 6),
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: dia.count >= 3
                                              ? const Color(0xFF10B981)
                                              : dia.count == 2
                                                  ? corPrincipalConta
                                                  : dia.count == 1
                                                      ? const Color(0x80E61942)
                                                      : const Color(0xFF333333),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Row(
                  children: [
                    Expanded(
                      child: Text('Praticar agora',
                          style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 14,
                              fontWeight: FontWeight.w400)),
                    ),
                    Text('6 módulos',
                        style:
                            TextStyle(fontSize: 11, color: corMutedTextoConta)),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    for (final f in features)
                      Opacity(
                        opacity: f.onTap == null ? 0.6 : 1,
                        child: InkWell(
                          onTap: f.onTap,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            decoration: BoxDecoration(
                              color: corCardConta,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: corBordaConta),
                            ),
                            child: Stack(
                              children: [
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color:
                                                f.cor.withValues(alpha: 0.15),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Icon(f.icone,
                                              size: 24, color: f.cor),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(f.label,
                                            maxLines: 2,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w400)),
                                      ],
                                    ),
                                  ),
                                ),
                                if (f.onTap == null)
                                  Positioned(
                                    top: 6,
                                    right: 6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2E3036),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: const Text('Em breve',
                                          style: TextStyle(
                                              fontSize: 8,
                                              color: corMutedTextoConta)),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (!_carregando && totalSessoes > 0) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Seu desempenho',
                            style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 14,
                                fontWeight: FontWeight.w400)),
                      ),
                      TextButton(
                        onPressed: widget.onDesempenho ?? _abrirEstudar,
                        child: const Text('Ver tudo →'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final (rotulo, valor, icone, cor) in [
                        (
                          'Sessões',
                          '$totalSessoes',
                          Icons.menu_book_outlined,
                          const Color(0xFF3B82F6)
                        ),
                        (
                          'Questões',
                          '$totalQuestoes',
                          Icons.gps_fixed_outlined,
                          const Color(0xFFA855F7)
                        ),
                        (
                          'Acerto',
                          '$avgPct%',
                          Icons.trending_up_outlined,
                          const Color(0xFF10B981)
                        ),
                      ])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: CartaoVacatio(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                children: [
                                  Icon(icone, size: 16, color: cor),
                                  const SizedBox(height: 4),
                                  Text(valor,
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w400)),
                                  Text(rotulo,
                                      style: const TextStyle(
                                          fontSize: 10,
                                          color: corMutedTextoConta)),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (_lawStats.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  CartaoVacatio(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Áreas de domínio',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w400)),
                        const SizedBox(height: 12),
                        for (final s in _lawStats.take(4)) ...[
                          Row(
                            children: [
                              Expanded(
                                  child: Text(s.nome,
                                      style: const TextStyle(fontSize: 12))),
                              Text('${s.pct}%',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                      color: s.pct >= 70
                                          ? const Color(0xFF10B981)
                                          : s.pct >= 40
                                              ? corPrincipalConta
                                              : const Color(0xFFEF4444))),
                            ],
                          ),
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                              value: s.pct / 100,
                              minHeight: 6,
                              backgroundColor: const Color(0xFF242424),
                              color: s.pct >= 70
                                  ? const Color(0xFF10B981)
                                  : s.pct >= 40
                                      ? corPrincipalConta
                                      : const Color(0xFFEF4444),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                ],
                if (fracos.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  CartaoVacatio(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.error_outline,
                                size: 16, color: Color(0xFFEF4444)),
                            SizedBox(width: 8),
                            Text('Precisa revisar',
                                style: TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w400)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        for (final f in fracos.take(3))
                          InkWell(
                            onTap: () => widget.onRevisar != null
                                ? widget.onRevisar!(f.tabela, f.artigo)
                                : _abrirEstudar(),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Art. ${f.artigo}',
                                            style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w400)),
                                        Text(
                                            nomesTabelasEstudoVacatio[
                                                    f.tabela] ??
                                                f.tabela,
                                            style: const TextStyle(
                                                fontSize: 10,
                                                color: corMutedTextoConta)),
                                      ],
                                    ),
                                  ),
                                  Text('${f.pct}%',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w400,
                                          color: Color(0xFFEF4444))),
                                  const SizedBox(width: 8),
                                  const Text('Treinar →',
                                      style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w400,
                                          color: corPrincipalConta)),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (!_carregando && totalSessoes == 0) ...[
                  const SizedBox(height: 20),
                  CartaoVacatio(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(Icons.menu_book_outlined,
                            size: 40, color: Color(0x99E61942)),
                        const SizedBox(height: 12),
                        const Text('Comece sua jornada OAB',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w400)),
                        const SizedBox(height: 4),
                        const Text(
                            'Responda questões ou use flashcards para acompanhar sua evolução aqui.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 12, color: corMutedTextoConta)),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: widget.onQuestoes ?? _abrirEstudar,
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 44)),
                          child: const Text('Praticar agora'),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Mapa Mental no Estudos: seletor de lei e artigo do Estudar real e
// arvore do MindMapSimple real.
// ---------------------------------------------------------------------

class TelaSelecionarLeiMapaMentalVacatio extends StatelessWidget {
  const TelaSelecionarLeiMapaMentalVacatio({
    super.key,
    this.gateway,
    this.leisInjetadas,
    this.onSelecionarLei,
  });

  final EstudosGateway? gateway;
  final List<LeiEstudoVacatio>? leisInjetadas;
  final void Function(LeiEstudoVacatio lei)? onSelecionarLei;

  @override
  Widget build(BuildContext context) {
    final leis = (leisInjetadas ?? leisEstudoVacatio)
        .where((lei) => !ehConstituicaoAntiga(
              id: lei.id,
              tabela: lei.tabela,
              sigla: lei.sigla,
            ))
        .toList();
    // Constituicoes antigas ficam somente no texto do artigo,
    // sem Mapa Mental nem outra funcao de estudo.
    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          const CabecalhoAreaVacatio(
            titulo: 'Mapa Mental',
            subtitulo: 'Visualização hierárquica',
            icone: Icons.hub_outlined,
            cor: Color(0xFF7C3AED),
          ),
          Expanded(
            child: ListView(
              padding:
                  const EdgeInsets.fromLTRB(margemConta, 20, margemConta, 32),
              children: [
                const Text('Escolha a lei para gerar o mapa mental:',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: corMutedTextoConta)),
                const SizedBox(height: 12),
                for (final lei in leis)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () {
                        if (onSelecionarLei != null) {
                          onSelecionarLei!(lei);
                          return;
                        }
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                TelaSelecionarArtigoMapaMentalVacatio(
                              lei: lei,
                              gateway: gateway,
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: CartaoVacatio(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(lei.nome,
                                      style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w400)),
                                  Text(lei.sigla,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: corMutedTextoConta)),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right,
                                color: corMutedTextoConta, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TelaSelecionarArtigoMapaMentalVacatio extends StatefulWidget {
  const TelaSelecionarArtigoMapaMentalVacatio({
    super.key,
    required this.lei,
    this.gateway,
    this.artigosInjetados,
    this.sessoesInjetadas,
    this.onSelecionarArtigo,
  });

  final LeiEstudoVacatio lei;
  final EstudosGateway? gateway;
  final List<ArtigoEstudoVacatio>? artigosInjetados;
  final List<SessaoEstudoVacatio>? sessoesInjetadas;
  final void Function(ArtigoEstudoVacatio artigo)? onSelecionarArtigo;

  @override
  State<TelaSelecionarArtigoMapaMentalVacatio> createState() =>
      _TelaSelecionarArtigoMapaMentalVacatioState();
}

class _TelaSelecionarArtigoMapaMentalVacatioState
    extends State<TelaSelecionarArtigoMapaMentalVacatio> {
  List<ArtigoEstudoVacatio> _artigos = const [];
  List<SessaoEstudoVacatio> _sessoes = const [];
  bool _carregando = true;
  String _busca = '';

  EstudosGateway get _gateway => widget.gateway ?? SupabaseEstudosGateway();

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    final artigos =
        widget.artigosInjetados ?? await _gateway.artigos(widget.lei);
    final sessoes = widget.sessoesInjetadas ?? await _gateway.sessoes();
    if (!mounted) return;
    setState(() {
      _artigos = artigos;
      _sessoes = sessoes;
      _carregando = false;
    });
  }

  Future<void> _selecionar(ArtigoEstudoVacatio artigo) async {
    if (widget.onSelecionarArtigo != null) {
      widget.onSelecionarArtigo!(artigo);
      return;
    }
    final liberado =
        await _gateway.podeUsarMapaMental(widget.lei, artigo.numero);
    if (!mounted) return;
    if (!liberado) {
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: corCardConta,
        builder: (sheetContext) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.map_outlined,
                  size: 40, color: corPrincipalConta),
              const SizedBox(height: 12),
              const Text('Mapas Mentais com IA',
                  style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Esquemas visuais de memorização',
                  style: TextStyle(color: corMutedTextoConta)),
              const SizedBox(height: 8),
              const Text(
                  'Transforme artigos complexos em mapas mentais intuitivos e prontos para revisar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.5)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const TelaPlanosVacatio()));
                },
                child: const Text('Ver planos'),
              ),
            ],
          ),
        ),
      );
      return;
    }
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TelaMapaMentalVacatio(lei: widget.lei, artigo: artigo),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final termo = _busca.trim().toLowerCase();
    final filtrados = termo.isEmpty
        ? _artigos
        : _artigos
            .where((a) =>
                a.numero.toLowerCase().contains(termo) ||
                (a.rotulo?.toLowerCase().contains(termo) ?? false))
            .toList();

    ({int total, int correct, int pct})? statsDe(String numero) {
      var total = 0;
      var correct = 0;
      for (final s in _sessoes) {
        if (s.tabelaNome == widget.lei.tabela && s.artigoNumero == numero) {
          total += s.total;
          correct += s.correct;
        }
      }
      if (total == 0) return null;
      return (
        total: total,
        correct: correct,
        pct: (correct / total * 100).round()
      );
    }

    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          const CabecalhoAreaVacatio(
            titulo: 'Mapa Mental',
            subtitulo: 'Visualização hierárquica',
            icone: Icons.hub_outlined,
            cor: Color(0xFF7C3AED),
          ),
          Expanded(
            child: ListView(
              padding:
                  const EdgeInsets.fromLTRB(margemConta, 20, margemConta, 32),
              children: [
                Text.rich(TextSpan(children: [
                  const TextSpan(
                      text: 'Escolha o artigo de ',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: corMutedTextoConta)),
                  TextSpan(
                      text: widget.lei.nome,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w400)),
                  const TextSpan(
                      text: ':',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: corMutedTextoConta)),
                ])),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setState(() => _busca = v),
                  decoration: const InputDecoration(
                    hintText: 'Buscar artigo...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                if (_carregando)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: corPrincipalConta)),
                  )
                else
                  for (final artigo in filtrados)
                    Builder(builder: (context) {
                      final stats = statsDe(artigo.numero);
                      final display = artigo.numero.startsWith('Art.')
                          ? artigo.numero
                          : 'Art. ${artigo.numero}';
                      final caput = artigo.caput ?? '';
                      final preview = caput.length > 90
                          ? '${caput.substring(0, 90)}…'
                          : caput;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () => _selecionar(artigo),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: corCardConta,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: corBordaConta),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 4,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: corPrincipalConta,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(display,
                                                style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight:
                                                        FontWeight.w400)),
                                          ),
                                          if (stats != null)
                                            Text('${stats.pct}%',
                                                style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w400,
                                                    color: stats.pct >= 70
                                                        ? const Color(
                                                            0xFF10B981)
                                                        : stats.pct >= 40
                                                            ? corPrincipalConta
                                                            : const Color(
                                                                0xFFEF4444))),
                                        ],
                                      ),
                                      if (preview.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(preview,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 12, height: 1.5)),
                                      ],
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                              child: stats == null
                                                  ? Container(
                                                      height: 6,
                                                      color: const Color(
                                                          0x33242424))
                                                  : LinearProgressIndicator(
                                                      value: stats.pct / 100,
                                                      minHeight: 6,
                                                      backgroundColor:
                                                          const Color(
                                                              0x99EF4444),
                                                      color: const Color(
                                                          0xFF10B981),
                                                    ),
                                            ),
                                          ),
                                          if (stats != null) ...[
                                            const SizedBox(width: 8),
                                            Text(
                                                '${stats.correct}/${stats.total}',
                                                style: const TextStyle(
                                                    fontSize: 9,
                                                    color: corMutedTextoConta)),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TelaMapaMentalVacatio extends StatefulWidget {
  const TelaMapaMentalVacatio({
    super.key,
    required this.lei,
    required this.artigo,
    this.mapaInjetado,
  });

  final LeiEstudoVacatio lei;
  final ArtigoEstudoVacatio artigo;
  final NoMapaMentalVacatio? mapaInjetado;

  @override
  State<TelaMapaMentalVacatio> createState() => _TelaMapaMentalVacatioState();
}

class _TelaMapaMentalVacatioState extends State<TelaMapaMentalVacatio> {
  bool _expandirTudo = false;
  int _geracao = 0;

  @override
  Widget build(BuildContext context) {
    final mapa = widget.mapaInjetado ??
        montarMapaMentalArtigoVacatio(
            leiNome: widget.lei.nome, artigo: widget.artigo);
    final numero = widget.artigo.numero.startsWith('Art.')
        ? widget.artigo.numero
        : 'Art. ${widget.artigo.numero}';
    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          CabecalhoAreaVacatio(
            titulo: 'Mapa Mental',
            subtitulo: '$numero · ${widget.lei.nome}',
            icone: Icons.hub_outlined,
            cor: const Color(0xFF7C3AED),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(margemConta, 12, margemConta, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() {
                      _expandirTudo = true;
                      _geracao++;
                    }),
                    icon: const Icon(Icons.unfold_more, size: 16),
                    label: const Text('Expandir tudo'),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() {
                      _expandirTudo = false;
                      _geracao++;
                    }),
                    icon: const Icon(Icons.unfold_less, size: 16),
                    label: const Text('Recolher'),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40)),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding:
                  const EdgeInsets.fromLTRB(margemConta, 16, margemConta, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: corFundoConta,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: corBordaConta),
                  ),
                  child: _RamoMapaMental(
                    key: ValueKey('mapa-$_geracao'),
                    no: mapa,
                    nivel: 0,
                    forcarAberto: _expandirTudo,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RamoMapaMental extends StatefulWidget {
  const _RamoMapaMental({
    super.key,
    required this.no,
    required this.nivel,
    required this.forcarAberto,
  });

  final NoMapaMentalVacatio no;
  final int nivel;
  final bool forcarAberto;

  @override
  State<_RamoMapaMental> createState() => _RamoMapaMentalState();
}

class _RamoMapaMentalState extends State<_RamoMapaMental> {
  late bool _aberto;

  static const _coresNivel = [
    corPrincipalConta,
    Color(0xFF8B5CF6),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF43F5E),
  ];
  static const _iconesNivel = [
    Icons.balance_outlined,
    Icons.menu_book_outlined,
    Icons.account_tree_outlined,
    Icons.circle_outlined,
    Icons.circle_outlined,
  ];

  @override
  void initState() {
    super.initState();
    _aberto = widget.nivel <= 1;
  }

  @override
  Widget build(BuildContext context) {
    final nivel = widget.nivel.clamp(0, _coresNivel.length - 1);
    final cor = _coresNivel[nivel];
    final temFilhos = widget.no.children.isNotEmpty;
    final aberto = widget.forcarAberto || _aberto;
    return Padding(
      padding: EdgeInsets.only(left: widget.nivel == 0 ? 0 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: temFilhos ? () => setState(() => _aberto = !_aberto) : null,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 320),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: cor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: cor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_iconesNivel[nivel], size: 14, color: cor),
                  if (temFilhos) ...[
                    const SizedBox(width: 4),
                    Icon(aberto ? Icons.expand_more : Icons.chevron_right,
                        size: 12, color: corMutedTextoConta),
                  ],
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(widget.no.label,
                        style: TextStyle(
                            fontSize: widget.nivel == 0
                                ? 14
                                : widget.nivel == 1
                                    ? 13
                                    : 12,
                            fontWeight: widget.nivel == 0
                                ? FontWeight.w400
                                : widget.nivel == 1
                                    ? FontWeight.w400
                                    : FontWeight.w400)),
                  ),
                ],
              ),
            ),
          ),
          if (widget.no.explicacao != null || widget.no.exemplo != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 0, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.no.explicacao != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.lightbulb_outline,
                            size: 12, color: Color(0xFFFBBF24)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(widget.no.explicacao!,
                              style:
                                  const TextStyle(fontSize: 12, height: 1.5)),
                        ),
                      ],
                    ),
                  if (widget.no.exemplo != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.description_outlined,
                            size: 12, color: corPrincipalConta),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(widget.no.exemplo!,
                              style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.5,
                                  fontStyle: FontStyle.italic)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 8),
          if (temFilhos && aberto)
            Container(
              margin: const EdgeInsets.only(left: 12),
              padding: const EdgeInsets.only(left: 12),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: cor)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final filho in widget.no.children)
                    _RamoMapaMental(
                      no: filho,
                      nivel: widget.nivel + 1,
                      forcarAberto: widget.forcarAberto,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
