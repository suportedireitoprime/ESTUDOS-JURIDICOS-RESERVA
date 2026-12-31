// Modo Offline do Vacatio Flutter, convertido das telas reais:
// ModoOffline.tsx, ModoOfflineLeis.tsx, GerenciarAudiosLeiSheet.tsx,
// ModoOfflineLivros.tsx e BibliotecaOffline.tsx, com os textos, cores,
// tamanhos e espacamentos do React.
//
// Downloads de verdade pelo ServicoDownloadsOfflineVacatio: narracao e
// PDF gravados em disco com validacao, espaco medido no arquivo real e
// limpeza que apaga arquivo e registro juntos. Sem arquivo, a tela diz
// que nada foi baixado, nunca finge download.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'motion_navegacao_estudos.dart';
import 'offline_downloads.dart';
import 'tema_estudos.dart'
    show
        BotaoVoltarEstudos, alturaCabecalhoFixoEstudos;
import 'registro_erros.dart';

export 'offline_downloads.dart'
    show
        EstatisticasOfflineVacatio,
        FonteOfflineVacatio,
        ItemOfflineVacatio,
        LeiOfflineVacatio,
        NarracaoOfflineVacatio,
        ProgressoPrefetchOffline,
        ServicoDownloadsOfflineVacatio,
        StatusPrefetchOffline;

// Tokens iguais aos do real: background hsl(216 19% 6%), card 11%,
// primary hsl(348 80% 50%), muted 14%, muted-foreground 62%, border 20%.
const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _principal = Color(0xFFE61942);
const _muted = Color(0xFF34373E);
const _mutedTexto = Color(0xFF9E9E9E);
const _borda = Color(0xFF444852);
const _verde = Color(0xFF22C55E);
const _display = 'PlusJakartaSans';

/// Recursos que dependem de internet, iguais ao RECURSOS_ONLINE real.
const recursosOnlineVacatio = <(String, String)>[
  ('Videoaulas', 'Busca e reprodução dos vídeos do YouTube'),
  ('IA Jurídica', 'Explicar, perguntar, resumir, grifo mágico e termos'),
  ('Novas narrações', 'Gerar áudio novo (os já baixados tocam offline)'),
  ('Jurisprudência ao vivo', 'Súmulas, teses e informativos ainda não abertos'),
  ('Radar Legislativo', 'Projetos e movimentações em tempo real'),
  ('Notícias e boletins', 'Conteúdo novo publicado no app'),
  ('Blog e biblioteca novos', 'Artigos e livros ainda não baixados'),
  ('Conta e assinatura', 'Login, cadastro, compra e restauração de plano'),
];

/// formatBytes do offlineCatalog.ts real.
String formatarBytesOffline(int bytes) {
  const mb = 1024 * 1024;
  if (bytes <= 0) return '0 MB';
  if (bytes < 1024) return '$bytes B';
  if (bytes < mb) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  if (bytes < 1024 * mb) {
    return '${(bytes / mb).toStringAsFixed(1).replaceAll('.', ',')} MB';
  }
  return '${(bytes / (1024 * mb)).toStringAsFixed(2).replaceAll('.', ',')} GB';
}

