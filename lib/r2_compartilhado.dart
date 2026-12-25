/// R2 compartilhado do Estudos Juridicos.
///
/// Bucket publico aplicativo-midias, uniao das midias dos buckets
/// de origem, uma copia de cada arquivo e mesmos caminhos internos.
/// Backup e arquivo privado ficam em bucket privado separado,
/// nunca neste endereco publico.
///
/// Esta e a constante unica da base. Enderecos literais e URLs
/// antigas vindas do banco ou de cache passam por
/// [normalizarUrlR2Compartilhado].
const r2BaseCompartilhado =
    'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev';

final _basePublicaR2Antiga = RegExp(
  r'^https://pub-[a-z0-9]+\.r2\.dev(?=/|$)',
  caseSensitive: false,
);

/// Reaponta qualquer URL publica antiga do R2 para o bucket
/// aplicativo-midias, preservando caminho, consulta e fragmento.
/// URL local, relativa ou de outro servico volta sem mudanca.
///
/// Corrige tambem o caminho de classico gerado errado pela reserva
/// da Biblioteca, biblioteca/classicos/<livro>.pdf, que nao existe
/// no bucket e dava 404 no leitor. O caminho real, conferido nos
/// 69 classicos, e pdfs/classicos/<livro>/claro.pdf. Cache antigo
/// gravado com o caminho errado volta a abrir por aqui.
/// Espaco e acento no caminho sao codificados sem duplicar o que
/// ja veio codificado, para o leitor nao quebrar no endereco cru.
String normalizarUrlR2Compartilhado(String? url) {
  final valor = url?.trim() ?? '';
  if (valor.isEmpty) return valor;
  var reapontada = valor.replaceFirst(_basePublicaR2Antiga, r2BaseCompartilhado);
  final classicoErrado = RegExp(
    r'^(https://pub-[a-z0-9]+\.r2\.dev)/biblioteca/classicos/([^/?#]+)\.pdf$',
    caseSensitive: false,
  ).firstMatch(reapontada);
  if (classicoErrado != null) {
    reapontada =
        '${classicoErrado.group(1)}/pdfs/classicos/${classicoErrado.group(2)}/claro.pdf';
  }
  final uri = Uri.tryParse(reapontada);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
    return reapontada;
  }
  return uri.replace(pathSegments: uri.pathSegments).toString();
}

const r2BibliotecaCompartilhado = '$r2BaseCompartilhado/biblioteca';
const r2PilulasCompartilhado = '$r2BaseCompartilhado/pilulas';
const r2AudioaulasCompartilhado = '$r2BaseCompartilhado/audioaulas';
const r2NarracoesCompartilhado = '$r2BaseCompartilhado/narracoes';
const r2ComumCompartilhado = '$r2BaseCompartilhado/comum';

/// Pastas de codigos no R2, igual ao narracaoArtigosSyncService
/// do Vacatio real. Chave: id da lei, slug ou tabela_nome em
/// minusculas.
const _pastasCodigosR2 = <String, String>{
  'cp': 'cp',
  'cp_codigo_penal': 'cp',
  'codigo-penal': 'cp',
  'cpp': 'cpp',
  'cpp_codigo_processo_penal': 'cpp',
  'codigo-processo-penal': 'cpp',
  'cc': 'cc',
  'cc_codigo_civil': 'cc',
  'codigo-civil': 'cc',
  'cpc': 'cpc',
  'cpc_codigo_processo_civil': 'cpc',
  'codigo-processo-civil': 'cpc',
  'clt': 'clt',
  'clt_consolidacao_leis_trabalho': 'clt',
  'ctb': 'ctb',
  'ctb_codigo_transito_brasileiro': 'ctb',
  'cdc': 'cdc',
  'cdc_codigo_defesa_consumidor': 'cdc',
  'codigo-defesa-consumidor': 'cdc',
  'ce': 'ce',
  'ce_codigo_eleitoral': 'ce',
  'codigo-eleitoral': 'ce',
  'cpm': 'cpm',
  'cpm_codigo_penal_militar': 'cpm',
  'codigo-penal-militar': 'cpm',
  'cppm': 'cppm',
  'cppm_codigo_processo_penal_militar': 'cppm',
  'codigo-processo-penal-militar': 'cppm',
  'ctn': 'ctn',
  'ctn_codigo_tributario_nacional': 'ctn',
  'codigo-tributario-nacional': 'ctn',
};

