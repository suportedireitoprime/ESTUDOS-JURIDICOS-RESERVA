// Dados do Radar convertidos do Vacatio real:
// services/radarService.ts, services/radarTramitacaoService.ts,
// services/atualizacaoService.ts e components/radar/RankingPanel.tsx.
// Mesmo Supabase da VPS (radar_deputados, radar_senadores,
// radar_proposicoes, radar_votacoes, radar_ranking e resenha_diaria)
// e mesmas APIs oficiais de reserva da Camara e do Senado.
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'ia_servidor.dart';
import 'paginacao_postgrest.dart';

const _camaraApi = 'https://dadosabertos.camara.leg.br/api/v2';
const _senadoApi = 'https://legis.senado.leg.br/dadosabertos';

const ufsRadar = <String>[
  'AC',
  'AL',
  'AM',
  'AP',
  'BA',
  'CE',
  'DF',
  'ES',
  'GO',
  'MA',
  'MG',
  'MS',
  'MT',
  'PA',
  'PB',
  'PE',
  'PI',
  'PR',
  'RJ',
  'RN',
  'RO',
  'RR',
  'RS',
  'SC',
  'SE',
  'SP',
  'TO',
];

String _s(Object? v) => v?.toString().trim() ?? '';
double _d(Object? v) =>
    v is num ? v.toDouble() : double.tryParse(_s(v).replaceAll(',', '.')) ?? 0;