/// Catalogo das 138 leis, gerado de lib/catalogo_leis.dart, que e parte
/// do main e nao pode ser importado aqui sem ciclo. Se o catalogo mudar,
/// regerar esta lista dele. tabelaNome e o tabela_nome do real.
const leisOfflineVacatio = <LeiOfflineVacatio>[
  LeiOfflineVacatio(
      id: 'cf88',
      nome: 'Constituição Federal de 1988',
      tabelaNome: 'cf',
      corValor: 0xFF10B981),
  LeiOfflineVacatio(
      id: 'cf1969',
      nome: 'Constituição de 1967 (EC 01/1969)',
      tabelaNome: 'constituicao-1969',
      corValor: 0xFFD97706),
  LeiOfflineVacatio(
      id: 'cf1967',
      nome: 'Constituição de 1967',
      tabelaNome: 'constituicao-1967',
      corValor: 0xFFD97706),
  LeiOfflineVacatio(
      id: 'cf1946',
      nome: 'Constituição de 1946',
      tabelaNome: 'constituicao-1946',
      corValor: 0xFFB45309),
  LeiOfflineVacatio(
      id: 'cf1937',
      nome: 'Constituição de 1937 (Polaca)',
      tabelaNome: 'constituicao-1937',
      corValor: 0xFFB45309),
  LeiOfflineVacatio(
      id: 'cf1934',
      nome: 'Constituição de 1934',
      tabelaNome: 'constituicao-1934',
      corValor: 0xFF92400E),
  LeiOfflineVacatio(
      id: 'cf1891',
      nome: 'Constituição de 1891',
      tabelaNome: 'constituicao-1891',
      corValor: 0xFF92400E),
  LeiOfflineVacatio(
      id: 'cf1824',
      nome: 'Constituição Imperial de 1824',
      tabelaNome: 'constituicao-1824',
      corValor: 0xFF78350F),
  LeiOfflineVacatio(
      id: 'cp',
      nome: 'Código Penal',
      tabelaNome: 'CP_CODIGO_PENAL',
      corValor: 0xFFDC2626),
  LeiOfflineVacatio(
      id: 'cc',
      nome: 'Código Civil',
      tabelaNome: 'CC_CODIGO_CIVIL',
      corValor: 0xFF3B82F6),
  LeiOfflineVacatio(
      id: 'cpc',
      nome: 'Código de Processo Civil',
      tabelaNome: 'CPC_CODIGO_PROCESSO_CIVIL',
      corValor: 0xFF2563EB),
  LeiOfflineVacatio(
      id: 'cpp',
      nome: 'Código de Processo Penal',
      tabelaNome: 'CPP_CODIGO_PROCESSO_PENAL',
      corValor: 0xFFE11D48),
  LeiOfflineVacatio(
      id: 'ctn',
      nome: 'Código Tributário Nacional',
      tabelaNome: 'CTN_CODIGO_TRIBUTARIO_NACIONAL',
      corValor: 0xFFD97706),
  LeiOfflineVacatio(
      id: 'cdc',
      nome: 'Código de Defesa do Consumidor',
      tabelaNome: 'CDC_CODIGO_DEFESA_CONSUMIDOR',
      corValor: 0xFF0284C7),
  LeiOfflineVacatio(
      id: 'clt',
      nome: 'Consolidação das Leis do Trabalho',
      tabelaNome: 'CLT_CONSOLIDACAO_LEIS_TRABALHO',
      corValor: 0xFF0D9488),
  LeiOfflineVacatio(
      id: 'ctb',
      nome: 'Código de Trânsito Brasileiro',
      tabelaNome: 'CTB_CODIGO_TRANSITO_BRASILEIRO',
      corValor: 0xFF0EA5E9),
  LeiOfflineVacatio(
      id: 'ce',
      nome: 'Código Eleitoral',
      tabelaNome: 'CE_CODIGO_ELEITORAL',
      corValor: 0xFF16A34A),
  LeiOfflineVacatio(
      id: 'cpm',
      nome: 'Código Penal Militar',
      tabelaNome: 'CPM_CODIGO_PENAL_MILITAR',
      corValor: 0xFFDC2626),
  LeiOfflineVacatio(
      id: 'cppm',
      nome: 'Código de Processo Penal Militar',
      tabelaNome: 'CPPM_CODIGO_PROCESSO_PENAL_MILITAR',
      corValor: 0xFFB91C1C),
  LeiOfflineVacatio(
      id: 'cflor',
      nome: 'Código Florestal',
      tabelaNome: 'CFLOR_CODIGO_FLORESTAL',
      corValor: 0xFF16A34A),
  LeiOfflineVacatio(
      id: 'ccom',
      nome: 'Código Comercial',
      tabelaNome: 'CCOM_CODIGO_COMERCIAL',
      corValor: 0xFFA16207),
  LeiOfflineVacatio(
      id: 'cba',
      nome: 'Código Brasileiro de Aeronáutica',
      tabelaNome: 'CBA_CODIGO_BRASILEIRO_AERONAUTICA',
      corValor: 0xFF0284C7),
  LeiOfflineVacatio(
      id: 'cagua',
      nome: 'Código de Águas',
      tabelaNome: 'CAGUA_CODIGO_AGUAS',
      corValor: 0xFF0891B2),
  LeiOfflineVacatio(
      id: 'cmin',
      nome: 'Código de Minas',
      tabelaNome: 'CMIN_CODIGO_MINAS',
      corValor: 0xFF78716C),
  LeiOfflineVacatio(
      id: 'ctel',
      nome: 'Código Brasileiro de Telecomunicações',
      tabelaNome: 'CTEL_CODIGO_TELECOMUNICACOES',
      corValor: 0xFF7C3AED),
  LeiOfflineVacatio(
      id: 'eca',
      nome: 'Estatuto da Criança e do Adolescente',
      tabelaNome: 'ECA_ESTATUTO_CRIANCA_ADOLESCENTE',
      corValor: 0xFFF43F5E),
  LeiOfflineVacatio(
      id: 'ei',
      nome: 'Estatuto do Idoso',
      tabelaNome: 'EI_ESTATUTO_IDOSO',
      corValor: 0xFF8B5CF6),
  LeiOfflineVacatio(
      id: 'epd',
      nome: 'Estatuto da Pessoa com Deficiência',
      tabelaNome: 'EPD_ESTATUTO_PESSOA_DEFICIENCIA',
      corValor: 0xFF06B6D4),
  LeiOfflineVacatio(
      id: 'eir',
      nome: 'Estatuto da Igualdade Racial',
      tabelaNome: 'EIR_ESTATUTO_IGUALDADE_RACIAL',
      corValor: 0xFFF59E0B),
  LeiOfflineVacatio(
      id: 'ec',
      nome: 'Estatuto da Cidade',
      tabelaNome: 'EC_ESTATUTO_CIDADE',
      corValor: 0xFF10B981),
  LeiOfflineVacatio(
      id: 'ed',
      nome: 'Estatuto do Desarmamento',
      tabelaNome: 'ED_ESTATUTO_DESARMAMENTO',
      corValor: 0xFFEF4444),
  LeiOfflineVacatio(
      id: 'eoab',
      nome: 'Estatuto da OAB',
      tabelaNome: 'EOAB_ESTATUTO_OAB',
      corValor: 0xFF2563EB),
  LeiOfflineVacatio(
      id: 'et',
      nome: 'Estatuto do Torcedor',
      tabelaNome: 'ET_ESTATUTO_TORCEDOR',
      corValor: 0xFF16A34A),
  LeiOfflineVacatio(
      id: 'ej',
      nome: 'Estatuto da Juventude',
      tabelaNome: 'EJ_ESTATUTO_JUVENTUDE',
      corValor: 0xFFD946EF),
  LeiOfflineVacatio(
      id: 'em',
      nome: 'Estatuto dos Militares',
      tabelaNome: 'EM_ESTATUTO_MILITARES',
      corValor: 0xFF475569),
  LeiOfflineVacatio(
      id: 'eind',
      nome: 'Estatuto do Índio',
      tabelaNome: 'EIND_ESTATUTO_INDIO',
      corValor: 0xFFB45309),
  LeiOfflineVacatio(
      id: 'eterra',
      nome: 'Estatuto da Terra',
      tabelaNome: 'ETERRA_ESTATUTO_TERRA',
      corValor: 0xFF65A30D),
  LeiOfflineVacatio(
      id: 'emig',
      nome: 'Estatuto da Migração',
      tabelaNome: 'EMIG_ESTATUTO_MIGRACAO',
      corValor: 0xFF0891B2),
  LeiOfflineVacatio(
      id: 'eref',
      nome: 'Estatuto do Refugiado',
      tabelaNome: 'EREF_ESTATUTO_REFUGIADO',
      corValor: 0xFF7C3AED),
  LeiOfflineVacatio(
      id: 'emet',
      nome: 'Estatuto da Metrópole',
      tabelaNome: 'EMET_ESTATUTO_METROPOLE',
      corValor: 0xFF64748B),
  LeiOfflineVacatio(
      id: 'emus',
      nome: 'Estatuto dos Museus',
      tabelaNome: 'EMUS_ESTATUTO_MUSEUS',
      corValor: 0xFFA855F7),
  LeiOfflineVacatio(
      id: 'eme',
      nome: 'Estatuto Nacional da Microempresa',
      tabelaNome: 'EME_ESTATUTO_MICROEMPRESA',
      corValor: 0xFFEA580C),
  LeiOfflineVacatio(
      id: 'epc',
      nome: 'Estatuto da Pessoa com Câncer',
      tabelaNome: 'EPC_ESTATUTO_PESSOA_CANCER',
      corValor: 0xFFE11D48),
  LeiOfflineVacatio(
      id: 'lep',
      nome: 'Lei de Execução Penal',
      tabelaNome: 'LEP_EXECUCAO_PENAL',
      corValor: 0xFFDC2626),
  LeiOfflineVacatio(
      id: 'lmp',
      nome: 'Lei Maria da Penha',
      tabelaNome: 'LMP_MARIA_PENHA',
      corValor: 0xFFE11D48),
  LeiOfflineVacatio(
      id: 'ld',
      nome: 'Lei de Drogas',
      tabelaNome: 'LD_LEI_DROGAS',
      corValor: 0xFFB91C1C),
  LeiOfflineVacatio(
      id: 'loc',
      nome: 'Lei de Organização Criminosa',
      tabelaNome: 'LOC_ORGANIZACAO_CRIMINOSA',
      corValor: 0xFF991B1B),
  LeiOfflineVacatio(
      id: 'laa',
      nome: 'Lei de Abuso de Autoridade',
      tabelaNome: 'LAA_ABUSO_AUTORIDADE',
      corValor: 0xFF9F1239),
  LeiOfflineVacatio(
      id: 'lit',
      nome: 'Lei de Interceptação Telefônica',
      tabelaNome: 'LIT_INTERCEPTACAO_TELEFONICA',
      corValor: 0xFF7C3AED),
  LeiOfflineVacatio(
      id: 'l8112',
      nome: 'Estatuto dos Servidores Federais',
      tabelaNome: 'L8112_SERVIDORES_FEDERAIS',
      corValor: 0xFF2563EB),
  LeiOfflineVacatio(
      id: 'lia',
      nome: 'Lei de Improbidade Administrativa',
      tabelaNome: 'LIA_IMPROBIDADE_ADMINISTRATIVA',
      corValor: 0xFF1D4ED8),
  LeiOfflineVacatio(
      id: 'nll',
      nome: 'Nova Lei de Licitações',
      tabelaNome: 'NLL_LICITACOES',
      corValor: 0xFF0369A1),
  LeiOfflineVacatio(
      id: 'lms',
      nome: 'Lei do Mandado de Segurança',
      tabelaNome: 'LMS_MANDADO_SEGURANCA',
      corValor: 0xFF4338CA),
  LeiOfflineVacatio(
      id: 'lacp',
      nome: 'Lei da Ação Civil Pública',
      tabelaNome: 'LACP_ACAO_CIVIL_PUBLICA',
      corValor: 0xFF6D28D9),
  LeiOfflineVacatio(
      id: 'lje',
      nome: 'Lei dos Juizados Especiais',
      tabelaNome: 'LJE_JUIZADOS_ESPECIAIS',
      corValor: 0xFF059669),
  LeiOfflineVacatio(
      id: 'lgpd',
      nome: 'Lei Geral de Proteção de Dados',
      tabelaNome: 'LGPD_PROTECAO_DADOS',
      corValor: 0xFF0891B2),
  LeiOfflineVacatio(
      id: 'mci',
      nome: 'Marco Civil da Internet',
      tabelaNome: 'MCI_MARCO_CIVIL_INTERNET',
      corValor: 0xFF0E7490),
  LeiOfflineVacatio(
      id: 'lf',
      nome: 'Lei de Falências e Recuperação',
      tabelaNome: 'LF_FALENCIAS',
      corValor: 0xFFA16207),
  LeiOfflineVacatio(
      id: 'la',
      nome: 'Lei de Arbitragem',
      tabelaNome: 'LA_ARBITRAGEM',
      corValor: 0xFFCA8A04),
  LeiOfflineVacatio(
      id: 'li',
      nome: 'Lei do Inquilinato',
      tabelaNome: 'LI_INQUILINATO',
      corValor: 0xFFEA580C),
  LeiOfflineVacatio(
      id: 'lrp',
      nome: 'Lei de Registros Públicos',
      tabelaNome: 'LRP_REGISTROS_PUBLICOS',
      corValor: 0xFF78716C),
  LeiOfflineVacatio(
      id: 'loman',
      nome: 'Lei Orgânica da Magistratura',
      tabelaNome: 'LOMAN_LEI_ORGANICA_MAGISTRATURA',
      corValor: 0xFF475569),
  LeiOfflineVacatio(
      id: 'lat',
      nome: 'Lei Antiterrorismo',
      tabelaNome: 'LAT_ANTITERRORISMO',
      corValor: 0xFFBE123C),
  LeiOfflineVacatio(
      id: 'lindb',
      nome: 'Lei de Introdução às Normas do Direito Brasileiro',
      tabelaNome: 'LINDB_INTRODUCAO_NORMAS',
      corValor: 0xFF6366F1),
  LeiOfflineVacatio(
      id: 'lch',
      nome: 'Lei de Crimes Hediondos',
      tabelaNome: 'LCH_CRIMES_HEDIONDOS',
      corValor: 0xFF991B1B),
  LeiOfflineVacatio(
      id: 'ltort',
      nome: 'Lei de Tortura',
      tabelaNome: 'LTORT_TORTURA',
      corValor: 0xFF7F1D1D),
  LeiOfflineVacatio(
      id: 'lca',
      nome: 'Lei de Crimes Ambientais',
      tabelaNome: 'LCA_CRIMES_AMBIENTAIS',
      corValor: 0xFF166534),
  LeiOfflineVacatio(
      id: 'lrac',
      nome: 'Lei de Racismo',
      tabelaNome: 'LRAC_RACISMO',
      corValor: 0xFF92400E),
  LeiOfflineVacatio(
      id: 'llav',
      nome: 'Lei de Lavagem de Dinheiro',
      tabelaNome: 'LLAV_LAVAGEM_DINHEIRO',
      corValor: 0xFF4C1D95),
  LeiOfflineVacatio(
      id: 'lpaf',
      nome: 'Lei de Processo Administrativo Federal',
      tabelaNome: 'LPAF_PROCESSO_ADMINISTRATIVO',
      corValor: 0xFF1E40AF),
  LeiOfflineVacatio(
      id: 'lrf',
      nome: 'Lei de Responsabilidade Fiscal',
      tabelaNome: 'LRF_RESPONSABILIDADE_FISCAL',
      corValor: 0xFF065F46),
  LeiOfflineVacatio(
      id: 'lai',
      nome: 'Lei de Acesso à Informação',
      tabelaNome: 'LAI_ACESSO_INFORMACAO',
      corValor: 0xFF0E7490),
  LeiOfflineVacatio(
      id: 'lap',
      nome: 'Lei da Ação Popular',
      tabelaNome: 'LAP_ACAO_POPULAR',
      corValor: 0xFF7C3AED),
  LeiOfflineVacatio(
      id: 'lcp',
      nome: 'Lei de Contravenções Penais',
      tabelaNome: 'LCP_CONTRAVENCOES_PENAIS',
      corValor: 0xFFB91C1C),
  LeiOfflineVacatio(
      id: 'ldb',
      nome: 'Lei de Diretrizes e Bases da Educação',
      tabelaNome: 'LDB_DIRETRIZES_EDUCACAO',
      corValor: 0xFF0369A1),
  LeiOfflineVacatio(
      id: 'lomp',
      nome: 'Lei Orgânica do Ministério Público',
      tabelaNome: 'LOMP_ORGANICA_MP',
      corValor: 0xFF4338CA),
  LeiOfflineVacatio(
      id: 'lsa',
      nome: 'Lei das Sociedades por Ações',
      tabelaNome: 'LSA_SOCIEDADES_ACOES',
      corValor: 0xFFA16207),
  LeiOfflineVacatio(
      id: 'lpi',
      nome: 'Lei de Propriedade Industrial',
      tabelaNome: 'LPI_PROPRIEDADE_INDUSTRIAL',
      corValor: 0xFFCA8A04),
  LeiOfflineVacatio(
      id: 'lda',
      nome: 'Lei de Direitos Autorais',
      tabelaNome: 'LDA_DIREITOS_AUTORAIS',
      corValor: 0xFFD97706),
  LeiOfflineVacatio(
      id: 'lace',
      nome: 'Lei Anticorrupção Empresarial',
      tabelaNome: 'LACE_ANTICORRUPCAO',
      corValor: 0xFFDC2626),
  LeiOfflineVacatio(
      id: 'lcon',
      nome: 'Lei de Concessões',
      tabelaNome: 'LCON_CONCESSOES',
      corValor: 0xFF0284C7),
  LeiOfflineVacatio(
      id: 'lppp',
      nome: 'Lei de PPPs',
      tabelaNome: 'LPPP_PARCERIAS_PUBLICO_PRIVADAS',
      corValor: 0xFF0369A1),
  LeiOfflineVacatio(
      id: 'lhd',
      nome: 'Lei do Habeas Data',
      tabelaNome: 'LHD_HABEAS_DATA',
      corValor: 0xFF6D28D9),
  LeiOfflineVacatio(
      id: 'lmi',
      nome: 'Lei do Mandado de Injunção',
      tabelaNome: 'LMI_MANDADO_INJUNCAO',
      corValor: 0xFF7C3AED),
  LeiOfflineVacatio(
      id: 'lpp',
      nome: 'Lei dos Partidos Políticos',
      tabelaNome: 'LPP_PARTIDOS_POLITICOS',
      corValor: 0xFF6366F1),
  LeiOfflineVacatio(
      id: 'lele',
      nome: 'Lei das Eleições',
      tabelaNome: 'LELE_ELEICOES',
      corValor: 0xFF4F46E5),
  LeiOfflineVacatio(
      id: 'lfl',
      nome: 'Lei da Ficha Limpa',
      tabelaNome: 'LFL_FICHA_LIMPA',
      corValor: 0xFF059669),
  LeiOfflineVacatio(
      id: 'lcsf',
      nome: 'Lei de Crimes contra o Sistema Financeiro',
      tabelaNome: 'LCSF_CRIMES_SISTEMA_FINANCEIRO',
      corValor: 0xFFB45309),
  LeiOfflineVacatio(
      id: 'lpt',
      nome: 'Lei de Proteção de Testemunhas',
      tabelaNome: 'LPT_PROTECAO_TESTEMUNHAS',
      corValor: 0xFF475569),
  LeiOfflineVacatio(
      id: 'lpsu',
      nome: 'Lei de Parcelamento do Solo Urbano',
      tabelaNome: 'LPSU_PARCELAMENTO_SOLO',
      corValor: 0xFF65A30D),
  LeiOfflineVacatio(
      id: 'lalp',
      nome: 'Lei de Alienação Parental',
      tabelaNome: 'LALP_ALIENACAO_PARENTAL',
      corValor: 0xFFE11D48),
  LeiOfflineVacatio(
      id: 'lalim',
      nome: 'Lei de Alimentos',
      tabelaNome: 'LALIM_ALIMENTOS',
      corValor: 0xFFF43F5E),
  LeiOfflineVacatio(
      id: 'lcade',
      nome: 'Lei do CADE / Antitruste',
      tabelaNome: 'LCADE_ANTITRUSTE',
      corValor: 0xFF1D4ED8),
  LeiOfflineVacatio(
      id: 'lsus',
      nome: 'Lei do SUS',
      tabelaNome: 'LSUS_SISTEMA_UNICO_SAUDE',
      corValor: 0xFF0D9488),
  LeiOfflineVacatio(
      id: 'lbio',
      nome: 'Lei de Biossegurança',
      tabelaNome: 'LBIO_BIOSSEGURANCA',
      corValor: 0xFF15803D),
  LeiOfflineVacatio(
      id: 'lci',
      nome: 'Lei de Crimes Informáticos',
      tabelaNome: 'LCI_CRIMES_INFORMATICOS',
      corValor: 0xFF0E7490),
  LeiOfflineVacatio(
      id: 'line',
      nome: 'Lei de Inelegibilidades',
      tabelaNome: 'LINE_INELEGIBILIDADES',
      corValor: 0xFF7C3AED),
  LeiOfflineVacatio(
      id: 'lotcu',
      nome: 'Lei Orgânica do TCU',
      tabelaNome: 'LOTCU_ORGANICA_TCU',
      corValor: 0xFF1E3A8A),
  LeiOfflineVacatio(
      id: 'lle',
      nome: 'Lei de Liberdade Econômica',
      tabelaNome: 'LLE_LIBERDADE_ECONOMICA',
      corValor: 0xFFCA8A04),
  LeiOfflineVacatio(
      id: 'ces',
      nome: 'Código de Ética do Servidor Público',
      tabelaNome: 'CES_CODIGO_ETICA_SERVIDOR',
      corValor: 0xFF475569),
  LeiOfflineVacatio(
      id: 'lmls',
      nome: 'Marco Legal das Startups',
      tabelaNome: 'LMLS_MARCO_LEGAL_STARTUPS',
      corValor: 0xFFEA580C),
  LeiOfflineVacatio(
      id: 'lrt',
      nome: 'Reforma Tributária',
      tabelaNome: 'LRT_REFORMA_TRIBUTARIA',
      corValor: 0xFF065F46),
  LeiOfflineVacatio(
      id: 'lei-desapropriacao',
      nome: 'Lei de Desapropriação',
      tabelaNome: 'lei-desapropriacao',
      corValor: 0xFFD97706),
  LeiOfflineVacatio(
      id: 'lei-identificacao-criminal',
      nome: 'Lei de Identificação Criminal',
      tabelaNome: 'lei-identificacao-criminal',
      corValor: 0xFF4F46E5),
  LeiOfflineVacatio(
      id: 'lei-adpf',
      nome: 'Lei da ADPF',
      tabelaNome: 'lei-adpf',
      corValor: 0xFF2563EB),
  LeiOfflineVacatio(
      id: 'lei-adi-adc',
      nome: 'Lei da ADI e ADC',
      tabelaNome: 'lei-adi-adc',
      corValor: 0xFF1D4ED8),
  LeiOfflineVacatio(
      id: 'lei-juizados-fazenda',
      nome: 'Juizados Especiais da Fazenda Pública',
      tabelaNome: 'lei-juizados-fazenda',
      corValor: 0xFF059669),
  LeiOfflineVacatio(
      id: 'lei-juizados-federais',
      nome: 'Juizados Especiais Federais',
      tabelaNome: 'lei-juizados-federais',
      corValor: 0xFF0D9488),
  LeiOfflineVacatio(
      id: 'lei-crimes-responsabilidade',
      nome: 'Crimes de Responsabilidade',
      tabelaNome: 'lei-crimes-responsabilidade',
      corValor: 0xFFB91C1C),
  LeiOfflineVacatio(
      id: 'lei-crimes-tributario',
      nome: 'Crimes contra a Ordem Tributária',
      tabelaNome: 'lei-crimes-tributario',
      corValor: 0xFFB45309),
  LeiOfflineVacatio(
      id: 'lei-defensoria',
      nome: 'Lei Orgânica da Defensoria Pública',
      tabelaNome: 'lei-defensoria',
      corValor: 0xFF0369A1),
  LeiOfflineVacatio(
      id: 'lei-governo-digital',
      nome: 'Lei do Governo Digital',
      tabelaNome: 'lei-governo-digital',
      corValor: 0xFF0891B2),
  LeiOfflineVacatio(
      id: 'lei-residuos-solidos',
      nome: 'Política Nacional de Resíduos Sólidos',
      tabelaNome: 'lei-residuos-solidos',
      corValor: 0xFF16A34A),
  LeiOfflineVacatio(
      id: 'lei-superendividamento',
      nome: 'Lei do Superendividamento',
      tabelaNome: 'lei-superendividamento',
      corValor: 0xFFF97316),
  LeiOfflineVacatio(
      id: 'lei-greve',
      nome: 'Lei de Greve',
      tabelaNome: 'lei-greve',
      corValor: 0xFFDC2626),
  LeiOfflineVacatio(
      id: 'lei-prisao-temporaria',
      nome: 'Lei de Prisão Temporária',
      tabelaNome: 'lei-prisao-temporaria',
      corValor: 0xFF991B1B),
  LeiOfflineVacatio(
      id: 'lei-pacote-anticrime',
      nome: 'Pacote Anticrime',
      tabelaNome: 'lei-pacote-anticrime',
      corValor: 0xFF7F1D1D),
  LeiOfflineVacatio(
      id: 'lei-meio-ambiente',
      nome: 'Política Nacional do Meio Ambiente',
      tabelaNome: 'lei-meio-ambiente',
      corValor: 0xFF15803D),
  LeiOfflineVacatio(
      id: 'lei-recursos-hidricos',
      nome: 'Política Nacional de Recursos Hídricos',
      tabelaNome: 'lei-recursos-hidricos',
      corValor: 0xFF0284C7),
  LeiOfflineVacatio(
      id: 'lei-mediacao',
      nome: 'Lei de Mediação',
      tabelaNome: 'lei-mediacao',
      corValor: 0xFF4338CA),
  LeiOfflineVacatio(
      id: 'lei-execucao-fiscal',
      nome: 'Lei de Execução Fiscal',
      tabelaNome: 'lei-execucao-fiscal',
      corValor: 0xFF047857),
  LeiOfflineVacatio(
      id: 'lei-henry-borel',
      nome: 'Lei Henry Borel',
      tabelaNome: 'lei-henry-borel',
      corValor: 0xFFE11D48),
  LeiOfflineVacatio(
      id: 'lei-escuta-protegida',
      nome: 'Lei da Escuta Protegida',
      tabelaNome: 'lei-escuta-protegida',
      corValor: 0xFFBE123C),
  LeiOfflineVacatio(
      id: 'lei-sinase',
      nome: 'SINASE',
      tabelaNome: 'lei-sinase',
      corValor: 0xFF8B5CF6),
  LeiOfflineVacatio(
      id: 'lei-oscip',
      nome: 'Lei das OSCIP',
      tabelaNome: 'lei-oscip',
      corValor: 0xFF6366F1),
  LeiOfflineVacatio(
      id: 'lbps',
      nome: 'Lei de Benefícios da Previdência',
      tabelaNome: 'LBPS_BENEFICIOS_PREVIDENCIA',
      corValor: 0xFF0D9488),
  LeiOfflineVacatio(
      id: 'lcss',
      nome: 'Lei do Custeio da Seguridade Social',
      tabelaNome: 'LCSS_CUSTEIO_SEGURIDADE',
      corValor: 0xFF14B8A6),
  LeiOfflineVacatio(
      id: 'lpc',
      nome: 'Lei da Previdência Complementar',
      tabelaNome: 'LPC_PREVIDENCIA_COMPLEMENTAR',
      corValor: 0xFF2DD4BF),
  LeiOfflineVacatio(
      id: 'loas',
      nome: 'Lei Orgânica da Assistência Social',
      tabelaNome: 'LOAS_ASSISTENCIA_SOCIAL',
      corValor: 0xFF0D9488),
  LeiOfflineVacatio(
      id: 'ced2015',
      nome: 'Código de Ética e Disciplina da OAB',
      tabelaNome: 'codigo-etica-oab-2015',
      corValor: 0xFFEF4444),
  LeiOfflineVacatio(
      id: 'ced1995',
      nome: 'Código de Ética Histórico de 1995',
      tabelaNome: 'codigo-etica-oab-1995',
      corValor: 0xFFEF4444),
  LeiOfflineVacatio(
      id: 'reg_oab',
      nome: 'Regulamento Geral da OAB',
      tabelaNome: 'regulamento-geral-oab',
      corValor: 0xFF10B981),
  LeiOfflineVacatio(
      id: 'prov205',
      nome: 'Marketing e Publicidade na Internet',
      tabelaNome: 'provimento-205-2021-oab',
      corValor: 0xFFF59E0B),
  LeiOfflineVacatio(
      id: 'prov188',
      nome: 'Investigação Defensiva do Advogado',
      tabelaNome: 'provimento-188-2018-oab',
      corValor: 0xFFF59E0B),
  LeiOfflineVacatio(
      id: 'prov112',
      nome: 'Sociedades de Advogados',
      tabelaNome: 'provimento-112-2006-oab',
      corValor: 0xFFF59E0B),
  LeiOfflineVacatio(
      id: 'prov144',
      nome: 'Exame de Ordem Unificado',
      tabelaNome: 'provimento-144-2011-oab',
      corValor: 0xFFF59E0B),
  LeiOfflineVacatio(
      id: 'res02',
      nome: 'Aprovação do Código de Ética',
      tabelaNome: 'resolucao-02-2015-oab',
      corValor: 0xFF8B5CF6),
  LeiOfflineVacatio(
      id: 'res01',
      nome: 'Regimento Interno do CFOAB',
      tabelaNome: 'resolucao-01-2011-oab',
      corValor: 0xFF8B5CF6),
];