/// Pastas de constituicao no R2. A CF/88 e o ADCT repetem a
/// numeracao, por isso moram em pastas separadas: cf88 para o
/// texto principal e cf88-adct para o Ato das Disposicoes
/// Constitucionais Transitorias. Auditoria de 2026-12-20: os
/// 435 audios da CF, do ADCT e do CTN art. 1 foram gerados
/// localmente e o mapa ja aponta para o caminho final deles.
const _pastasConstituicaoR2 = <String, String>{
  'cf88': 'cf88',
  'cf': 'cf88',
  'cf88-adct': 'cf88-adct',
};

/// Pastas de estatutos no R2, igual ao servico do Vacatio real.
const _pastasEstatutosR2 = <String, String>{
  'eca': 'estatuto-eca',
  'estatuto-eca': 'estatuto-eca',
  'eca_estatuto_crianca_adolescente': 'estatuto-eca',
  'ei': 'estatuto-idoso',
  'estatuto-idoso': 'estatuto-idoso',
  'ei_estatuto_idoso': 'estatuto-idoso',
  'eoab': 'estatuto-oab',
  'estatuto-oab': 'estatuto-oab',
  'eoab_estatuto_oab': 'estatuto-oab',
  'ec': 'estatuto-cidade',
  'estatuto-cidade': 'estatuto-cidade',
  'ec_estatuto_cidade': 'estatuto-cidade',
  'ed': 'estatuto-desarmamento',
  'estatuto-desarmamento': 'estatuto-desarmamento',
  'ed_estatuto_desarmamento': 'estatuto-desarmamento',
  'epd': 'estatuto-pessoa-deficiencia',
  'estatuto-pessoa-deficiencia': 'estatuto-pessoa-deficiencia',
  'epd_estatuto_pessoa_deficiencia': 'estatuto-pessoa-deficiencia',
  'eir': 'estatuto-igualdade-racial',
  'estatuto-igualdade-racial': 'estatuto-igualdade-racial',
  'eir_estatuto_igualdade_racial': 'estatuto-igualdade-racial',
  'ej': 'estatuto-juventude',
  'estatuto-juventude': 'estatuto-juventude',
  'ej_estatuto_juventude': 'estatuto-juventude',
  'emet': 'estatuto-metropole',
  'estatuto-metropole': 'estatuto-metropole',
  'emet_estatuto_metropole': 'estatuto-metropole',
  'em': 'estatuto-militares',
  'estatuto-militares': 'estatuto-militares',
  'em_estatuto_militares': 'estatuto-militares',
  'eind': 'estatuto-indio',
  'estatuto-indio': 'estatuto-indio',
  'eind_estatuto_indio': 'estatuto-indio',
  'eref': 'estatuto-refugiado',
  'estatuto-refugiado': 'estatuto-refugiado',
  'eref_estatuto_refugiado': 'estatuto-refugiado',
  'eterra': 'estatuto-terra',
  'estatuto-terra': 'estatuto-terra',
  'eterra_estatuto_terra': 'estatuto-terra',
  'et': 'estatuto-torcedor',
  'estatuto-torcedor': 'estatuto-torcedor',
  'et_estatuto_torcedor': 'estatuto-torcedor',
  'epc': 'estatuto-cancer',
  'estatuto-cancer': 'estatuto-cancer',
  'estatuto-pessoa-cancer': 'estatuto-cancer',
  'epc_estatuto_pessoa_cancer': 'estatuto-cancer',
  'eme': 'estatuto-mpe',
  'estatuto-mpe': 'estatuto-mpe',
  'estatuto-microempresa': 'estatuto-mpe',
  'eme_estatuto_microempresa': 'estatuto-mpe',
  'lc-simples-nacional': 'estatuto-mpe',
  'l8112': 'lei-servidor',
  'lei-servidor': 'lei-servidor',
};