int _i(Object? v) => v is num ? v.toInt() : int.tryParse(_s(v)) ?? 0;
Map<String, dynamic> _map(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : const {};
List<dynamic> _lista(Object? v) => v is List ? v : (v == null ? const [] : [v]);

/// R$ no formato pt-BR do real, sem depender de pacote de locale.
String formatarMoedaRadar(double valor, {int casas = 2}) {
  final negativo = valor < 0;
  final fixo = valor.abs().toStringAsFixed(casas);
  final partes = fixo.split('.');
  final inteiro = partes[0];
  final buffer = StringBuffer();
  for (var i = 0; i < inteiro.length; i++) {
    if (i > 0 && (inteiro.length - i) % 3 == 0) buffer.write('.');
    buffer.write(inteiro[i]);
  }
  final decimal = casas > 0 ? ',${partes[1]}' : '';
  return '${negativo ? '-' : ''}R\$ $buffer$decimal';
}

/// dd/mm/aaaa a partir de ISO, igual ao toLocaleDateString do real.
String dataBrRadar(String? iso) {
  final v = _s(iso);
  if (v.length < 10) return v;
  final p = v.substring(0, 10).split('-');
  if (p.length != 3) return v.substring(0, 10);
  return '${p[2]}/${p[1]}/${p[0]}';
}

/// cleanText do Radar360 real.
String? limparHtmlRadar(String? texto) {
  if (texto == null) return null;
  final limpo = texto
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('\u00A0', ' ')
      .replaceAll('\r', '')
      .trim();
  return limpo.isEmpty ? null : limpo;
}

Future<Object?> _getJson(
  String url, {
  Duration timeout = const Duration(seconds: 12),
}) async {
  try {
    final res = await http
        .get(Uri.parse(url), headers: const {'Accept': 'application/json'})
        .timeout(timeout);
    if (res.statusCode < 200 || res.statusCode >= 300) return null;
    return jsonDecode(utf8.decode(res.bodyBytes));
  } catch (_) {
    return null;
  }
}

bool get _temSupabase => supabaseAnonKeyVacatio.isNotEmpty;

// ---------------------------------------------------------------- modelos

class DeputadoRadar {
  const DeputadoRadar({
    required this.id,
    required this.nome,
    this.partido = '',
    this.uf = '',
    this.fotoUrl = '',
    this.email = '',
  });
  final String id;
  final String nome;
  final String partido;
  final String uf;
  final String fotoUrl;
  final String email;

  factory DeputadoRadar.deSupabase(Map<String, dynamic> r) => DeputadoRadar(
    id: _s(r['id']),
    nome: _s(r['nome']),
    partido: _s(r['sigla_partido']),
    uf: _s(r['sigla_uf']),
    fotoUrl: _s(r['foto_url']),
    email: _s(r['email']),
  );

  factory DeputadoRadar.deApi(Map<String, dynamic> r) => DeputadoRadar(
    id: _s(r['id']),
    nome: _s(r['nome']),
    partido: _s(r['siglaPartido']),
    uf: _s(r['siglaUf']),
    fotoUrl: _s(r['urlFoto']),
    email: _s(r['email']),
  );
}

class DeputadoDetalheRadar {
  const DeputadoDetalheRadar({
    this.nome = '',
    this.partido = '',
    this.uf = '',
    this.fotoUrl = '',
    this.email = '',
    this.nomeCivil = '',
    this.dataNascimento = '',
    this.escolaridade = '',
    this.municipioNascimento = '',
    this.ufNascimento = '',
  });
  final String nome;
  final String partido;
  final String uf;
  final String fotoUrl;
  final String email;
  final String nomeCivil;
  final String dataNascimento;
  final String escolaridade;
  final String municipioNascimento;
  final String ufNascimento;

  /// dados da API da Camara: ultimoStatus manda no cabecalho do detalhe
  /// e os campos civis alimentam o cartao do painel de deputados.
  factory DeputadoDetalheRadar.deApi(Map<String, dynamic> d) {
    final status = _map(d['ultimoStatus']);
    return DeputadoDetalheRadar(
      nome: _s(d['nomeCivil']).isNotEmpty
          ? _s(d['nomeCivil'])
          : (_s(status['nome']).isNotEmpty
                ? _s(status['nome'])
                : _s(d['nomeEleitoral'])),
      partido: _s(status['siglaPartido']),
      uf: _s(status['siglaUf']),
      fotoUrl: _s(status['urlFoto']),
      email: _s(status['email']),
      nomeCivil: _s(d['nomeCivil']),
      dataNascimento: _s(d['dataNascimento']),
      escolaridade: _s(d['escolaridade']),
      municipioNascimento: _s(d['municipioNascimento']),
      ufNascimento: _s(d['ufNascimento']),
    );
  }
}

class DespesaRadar {
  const DespesaRadar({
    this.ano = 0,
    this.mes = 0,
    this.tipoDespesa = '',
    this.valorLiquido = 0,
    this.valorDocumento = 0,
    this.nomeFornecedor = '',
    this.dataDocumento = '',
    this.urlDocumento = '',
  });
  final int ano;
  final int mes;
  final String tipoDespesa;
  final double valorLiquido;
  final double valorDocumento;
  final String nomeFornecedor;
  final String dataDocumento;
  final String urlDocumento;

  factory DespesaRadar.deApi(Map<String, dynamic> r) => DespesaRadar(
    ano: _i(r['ano']),
    mes: _i(r['mes']),
    tipoDespesa: _s(r['tipoDespesa']),
    valorLiquido: _d(r['valorLiquido']),
    valorDocumento: _d(r['valorDocumento']),
    nomeFornecedor: _s(r['nomeFornecedor']),
    dataDocumento: _s(r['dataDocumento']),
    urlDocumento: _s(r['urlDocumento']),
  );
}

const mesesRadar = <String>[
  'Jan',
  'Fev',
  'Mar',
  'Abr',
  'Mai',
  'Jun',
  'Jul',
  'Ago',
  'Set',
  'Out',
  'Nov',
  'Dez',
];

/// Gastos por mes do detalhe do deputado, so meses com valor.
List<(String, double)> gastosPorMesRadar(List<DespesaRadar> despesas) {
  final totais = List<double>.filled(12, 0);
  for (final d in despesas) {
    if (d.mes >= 1 && d.mes <= 12) totais[d.mes - 1] += d.valorLiquido;
  }
  return [
    for (var i = 0; i < 12; i++)
      if (totais[i] > 0) (mesesRadar[i], totais[i]),
  ];
}

/// Por categoria do detalhe do deputado, maior primeiro.
List<(String, double)> gastosPorCategoriaRadar(List<DespesaRadar> despesas) {
  final porTipo = <String, double>{};
  for (final d in despesas) {
    final tipo = d.tipoDespesa.isEmpty ? 'Outros' : d.tipoDespesa;
    porTipo[tipo] = (porTipo[tipo] ?? 0) + d.valorLiquido;
  }
  final lista = porTipo.entries.map((e) => (e.key, e.value)).toList()
    ..sort((a, b) => b.$2.compareTo(a.$2));
  return lista;
}

class VotacaoRadar {
  const VotacaoRadar({
    this.idExterno = '',
    this.descricao = '',
    this.resultado = '',
    this.data = '',
  });
  final String idExterno;
  final String descricao;
  final String resultado;
  final String data;

  factory VotacaoRadar.deSupabase(Map<String, dynamic> r) {
    final dados = _map(r['dados_json']);
    return VotacaoRadar(
      idExterno: _s(r['id_externo']).isNotEmpty
          ? _s(r['id_externo'])
          : _s(dados['id']),
      descricao: _s(r['descricao']),
      resultado: _s(r['resultado']),
      data: _s(r['data']),
    );
  }

  factory VotacaoRadar.deApi(Map<String, dynamic> r) => VotacaoRadar(
    idExterno: _s(r['id']),
    descricao: _s(r['descricao']),
    resultado: r['aprovacao'] == 1
        ? 'Aprovado'
        : (r['aprovacao'] == 0 ? 'Rejeitado' : ''),
    data: _s(r['dataHoraRegistro']),
  );
}

class VotoRadar {
  const VotoRadar({this.nome = '', this.fotoUrl = '', this.tipoVoto = ''});
  final String nome;
  final String fotoUrl;
  final String tipoVoto;

  factory VotoRadar.deApi(Map<String, dynamic> r) {
    final deputado = _map(r['deputado_']);
    return VotoRadar(
      nome: _s(deputado['nome']),
      fotoUrl: _s(r['urlFoto']).isNotEmpty
          ? _s(r['urlFoto'])
          : _s(deputado['urlFoto']),
      tipoVoto: _s(r['tipoVoto']),
    );
  }
}

class ProposicaoRadar {
  const ProposicaoRadar({
    this.idExterno = '',
    this.siglaTipo = 'PL',
    this.numero = '',
    this.ano = '',
    this.ementa = '',
  });
  final String idExterno;
  final String siglaTipo;
  final String numero;
  final String ano;
  final String ementa;

  String get rotulo => '$siglaTipo $numero/$ano'.trim();

  factory ProposicaoRadar.deSupabase(Map<String, dynamic> r) {
    final dados = _map(r['dados_json']);
    String campo(String a, String b) =>
        _s(r[a]).isNotEmpty ? _s(r[a]) : _s(dados[b]);
    return ProposicaoRadar(
      idExterno: _s(r['id_externo']).isNotEmpty
          ? _s(r['id_externo'])
          : (_s(dados['id']).isNotEmpty ? _s(dados['id']) : _s(r['id'])),
      siglaTipo: campo('sigla_tipo', 'siglaTipo').isEmpty
          ? 'PL'
          : campo('sigla_tipo', 'siglaTipo'),
      numero: campo('numero', 'numero'),
      ano: campo('ano', 'ano'),
      ementa: campo('ementa', 'ementa'),
    );
  }

  factory ProposicaoRadar.deApi(Map<String, dynamic> r) => ProposicaoRadar(
    idExterno: _s(r['id']),
    siglaTipo: _s(r['siglaTipo']).isEmpty ? 'PL' : _s(r['siglaTipo']),
    numero: _s(r['numero']),
    ano: _s(r['ano']),
    ementa: _s(r['ementa']),
  );
}

enum CriterioRankingRadar { proposicoes, presenca, despesas }

extension CriterioRankingRadarX on CriterioRankingRadar {
  String get coluna => switch (this) {
    CriterioRankingRadar.proposicoes => 'total_proposicoes',
    CriterioRankingRadar.presenca => 'presenca_percentual',
    CriterioRankingRadar.despesas => 'total_despesas',
  };
  String get rotulo => switch (this) {
    CriterioRankingRadar.proposicoes => 'Proposições',
    CriterioRankingRadar.presenca => 'Presença',
    CriterioRankingRadar.despesas => 'Despesas',
  };
  bool get ascendente => this == CriterioRankingRadar.despesas;
  String formatar(double v) => switch (this) {
    CriterioRankingRadar.proposicoes => '${v.toInt()}',
    CriterioRankingRadar.presenca => '${v.toStringAsFixed(0)}%',
    CriterioRankingRadar.despesas => formatarMoedaRadar(v, casas: 0),
  };
}

class RankingRadar {
  const RankingRadar({
    this.deputadoId = '',
    this.nome = '',
    this.partido = '',
    this.uf = '',
    this.fotoUrl = '',
    this.totalDespesas = 0,
    this.totalProposicoes = 0,
    this.presencaPercentual = 0,
  });
  final String deputadoId;
  final String nome;
  final String partido;
  final String uf;
  final String fotoUrl;
  final double totalDespesas;
  final double totalProposicoes;
  final double presencaPercentual;

  double valor(CriterioRankingRadar c) => switch (c) {
    CriterioRankingRadar.proposicoes => totalProposicoes,
    CriterioRankingRadar.presenca => presencaPercentual,
    CriterioRankingRadar.despesas => totalDespesas,
  };

  factory RankingRadar.deSupabase(Map<String, dynamic> r) => RankingRadar(
    deputadoId: _s(r['deputado_id']),
    nome: _s(r['nome']),
    partido: _s(r['sigla_partido']),
    uf: _s(r['sigla_uf']),
    fotoUrl: _s(r['foto_url']),
    totalDespesas: _d(r['total_despesas']),
    totalProposicoes: _d(r['total_proposicoes']),
    presencaPercentual: _d(r['presenca_percentual']),
  );
}

/// Ordenacao do RankingPanel: proposicoes e presenca desc, despesas asc.
List<RankingRadar> ordenarRankingRadar(
  List<RankingRadar> itens,
  CriterioRankingRadar criterio,
) {
  final lista = [...itens];
  lista.sort(
    (a, b) => criterio.ascendente
        ? a.valor(criterio).compareTo(b.valor(criterio))
        : b.valor(criterio).compareTo(a.valor(criterio)),
  );
  return lista;
}

class PLDetalheRadar {
  const PLDetalheRadar({
    this.siglaTipo = 'PL',
    this.numero = '',
    this.ano = '',
    this.ementa = '',
    this.ementaDetalhada = '',
    this.status = '',
    this.tramitacao = '',
    this.orgao = '',
    this.dataApresentacao = '',
    this.ultimaAtualizacao = '',
    this.urlInteiroTeor = '',
  });
  final String siglaTipo;
  final String numero;
  final String ano;
  final String ementa;
  final String ementaDetalhada;
  final String status;
  final String tramitacao;
  final String orgao;
  final String dataApresentacao;
  final String ultimaAtualizacao;
  final String urlInteiroTeor;

  String get titulo => '$siglaTipo $numero/$ano'.trim();

  factory PLDetalheRadar.deApi(Map<String, dynamic> d) {
    final status = _map(d['statusProposicao']);
    return PLDetalheRadar(
      siglaTipo: _s(d['siglaTipo']).isEmpty ? 'PL' : _s(d['siglaTipo']),
      numero: _s(d['numero']),
      ano: _s(d['ano']),
      ementa: _s(d['ementa']),
      ementaDetalhada: _s(d['ementaDetalhada']),
      status: _s(status['descricaoSituacao']),
      tramitacao: _s(status['descricaoTramitacao']),
      orgao: _s(status['siglaOrgao']),
      dataApresentacao: _s(d['dataApresentacao']),
      ultimaAtualizacao: _s(status['dataHora']),
      urlInteiroTeor: _s(d['urlInteiroTeor']),
    );
  }
}

class PassoTramitacaoRadar {
  const PassoTramitacaoRadar({
    this.dataHora = '',
    this.siglaOrgao = '',
    this.descricao = '',
    this.despacho = '',
  });
  final String dataHora;
  final String siglaOrgao;
  final String descricao;
  final String despacho;
}

// ------------------------------------------------- proposicoes tramitando

enum CasaRadar { camara, senado }

class ProposicaoTramitandoRadar {
  const ProposicaoTramitandoRadar({
    required this.id,
    required this.idOriginal,
    required this.casa,
    required this.siglaTipo,
    required this.numero,
    required this.ano,
    required this.codigoIdentificacao,
    required this.ementa,
    this.dataApresentacao = '',
    this.dataUltimaTramitacao = '',
    this.autorNome = '',
    this.autorPartido = '',
    this.autorUf = '',
    this.autorFotoUrl = '',
    this.autorCargo = '',
    this.situacao = 'Em tramitação',
    this.orgao = '',
    this.urlInteiroTeor = '',
    this.urlTramitacao = '',
    this.alteraLegislacao = false,
    this.leiAlvo = '',
  });
  final String id;
  final String idOriginal;
  final CasaRadar casa;
  final String siglaTipo;
  final String numero;
  final String ano;
  final String codigoIdentificacao;
  final String ementa;
  final String dataApresentacao;
  final String dataUltimaTramitacao;
  final String autorNome;
  final String autorPartido;
  final String autorUf;
  final String autorFotoUrl;
  final String autorCargo;
  final String situacao;
  final String orgao;
  final String urlInteiroTeor;
  final String urlTramitacao;
  final bool alteraLegislacao;
  final String leiAlvo;
}

const _nomesLeisConhecidas = <String, String>{
  '11.771': 'Lei Geral do Turismo',
  '12.764': 'Direitos da Pessoa com TEA / Autismo',
  '11.738': 'Piso Salarial do Magistério',
  '4.769': 'Profissão de Administrador',
  '11.340': 'Lei Maria da Penha',
  '13.146': 'Estatuto da Pessoa com Deficiência',
  '10.741': 'Estatuto da Pessoa Idosa',
  '14.423': 'Estatuto da Pessoa Idosa',
  '12.965': 'Marco Civil da Internet',
  '13.709': 'LGPD (Proteção de Dados)',
  '11.343': 'Lei de Drogas',
  '12.850': 'Organizações Criminosas',
  '9.296': 'Interceptação Telefônica',
  '9.099': 'Juizados Especiais (JEC)',
  '7.210': 'Lei de Execução Penal (LEP)',
  '8.112': 'Estatuto dos Servidores Públicos',
  '9.394': 'LDB (Diretrizes e Bases da Educação)',
  '8.080': 'Lei Orgânica da Saúde (SUS)',
  '8.142': 'Participação da Comunidade no SUS',
  '12.527': 'Lei de Acesso à Informação (LAI)',
  '10.826': 'Estatuto do Desarmamento',
  '9.605': 'Lei de Crimes Ambientais',
  '14.133': 'Nova Lei de Licitações',
  '8.666': 'Lei de Licitações',
  '8.429': 'Lei de Improbidade Administrativa',
  '11.101': 'Lei de Falências e Recuperação Judicial',
  '6.404': 'Lei das S.A. (Sociedades Anônimas)',
  '13.303': 'Lei das Estatais',
  '9.503': 'Código de Trânsito Brasileiro (CTB)',
  '5.172': 'Código Tributário Nacional (CTN)',
  '8.078': 'Código de Defesa do Consumidor (CDC)',
  '10.406': 'Código Civil (CC)',
  '2.848': 'Código Penal (CP)',
  '3.689': 'Código de Processo Penal (CPP)',
  '13.105': 'Código de Processo Civil (CPC)',
  '5.452': 'CLT (Leis do Trabalho)',
  '8.069': 'Estatuto da Criança e do Adolescente (ECA)',
  '8.906': 'Estatuto da OAB',
  '12.651': 'Código Florestal',
};

/// extrairLeiAlterada do radarTramitacaoService real.
(bool, String) extrairLeiAlteradaRadar(String ementa) {
  if (ementa.isEmpty) return (false, '');
  final texto = ementa.toLowerCase();
  const termos = [
    'altera a lei',
    'altera o decreto-lei',
    'altera o código',
    'altera a consolidação',
    'altera a constituição',
    'altera o estatuto',
    'altera o §',
    'altera o art',
    'acrescenta dispositivo',
    'acrescenta o art',
    'acrescenta parágrafo',
    'revoga o',
    'revoga a',
    'nova redação ao',
    'nova redação à',
  ];
  final ehAlteracao = termos.any(texto.contains);

  const principais = <(List<String>, String)>[
    (['código penal', 'decreto-lei nº 2.848'], 'Código Penal (CP)'),
    (['código civil', 'lei nº 10.406'], 'Código Civil (CC)'),
    (
      ['consolidação das leis do trabalho', 'clt', 'decreto-lei nº 5.452'],
      'CLT (Leis do Trabalho)',
    ),
    (
      ['código de processo civil', 'cpc', 'lei nº 13.105'],
      'Código de Processo Civil (CPC)',
    ),
    (
      ['código de processo penal', 'cpp', 'decreto-lei nº 3.689'],
      'Código de Processo Penal (CPP)',
    ),
    (
      ['código de defesa do consumidor', 'cdc', 'lei nº 8.078'],
      'Código de Defesa do Consumidor (CDC)',
    ),
    (
      ['código tributário', 'ctn', 'lei nº 5.172'],
      'Código Tributário Nacional (CTN)',
    ),
    (
      ['código de trânsito', 'ctb', 'lei nº 9.503'],
      'Código de Trânsito Brasileiro (CTB)',
    ),
    (['constituição federal', 'cf/88', 'adct'], 'Constituição Federal (CF/88)'),
    (['maria da penha', 'lei nº 11.340'], 'Lei Maria da Penha'),
    (
      ['estatuto da criança', 'eca', 'lei nº 8.069'],
      'Estatuto da Criança e do Adolescente (ECA)',
    ),
    (['estatuto da oab', 'lei nº 8.906'], 'Estatuto da OAB'),
  ];
  for (final (chaves, nome) in principais) {
    if (chaves.any(texto.contains)) return (true, nome);
  }
  for (final entrada in _nomesLeisConhecidas.entries) {
    if (texto.contains(entrada.key)) {
      return (true, '${entrada.value} (Lei ${entrada.key})');
    }
  }
  final parenteses = RegExp(
    r'\(([^)]*(?:Lei|Estatuto|Código|Política|Marco|Regulamentação|Plano|Diretrizes)[^)]*)\)',
    caseSensitive: false,
  ).firstMatch(ementa);
  if (parenteses != null) {
    final nomeCurto = parenteses.group(1)!.trim();
    final numero = RegExp(
      r'lei\s+(?:complementar\s+)?n[ºo°]?\s*([\d\.]+)',
      caseSensitive: false,
    ).firstMatch(ementa);
    return (true, '$nomeCurto${numero != null ? ' (${numero.group(1)})' : ''}');
  }
  final generico = RegExp(
    r'(?:altera|acrescenta|modifica|revoga)\s+(?:a\s+|o\s+)?(lei\s+(?:complementar\s+)?n[ºo°]?\s*[\d\.]+)',
    caseSensitive: false,
  ).firstMatch(ementa);
  if (generico != null) {
    return (
      true,
      generico
          .group(1)!
          .replaceAll(RegExp(r'n[ºo°]?\s*', caseSensitive: false), 'nº '),
    );
  }
  return (ehAlteracao, ehAlteracao ? 'Legislação Federal' : '');
}

enum CategoriaNormaRadar { todas, codigos, constituicao, estatutos, leis }

/// getCategoriaProposicao do RadarLegislativo real.
CategoriaNormaRadar categoriaProposicaoRadar(ProposicaoTramitandoRadar p) {
  final alvo = p.leiAlvo.toLowerCase();
  final em = p.ementa.toLowerCase();
  final sigla = p.siglaTipo.toUpperCase();
  if (sigla == 'PEC' ||
      alvo.contains('constitui') ||
      alvo.contains('cf/88') ||
      em.contains('constituição') ||
      em.contains('adct')) {
    return CategoriaNormaRadar.constituicao;
  }
  if (alvo.contains('código') ||
      alvo.contains('codigo') ||
      alvo.contains('clt') ||
      alvo.contains('cpc') ||
      alvo.contains('cpp') ||
      alvo.contains('cdc') ||
      alvo.contains('ctn') ||
      alvo.contains('ctb') ||
      em.contains('código') ||
      em.contains('codigo') ||
      em.contains('consolidação das leis do trabalho')) {
    return CategoriaNormaRadar.codigos;
  }
  if (alvo.contains('estatuto') ||
      em.contains('estatuto') ||
      alvo.contains('eca') ||
      em.contains('estatuto da oab')) {
    return CategoriaNormaRadar.estatutos;
  }
  return CategoriaNormaRadar.leis;
}

/// Filtragem completa do RadarLegislativo real, na mesma ordem.
List<ProposicaoTramitandoRadar> filtrarTramitandoRadar(
  List<ProposicaoTramitandoRadar> itens, {
  String busca = '',
  CategoriaNormaRadar categoria = CategoriaNormaRadar.todas,
  CasaRadar? casa,
  String tipo = 'todos',
  String ano = 'todos',
  String parlamentar = 'todos',
  String codigo = 'todos',
  bool apenasAlteracao = false,
}) {
  var lista = itens;
  if (categoria != CategoriaNormaRadar.todas) {
    lista = lista
        .where((i) => categoriaProposicaoRadar(i) == categoria)
        .toList();
  }
  if (casa != null) lista = lista.where((i) => i.casa == casa).toList();
  if (tipo != 'todos') {
    lista = lista
        .where((i) => i.siglaTipo.toUpperCase() == tipo.toUpperCase())
        .toList();
  }
  if (ano != 'todos') lista = lista.where((i) => i.ano == ano).toList();
  if (parlamentar != 'todos') {
    lista = lista.where((i) => i.autorNome == parlamentar).toList();
  }
  if (codigo != 'todos') {
    lista = lista.where((i) {
      final alvo = i.leiAlvo.toLowerCase();
      final em = i.ementa.toLowerCase();
      return switch (codigo) {
        'penal' => alvo.contains('penal') || em.contains('código penal'),
        'civil' => alvo.contains('civil') || em.contains('código civil'),
        'trabalho' =>
          alvo.contains('trabalho') ||
              alvo.contains('clt') ||
              em.contains('clt'),
        'processo' =>
          alvo.contains('process') ||
              alvo.contains('cpc') ||
              alvo.contains('cpp'),
        'constituicao' =>
          alvo.contains('constitui') ||
              alvo.contains('cf') ||
              em.contains('constituição'),
        'consumidor' => alvo.contains('consumidor') || alvo.contains('cdc'),
        'tributario' => alvo.contains('tribut') || alvo.contains('ctn'),
        'transito' => alvo.contains('trânsito') || alvo.contains('ctb'),
        _ => true,
      };
    }).toList();
  }
  if (apenasAlteracao) {
    lista = lista.where((i) => i.alteraLegislacao).toList();
  }
  final termo = busca.trim().toLowerCase();
  if (termo.isNotEmpty) {
    lista = lista.where((i) {
      return i.codigoIdentificacao.toLowerCase().contains(termo) ||
          i.ementa.toLowerCase().contains(termo) ||
          i.autorNome.toLowerCase().contains(termo) ||
          i.leiAlvo.toLowerCase().contains(termo) ||
          i.situacao.toLowerCase().contains(termo);
    }).toList();
  }
  return lista;
}

/// Texto do compartilhar do modal do RadarLegislativo real.
String textoCompartilharRadar(ProposicaoTramitandoRadar p) =>
    '⚖️ Radar 360: ${p.codigoIdentificacao}\n'
    'Altera: ${p.leiAlvo.isEmpty ? 'Legislação Federal' : p.leiAlvo}\n'
    'Autor: ${p.autorNome}\n'
    'Status: ${p.situacao}\n\n'
    'Ementa: ${p.ementa}';

// ----------------------------------------------------------------- resenha

class ResenhaRadar {
  const ResenhaRadar({
    required this.id,
    this.tipoAto = '',
    this.numeroAto = '',
    this.ementa = '',
    this.url = '',
    this.dataPublicacao = '',
    this.dataDou = '',
    this.textoCompleto,
    this.explicacao,
  });
  final String id;
  final String tipoAto;
  final String numeroAto;
  final String ementa;
  final String url;
  final String dataPublicacao;
  final String dataDou;
  final String? textoCompleto;
  final String? explicacao;

  String get dataChave =>
      (dataDou.isNotEmpty ? dataDou : dataPublicacao).length >= 10
      ? (dataDou.isNotEmpty ? dataDou : dataPublicacao).substring(0, 10)
      : '';

  ResenhaRadar copyWith({String? textoCompleto, String? explicacao}) =>
      ResenhaRadar(
        id: id,
        tipoAto: tipoAto,
        numeroAto: numeroAto,
        ementa: ementa,
        url: url,
        dataPublicacao: dataPublicacao,
        dataDou: dataDou,
        textoCompleto: textoCompleto ?? this.textoCompleto,
        explicacao: explicacao ?? this.explicacao,
      );

  factory ResenhaRadar.deSupabase(Map<String, dynamic> r) => ResenhaRadar(
    id: _s(r['id']),
    tipoAto: _s(r['tipo_ato']),
    numeroAto: _s(r['numero_ato']),
    ementa: _s(r['ementa']),
    url: _s(r['url']),
    dataPublicacao: _s(r['data_publicacao']),
    dataDou: _s(r['data_dou']),
    textoCompleto: r['texto_completo']?.toString(),
    explicacao: r['explicacao']?.toString(),
  );
}

const tiposFiltroResenhaRadar = <String>[
  'Todos',
  'Emenda Constitucional',
  'Lei',
  'Lei Complementar',
  'Decreto',
  'Medida Provisória',
];

String chaveDataRadar(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// getDayList do Radar360: dia mais recente a esquerda, passado a direita.
List<DateTime> diasResenhaRadar(DateTime centro, {int alcance = 3}) => [
  for (var i = 0; i < alcance * 2 + 1; i++)
    DateTime(centro.year, centro.month, centro.day - i),
];

DateTime? dataMaisRecenteResenhaRadar(List<ResenhaRadar> itens) {
  final datas =
      itens.map((i) => i.dataChave).where((d) => d.isNotEmpty).toList()..sort();
  if (datas.isEmpty) return null;
  final p = datas.last.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

List<ResenhaRadar> filtrarResenhaRadar(
  List<ResenhaRadar> itens,
  DateTime dia,
  String tipo,
) {
  final chave = chaveDataRadar(dia);
  var lista = itens.where((i) => i.dataChave == chave).toList();
  if (tipo != 'Todos') lista = lista.where((i) => i.tipoAto == tipo).toList();
  return lista;
}

/// Radar Juridico em Ferramentas, ordem de Wesley em 2026-12-23:
/// busca por numero, tipo e ementa sem acento, atravessando os
/// dias carregados, mais recentes primeiro.
String semAcentoRadar(String texto) {
  const comAcento = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const semAcento = 'aaaaaeeeeiiiiooooouuuucn';
  var saida = texto.toLowerCase();
  for (var i = 0; i < comAcento.length; i++) {
    saida = saida.replaceAll(comAcento[i], semAcento[i]);
  }
  return saida;
}

List<ResenhaRadar> buscarNaResenhaRadar(
  List<ResenhaRadar> itens,
  String busca,
  String tipo,
) {
  final termo = semAcentoRadar(busca.trim());
  var lista = [...itens]
    ..sort((a, b) => b.dataChave.compareTo(a.dataChave));
  if (tipo != 'Todos') lista = lista.where((i) => i.tipoAto == tipo).toList();
  if (termo.isEmpty) return lista;
  return lista.where((i) {
    final alvo = semAcentoRadar(
        '${i.tipoAto} ${i.numeroAto} ${i.ementa} ${dataBrRadar(i.dataChave)}');
    return termo.split(RegExp(r'\s+')).every(alvo.contains);
  }).toList();
}

/// Contagem real por dia para a faixa de dias e por tipo para os
/// filtros, sem numero inventado.
Map<String, int> contagemPorDiaResenhaRadar(List<ResenhaRadar> itens) {
  final contagem = <String, int>{};
  for (final item in itens) {
    if (item.dataChave.isEmpty) continue;
    contagem[item.dataChave] = (contagem[item.dataChave] ?? 0) + 1;
  }
  return contagem;
}

Map<String, int> contagemPorTipoResenhaRadar(List<ResenhaRadar> itens) {
  final contagem = <String, int>{'Todos': itens.length};
  for (final item in itens) {
    contagem[item.tipoAto] = (contagem[item.tipoAto] ?? 0) + 1;
  }
  return contagem;
}

/// Selo de novo so com data real de hoje ou de ontem.
String? seloNovoResenhaRadar(ResenhaRadar item, DateTime hoje) {
  final chave = item.dataChave;
  if (chave == chaveDataRadar(hoje)) return 'NOVO HOJE';
  final ontem = DateTime(hoje.year, hoje.month, hoje.day - 1);
  if (chave == chaveDataRadar(ontem)) return 'NOVO ONTEM';
  return null;
}

const _diasSemanaRadar = [
  'Domingo',
  'Segunda-Feira',
  'Terça-Feira',
  'Quarta-Feira',
  'Quinta-Feira',
  'Sexta-Feira',
  'Sábado',
];
const _mesesLongosRadar = [
  'Janeiro',
  'Fevereiro',
  'Março',
  'Abril',
  'Maio',
  'Junho',
  'Julho',
  'Agosto',
  'Setembro',
  'Outubro',
  'Novembro',
  'Dezembro',
];

/// formatFullDate do Radar360 real.
String dataLongaRadar(DateTime d) =>
    '${_diasSemanaRadar[d.weekday % 7]}, ${d.day} de ${_mesesLongosRadar[d.month - 1]} de ${d.year}';

// ---------------------------------------------------------------- servicos

// Cache de sessao com prazo de 15 minutos por consulta do Radar:
// reabrir painel nao repete a mesma consulta, e dado velho
// revalida depois do prazo.
final _cacheRadar = <String, (DateTime, Future<dynamic>)>{};

Future<T> _comCacheRadar<T>(String chave, Future<T> Function() buscar) {
  final guardado = _cacheRadar.remove(chave);
  if (guardado != null &&
      DateTime.now().difference(guardado.$1) <
          const Duration(minutes: 15)) {
    _cacheRadar[chave] = guardado;
    return guardado.$2 as Future<T>;
  }
  final futuro = buscar();
  _cacheRadar[chave] = (DateTime.now(), futuro);
  futuro.then<void>((_) {}, onError: (Object _, StackTrace __) {
    _cacheRadar.remove(chave);
  });
  return futuro;
}

Future<List<DeputadoRadar>> buscarDeputadosRadar({
  String busca = '',
  String uf = '',
}) =>
    _comCacheRadar(
        'deputados|$busca|$uf', () => _buscarDeputadosRadar(busca, uf));

Future<List<DeputadoRadar>> _buscarDeputadosRadar(
    String busca, String uf) async {
  if (_temSupabase) {
    try {
      dynamic q = Supabase.instance.client
          .from('radar_deputados')
          .select('id,nome,sigla_partido,sigla_uf,foto_url,email')
          .order('nome', ascending: true);
      if (busca.isNotEmpty) q = q.ilike('nome', '%$busca%');
      if (uf.isNotEmpty) q = q.eq('sigla_uf', uf);
      // Teto nomeado: 513 deputados mais folga, sem corte calado.
      final data = await q.limit(600).timeout(const Duration(seconds: 12));
      final rows = (data as List).cast<Map<String, dynamic>>();
      if (rows.isNotEmpty) return rows.map(DeputadoRadar.deSupabase).toList();
    } catch (_) {
      // cai para a API oficial, igual ao real
    }
  }
  // API da Camara pagina de 100 em 100: busca todas as paginas
  // ate vir pagina menor, teto de 10 paginas, sem cortar em 100.
  final deputados = <DeputadoRadar>[];
  for (var pagina = 1; pagina <= 10; pagina++) {
    var url =
        '$_camaraApi/deputados?ordem=ASC&ordenarPor=nome&itens=100&pagina=$pagina';
    if (busca.isNotEmpty) url += '&nome=${Uri.encodeQueryComponent(busca)}';
    if (uf.isNotEmpty) url += '&siglaUf=$uf';
    final json = _map(await _getJson(url));
    final lote = _lista(json['dados']);
    deputados.addAll(lote.map((e) => DeputadoRadar.deApi(_map(e))));
    if (lote.length < 100) break;
  }
  return deputados;
}

Future<DeputadoDetalheRadar?> buscarDeputadoDetalheRadar(String id) async {
  final json = _map(await _getJson('$_camaraApi/deputados/$id'));
  final dados = _map(json['dados']);
  return dados.isEmpty ? null : DeputadoDetalheRadar.deApi(dados);
}

/// Painel: itens=30, ordem DESC por ano. Detalhe: ano, itens=100, por mes.
Future<List<DespesaRadar>> buscarDespesasDeputadoRadar(
  String id, {
  int? ano,
}) async {
  final url = ano == null
      ? '$_camaraApi/deputados/$id/despesas?ordem=DESC&ordenarPor=ano&itens=30'
      : '$_camaraApi/deputados/$id/despesas?ano=$ano&itens=100&ordem=DESC&ordenarPor=mes';
  final json = _map(await _getJson(url));
  return _lista(json['dados']).map((e) => DespesaRadar.deApi(_map(e))).toList();
}

Future<List<VotacaoRadar>> buscarVotacoesRadar() =>
    _comCacheRadar('votacoes', _buscarVotacoesRadar);

Future<List<VotacaoRadar>> _buscarVotacoesRadar() async {
  if (_temSupabase) {
    try {
      final data = await Supabase.instance.client
          .from('radar_votacoes')
          // Colunas da lista, sem dados_json integral por linha.
          .select('id_externo,descricao,resultado,data')
          .order('data', ascending: false)
          .limit(50)
          .timeout(const Duration(seconds: 12));
      final rows = (data as List).cast<Map<String, dynamic>>();
      if (rows.isNotEmpty) return rows.map(VotacaoRadar.deSupabase).toList();
    } catch (_) {
      // cai para a API oficial, igual ao real
    }
  }
  final json = _map(
    await _getJson(
      '$_camaraApi/votacoes?ordem=DESC&ordenarPor=dataHoraRegistro&itens=50',
    ),
  );
  return _lista(json['dados']).map((e) => VotacaoRadar.deApi(_map(e))).toList();
}

Future<List<VotoRadar>> buscarVotosRadar(String id) async {
  final json = _map(await _getJson('$_camaraApi/votacoes/$id/votos'));
  return _lista(json['dados']).map((e) => VotoRadar.deApi(_map(e))).toList();
}

Future<List<ProposicaoRadar>> buscarProposicoesRadar({int pagina = 1}) =>
    _comCacheRadar(
        'proposicoes|$pagina', () => _buscarProposicoesRadar(pagina));

Future<List<ProposicaoRadar>> _buscarProposicoesRadar(int pagina) async {
  if (_temSupabase) {
    try {
      final data = await Supabase.instance.client
          .from('radar_proposicoes')
          .select('id_externo,sigla_tipo,numero,ano,ementa,atualizado_em')
          .order('atualizado_em', ascending: false)
          .range((pagina - 1) * 20, pagina * 20 - 1)
          .timeout(const Duration(seconds: 12));
      final rows = (data as List).cast<Map<String, dynamic>>();
      if (rows.isNotEmpty) return rows.map(ProposicaoRadar.deSupabase).toList();
    } catch (_) {
      // cai para a API oficial, igual ao real
    }
  }
  final json = _map(
    await _getJson(
      '$_camaraApi/proposicoes?ordem=DESC&ordenarPor=id&itens=20&pagina=$pagina',
    ),
  );
  return _lista(json['dados'])
      .map((e) => ProposicaoRadar.deApi(_map(e)))
      .toList();
}

Future<List<RankingRadar>> buscarRankingRadar(
  CriterioRankingRadar criterio,
) =>
    _comCacheRadar(
        'ranking|${criterio.coluna}|${criterio.ascendente}',
        () => _buscarRankingRadar(criterio));

Future<List<RankingRadar>> _buscarRankingRadar(
  CriterioRankingRadar criterio,
) async {
  if (!_temSupabase) return const [];
  try {
    final data = await Supabase.instance.client
        .from('radar_ranking')
        .select(
          'deputado_id,nome,sigla_partido,sigla_uf,foto_url,total_despesas,total_proposicoes,presenca_percentual',
        )
        .order(
          criterio.coluna,
          ascending: criterio.ascendente,
          nullsFirst: false,
        )
        .limit(50)
        .timeout(const Duration(seconds: 12));
    return (data as List)
        .cast<Map<String, dynamic>>()
        .map(RankingRadar.deSupabase)
        .toList();
  } catch (_) {
    return const [];
  }
}

Future<PLDetalheRadar?> buscarPLDetalheRadar(String id) async {
  final json = _map(await _getJson('$_camaraApi/proposicoes/$id'));
  final dados = _map(json['dados']);
  return dados.isEmpty ? null : PLDetalheRadar.deApi(dados);
}

Future<List<PassoTramitacaoRadar>> buscarTramitacoesPLRadar(String id) async {
  final json = _map(await _getJson('$_camaraApi/proposicoes/$id/tramitacoes'));
  return _lista(json['dados']).map((e) {
    final t = _map(e);
    return PassoTramitacaoRadar(
      dataHora: _s(t['dataHora']),
      siglaOrgao: _s(t['siglaOrgao']),
      descricao: _s(t['descricaoTramitacao']),
      despacho: _s(t['despacho']),
    );
  }).toList();
}

List<ProposicaoTramitandoRadar>? _cacheTramitando;
DateTime? _cacheTramitandoEm;

Future<List<ProposicaoTramitandoRadar>> _tramitandoCamara(int limite) async {
  final resposta = await _getJson(
    '$_camaraApi/proposicoes?siglaTipo=PL,PLP,PEC&ordem=DESC&ordenarPor=id&itens=$limite&pagina=1',
  );
  if (resposta == null) throw StateError('Câmara indisponível.');
  final json = _map(resposta);
  final dados = _lista(json['dados']);
  final futuros = dados.map((bruto) async {
    final p = _map(bruto);
    final (altera, leiAlvo) = extrairLeiAlteradaRadar(_s(p['ementa']));
    var autorNome = 'Deputado(a) Federal';
    var autorFoto = '';
    var situacao = 'Em tramitação';
    var orgao = 'Câmara dos Deputados';
    var urlInteiroTeor = '';
    final uri = _s(p['uri']);
    if (uri.isNotEmpty) {
      try {
        final respostas = await Future.wait([
          _getJson(uri, timeout: const Duration(milliseconds: 3500)),
          _getJson('$uri/autores', timeout: const Duration(milliseconds: 3500)),
        ]).timeout(const Duration(milliseconds: 3500));
        final det = _map(_map(respostas[0])['dados']);
        final status = _map(det['statusProposicao']);
        if (status.isNotEmpty) {
          situacao = _s(status['descricaoSituacao']).isNotEmpty
              ? _s(status['descricaoSituacao'])
              : (_s(status['descricaoTramitacao']).isNotEmpty
                    ? _s(status['descricaoTramitacao'])
                    : situacao);
          orgao = _s(status['siglaOrgao']).isNotEmpty
              ? _s(status['siglaOrgao'])
              : orgao;
        }
        urlInteiroTeor = _s(det['urlInteiroTeor']);
        final autores = _lista(_map(respostas[1])['dados']);
        if (autores.isNotEmpty) {
          final autor = _map(autores.first);
          if (_s(autor['nome']).isNotEmpty) {
            autorNome = 'Dep. ${_s(autor['nome'])}';
          }
          final depId = _s(autor['uri']).split('/').last;
          if (int.tryParse(depId) != null) {
            autorFoto =
                'https://www.camara.leg.br/internet/deputado/bandep/$depId.jpg';
          }
        }
      } catch (_) {
        // mantem o projeto na lista, igual ao real
      }
    }
    return ProposicaoTramitandoRadar(
      id: 'camara-${p['id']}',
      idOriginal: _s(p['id']),
      casa: CasaRadar.camara,
      siglaTipo: _s(p['siglaTipo']).isEmpty ? 'PL' : _s(p['siglaTipo']),
      numero: _s(p['numero']),
      ano: _s(p['ano']),
      codigoIdentificacao:
          '${_s(p['siglaTipo'])} ${_s(p['numero'])}/${_s(p['ano'])}',
      ementa: _s(p['ementa']).isEmpty
          ? 'Sem ementa disponível.'
          : _s(p['ementa']),
      dataApresentacao: _s(p['dataApresentacao']),
      dataUltimaTramitacao: _s(p['dataApresentacao']),
      autorNome: autorNome,
      autorFotoUrl: autorFoto,
      autorCargo: 'Deputado(a) Federal',
      situacao: situacao,
      orgao: orgao,
      urlInteiroTeor: urlInteiroTeor,
      urlTramitacao:
          'https://www.camara.leg.br/proposicoesWeb/fichadetramitacao?idProposicao=${p['id']}',
      alteraLegislacao: altera,
      leiAlvo: leiAlvo,
    );
  });
  return Future.wait(futuros);
}

Future<List<ProposicaoTramitandoRadar>> _tramitandoSenado(int ano) async {
  final respostas = await Future.wait([
    for (final sigla in const ['PL', 'PLP', 'PEC'])
      _getJson(
        '$_senadoApi/materia/pesquisa/lista.json?sigla=$sigla&ano=$ano&tramitando=S',
      ),
  ]);
  if (respostas.any((r) => r == null)) {
    throw StateError('Senado indisponível.');
  }
  final materias = <Map<String, dynamic>>[];
  for (final resposta in respostas) {
    final lista = _map(
      _map(_map(resposta)['PesquisaBasicaMateria'])['Materias'],
    );
    materias.addAll(_lista(lista['Materia']).map(_map));
  }
  final ordenadas = materias.reversed.take(30);
  return ordenadas.map((m) {
    final (altera, leiAlvo) = extrairLeiAlteradaRadar(_s(m['Ementa']));
    final autorOriginal = _s(m['Autor']).isEmpty
        ? 'Senador(a)'
        : _s(m['Autor']);
    final partidoUf = RegExp(r'\(([^/]+)/([^)]+)\)').firstMatch(autorOriginal);
    final numero = int.tryParse(_s(m['Numero']))?.toString() ?? _s(m['Numero']);
    return ProposicaoTramitandoRadar(
      id: 'senado-${m['Codigo']}',
      idOriginal: _s(m['Codigo']),
      casa: CasaRadar.senado,
      siglaTipo: _s(m['Sigla']).isEmpty ? 'PL' : _s(m['Sigla']),
      numero: numero,
      ano: _s(m['Ano']).isEmpty ? '$ano' : _s(m['Ano']),
      codigoIdentificacao: _s(m['DescricaoIdentificacao']).isNotEmpty
          ? _s(m['DescricaoIdentificacao'])
          : '${_s(m['Sigla'])} ${_s(m['Numero'])}/${_s(m['Ano'])}',
      ementa: _s(m['Ementa']).isEmpty
          ? 'Sem ementa disponível.'
          : _s(m['Ementa']),
      dataApresentacao: _s(m['Data']),
      dataUltimaTramitacao: _s(m['Data']),
      autorNome: autorOriginal,
      autorPartido: partidoUf?.group(1)?.trim() ?? '',
      autorUf: partidoUf?.group(2)?.trim() ?? '',
      autorCargo: 'Senador(a) Federal',
      situacao: 'Em tramitação no Senado',
      orgao: 'Senado Federal',
      urlInteiroTeor:
          'https://legis.senado.leg.br/dadosabertos/materia/textos/${m['Codigo']}',
      urlTramitacao:
          'https://www25.senado.leg.br/web/atividade/materias/-/materia/${m['Codigo']}',
      alteraLegislacao: altera,
      leiAlvo: leiAlvo,
    );
  }).toList();
}

/// getProposicoesEmTramitacao do real, cache de memoria de 10 minutos.
/// O real fixa 2026 e 2025; aqui o ano corrente e o anterior, mesmo
/// comportamento em 2026 e sem envelhecer na virada do ano.
Future<List<ProposicaoTramitandoRadar>> buscarTramitandoRadar({
  bool forcar = false,
}) async {
  if (!forcar &&
      _cacheTramitando != null &&
      _cacheTramitandoEm != null &&
      DateTime.now().difference(_cacheTramitandoEm!) <
          const Duration(minutes: 10)) {
    return _cacheTramitando!;
  }
  final ano = DateTime.now().year;
  Future<List<ProposicaoTramitandoRadar>> seguro(
      Future<List<ProposicaoTramitandoRadar>> futuro) async {
    try {
      return await futuro;
    } catch (_) {
      return const [];
    }
  }

  final resultados = await Future.wait([
    seguro(_tramitandoCamara(25)),
    seguro(_tramitandoSenado(ano)),
  ]);
  var senado = resultados[1];
  if (senado.length < 5) {
    final anterior = await seguro(_tramitandoSenado(ano - 1));
    senado = [...senado, ...anterior.take(15)];
  }
  final combinadas = [...resultados[0], ...senado]
    ..sort((a, b) {
      final dataA = a.dataUltimaTramitacao.isNotEmpty
          ? a.dataUltimaTramitacao
          : a.dataApresentacao;
      final dataB = b.dataUltimaTramitacao.isNotEmpty
          ? b.dataUltimaTramitacao
          : b.dataApresentacao;
      return dataB.compareTo(dataA);
    });
  if (combinadas.isEmpty) {
    throw StateError('Fontes do Congresso indisponíveis.');
  }
  _cacheTramitando = combinadas;
  _cacheTramitandoEm = DateTime.now();
  return combinadas;
}

/// fetchHistoricoTramitacao do real, passo mais recente primeiro.
Future<List<PassoTramitacaoRadar>> buscarHistoricoTramitacaoRadar(
  ProposicaoTramitandoRadar p,
) async {
  if (p.casa == CasaRadar.camara) {
    final passos = await buscarTramitacoesPLRadar(p.idOriginal);
    return passos.reversed.toList();
  }
  final json = _map(
    await _getJson('$_senadoApi/materia/movimentacoes/${p.idOriginal}.json'),
  );
  final materia = _map(_map(json['MovimentacaoMateria'])['Materia']);
  final movimentacoes = _map(materia['Movimentacoes']);
  return _lista(movimentacoes['Movimentacao'])
      .map((e) {
        final m = _map(e);
        return PassoTramitacaoRadar(
          dataHora: _s(m['DataMovimentacao']).isNotEmpty
              ? _s(m['DataMovimentacao'])
              : _s(m['DataHora']),
          siglaOrgao: _s(m['Local']).isNotEmpty
              ? _s(m['Local'])
              : _s(m['SiglaLocal']),
          descricao: _s(m['DescricaoMovimentacao']).isNotEmpty
              ? _s(m['DescricaoMovimentacao'])
              : (_s(m['TextoMovimentacao']).isNotEmpty
                    ? _s(m['TextoMovimentacao'])
                    : 'Movimentação legislativa'),
          despacho: _s(m['Despacho']),
        );
      })
      .toList()
      .reversed
      .toList();
}

List<ResenhaRadar>? _cacheResenha;
DateTime? _cacheResenhaEm;

const _chaveCacheResenha = 'radar_juridico_resenha_v1';

/// Cache guardado no aparelho: a tela abre com a ultima lista
/// conferida no primeiro quadro e atualiza atras, sem tela de
/// carregamento segurando, ordem de Wesley em 2026-12-23.
Future<List<ResenhaRadar>> cacheResenhaRadar() async {
  if (_cacheResenha != null && _cacheResenha!.isNotEmpty) {
    return _cacheResenha!;
  }
  try {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveCacheResenha);
    if (bruto == null || bruto.isEmpty) return const [];
    final lista = (jsonDecode(bruto) as List)
        .whereType<Map>()
        .map((e) => ResenhaRadar.deSupabase(e.cast<String, dynamic>()))
        .toList();
    if (lista.isNotEmpty) _cacheResenha = lista;
    return lista;
  } catch (_) {
    return const [];
  }
}

Future<void> _salvarCacheResenha(List<ResenhaRadar> itens) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _chaveCacheResenha,
      jsonEncode([
        for (final i in itens)
          {
            'id': i.id,
            'tipo_ato': i.tipoAto,
            'numero_ato': i.numeroAto,
            'ementa': i.ementa,
            'url': i.url,
            'data_publicacao': i.dataPublicacao,
            'data_dou': i.dataDou,
          },
      ]),
    );
  } catch (_) {
    // cache e conforto, nunca trava a tela
  }
}