void _aviso(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
}

/// Confirmacao igual ao ConfirmacaoApp real: cancelar e confirmar,
/// destrutivo em vermelho, cantos de 16 e botoes de 44.
Future<bool> _confirmar(
  BuildContext context, {
  required String titulo,
  required String descricao,
  required String confirmar,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: _card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(titulo,
          style: const TextStyle(
              fontFamily: _display, fontSize: 17, fontWeight: FontWeight.w700)),
      content: Text(descricao,
          style: const TextStyle(color: _mutedTexto, fontSize: 14)),
      actions: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 44),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: _principal,
            minimumSize: const Size(0, 44),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmar),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// PageHeader real: voltar circular de 48, icone em circulo primary/15,
/// titulo e subtitulo centralizados, altura 64 e borda embaixo.
class _CabecalhoOffline extends StatelessWidget {
  const _CabecalhoOffline({
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    this.aoVoltar,
  });
  final String titulo;
  final String? subtitulo;
  final IconData icone;
  final VoidCallback? aoVoltar;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _fundo,
        border: Border(bottom: BorderSide(color: _borda)),
      ),
      child: SafeArea(
        bottom: false,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: alturaCabecalhoFixoEstudos),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      BotaoVoltarEstudos(onPressed: aoVoltar ?? () => Navigator.maybePop(context)),
                      const SizedBox(width: 8),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _principal.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icone, size: 20, color: _principal),
                      ),
                    ],
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: _display,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                    if (subtitulo != null)
                      Text(
                        subtitulo!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            const TextStyle(fontSize: 12, color: _mutedTexto),
                      ),
                  ],
                ),
                const Expanded(child: SizedBox()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CartaoOffline extends StatelessWidget {
  const _CartaoOffline({required this.child, this.padding});
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _borda),
        ),
        child: Material(type: MaterialType.transparency, child: child),
      );
}

