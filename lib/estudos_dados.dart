import 'conta_comum.dart';
// Dados leves dos Estudos usados no Inicio, separados de
// estudos.dart na leva deferred de 2026-12-23: sessao,
// estatistica e gateway nao arrastam as telas para a abertura.
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'paginacao_postgrest.dart';

/// Lei compacta do Estudar real, LEIS_COMPACTAS gerada do catalogo de
/// 138 leis. Nao editar a mao, regerar de lib/catalogo_leis.dart.
class LeiEstudoVacatio {
  const LeiEstudoVacatio({
    required this.id,
    required this.nome,
    required this.sigla,
    required this.tabela,
  });
  final String id;
  final String nome;
  final String sigla;
  final String tabela;
}

/// Sessao de estudo, study_sessions do useStudyStats real.
class SessaoEstudoVacatio {
  const SessaoEstudoVacatio({
    required this.tabelaNome,
    required this.artigoNumero,
    required this.mode,
    required this.total,
    required this.correct,
    required this.createdAt,
  });
  final String tabelaNome;
  final String artigoNumero;
  final String mode;
  final int total;
  final int correct;
  final DateTime createdAt;

  factory SessaoEstudoVacatio.fromJson(Map<String, dynamic> json) =>
      SessaoEstudoVacatio(
        tabelaNome: json['tabela_nome']?.toString() ?? '',
        artigoNumero: json['artigo_numero']?.toString() ?? '',
        mode: json['mode']?.toString() ?? '',
        total: (json['total'] as num?)?.toInt() ?? 0,
        correct: (json['correct'] as num?)?.toInt() ?? 0,
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
            DateTime.now(),
      );
}

class EstatisticaLeiEstudoVacatio {
  const EstatisticaLeiEstudoVacatio({
    required this.tabela,
    required this.nome,
    required this.pct,
    required this.total,
    required this.correct,
    required this.sessions,
  });
  final String tabela;
  final String nome;
  final int pct;
  final int total;
  final int correct;
  final int sessions;
}

/// TABLE_NAMES do useStudyStats real.
const nomesTabelasEstudoVacatio = <String, String>{
  'CF88_CONSTITUICAO_FEDERAL': 'CF/88',
  'CP_CODIGO_PENAL': 'Código Penal',
  'CC_CODIGO_CIVIL': 'Código Civil',
  'CPC_CODIGO_PROCESSO_CIVIL': 'CPC',
  'CPP_CODIGO_PROCESSO_PENAL': 'CPP',
  'CTN_CODIGO_TRIBUTARIO_NACIONAL': 'CTN',
  'CDC_CODIGO_DEFESA_CONSUMIDOR': 'CDC',
  'CLT_CONSOLIDACAO_LEIS_TRABALHO': 'CLT',
  'CTB_CODIGO_TRANSITO_BRASILEIRO': 'CTB',
  'ECA_ESTATUTO_CRIANCA_ADOLESCENTE': 'ECA',
  'EI_ESTATUTO_IDOSO': 'Est. Idoso',
  'EPD_ESTATUTO_PESSOA_DEFICIENCIA': 'EPD',
};

/// Artigo da tabela da lei para o seletor e o Mapa Mental.
class ArtigoEstudoVacatio {
  const ArtigoEstudoVacatio({
    required this.numero,
    this.rotulo,
    this.caput,
    this.paragrafos = const [],
    this.incisos = const [],
    this.alineas = const [],
  });
  final String numero;
  final String? rotulo;
  final String? caput;
  final List<String> paragrafos;
  final List<String> incisos;
  final List<String> alineas;

  static List<String> _listaTexto(Object? valor, String prefixo) {
    if (valor is! List) return const [];
    return valor
        .map((item) {
          if (item is Map) {
            final numero = item['numero'] ?? item['letra'] ?? '';
            final texto = item['texto'] ?? item['caput'] ?? '';
            final cabeca = numero.toString().trim();
            return cabeca.isEmpty
                ? texto.toString().trim()
                : '$prefixo $cabeca $texto'.trim();
          }
          return item.toString().trim();
        })
        .where((t) => t.isNotEmpty)
        .toList();
  }

  factory ArtigoEstudoVacatio.fromJson(Map<String, dynamic> json) =>
      ArtigoEstudoVacatio(
        numero: json['numero']?.toString() ?? '',
        rotulo: json['rotulo']?.toString(),
        caput: json['caput']?.toString(),
        paragrafos: _listaTexto(json['paragrafos'], '§'),
        incisos: _listaTexto(json['incisos'], ''),
        alineas: _listaTexto(json['alineas'], ''),
      );
}

/// No do mapa, MindMapNode do MindMapSimple real.
class NoMapaMentalVacatio {
  const NoMapaMentalVacatio({
    required this.label,
    this.explicacao,
    this.exemplo,
    this.children = const [],
  });
  final String label;
  final String? explicacao;
  final String? exemplo;
  final List<NoMapaMentalVacatio> children;
}