/// Reload do Radar360: últimos 31 dias da resenha, sem carregar o
/// texto completo de todos os atos. O detalhe busca texto e explicação
/// da linha aberta. Erro de tabela, permissão ou rede sobe para a tela,
/// porque transformar falha em lista vazia fez Novidades mostrar
/// 0 atos como se não existisse lei na semana.
Future<List<ResenhaRadar>> buscarResenhaRadar({bool forcar = false}) async {
  // Previa do aparelho continua instantanea na tela, mas a
  // revalidacao acontece depois de 15 minutos, nao nunca.
  if (!forcar &&
      _cacheResenha != null &&
      _cacheResenha!.isNotEmpty &&
      _cacheResenhaEm != null &&
      DateTime.now().difference(_cacheResenhaEm!) <
          const Duration(minutes: 15)) {
    return _cacheResenha!;
  }
  if (!_temSupabase) {
    throw StateError('Servidor de Novidades indisponível.');
  }
  final hoje = DateTime.now();
  final inicio = DateTime(hoje.year, hoje.month, hoje.day)
      .subtract(const Duration(days: 31));
  final inicioIso =
      '${inicio.year.toString().padLeft(4, '0')}-'
      '${inicio.month.toString().padLeft(2, '0')}-'
      '${inicio.day.toString().padLeft(2, '0')}';
  try {
    // Janela de 31 dias completa por range: contagem e
    // lista nao cortam em 1000 atos.
    final data = await paginarPostgrest(
      (inicio, fim) => Supabase.instance.client
          .from('resenha_diaria')
          .select('id,tipo_ato,numero_ato,ementa,url,data_publicacao,data_dou')
          .gte('data_dou', inicioIso)
          .order('data_dou', ascending: false)
          .order('id', ascending: false)
          .range(inicio, fim)
          .timeout(const Duration(seconds: 12)),
    );
    final itens = (data as List)
        .cast<Map<String, dynamic>>()
        .map(ResenhaRadar.deSupabase)
        .toList();
    _cacheResenha = itens;
    _cacheResenhaEm = DateTime.now();
    unawaited(_salvarCacheResenha(itens));
    return itens;
  } catch (_) {
    final guardado = await cacheResenhaRadar();
    if (guardado.isNotEmpty) return guardado;
    rethrow;
  }
}