/// HorusSectionHero real: painel primary, icones juridicos flutuando,
/// texto preto, eyebrow, titulo e descricao.
class _HeroOffline extends StatelessWidget {
  const _HeroOffline();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_principal, _principal.withValues(alpha: 0.85)],
        ),
        boxShadow: [
          BoxShadow(
            color: _principal.withValues(alpha: 0.55),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(
            top: 8,
            left: 12,
            child: Icon(Icons.gavel, size: 24, color: Color(0x26000000)),
          ),
          const Positioned(
            top: 12,
            right: 16,
            child: Icon(Icons.balance, size: 24, color: Color(0x26000000)),
          ),
          const Positioned(
            bottom: 8,
            right: 24,
            child: Icon(Icons.menu_book_outlined,
                size: 24, color: Color(0x26000000)),
          ),
          const Positioned(
            bottom: 12,
            left: 24,
            child: Icon(Icons.gavel, size: 24, color: Color(0x26000000)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: Colors.black.withValues(alpha: 0.10)),
                  ),
                  child: const Icon(Icons.cloud_download_outlined,
                      size: 20, color: Colors.black),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MODO OFFLINE',
                        style: TextStyle(
                          fontFamily: _display,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.8,
                          color: Color(0xB3000000),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Estude mesmo sem internet',
                        style: TextStyle(
                          fontFamily: _display,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          color: Colors.black,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Baixe antes o que você vai usar depois: narrações '
                        'de leis, livros e PDFs da biblioteca. Tudo o que '
                        'estiver baixado abre na hora, sem conexão e sem '
                        'gastar dados.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: Color(0xCC000000),
                        ),
                      ),
                    ],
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

/// Central do Modo Offline, igual ao ModoOffline.tsx real.
class TelaOfflineVacatio extends StatefulWidget {
  const TelaOfflineVacatio({
    super.key,
    this.servico,
    this.aoVoltar,
  });

  final ServicoDownloadsOfflineVacatio? servico;
  final VoidCallback? aoVoltar;

  @override
  State<TelaOfflineVacatio> createState() => _TelaOfflineVacatioState();
}

class _TelaOfflineVacatioState extends State<TelaOfflineVacatio> {
  late final ServicoDownloadsOfflineVacatio _servico =
      widget.servico ?? ServicoDownloadsOfflineVacatio.instancia;
  EstatisticasOfflineVacatio? _stats;
  bool _onlineAberto = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final stats = await _servico.estatisticas();
    if (mounted) setState(() => _stats = stats);
  }

  Future<void> _limparAudios() async {
    final ok = await _confirmar(
      context,
      titulo: 'Remover todos os áudios baixados?',
      descricao: 'Você poderá baixá-los novamente quando quiser.',
      confirmar: 'Remover',
    );
    if (!ok) return;
    await _servico.limparAudios();
    await _carregar();
    if (mounted) _aviso(context, 'Áudios removidos');
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    final audios = stats?.audios.length ?? 0;
    final pdfs = stats?.pdfs.length ?? 0;
    return Scaffold(
      backgroundColor: _fundo,
      body: Column(
        children: [
          _CabecalhoOffline(
            titulo: 'Modo Offline',
            subtitulo: 'Escolha o que baixar',
            icone: Icons.cloud_download_outlined,
            aoVoltar: widget.aoVoltar,
          ),
          Expanded(
            child: AtualizarLiquidoMotion(
              cor: _principal,
              aoAtualizar: _carregar,
              filho: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  const _HeroOffline(),
                  const SizedBox(height: 20),
                  Material(
                    color: _card,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                TelaOfflineLeisVacatio(servico: _servico),
                          ),
                        );
                        _carregar();
                      },
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 104),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _borda),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: _verde.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.local_library_outlined,
                                  size: 24, color: _verde),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Narrações de leis',
                                    style: TextStyle(
                                      fontFamily: _display,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const SizedBox(
                                    height: 28,
                                    child: Text(
                                      'Textos já offline · baixe as narrações '
                                      'em áudio para ouvir sem internet',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 11,
                                          height: 1.3,
                                          color: _mutedTexto),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${leisOfflineVacatio.length} leis · '
                                    '$audios áudio${audios != 1 ? 's' : ''} '
                                    'baixado${audios != 1 ? 's' : ''}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w400,
                                      color: _verde,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right,
                                size: 20, color: _mutedTexto),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _CartaoOffline(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.storage_outlined,
                                size: 16, color: _principal),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Armazenamento',
                                style: TextStyle(
                                  fontFamily: _display,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                            Text(
                              stats == null
                                  ? formatarBytesOffline(0)
                                  : '${formatarBytesOffline(stats.usoBytes)}'
                                      '${stats.quotaBytes > 0 ? ' / ${formatarBytesOffline(stats.quotaBytes)}' : ''}',
                              style: const TextStyle(
                                  fontSize: 12, color: _mutedTexto),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: ProgressoOndaMotion(
                            valor: stats?.fracaoUso ?? 0,
                            tamanho: 96,
                            cor: _principal,
                            corFundo: _muted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '$audios áudios · '
                                '${formatarBytesOffline(stats?.bytesAudios ?? 0)}'
                                '${pdfs > 0 ? ' · $pdfs livros · ${formatarBytesOffline(stats?.bytesPdfs ?? 0)}' : ''}',
                                style: const TextStyle(
                                    fontSize: 11, color: _mutedTexto),
                              ),
                            ),
                            if (audios > 0)
                              TextButton.icon(
                                onPressed: _limparAudios,
                                style: TextButton.styleFrom(
                                  foregroundColor: _principal,
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(0, 48),
                                  tapTargetSize:
                                      MaterialTapTargetSize.padded,
                                  textStyle: const TextStyle(fontSize: 11),
                                ),
                                icon:
                                    const Icon(Icons.delete_outline, size: 12),
                                label: const Text('Limpar áudios'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      color: _principal.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: _principal.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () =>
                              setState(() => _onlineAberto = !_onlineAberto),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: _principal.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.cloud_off_outlined,
                                      size: 18, color: _principal),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'O que não funciona sem internet',
                                        style: TextStyle(
                                          fontFamily: _display,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w400,
                                          height: 1.2,
                                          color: _principal,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        '8 funções precisam de conexão · toque para ver',
                                        style: TextStyle(
                                            fontSize: 11, color: _mutedTexto),
                                      ),
                                    ],
                                  ),
                                ),
                                AnimatedRotation(
                                  turns: _onlineAberto ? 0.5 : 0,
                                  duration: const Duration(milliseconds: 200),
                                  child: const Icon(Icons.expand_more,
                                      size: 20, color: _principal),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_onlineAberto)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: Column(
                              children: [
                                for (final (rotulo, descricao)
                                    in recursosOnlineVacatio)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(Icons.wifi_off_outlined,
                                            size: 14,
                                            color: _principal.withValues(
                                                alpha: 0.8)),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(rotulo,
                                                  style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w400)),
                                              Text(descricao,
                                                  style: const TextStyle(
                                                      fontSize: 11,
                                                      height: 1.3,
                                                      color: _mutedTexto)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF3B82F6)
                                        .withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFF3B82F6)
                                            .withValues(alpha: 0.25)),
                                  ),
                                  child: const Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.info_outline,
                                          size: 16, color: Color(0xFF3B82F6)),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Ao tentar abrir uma dessas funções '
                                          'sem conexão, o app avisa na hora, '
                                          'nada trava nem fica carregando à toa.',
                                          style: TextStyle(
                                              fontSize: 11,
                                              height: 1.5,
                                              color: Color(0xCCFFFFFF)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Leis offline, igual ao ModoOfflineLeis.tsx real: textos ja offline,
/// sugestoes pelas leis mais vistas e todas as leis com baixados/total.
class TelaOfflineLeisVacatio extends StatefulWidget {
  const TelaOfflineLeisVacatio({super.key, this.servico});
  final ServicoDownloadsOfflineVacatio? servico;

  @override
  State<TelaOfflineLeisVacatio> createState() => _TelaOfflineLeisVacatioState();
}

class _TelaOfflineLeisVacatioState extends State<TelaOfflineLeisVacatio> {
  late final ServicoDownloadsOfflineVacatio _servico =
      widget.servico ?? ServicoDownloadsOfflineVacatio.instancia;
  EstatisticasOfflineVacatio? _stats;
  Map<String, int> _narracoesPorLei = const {};
  Map<String, int> _baixadosPorLei = const {};
  List<LeiOfflineVacatio> _sugestoes = const [];
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      // Estatisticas, baixados, contagens e sugestoes em
      // paralelo, nao em fila atras do carregando.
      final resultados = await Future.wait<Object?>([
        _servico.estatisticas(),
        _servico.baixadosPorTabela(),
        _servico.fonte.contagensNarracoes(),
        _servico.fonte
            .tabelasSugeridas()
            .catchError((Object erro, StackTrace stack) {
          registrarErroEstudos(erro, stack, 'offline_sugestoes');
          return <String>[];
        }),
      ]);
      final stats = resultados[0] as EstatisticasOfflineVacatio;
      final baixados = resultados[1] as Map<String, int>;
      final contagens = resultados[2] as Map<String, int>;
      var sugestoes = <LeiOfflineVacatio>[];
      try {
        final tabelas = resultados[3] as List<String>;
        sugestoes = [
          for (final tabela in tabelas)
            if ((contagens[tabela] ?? 0) > 0)
              ...leisOfflineVacatio.where((l) => l.tabelaNome == tabela),
        ].take(3).toList();
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'offline_sugestoes');
        // Sem sugestoes, a lista de leis continua, igual ao real offline.
      }
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _baixadosPorLei = baixados;
        _narracoesPorLei = contagens;
        _sugestoes = sugestoes;
        _carregando = false;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'offline_carregar_leis');
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = 'Não consegui ler as narrações agora. Confira a conexão.';
      });
      // Estatisticas locais continuam valendo sem rede.
      final stats = await _servico.estatisticas();
      final baixados = await _servico.baixadosPorTabela();
      if (mounted) {
        setState(() {
          _stats = stats;
          _baixadosPorLei = baixados;
        });
      }
    }
  }

  Future<void> _limparAudios() async {
    final ok = await _confirmar(
      context,
      titulo: 'Remover todos os áudios baixados?',
      descricao: 'Você poderá baixá-los novamente quando quiser.',
      confirmar: 'Remover',
    );
    if (!ok) return;
    await _servico.limparAudios();
    await _carregar();
    if (mounted) _aviso(context, 'Áudios removidos');
  }

  Future<void> _abrirLei(LeiOfflineVacatio lei) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _fundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints: const BoxConstraints(maxWidth: 512),
      builder: (_) => _FolhaAudiosLeiOffline(servico: _servico, lei: lei),
    );
    _carregar();
  }

  @override
  Widget build(BuildContext context) {
    final leis = List<LeiOfflineVacatio>.of(leisOfflineVacatio)
      ..sort((a, b) => (_narracoesPorLei[b.tabelaNome] ?? 0)
          .compareTo(_narracoesPorLei[a.tabelaNome] ?? 0));
    final audios = _stats?.audios.length ?? 0;
    return Scaffold(
      backgroundColor: _fundo,
      body: Column(
        children: [
          const _CabecalhoOffline(
            titulo: 'Leis offline',
            subtitulo: 'Textos e narrações',
            icone: Icons.local_library_outlined,
          ),
          Expanded(
            child: AtualizarLiquidoMotion(
              cor: _principal,
              aoAtualizar: _carregar,
              filho: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color:
                              const Color(0xFF10B981).withValues(alpha: 0.30)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF10B981).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.check_circle_outline,
                              size: 24, color: Color(0xFF10B981)),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Todos os textos já estão offline',
                                style: TextStyle(
                                  fontFamily: _display,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Constituição, códigos, estatutos e súmulas. '
                                'Escolha abaixo quais narrações quer baixar.',
                                style: TextStyle(
                                    fontSize: 12,
                                    height: 1.45,
                                    color: _mutedTexto),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_erro != null) ...[
                    const SizedBox(height: 12),
                    _CartaoOffline(
                      child: Row(
                        children: [
                          const Icon(Icons.wifi_off_outlined,
                              size: 18, color: _mutedTexto),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(_erro!,
                                style: const TextStyle(
                                    fontSize: 12, color: _mutedTexto)),
                          ),
                          TextButton(
                              onPressed: _carregar,
                              child: const Text('Tentar de novo')),
                        ],
                      ),
                    ),
                  ],
                  if (_sugestoes.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          Icon(Icons.auto_awesome_outlined,
                              size: 16, color: _principal),
                          SizedBox(width: 8),
                          Text(
                            'Sugestões pra você',
                            style: TextStyle(
                              fontFamily: _display,
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final lei in _sugestoes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: _principal.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _abrirLei(lei),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: _principal.withValues(alpha: 0.40)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: Color(lei.corValor)
                                          .withValues(alpha: 0.13),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(Icons.volume_up_outlined,
                                        size: 20, color: Color(lei.corValor)),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          lei.nome,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontFamily: _display,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                        Text(
                                          '${(_baixadosPorLei[lei.tabelaNome] ?? 0) > 0 ? '${_baixadosPorLei[lei.tabelaNome]} baixados · ' : ''}'
                                          '${_narracoesPorLei[lei.tabelaNome] ?? 0} narrações disponíveis',
                                          style: const TextStyle(
                                              fontSize: 11, color: _mutedTexto),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right,
                                      size: 20, color: _mutedTexto),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.volume_up_outlined,
                            size: 16, color: _principal),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Todas as leis',
                            style: TextStyle(
                              fontFamily: _display,
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        Text(
                          '$audios áudio${audios != 1 ? 's' : ''} · '
                          '${formatarBytesOffline(_stats?.bytesAudios ?? 0)}',
                          style:
                              const TextStyle(fontSize: 11, color: _mutedTexto),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_carregando)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: CarregandoGotasMotion(tamanho: 44, cor: _principal),
                      ),
                    )
                  else if (leis.isEmpty)
                    _CartaoOffline(
                      child: Column(
                        children: [
                          Icon(Icons.wifi_off_outlined,
                              size: 32,
                              color: _mutedTexto.withValues(alpha: 0.5)),
                          const SizedBox(height: 8),
                          const Text('Nenhuma lei no catálogo.',
                              style:
                                  TextStyle(fontSize: 12, color: _mutedTexto)),
                        ],
                      ),
                    )
                  else
                    for (final lei in leis)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Material(
                          color: _card,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _abrirLei(lei),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: _borda),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: Color(lei.corValor)
                                          .withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(Icons.local_library_outlined,
                                        size: 16, color: Color(lei.corValor)),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          lei.nome,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w400),
                                        ),
                                        Text(
                                          'Texto offline · '
                                          '${(_narracoesPorLei[lei.tabelaNome] ?? 0) > 0 ? '${_baixadosPorLei[lei.tabelaNome] ?? 0}/${_narracoesPorLei[lei.tabelaNome]} narrações' : 'sem narração gerada'}',
                                          style: const TextStyle(
                                              fontSize: 11, color: _mutedTexto),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if ((_narracoesPorLei[lei.tabelaNome] ?? 0) >
                                          0 &&
                                      (_baixadosPorLei[lei.tabelaNome] ?? 0) >=
                                          (_narracoesPorLei[lei.tabelaNome] ??
                                              0))
                                    const Icon(Icons.check_circle_outline,
                                        size: 16, color: Color(0xFF10B981)),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.chevron_right,
                                      size: 16, color: _mutedTexto),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  if (audios > 0)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _limparAudios,
                        style: TextButton.styleFrom(
                          foregroundColor: _principal,
                          textStyle: const TextStyle(fontSize: 11),
                        ),
                        icon: const Icon(Icons.delete_outline, size: 12),
                        label: const Text('Limpar todos os áudios'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Folha de audios da lei, igual ao GerenciarAudiosLeiSheet real:
/// busca, lista com baixar e remover, progresso e baixar todos.
class _FolhaAudiosLeiOffline extends StatefulWidget {
  const _FolhaAudiosLeiOffline({required this.servico, required this.lei});
  final ServicoDownloadsOfflineVacatio servico;
  final LeiOfflineVacatio lei;

  @override
  State<_FolhaAudiosLeiOffline> createState() => _FolhaAudiosLeiOfflineState();
}

class _FolhaAudiosLeiOfflineState extends State<_FolhaAudiosLeiOffline> {
  List<NarracaoOfflineVacatio> _linhas = const [];
  Set<String> _baixados = const {};
  Map<String, int> _ocupados = const {};
  bool _carregando = true;
  bool _erroCarregar = false;
  String _filtro = '';
  bool _baixandoTodos = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    if (mounted) {
      setState(() {
        _carregando = true;
        _erroCarregar = false;
      });
    }
    try {
      final linhas =
          await widget.servico.fonte.narracoesDaLei(widget.lei.tabelaNome);
      final baixados =
          await widget.servico.artigosBaixados(widget.lei.tabelaNome);
      if (!mounted) return;
      setState(() {
        _linhas = linhas;
        _baixados = baixados;
        _carregando = false;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'offline_audios_lei');
      // Falha de rede nao e lista vazia: mostra erro com tentar de
      // novo, sem dizer que a lei nao tem audio.
      if (mounted) {
        setState(() {
          _carregando = false;
          _erroCarregar = true;
        });
      }
    }
  }

  static String _semAcento(String texto) {
    const comAcento = 'àáâãäèéêëìíîïòóôõöùúûüçñ';
    const semAcento = 'aaaaaeeeeiiiiooooouuuucn';
    final saida = StringBuffer();
    for (final letra in texto.toLowerCase().split('')) {
      final pos = comAcento.indexOf(letra);
      saida.write(pos >= 0 ? semAcento[pos] : letra);
    }
    return saida.toString();
  }

  List<NarracaoOfflineVacatio> get _filtradas {
    // Busca sem acento e por todas as palavras: homicidio acha
    // Homicídio, art 121 acha o artigo certo.
    final palavras = _semAcento(_filtro.trim())
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty && p != 'art' && p != 'artigo')
        .toList();
    if (palavras.isEmpty) return _linhas;
    return _linhas.where((n) {
      final alvo = _semAcento('${n.artigoNumero} ${n.tituloArtigo ?? ''}');
      return palavras.every(alvo.contains);
    }).toList();
  }

  Future<bool> _baixar(NarracaoOfflineVacatio narracao,
      {bool silencioso = false}) async {
    setState(() => _ocupados = {..._ocupados, narracao.artigoNumero: 5});
    try {
      await widget.servico.baixarNarracao(
        narracao,
        leiNome: widget.lei.nome,
        onProgresso: (carregados, total) {
          if (!mounted) return;
          final pct =
              total > 0 ? (carregados / total * 100).round().clamp(5, 100) : 50;
          setState(
              () => _ocupados = {..._ocupados, narracao.artigoNumero: pct});
        },
      );
      if (!mounted) return true;
      setState(() => _baixados = {..._baixados, narracao.artigoNumero});
      if (!silencioso) {
        _aviso(context, 'Art. ${narracao.artigoNumero} disponível offline');
      }
      return true;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'offline_baixar_audio');
      if (mounted && !silencioso) _aviso(context, 'Falha ao baixar áudio');
      return false;
    } finally {
      if (mounted) {
        setState(
            () => _ocupados = {..._ocupados}..remove(narracao.artigoNumero));
      }
    }
  }

  Future<void> _remover(NarracaoOfflineVacatio narracao) async {
    await widget.servico.remover(ServicoDownloadsOfflineVacatio.idAudioLei(
        widget.lei.tabelaNome, narracao.artigoNumero));
    if (mounted) {
      setState(() => _baixados = {..._baixados}..remove(narracao.artigoNumero));
    }
  }

  Future<void> _baixarTodos() async {
    final faltando =
        _filtradas.where((n) => !_baixados.contains(n.artigoNumero)).toList();
    if (faltando.isEmpty) {
      _aviso(context, 'Todos já estão baixados');
      return;
    }
    setState(() => _baixandoTodos = true);
    _aviso(context, 'Baixando ${faltando.length} áudios…');
    // Tres por vez: rapido sem saturar a rede, e o registro aguenta
    // downloads simultaneos sem perder item. Aviso so no fim, com a
    // conta real de sucesso e falha, nunca concluido com falha.
    var proximo = 0;
    var baixados = 0;
    var falhas = 0;
    Future<void> trabalhadora() async {
      while (proximo < faltando.length) {
        final narracao = faltando[proximo++];
        if (await _baixar(narracao, silencioso: true)) {
          baixados++;
        } else {
          falhas++;
        }
      }
    }

    await Future.wait(List.generate(3, (_) => trabalhadora()));
    if (!mounted) return;
    setState(() => _baixandoTodos = false);
    _aviso(
        context,
        falhas == 0
            ? '$baixados áudios disponíveis offline'
            : '$baixados baixados, $falhas falharam. Toque em baixar todos de novo.');
  }

  @override
  Widget build(BuildContext context) {
    final filtradas = _filtradas;
    final altura = MediaQuery.sizeOf(context).height * 0.90;
    return SizedBox(
      height: altura,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: _borda)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ÁUDIOS · OFFLINE',
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 0.8,
                              color: _mutedTexto,
                            ),
                          ),
                          Text(
                            widget.lei.nome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: _display,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  onChanged: (v) => setState(() => _filtro = v),
                  decoration: InputDecoration(
                    hintText: 'Buscar artigo…',
                    filled: true,
                    fillColor: _muted,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _carregando
                ? const Center(
                    child: CarregandoGotasMotion(
                        tamanho: 56, cor: _principal))
                : _erroCarregar
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 56),
                        child: Column(
                          children: [
                            Icon(Icons.wifi_off_outlined,
                                size: 40,
                                color: _mutedTexto.withValues(alpha: 0.4)),
                            const SizedBox(height: 12),
                            const Text('Não foi possível carregar os áudios.',
                                style: TextStyle(
                                    fontSize: 14, color: _mutedTexto)),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _carregar,
                              style: FilledButton.styleFrom(
                                  backgroundColor: _principal),
                              child: const Text('Tentar de novo'),
                            ),
                          ],
                        ),
                      )
                    : filtradas.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 56),
                        child: Column(
                          children: [
                            Icon(Icons.volume_up_outlined,
                                size: 40,
                                color: _mutedTexto.withValues(alpha: 0.4)),
                            const SizedBox(height: 12),
                            const Text('Nenhum áudio disponível ainda.',
                                style: TextStyle(
                                    fontSize: 14, color: _mutedTexto)),
                            const SizedBox(height: 4),
                            const Text(
                              'Gere narrações abrindo um artigo e tocando em '
                              '"Narrar".',
                              textAlign: TextAlign.center,
                              style:
                                  TextStyle(fontSize: 12, color: _mutedTexto),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        itemCount: filtradas.length,
                        itemBuilder: (context, i) {
                          final narracao = filtradas[i];
                          final baixado =
                              _baixados.contains(narracao.artigoNumero);
                          final pct = _ocupados[narracao.artigoNumero];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: _principal.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.play_arrow,
                                      size: 16, color: _principal),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Art. ${narracao.artigoNumero}',
                                        style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w400),
                                      ),
                                      if ((narracao.tituloArtigo ?? '')
                                          .isNotEmpty)
                                        Text(
                                          narracao.tituloArtigo!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 11, color: _mutedTexto),
                                        ),
                                      if (pct != null) ...[
                                        const SizedBox(height: 4),
                                        BarraFluxoMotion(
                                            valor: pct / 100,
                                            altura: 4,
                                            cor: _principal,
                                            corCompleta: _principal,
                                            corTrilha: _muted,
                                            mostrarRotulo: false,
                                          ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (pct != null)
                                  const SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: Center(
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2, color: _principal),
                                      ),
                                    ),
                                  )
                                else if (baixado)
                                  IconButton(
                                    tooltip: 'Remover',
                                    onPressed: () => _remover(narracao),
                                    icon: const Icon(Icons.check_circle_outline,
                                        size: 20, color: Color(0xFF10B981)),
                                  )
                                else
                                  Material(
                                    color: _principal.withValues(alpha: 0.10),
                                    shape: const CircleBorder(),
                                    child: IconButton(
                                      tooltip: 'Baixar',
                                      onPressed: () => _baixar(narracao),
                                      icon: const Icon(Icons.download_outlined,
                                          size: 16, color: _principal),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
          if (filtradas.isNotEmpty)
            Container(
              padding: EdgeInsets.fromLTRB(
                  16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: _borda)),
              ),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _principal,
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _baixandoTodos ? null : _baixarTodos,
                icon: const Icon(Icons.auto_awesome_outlined, size: 16),
                label: Text(
                  'Baixar todos (${filtradas.where((n) => !_baixados.contains(n.artigoNumero)).length})',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w400),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Livros offline, igual ao ModoOfflineLivros.tsx real.
class TelaOfflineLivrosVacatio extends StatefulWidget {
  const TelaOfflineLivrosVacatio({
    super.key,
    this.servico,
    this.onEscolherLivros,
  });
  final ServicoDownloadsOfflineVacatio? servico;
  final VoidCallback? onEscolherLivros;

  @override
  State<TelaOfflineLivrosVacatio> createState() =>
      _TelaOfflineLivrosVacatioState();
}

class _TelaOfflineLivrosVacatioState extends State<TelaOfflineLivrosVacatio> {
  late final ServicoDownloadsOfflineVacatio _servico =
      widget.servico ?? ServicoDownloadsOfflineVacatio.instancia;
  List<ItemOfflineVacatio> _pdfs = const [];

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final stats = await _servico.estatisticas();
    if (mounted) setState(() => _pdfs = stats.pdfs);
  }

  Future<void> _limpar() async {
    final ok = await _confirmar(
      context,
      titulo: 'Remover todos os livros baixados?',
      descricao: 'Você poderá baixá-los novamente quando quiser.',
      confirmar: 'Remover',
    );
    if (!ok) return;
    await _servico.limparPdfs();
    await _carregar();
    if (mounted) _aviso(context, 'Livros removidos');
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _pdfs.fold(0, (soma, p) => soma + p.bytes);
    return Scaffold(
      backgroundColor: _fundo,
      body: Column(
        children: [
          const _CabecalhoOffline(
            titulo: 'Livros offline',
            subtitulo: 'Biblioteca no aparelho',
            icone: Icons.menu_book_outlined,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                _CartaoOffline(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: _principal.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.file_download_outlined,
                                size: 20, color: _principal),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _pdfs.isNotEmpty
                                      ? '${_pdfs.length} livro${_pdfs.length != 1 ? 's' : ''} salvo${_pdfs.length != 1 ? 's' : ''}'
                                      : 'Nenhum livro baixado ainda',
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400),
                                ),
                                Text(
                                  _pdfs.isNotEmpty
                                      ? formatarBytesOffline(bytes)
                                      : 'Abra um livro e toque em "Baixar para offline".',
                                  style: const TextStyle(
                                      fontSize: 11, color: _mutedTexto),
                                ),
                              ],
                            ),
                          ),
                          Material(
                            color: _muted,
                            shape: const CircleBorder(),
                            child: IconButton(
                              tooltip: 'Atualizar',
                              onPressed: _carregar,
                              icon: const Icon(Icons.refresh, size: 16),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: _principal,
                                minimumSize: const Size(0, 40),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                textStyle: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w400),
                              ),
                              onPressed: widget.onEscolherLivros ??
                                  () => Navigator.of(context)
                                      .pushNamed('/biblioteca'),
                              child: const Text('Escolher livros'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                textStyle: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w400),
                              ),
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        TelaBibliotecaOfflineVacatio(
                                            servico: _servico),
                                  ),
                                );
                                _carregar();
                              },
                              child: const Text('Capas e leitura nativa'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_pdfs.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      'Baixados',
                      style: TextStyle(
                        fontFamily: _display,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final pdf in _pdfs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _CartaoOffline(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: _muted,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.menu_book_outlined,
                                  size: 16, color: _mutedTexto),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pdf.titulo,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w400),
                                  ),
                                  Text(
                                    formatarBytesOffline(pdf.bytes),
                                    style: const TextStyle(
                                        fontSize: 11, color: _mutedTexto),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _limpar,
                      style: TextButton.styleFrom(
                        foregroundColor: _principal,
                        textStyle: const TextStyle(fontSize: 11),
                      ),
                      icon: const Icon(Icons.delete_outline, size: 12),
                      label: const Text('Limpar livros baixados'),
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

/// Biblioteca offline, igual ao BibliotecaOffline.tsx real: capas,
/// leitura nativa e PDFs baixados, com progresso e limpeza reais.
class TelaBibliotecaOfflineVacatio extends StatefulWidget {
  const TelaBibliotecaOfflineVacatio({super.key, this.servico});
  final ServicoDownloadsOfflineVacatio? servico;

  @override
  State<TelaBibliotecaOfflineVacatio> createState() =>
      _TelaBibliotecaOfflineVacatioState();
}

class _TelaBibliotecaOfflineVacatioState
    extends State<TelaBibliotecaOfflineVacatio> {
  late final ServicoDownloadsOfflineVacatio _servico =
      widget.servico ?? ServicoDownloadsOfflineVacatio.instancia;
  ProgressoPrefetchOffline _capas = const ProgressoPrefetchOffline();
  ProgressoPrefetchOffline _nativa = const ProgressoPrefetchOffline();
  List<ItemOfflineVacatio> _pdfs = const [];
  bool _suportado = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final suportado = await _servico.suportado;
    final capas = await _servico.estadoCapas();
    final nativa = await _servico.estadoLeituraNativa();
    final stats = await _servico.estatisticas();
    if (!mounted) return;
    setState(() {
      _suportado = suportado;
      _capas = capas;
      _nativa = nativa;
      _pdfs = stats.pdfs;
    });
  }

  Future<void> _baixarCapas() async {
    try {
      final progresso = await _servico.baixarCapas(
        onProgresso: (p) => mounted ? setState(() => _capas = p) : null,
      );
      if (!mounted) return;
      setState(() => _capas = progresso);
      if (progresso.status == StatusPrefetchOffline.erro) {
        _aviso(context, progresso.erro ?? 'Falha ao baixar capas');
      }
    } catch (e) {
      if (mounted) _aviso(context, '$e');
    }
  }

  Future<void> _baixarNativa() async {
    try {
      final progresso = await _servico.baixarLeituraNativa(
        onProgresso: (p) => mounted ? setState(() => _nativa = p) : null,
      );
      if (!mounted) return;
      setState(() => _nativa = progresso);
      if (progresso.status == StatusPrefetchOffline.erro) {
        _aviso(context, progresso.erro ?? 'Falha ao baixar leitura nativa');
      }
    } catch (e) {
      if (mounted) _aviso(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytesPdfs = _pdfs.fold(0, (soma, p) => soma + p.bytes);
    return Scaffold(
      backgroundColor: _fundo,
      body: Column(
        children: [
          const _CabecalhoOffline(
            titulo: 'Modo Offline',
            subtitulo: null,
            icone: Icons.cloud_download_outlined,
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 768),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: [
                    if (!_suportado) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _muted.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _borda),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.wifi, size: 20, color: _mutedTexto),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'O modo offline funciona apenas no aplicativo '
                                'instalado (Android/iOS). Na web, as capas são '
                                'servidas via CDN em tempo real.',
                                style: TextStyle(
                                    fontSize: 14,
                                    height: 1.45,
                                    color: _mutedTexto),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    _CartaoPrefetchOffline(
                      icone: Icons.image_outlined,
                      titulo: 'Capas da biblioteca',
                      subtitulo: 'Todos os livros do acervo, cerca de 80 MB',
                      progresso: _capas,
                      desativado: !_suportado,
                      onBaixar: _baixarCapas,
                      onLimpar: () async {
                        await _servico.limparCapas();
                        await _carregar();
                        if (context.mounted) _aviso(context, 'Capas removidas');
                      },
                    ),
                    const SizedBox(height: 16),
                    _CartaoPrefetchOffline(
                      icone: Icons.menu_book_outlined,
                      titulo: 'Leitura nativa',
                      subtitulo:
                          'Áreas do Direito, Clássicos e Liderança, cerca de 200 MB',
                      progresso: _nativa,
                      desativado: !_suportado,
                      onBaixar: _baixarNativa,
                      onLimpar: () async {
                        await _servico.limparLeituraNativa();
                        await _carregar();
                        if (context.mounted) {
                          _aviso(context, 'Leitura nativa removida');
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    _CartaoOffline(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: _muted,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.file_download_outlined,
                                    size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'PDFs baixados',
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w400),
                                    ),
                                    Text(
                                      '${_pdfs.length} arquivo${_pdfs.length == 1 ? '' : 's'} · ${formatarBytesOffline(bytesPdfs)}',
                                      style: const TextStyle(
                                          fontSize: 12, color: _mutedTexto),
                                    ),
                                  ],
                                ),
                              ),
                              Material(
                                color: _muted,
                                shape: const CircleBorder(),
                                child: IconButton(
                                  tooltip: 'Atualizar',
                                  onPressed: _carregar,
                                  icon: const Icon(Icons.refresh, size: 16),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'PDFs só são baixados quando você clica em '
                            '"Baixar" na tela de um livro. Nenhum download '
                            'automático.',
                            style: TextStyle(
                                fontSize: 11, height: 1.35, color: _mutedTexto),
                          ),
                          if (_pdfs.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    _principal.withValues(alpha: 0.10),
                                foregroundColor: _principal,
                                minimumSize: const Size(double.infinity, 40),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                textStyle: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w400),
                              ),
                              onPressed: () async {
                                await _servico.limparPdfs();
                                await _carregar();
                                if (context.mounted)
                                  _aviso(context, 'PDFs removidos');
                              },
                              icon: const Icon(Icons.delete_outline, size: 16),
                              label:
                                  const Text('Liberar todo o espaço de PDFs'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _principal.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: _principal.withValues(alpha: 0.20)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.storage_outlined,
                              size: 20, color: _principal),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Como funciona: ',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w400,
                                        color: Colors.white),
                                  ),
                                  TextSpan(
                                    text: 'capas e leitura nativa (texto e '
                                        'imagens do OCR) das coleções '
                                        'principais baixam quando você toca '
                                        'em baixar. Os PDFs ficam sob '
                                        'demanda, você escolhe quais livros '
                                        'quer para offline.',
                                  ),
                                ],
                              ),
                              style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: _mutedTexto),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// SectionCard do BibliotecaOffline real.
