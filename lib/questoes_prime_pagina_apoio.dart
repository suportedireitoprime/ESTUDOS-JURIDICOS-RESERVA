// Parte de questoes_prime_pagina.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar questoes_prime_pagina.dart.

part of 'questoes_prime_pagina.dart';

String _s(Object? v) => v?.toString().trim() ?? '';
int _i(Object? v) => v is num ? v.toInt() : int.tryParse(_s(v)) ?? 0;
bool _b(Object? v) => v == true || _s(v).toLowerCase() == 'true';
List<Map<String, dynamic>> _linhas(Object? v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : const [];
List<String> _lista(Object? v) => v is List
    ? v.map(_s).where((e) => e.isNotEmpty).toList()
    : _s(v)
          .split(RegExp(r'[,|]'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
String _fmt(int n) => n.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (m) => '${m[1]}.',
);
String _chaveArea(String nome) {
  var s = nome.toLowerCase().trim();
  const acentos = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'é': 'e',
    'ê': 'e',
    'í': 'i',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ú': 'u',
    'ç': 'c',
  };
  acentos.forEach((k, v) => s = s.replaceAll(k, v));
  s = s.replaceFirst(RegExp(r'^direitos?\s+(do\s+|da\s+|de\s+)?'), '');
  return s.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

// Ultima contagem disponivel conferida no APP.PRIME/Supabase Estudos:
// 18.757 questoes. A importacao bruta registrou 18.815 linhas; a
// diferenca de 58 nao foi provada como inativa ou duplicada, entao o
// preview sem chave mostra 18.757 e, com banco, a soma real das areas
// substitui a reserva e fica salva em cache. Nao somar questoes_cargos:
// cargos podem se sobrepor e inflar o total.
const _totalBancoReserva = 18757;

// Reserva sincrona da abertura instantanea: a pagina nasce desenhada com
// hero, Filtro Rapido, atalhos e as areas, sem spinner segurando a tela
// enquanto o banco responde. Contagem por area so entra com dado real do
// banco ou do cache da abertura anterior, nunca inventada.
const _areasReservaQuestoes = <Map<String, dynamic>>[
  {'area': 'Direito Administrativo', 'total': 0},
  {'area': 'Direito Ambiental', 'total': 0},
  {'area': 'Direito Civil', 'total': 0},
  {'area': 'Direito Constitucional', 'total': 0},
  {'area': 'Direito do Consumidor', 'total': 0},
  {'area': 'Direito do Trabalho', 'total': 0},
  {'area': 'Direito Eleitoral', 'total': 0},
  {'area': 'Direito Empresarial', 'total': 0},
  {'area': 'Direito Financeiro', 'total': 0},
  {'area': 'Direito Internacional', 'total': 0},
  {'area': 'Direito Militar', 'total': 0},
  {'area': 'Direito Penal', 'total': 0},
  {'area': 'Direito Previdenciário', 'total': 0},
  {'area': 'Direito Processual Civil', 'total': 0},
  {'area': 'Direito Processual Penal', 'total': 0},
  {'area': 'Direito Tributário', 'total': 0},
  {'area': 'Direitos Humanos', 'total': 0},
  {'area': 'Ética Profissional', 'total': 0},
];

// Menu de alternancia das areas, ordem de Wesley em 2026-12-23: o banco
// tem 141 disciplinas e a lista corrida virava 141 linhas. A pessoa
// escolhe o jeito dela: Principais areas abre primeiro, Especial e
// Leis especiais guardam o restante juridico, Basicas guarda portugues,
// logica e informatica, e Todas mostra as 141. Classificacao local e
// instantanea sobre o nome real da disciplina, sem ida nova ao banco e
// sem esconder area: nome novo que nao casar com nenhum grupo cai em
// Especial e continua achavel na busca e em Todas.
const gruposAreasQuestoesEstudos = <String>[
  'Principais áreas',
  'Especial',
  'Leis especiais',
  'Básicas',
  'Todas',
];

String _normalizarNomeArea(String nome) {
  var s = nome.toLowerCase().trim();
  const acentos = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'é': 'e',
    'ê': 'e',
    'í': 'i',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ú': 'u',
    'ç': 'c',
  };
  acentos.forEach((k, v) => s = s.replaceAll(k, v));
  return s;
}

String grupoAreaQuestaoEstudos(String nome) {
  final n = _normalizarNomeArea(nome);
  bool tem(List<String> partes) => partes.any(n.contains);
  // Basicas primeiro: portugues, logica, matematica e informatica nao
  // sao area do Direito e nao podem cair nas principais pelo nome.
  if (tem([
    'lingua portuguesa',
    'redacao oficial',
    'linguas estrangeiras',
    'ingles',
    'linguistica',
    'raciocinio logico',
    'matematica',
    'estatistica',
    'informatica',
    'microinformatica',
    'banco de dados',
    'redes de computadores',
    'programacao',
    'sistemas operacionais',
    'sistemas de informacao',
    'seguranca da informacao',
    'arquitetura de computadores',
    'algoritmos',
    'engenharia de software',
    'historia',
    'geografia',
    'sociologia',
    'atuaria',
    'libras',
  ])) {
    return 'Básicas';
  }
  // Leis especiais: estatutos, legislacao solta e ramos de lei propria.
  if (n == 'eca' ||
      n.startsWith('eca ') ||
      tem([
            'crianca e do adolescente',
            'pessoa idosa',
            'pessoa com deficiencia',
            'legislacao',
            'notarial',
            'agrario',
            'digital',
            'municipal',
            'imobiliario',
            'saude',
            'sanitario',
            'maritimo',
            'aeronautico',
            'difusos',
            'lgbtqia',
            'desastres',
            'urbanistico',
            'economico',
            'comercial',
            'aduaneiro',
            'comercio internacional',
            'penal militar',
            'processual penal militar',
            'justica militar',
          ]) &&
          !tem(['financeiro e economico'])) {
    return 'Leis especiais';
  }
  // Engenharia cai em Especial antes das principais, senao Engenharia
  // Civil e Engenharia Ambiental entram pelo nome da area do Direito.
  if (tem(['engenharia'])) return 'Especial';
  // Principais areas do Direito, as de prova todo dia.
  if (tem([
    'constitucional',
    'administrativo',
    'civil',
    'penal',
    'trabalho',
    'tributario',
    'empresarial',
    'previdenciario',
    'consumidor',
    'ambiental',
    'eleitoral',
    'financeiro',
    'internaciona',
    'direitos humanos',
    'etica profissional',
    'teoria e filosofia',
    'filosofia do direito',
    'militar',
  ])) {
    return 'Principais áreas';
  }
  // Especial: pratica, pericia, gestao, contabilidade e o restante.
  return 'Especial';
}

IconData _iconeArea(String area) {
  final a = area.toLowerCase();
  if (a.contains('penal') && !a.contains('processual')) return Icons.gavel;
  if (a.contains('constitucional')) return Icons.account_balance;
  if (a.contains('civil') && !a.contains('processual')) {
    return Icons.home_work_outlined;
  }
  if (a.contains('processual')) return Icons.description_outlined;
  if (a.contains('trabalho')) return Icons.work_outline;
  if (a.contains('tribut') || a.contains('financeiro')) {
    return Icons.payments_outlined;
  }
  if (a.contains('administrativo')) return Icons.apartment_outlined;
  if (a.contains('empresarial')) return Icons.business_center_outlined;
  if (a.contains('previdenci')) return Icons.umbrella_outlined;
  if (a.contains('eleitoral')) return Icons.how_to_vote_outlined;
  if (a.contains('ambiental')) return Icons.eco_outlined;
  if (a.contains('consumidor')) return Icons.shopping_cart_outlined;
  if (a.contains('humanos')) return Icons.favorite_outline;
  if (a.contains('internacional')) return Icons.public;
  if (a.contains('militar')) return Icons.shield_outlined;
  if (a.contains('criança') || a.contains('crianca')) {
    return Icons.child_care_outlined;
  }
  return Icons.account_balance_outlined;
}

Map<String, dynamic> _questaoJson(QuestaoPrime q) => {
  'id': q.id,
  'enunciado': q.enunciado,
  'alternativas': q.alternativas,
  'gabarito': q.gabarito,
  'disciplina': q.disciplina,
  'assunto': q.assunto,
  'tema': q.tema,
  'nivel': q.nivel,
  'ano': q.ano,
  'banca': q.banca,
  'orgao': q.orgao,
  'prova': q.prova,
  'texto_associado': q.textoAssociado,
  'imagem_url': q.imagemUrl,
  'explicacao': q.explicacao,
  'segmento': q.segmento,
  'cargo': q.cargo,
};

FiltroQuestoesPrime _filtroDeJson(Object? v) {
  if (v is Map) {
    final m = Map<String, dynamic>.from(v);
    // Formato do APP.PRIME: status errei vira modo revisar.
    if (_lista(m['status']).contains('errei')) m['modo'] = 'revisar';
    return FiltroQuestoesPrime.fromJson(m);
  }
  return const FiltroQuestoesPrime();
}