/// doRefresh do Radar360: scrape-resenha-diaria manual, sem notificar.
Future<int> atualizarResenhaRadar() async {
  if (!_temSupabase) throw StateError('Sem internet');
  final res = await Supabase.instance.client.functions
      .invoke(
        'scrape-resenha-diaria',
        body: const {'origem': 'manual', 'notify': false},
      )
      .timeout(const Duration(seconds: 60));
  final dados = _map(res.data);
  return _i(dados['novos']);
}

// popular-texto-resenha descartada por Mason em 2026-12-19: o
// cliente nao chama mais, texto faltante mostra ementa e link
// oficial, e a coleta fica so no scrape-resenha-diaria nosso.

Future<ResenhaRadar?> buscarTextoResenhaRadar(ResenhaRadar item) async {
  if (!_temSupabase) return null;
  try {
    final data = await Supabase.instance.client
        .from('resenha_diaria')
        .select('texto_completo,explicacao')
        .eq('id', item.id)
        .maybeSingle()
        .timeout(const Duration(seconds: 12));
    if (data == null) return null;
    return item.copyWith(
      textoCompleto: limparHtmlRadar(data['texto_completo']?.toString()),
      explicacao: data['explicacao']?.toString(),
    );
  } catch (_) {
    return null;
  }
}