/// Monta o mapa hierarquico da estrutura do artigo. Sem estrutura
/// gravada, separa o caput em caput, paragrafos, incisos e alineas
/// pelas linhas do proprio texto.
NoMapaMentalVacatio montarMapaMentalArtigoVacatio({
  required String leiNome,
  required ArtigoEstudoVacatio artigo,
}) {
  var paragrafos = artigo.paragrafos;
  var incisos = artigo.incisos;
  var alineas = artigo.alineas;
  var caput = (artigo.caput ?? '').trim();

  if (paragrafos.isEmpty &&
      incisos.isEmpty &&
      alineas.isEmpty &&
      caput.contains('\n')) {
    final linhasCaput = <String>[];
    final pars = <String>[];
    final incs = <String>[];
    final als = <String>[];
    for (final linha in caput.split(RegExp(r'\n+'))) {
      final l = linha.trim();
      if (l.isEmpty) continue;
      if (RegExp(r'^(Parágrafo\s+único|§)', caseSensitive: false).hasMatch(l)) {
        pars.add(l);
      } else if (RegExp(r'^[IVXLCDM]+\s*[-–—]').hasMatch(l)) {
        incs.add(l);
      } else if (RegExp(r'^[a-z]\)').hasMatch(l)) {
        als.add(l);
      } else {
        linhasCaput.add(l);
      }
    }
    if (pars.isNotEmpty || incs.isNotEmpty || als.isNotEmpty) {
      caput = linhasCaput.join('\n');
      paragrafos = pars;
      incisos = incs;
      alineas = als;
    }
  }

  NoMapaMentalVacatio ramo(String titulo, List<String> itens, String prefixo) =>
      NoMapaMentalVacatio(
        label: titulo,
        children: [
          for (var i = 0; i < itens.length; i++)
            NoMapaMentalVacatio(
              label: itens[i].length <= 64
                  ? itens[i]
                  : '${itens[i].substring(0, 64).trim()}…',
              explicacao: itens[i].length <= 64 ? null : itens[i],
            ),
        ],
      );

  final numero = artigo.numero.startsWith('Art.')
      ? artigo.numero
      : 'Art. ${artigo.numero}';
  return NoMapaMentalVacatio(
    label: numero,
    explicacao: (artigo.rotulo?.trim().isNotEmpty ?? false)
        ? artigo.rotulo!.trim()
        : leiNome,
    children: [
      if (caput.isNotEmpty)
        NoMapaMentalVacatio(
          label: 'Caput',
          explicacao: caput,
        ),
      if (incisos.isNotEmpty) ramo('Incisos', incisos, ''),
      if (alineas.isNotEmpty) ramo('Alíneas', alineas, ''),
      if (paragrafos.isNotEmpty) ramo('Parágrafos', paragrafos, '§'),
    ],
  );
}

/// Porta de dados dos Estudos. A implementacao real e o
/// SupabaseEstudosGateway, mesmo Supabase dos Estudos.
abstract class EstudosGateway {
  Future<List<SessaoEstudoVacatio>> sessoes();
  Future<List<EstatisticaLeiEstudoVacatio>> estatisticasLeis();
  Future<List<ArtigoEstudoVacatio>> artigos(LeiEstudoVacatio lei);

  /// Gate mapa_mental do usePremiumUsage real: true libera e registra
  /// o uso, false abre o PremiumGate.
  Future<bool> podeUsarMapaMental(LeiEstudoVacatio lei, String artigoNumero);
}