/// Pastas de leis no R2, conferidas nas narracao_url do banco
/// Estudos. Chave: id da lei, slug ou tabela_nome em minusculas.
const _pastasLeisR2 = <String, String>{
  'cflor': 'cflorestal',
  'cflor_codigo_florestal': 'cflorestal',
  'cflorestal': 'cflorestal',
  'emus': 'emus',
  'emus_estatuto_museus': 'emus',
  'emig': 'estatuto-migracao',
  'emig_estatuto_migracao': 'estatuto-migracao',
  'estatuto-migracao': 'estatuto-migracao',
  'lmp': 'lei-maria-penha',
  'lmp_maria_penha': 'lei-maria-penha',
  'lei-maria-penha': 'lei-maria-penha',
  'ld': 'lei-drogas',
  'ld_lei_drogas': 'lei-drogas',
  'lei-drogas': 'lei-drogas',
  'loc': 'lei-organizacoes-criminosas',
  'loc_organizacao_criminosa': 'lei-organizacoes-criminosas',
  'lei-organizacoes-criminosas': 'lei-organizacoes-criminosas',
  'lia': 'lei-improbidade',
  'lia_improbidade_administrativa': 'lei-improbidade',
  'lei-improbidade': 'lei-improbidade',
  'nll': 'lei-licitacoes',
  'nll_licitacoes': 'lei-licitacoes',
  'lei-licitacoes': 'lei-licitacoes',
  'lms': 'lei-mandado-seguranca',
  'lms_mandado_seguranca': 'lei-mandado-seguranca',
  'lei-mandado-seguranca': 'lei-mandado-seguranca',
  'lacp': 'lei-acao-civil-publica',
  'lacp_acao_civil_publica': 'lei-acao-civil-publica',
  'lei-acao-civil-publica': 'lei-acao-civil-publica',
  'lje': 'lei-juizados-especiais',
  'lje_juizados_especiais': 'lei-juizados-especiais',
  'lei-juizados-especiais': 'lei-juizados-especiais',
  'lgpd': 'lei-lgpd',
  'lgpd_protecao_dados': 'lei-lgpd',
  'lei-lgpd': 'lei-lgpd',
  'mci': 'lei-marco-civil',
  'mci_marco_civil_internet': 'lei-marco-civil',
  'lei-marco-civil': 'lei-marco-civil',
  'lf': 'lei-falencia',
  'lf_falencias': 'lei-falencia',
  'lei-falencia': 'lei-falencia',
  'la': 'lei-arbitragem',
  'la_arbitragem': 'lei-arbitragem',
  'lei-arbitragem': 'lei-arbitragem',
  'li': 'lei-inquilinato',
  'li_inquilinato': 'lei-inquilinato',
  'lei-inquilinato': 'lei-inquilinato',
  'lrp': 'lei-registros-publicos',
  'lrp_registros_publicos': 'lei-registros-publicos',
  'lei-registros-publicos': 'lei-registros-publicos',
  'loman': 'lc-loman',
  'loman_lei_organica_magistratura': 'lc-loman',
  'lc-loman': 'lc-loman',
  'lat': 'lei-antiterrorismo',
  'lat_antiterrorismo': 'lei-antiterrorismo',
  'lei-antiterrorismo': 'lei-antiterrorismo',
  'lindb': 'lei-lindb',
  'lindb_introducao_normas': 'lei-lindb',
  'lei-lindb': 'lei-lindb',
  'ltort': 'lei-tortura',
  'ltort_tortura': 'lei-tortura',
  'lei-tortura': 'lei-tortura',
  'lrac': 'lrac',
  'lrac_racismo': 'lrac',
  'llav': 'lei-lavagem-dinheiro',
  'llav_lavagem_dinheiro': 'lei-lavagem-dinheiro',
  'lei-lavagem-dinheiro': 'lei-lavagem-dinheiro',
  'lrf': 'lei-lrf',
  'lrf_responsabilidade_fiscal': 'lei-lrf',
  'lei-lrf': 'lei-lrf',
  'lai': 'lei-acesso-informacao',
  'lai_acesso_informacao': 'lei-acesso-informacao',
  'lei-acesso-informacao': 'lei-acesso-informacao',
  'lap': 'lei-acao-popular',
  'lap_acao_popular': 'lei-acao-popular',
  'lei-acao-popular': 'lei-acao-popular',
  'lcp': 'lei-contravencoes',
  'lcp_contravencoes_penais': 'lei-contravencoes',
  'lei-contravencoes': 'lei-contravencoes',
  'lomp': 'lomp',
  'lomp_organica_mp': 'lomp',
  'lsa': 'lei-sa',
  'lsa_sociedades_acoes': 'lei-sa',
  'lei-sa': 'lei-sa',
  'lcsf': 'lei-crimes-financeiro',
  'lcsf_crimes_sistema_financeiro': 'lei-crimes-financeiro',
  'lei-crimes-financeiro': 'lei-crimes-financeiro',
  'lppp': 'lei-ppp',
  'lppp_parcerias_publico_privadas': 'lei-ppp',
  'lei-ppp': 'lei-ppp',
  'lhd': 'lei-habeas-data',
  'lhd_habeas_data': 'lei-habeas-data',
  'lei-habeas-data': 'lei-habeas-data',
  'lalp': 'lalp',
  'lalp_alienacao_parental': 'lalp',
  'lalim': 'lalim',
  'lalim_alimentos': 'lalim',
  'lcade': 'lcade',
  'lcade_antitruste': 'lcade',
  'lci': 'lci',
  'lci_crimes_informaticos': 'lci',
  'lotcu': 'lotcu',
  'lotcu_organica_tcu': 'lotcu',
  'lbps': 'lei-beneficios',
  'lbps_beneficios_previdencia': 'lei-beneficios',
  'lei-beneficios': 'lei-beneficios',
  'lcss': 'lei-custeio',
  'lcss_custeio_seguridade': 'lei-custeio',
  'lei-custeio': 'lei-custeio',
  'loas': 'loas',
  'loas_assistencia_social': 'loas',
  'lei-mediacao': 'lei-mediacao',
  'lei-prisao-temporaria': 'lei-prisao-temporaria',
  'lei-pacote-anticrime': 'lei-pacote-anticrime',
  'ca': 'ca',
  'cbt': 'cbt',
  'cpi': 'cpi',
  // Pastas conferidas no R2 na auditoria de narracao de
  // 2026-12-20: o audio ja existia no bucket, mas sem mapa o
  // botao Ouvir caia no aviso de acervo. Amostra de inicio,
  // meio e fim de cada lei respondeu 200 no bucket publico.
  'cba': 'cba',
  'cba_codigo_brasileiro_aeronautica': 'cba',
  'lep': 'lei-lep',
  'lep_execucao_penal': 'lei-lep',
  'laa': 'lei-abuso-autoridade',
  'laa_abuso_autoridade': 'lei-abuso-autoridade',
  'lit': 'lei-interceptacao-telefonica',
  'lit_interceptacao_telefonica': 'lei-interceptacao-telefonica',
  'lch': 'lei-crimes-hediondos',
  'lch_crimes_hediondos': 'lei-crimes-hediondos',
  'lca': 'lei-crimes-ambientais',
  'lca_crimes_ambientais': 'lei-crimes-ambientais',
  'lpaf': 'lei-processo-administrativo',
  'lpaf_processo_administrativo': 'lei-processo-administrativo',
  'ldb': 'ldb',
  'ldb_diretrizes_educacao': 'ldb',
  'lda': 'lda',
  'lda_direitos_autorais': 'lda',
  'lace': 'lei-anticorrupcao',
  'lace_anticorrupcao': 'lei-anticorrupcao',
  'lcon': 'lei-concessoes',
  'lcon_concessoes': 'lei-concessoes',
  'lmi': 'lmi',
  'lmi_mandado_injuncao': 'lmi',
  'lpp': 'lei-partidos',
  'lpp_partidos_politicos': 'lei-partidos',
  'lele': 'lei-eleicoes',
  'lele_eleicoes': 'lei-eleicoes',
  'lfl': 'lei-ficha-limpa',
  'lfl_ficha_limpa': 'lei-ficha-limpa',
  'lsus': 'lsus',
  'lsus_sistema_unico_saude': 'lsus',
  'lle': 'lle',
  'lle_liberdade_economica': 'lle',
  'lmls': 'lmls',
  'lmls_marco_legal_startups': 'lmls',
  'lei-crimes-tributario': 'lei-crimes-tributario',
  'lei-execucao-fiscal': 'lei-execucao-fiscal',
};