class _CartaoPrefetchOffline extends StatelessWidget {
  const _CartaoPrefetchOffline({
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.progresso,
    required this.desativado,
    required this.onBaixar,
    required this.onLimpar,
  });
  final IconData icone;
  final String titulo;
  final String subtitulo;
  final ProgressoPrefetchOffline progresso;
  final bool desativado;
  final VoidCallback onBaixar;
  final VoidCallback onLimpar;

  @override
  Widget build(BuildContext context) {
    final status = progresso.status;
    final rotuloStatus = switch (status) {
      StatusPrefetchOffline.pronto => 'Pronto',
      StatusPrefetchOffline.baixando => 'Baixando',
      StatusPrefetchOffline.erro => 'Erro',
      StatusPrefetchOffline.aguardando => 'Aguardando',
    };
    final corStatus = switch (status) {
      StatusPrefetchOffline.pronto => const Color(0xFF10B981),
      StatusPrefetchOffline.baixando => _principal,
      StatusPrefetchOffline.erro => _principal,
      StatusPrefetchOffline.aguardando => _mutedTexto,
    };
    final pct = progresso.total > 0
        ? (progresso.feitos / progresso.total * 100).round()
        : 0;
    return _CartaoOffline(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _muted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icone, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w400)),
                    Text(
                      subtitulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: _mutedTexto),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: status == StatusPrefetchOffline.aguardando
                      ? _muted
                      : corStatus.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  rotuloStatus.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w600,
                    color: corStatus,
                  ),
                ),
              ),
            ],
          ),
          if (status == StatusPrefetchOffline.baixando &&
              progresso.total > 0) ...[
            const SizedBox(height: 12),
            BarraFluxoMotion(
                valor: progresso.fracao,
                altura: 6,
                cor: _principal,
                corCompleta: _principal,
                corTrilha: _muted,
                mostrarRotulo: false,
              ),
            const SizedBox(height: 4),
            Text(
              '${progresso.feitos} de ${progresso.total} · $pct%',
              style: const TextStyle(fontSize: 11, color: _mutedTexto),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _principal,
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  onPressed:
                      desativado || status == StatusPrefetchOffline.baixando
                          ? null
                          : onBaixar,
                  child: Text(
                    status == StatusPrefetchOffline.pronto
                        ? 'Baixar novamente'
                        : status == StatusPrefetchOffline.baixando
                            ? 'Em andamento…'
                            : 'Baixar agora',
                  ),
                ),
              ),
              if (status != StatusPrefetchOffline.aguardando) ...[
                const SizedBox(width: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _muted,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w400),
                  ),
                  onPressed: desativado ? null : onLimpar,
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Limpar'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