class SupabaseEstudosGateway implements EstudosGateway {
  SupabaseClient? get _db {
    if (supabaseAnonKeyVacatio.isEmpty) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Sessoes com erro honesto para a Estatistica: falha de rede
  /// ou prazo estourado sobe como erro, nunca vira zero falso.
  /// Sem login continua lista vazia legitima.
  Future<List<SessaoEstudoVacatio>> sessoesComErroHonesto() async {
    final db = _db;
    final user = db?.auth.currentUser;
    if (db == null || user == null) return const [];
    final linhas = await paginarPostgrest(
        (inicio, fim) => db
            .from('study_sessions')
            .select(
                'id,tabela_nome,artigo_numero,mode,total,correct,created_at')
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .order('id', ascending: false)
            .range(inicio, fim),
    // Prazo de 20 segundos igual ao prazoCarregamentoPadraoEstudos
    // da regra 694, sem importar carregamento_honesto aqui: este
    // arquivo mora na abertura e o ajudante novo a faria crescer
    // alem do teto de 82. Erro e prazo sobem iguais.
    ).timeout(const Duration(seconds: 20));
    return linhas.map(SessaoEstudoVacatio.fromJson).toList();
  }

  @override
  Future<List<SessaoEstudoVacatio>> sessoes() async {
    try {
      return await sessoesComErroHonesto();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<EstatisticaLeiEstudoVacatio>> estatisticasLeis() async {
    final db = _db;
    final user = db?.auth.currentUser;
    if (db == null || user == null) return const [];
    try {
      final linhas =
          await db.rpc('estatisticas_estudo', params: {'p_user_id': user.id});
      if (linhas is! List) return const [];
      return linhas.map((r) {
        final mapa = Map<String, dynamic>.from(r as Map);
        final tabela = mapa['tabela_nome']?.toString() ?? '';
        return EstatisticaLeiEstudoVacatio(
          tabela: tabela,
          nome: nomesTabelasEstudoVacatio[tabela] ?? tabela,
          pct: (mapa['pct_acerto'] as num?)?.toInt() ?? 0,
          total: (mapa['total_questoes'] as num?)?.toInt() ?? 0,
          correct: (mapa['total_corretas'] as num?)?.toInt() ?? 0,
          sessions: (mapa['total_sessoes'] as num?)?.toInt() ?? 0,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<ArtigoEstudoVacatio>> artigos(LeiEstudoVacatio lei) async {
    final db = _db;
    if (db == null) return const [];
    // Lei grande passa de 1000 artigos e a consulta sem range
    // era cortada pelo PostgREST: 400 em 400.
    Future<List<Map<String, dynamic>>> ler(String select) =>
        paginarPostgrest(
          (inicio, fim) => db
              .from(lei.tabela)
              .select(select)
              .order('ordem_numero', ascending: true)
              .order('numero', ascending: true)
              .range(inicio, fim),
          tamanhoPagina: 400,
        );
    try {
      final linhas =
          await ler('numero, rotulo, caput, paragrafos, incisos, alineas');
      return linhas.map(ArtigoEstudoVacatio.fromJson).toList();
    } catch (_) {
      // Tabela sem as colunas de estrutura: seletor igual ao real.
      try {
        final linhas = await ler('numero, rotulo, caput');
        return linhas.map(ArtigoEstudoVacatio.fromJson).toList();
      } catch (_) {
        return const [];
      }
    }
  }

  @override
  Future<bool> podeUsarMapaMental(
      LeiEstudoVacatio lei, String artigoNumero) async {
    final db = _db;
    final user = db?.auth.currentUser;
    if (db == null || user == null) return true;
    if (ehEmailAdminVacatio(user.email)) return true;
    try {
      final perfil = await db
          .from('profiles')
          .select('is_premium, plano')
          .eq('id', user.id)
          .maybeSingle();
      if (valorPremiumVacatio(perfil?['is_premium']) ||
          (perfil?['plano']?.toString().isNotEmpty ?? false)) {
        return true;
      }

      final limite = await db
          .from('feature_limits')
          .select('feature_key, limit_value, period, enabled')
          .eq('feature_key', 'mapa_mental')
          .maybeSingle();
      if (limite == null || limite['enabled'] != true) return true;
      final period = limite['period']?.toString() ?? 'monthly';
      final agora = DateTime.now();
      final inicio = switch (period) {
        'daily' => DateTime(agora.year, agora.month, agora.day),
        'monthly' => DateTime(agora.year, agora.month),
        _ => DateTime(1970),
      };
      final usos = await db
          .from('feature_usage')
          .select('id, ref_key, scope_value, used_at')
          .eq('user_id', user.id)
          .eq('feature_key', 'mapa_mental')
          .gte('used_at', inicio.toUtc().toIso8601String())
          .limit(((limite['limit_value'] as num?)?.toInt() ?? 0) + 1);
      final refKey = '${lei.tabela}_$artigoNumero';
      final jaUsouEsteArtigo =
          usos.any((u) => u['ref_key'] == refKey || u['scope_value'] == refKey);
      if (!jaUsouEsteArtigo &&
          usos.length >= ((limite['limit_value'] as num?)?.toInt() ?? 0)) {
        return false;
      }
      if (!jaUsouEsteArtigo) {
        await db.from('feature_usage').insert({
          'user_id': user.id,
          'feature_key': 'mapa_mental',
          'scope_value': refKey,
          'ref_key': refKey,
        });
      }
      return true;
    } catch (_) {
      // Sem limite legivel nao trava a tela, igual ao canUse real.
      return true;
    }
  }
}

// ---------------------------------------------------------------------
// /estudos, EstudosHub.tsx do real.
// ---------------------------------------------------------------------



/// Consulta leve compartilhada, separada de tela_conteudo_legado
/// para o Inicio nao arrastar a tela legada para a abertura.
Future<List<Map<String, dynamic>>> buscarTabela(
  String tabela, {
  required String select,
  String? ordem,
  bool descendente = false,
  Map<String, Object> filtros = const {},
  int limite = 60,
}) async {
  if (supabaseAnonKeyVacatio.isEmpty) {
    throw StateError('Chave publica nao configurada nesta build.');
  }
  dynamic q = Supabase.instance.client.from(tabela).select(select);
  filtros.forEach((k, v) => q = q.eq(k, v));
  if (ordem != null) q = q.order(ordem, ascending: !descendente);
  final data = await q.limit(limite).timeout(const Duration(seconds: 12));
  return (data as List).cast<Map<String, dynamic>>();
}