String? _pastaNarracaoArtigoR2(String idLei, String tabelaLei,
    {bool adct = false}) {
  if (adct) {
    // ADCT repete a numeracao da CF: sem esta pasta propria o
    // art. 1 do ADCT tocaria o art. 1 do texto principal.
    for (final chave in [idLei.toLowerCase(), tabelaLei.toLowerCase()]) {
      if (_pastasConstituicaoR2.containsKey(chave)) {
        return 'constituicao/cf88-adct';
      }
    }
  }
  for (final chave in [idLei.toLowerCase(), tabelaLei.toLowerCase()]) {
    final constituicao = _pastasConstituicaoR2[chave];
    if (constituicao != null) return 'constituicao/$constituicao';
    final codigo = _pastasCodigosR2[chave];
    if (codigo != null) return 'codigos/$codigo';
    final estatuto = _pastasEstatutosR2[chave];
    if (estatuto != null) return 'estatutos/$estatuto';
    final lei = _pastasLeisR2[chave];
    if (lei != null) return 'leis/$lei';
  }
  return null;
}

/// Chave do artigo para casamento com o arquivo, 121-a e 1080-a.
/// Ponto de milhar nao pode virar artigo 1, erro que fazia
/// Art. 1.080 e Art. 1.080-A tocarem a narracao do Art. 1.
String? _chaveArtigoNarracao(String numeroArtigo) {
  var limpo = numeroArtigo.replaceAll('º', '').replaceAll('°', '');
  limpo = limpo.replaceAllMapped(
    RegExp(r'(\d)\.(\d)'),
    (m) => '${m.group(1)}${m.group(2)}',
  );
  final numero = RegExp(
    r'(?:art(?:igo)?\.?\s*)?(\d+)(?:\s*[-–—]\s*([A-Za-z]))?',
    caseSensitive: false,
  ).firstMatch(limpo);
  if (numero == null) return null;
  final inteiro = int.tryParse(numero.group(1) ?? '');
  if (inteiro == null || inteiro <= 0) return null;
  final letra = numero.group(2);
  return letra == null || letra.isEmpty
      ? '$inteiro'
      : '$inteiro-${letra.toLowerCase()}';
}