/// Explicacao didatica do LeiOrdinariaDetail real: funcao
/// assistente-juridica, recurso radar, destino, modelo, Premium e
/// cota no servidor. Explicacao pronta nunca se gera de novo, nem
/// quando a leitura do cache falha.
Future<String> gerarExplicacaoResenhaRadar(ResenhaRadar item) async {
  if (!_temSupabase) {
    throw StateError('Não foi possível gerar a explicação agora.');
  }
  final pronta = (item.explicacao ?? '').trim();
  if (pronta.isNotEmpty) return pronta;
  var textoBase = (item.textoCompleto ?? '').trim();
  var ementaBase = item.ementa.trim();
  final row = await buscarTextoResenhaRadar(item);
  final explicacaoPronta = (row?.explicacao ?? '').trim();
  if (explicacaoPronta.isNotEmpty) return explicacaoPronta;
  if (textoBase.isEmpty) {
    textoBase = (row?.textoCompleto ?? '').trim();
    if (ementaBase.isEmpty) ementaBase = row?.ementa.trim() ?? '';
  }
  final conteudo = textoBase.isNotEmpty
      ? textoBase
      : (ementaBase.isNotEmpty ? ementaBase : item.numeroAto);
  final prompt =
      'Você é um jurista e professor de Direito especialista em legislação brasileira.\n'
      'Analise a seguinte publicação oficial da República Federativa do Brasil:\n\n'
      '**Norma**: ${item.numeroAto}\n'
      '${ementaBase.isNotEmpty ? '**Ementa**: $ementaBase\n' : ''}'
      '**Texto Oficial**:\n'
      '${conteudo.length > 20000 ? conteudo.substring(0, 20000) : conteudo}\n\n'
      'Por favor, elabore uma explicação didática, clara e completa, estruturada com os seguintes tópicos em markdown:\n'
      '1. **O que é e Contexto**: Visão geral acessível explicando o objetivo da norma.\n'
      '2. **Principais Mudanças e Dispositivos**: Pontos mais importantes do texto oficial em tópicos objetivos.\n'
      '3. **A quem se aplica**: Quem é diretamente afetado (cidadãos, empresas, servidores, Judiciário, etc.).\n'
      '4. **Impacto Prático**: O que muda na prática jurídica e na sociedade a partir de agora.\n\n'
      'Escreva em linguagem fluida, precisa e acessível, com formatação rica em markdown (títulos, negritos e listas).';
  final cliente = Supabase.instance.client;
  final sessao = cliente.auth.currentSession;
  if (sessao == null) {
    throw StateError('Entre na sua conta para gerar a explicação.');
  }
  final mensagens = [
    {
      'role': 'system',
      'content': 'Você é um assistente jurídico sênior especializado em Direito Constitucional e Legislação Federal Brasileira. Escreva em português do Brasil com acentuação completa e correta em todas as palavras, nunca sem acentos.',
    },
    {'role': 'user', 'content': prompt},
  ];
  Object? dados;
  try {
    final res = await cliente.functions
        .invoke(
          'assistente-juridica',
          headers: {'Authorization': 'Bearer ${sessao.accessToken}'},
          body: corpoIaServidorVacatio(recurso: 'radar', mensagens: mensagens),
        )
        .timeout(const Duration(seconds: 90));
    dados = res.data;
  } on FunctionException catch (e) {
    if (e.status == 403) {
      throw StateError('A explicação do Radar é um recurso Premium.');
    }
    if (e.status == 429) {
      throw StateError(
          'Você atingiu o limite de geração de hoje. Tente de novo amanhã.');
    }
    rethrow;
  }
  if (dados is String) {
    try {
      dados = jsonDecode(dados);
    } catch (_) {
      // texto puro ja e a resposta
    }
  }
  var texto = '';
  if (dados is Map) {
    final escolhas = dados['choices'];
    if (escolhas is List && escolhas.isNotEmpty && escolhas.first is Map) {
      final mensagem = _map(_map(escolhas.first)['message']);
      texto = _s(mensagem['content']);
    }
    if (texto.isEmpty) {
      texto = _s(dados['reply'] ?? dados['answer'] ?? dados['text']);
    }
  } else {
    texto = _s(dados);
  }
  if (texto.isEmpty) {
    throw StateError('Não foi possível gerar a explicação agora.');
  }
  try {
    // Grava so se ainda estiver vazia: geracao simultanea de outra
    // pessoa nao e sobrescrita e a linha fica unica por ato.
    await cliente
        .from('resenha_diaria')
        .update({'explicacao': texto})
        .eq('id', item.id)
        .or('explicacao.is.null,explicacao.eq.');
  } catch (_) {
    // explicacao gerada vale mesmo se a gravacao falhar, igual ao real
  }
  return texto;
}