String? _chaveArquivoNarracao(String url) {
  final caminho = Uri.tryParse(url)?.path ?? url;
  var arquivo = caminho.split('/').last.toLowerCase();
  arquivo = arquivo.replaceAll(RegExp(r'\.(mp3|wav|m4a|ogg)$'), '');
  arquivo = arquivo.replaceAll(RegExp(r'_\d{10,}$'), '');
  arquivo = arquivo.replaceAllMapped(
    RegExp(r'(\d)\.(\d)'),
    (m) => '${m.group(1)}${m.group(2)}',
  );
  final numero = RegExp(
    r'(?:art(?:igo)?)?[\s_.-]*(\d+)(?:[\s_.-]*([a-z]))?(?:\b|_|$)',
  ).firstMatch(arquivo);
  if (numero == null) return null;
  final inteiro = int.tryParse(numero.group(1) ?? '');
  if (inteiro == null || inteiro <= 0) return null;
  final letra = numero.group(2);
  return letra == null || letra.isEmpty ? '$inteiro' : '$inteiro-$letra';
}

/// URL da narracao do artigo no R2 compartilhado, no padrao real
/// narracoes/codigos/<pasta>/Art. 0001.mp3,
/// narracoes/estatutos/<pasta>/Art. 0001.mp3 e
/// narracoes/leis/<pasta>/Art. 0001.mp3.
/// Devolve null quando a lei nao tem pasta mapeada ou o numero
/// nao e numerico, sem inventar endereco.
String? urlNarracaoArtigoR2({
  required String idLei,
  String tabelaLei = '',
  required String numeroArtigo,
  bool adct = false,
}) {
  final pasta = _pastaNarracaoArtigoR2(idLei, tabelaLei, adct: adct);
  final chave = _chaveArtigoNarracao(numeroArtigo);
  if (pasta == null || chave == null) return null;
  final partes = chave.split('-');
  final inteiro = int.parse(partes.first);
  final sufixo = partes.length > 1 ? '-${partes[1].toUpperCase()}' : '';
  final arquivo =
      'Art.%20${inteiro.toString().padLeft(4, '0')}$sufixo.mp3';
  return '$r2NarracoesCompartilhado/$pasta/$arquivo';
}

/// Narracao do artigo pronta para tocar: primeiro a URL real da
/// base, narracao_url, quando ela e da mesma lei e do mesmo
/// artigo. URL do banco apontando para outro artigo, como
/// 8-A tocando Art. 0008, e recusada e cai no padrao do R2.
/// Null quando nao ha narracao conhecida.
String? resolverNarracaoArtigoR2({
  String? narracaoUrlBanco,
  required String idLei,
  String tabelaLei = '',
  required String numeroArtigo,
  bool adct = false,
}) {
  final doBanco = normalizarUrlR2Compartilhado(narracaoUrlBanco);
  final chaveArtigo = _chaveArtigoNarracao(numeroArtigo);
  final pasta = _pastaNarracaoArtigoR2(idLei, tabelaLei, adct: adct);
  final caminhoBanco = Uri.tryParse(doBanco)?.path ?? '';
  final mesmaLei =
      pasta == null || caminhoBanco.contains('/narracoes/$pasta/');
  if ((doBanco.startsWith('https://') || doBanco.startsWith('http://')) &&
      !doBanco.contains('izspjvegxdfgkgibpyst.supabase.co') &&
      chaveArtigo != null &&
      _chaveArquivoNarracao(doBanco) == chaveArtigo &&
      mesmaLei) {
    return doBanco;
  }
  return urlNarracaoArtigoR2(
    idLei: idLei,
    tabelaLei: tabelaLei,
    numeroArtigo: numeroArtigo,
    adct: adct,
  );
}
