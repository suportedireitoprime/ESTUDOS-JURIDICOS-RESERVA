// Simulados 100% APP.PRIME, ordem de Mason em 2026-12-19: hero roxo
// oficial, card Praticar Simulados com Filtro Rapido, 4 atalhos
// (Historico, Provas Oficiais, Revisao, Desempenho), carreiras em
// destaque com edicoes reais do banco e folha de provas oficiais com
// busca e edicoes. Sem painel vermelho antes da prova e sem contagem
// inventada: numero so vem de simulados, simulado_questions e
// user_simulados_historico do Supabase Estudos.
import 'dart:convert';

import 'registro_erros.dart';
import 'motion_estudo_estudos.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_config.dart';
import 'contagem_inicio_praticar.dart';
import 'main.dart';
import 'praticar_padrao_estudos.dart';
import 'paginacao_postgrest.dart';
import 'questoes_flashcards_prime.dart';

const _roxo = Color(0xFF7C3AED);
const _roxoEscuro = Color(0xFF6D28D9);

String _s(Object? v) => v?.toString().trim() ?? '';
int _i(Object? v) => v is num ? v.toInt() : int.tryParse(_s(v)) ?? 0;
String _fmt(int n) => n.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.');

String _nomeExame(Map<String, dynamic> prova) {
  final exam = prova['exam'];
  if (exam is Map) return _s(exam['name']);
  return '';
}

/// Regra 505: Simulados so com provas reais de concurso e OAB, sem
/// Conceituais. O catalogo do banco ja exclui conceitual e esta trava
/// no aplicativo barra cache antigo ou resposta velha.
bool ehSimuladoReal(Map<String, dynamic> prova) {
  final texto =
      '${_nomeExame(prova)} ${_s(prova['titulo'])} ${_s(prova['origem_conteudo'])}'
          .toLowerCase();
  return !texto.contains('conceitu');
}

/// Cargo ou carreira da prova real, da familia normalizada que o
/// catalogo devolve do cargo gravado no banco (OAB, Escrevente TJSP,
/// Juiz Substituto TJSP, Delegado, PRF e demais). Sem exame gravado
/// devolve vazio, nunca inventa cargo.
String cargoSimulado(Map<String, dynamic> prova) {
  final exame = _nomeExame(prova);
  final baixo = exame.toLowerCase();
  if (baixo.contains('oab') || baixo.contains('exame de ordem')) return 'OAB';
  if (baixo.contains('conceituais')) return '';
  return exame;
}

/// Titulo da edicao com o cargo na frente, ordem de Mason em
/// 2026-12-23: titulo real da coluna titulo de simulados, sem o numero
/// de ordem da frente, e cargo antes. Exemplos: OAB, 46 Exame (2026) e
/// Conceituais, Direito Penal, Crimes Contra a Familia. Sem titulo e
/// sem exame cai no generico honesto.
String tituloProvaSimulado(Map<String, dynamic> prova) {
  final cargo = cargoSimulado(prova);
  final ano = _s(prova['year']);
  var titulo = _s(prova['titulo'])
      .replaceFirst(RegExp(r'^\d+\.\s*'), '')
      .trim();
  if (titulo.isEmpty) {
    final bruto = _s(prova['prova_url']);
    if (bruto.isNotEmpty && !bruto.startsWith('http')) {
      final partes = bruto
          .split(RegExp(r'\s*[-–—]\s*'))
          .where((e) => e.trim().isNotEmpty)
          .toList();
      if (partes.length >= 3) {
        final resto = partes.skip(1).where((e) => e.trim() != ano).toList();
        if (resto.isNotEmpty) titulo = resto.join(' • ');
      } else if (partes.length == 2 && partes.first.length <= 12) {
        titulo = partes[1].trim();
      } else {
        titulo = bruto;
      }
    }
  }
  if (titulo.isNotEmpty) {
    if (cargo.isEmpty) return titulo;
    if (titulo.toLowerCase().startsWith(cargo.toLowerCase())) return titulo;
    final semCargo = cargo == 'OAB'
        ? titulo.replaceFirst(RegExp(r'\bOAB\b'), '').replaceAll('  ', ' ').trim()
        : titulo;
    return '$cargo • $semCargo';
  }
  if (cargo.isNotEmpty) return ano.isEmpty ? cargo : '$cargo ($ano)';
  return ano.isEmpty ? 'Simulado Oficial' : 'Simulado Oficial ($ano)';
}

/// Linha de baixo do card: exame, ano e questoes, so o que existe.
String detalheProvaSimulado(Map<String, dynamic> prova, int questoes) {
  final partes = <String>[
    if (_nomeExame(prova).isNotEmpty) _nomeExame(prova),
    if (_s(prova['year']).isNotEmpty) _s(prova['year']),
    if (questoes > 0) '${_fmt(questoes)} questões',
  ];
  return partes.join(' • ');
}

/// Alvo da busca: titulo, cargo, exame e ano.
String buscaProvaSimulado(Map<String, dynamic> prova) =>
    '${tituloProvaSimulado(prova)} ${_s(prova['titulo'])} '
    '${cargoSimulado(prova)} ${_nomeExame(prova)} ${_s(prova['year'])}'
        .toLowerCase();

/// Regra 503: lista de Simulados so por cargo agrupado. Um card por
/// cargo real do banco, OAB com todos os exames dentro, TJSP e demais
/// cargos quando existirem. Sem cargo gravado cai em Outros.
Map<String, List<Map<String, dynamic>>> agruparSimuladosPorCargo(
    List<Map<String, dynamic>> provas) {
  provas = provas.where(ehSimuladoReal).toList();
  final mapa = <String, List<Map<String, dynamic>>>{};
  for (final prova in provas) {
    final cargo = cargoSimulado(prova);
    mapa.putIfAbsent(cargo.isEmpty ? 'Outros simulados' : cargo, () => [])
        .add(prova);
  }
  final ordenado = mapa.entries.toList()
    ..sort((a, b) => b.value.length.compareTo(a.value.length));
  return {for (final e in ordenado) e.key: e.value};
}

class _Carreira {
  const _Carreira(this.id, this.titulo, this.termos, this.icone, this.cor,
      this.detalhe);
  final String id;
  final String titulo;
  final List<String> termos;
  final IconData icone;
  final Color cor;
  final String detalhe;
}

const _carreiras = <_Carreira>[
  _Carreira('oab', 'OAB Nacional', ['oab'], Icons.timer_outlined,
      Color(0xFFA855F7), '1ª Fase Oficial'),
  _Carreira('prf', 'PRF (Polícia Rodoviária)', ['prf', 'rodovi'],
      Icons.shield_outlined, Color(0xFFEAB308), 'Cebraspe'),
  _Carreira('delegado', 'Delegado de Polícia', ['delegado'],
      Icons.shield_outlined, Color(0xFF3B82F6), 'PF & PC'),
  _Carreira('escrevente', 'Escrevente TJ-SP', ['escrevente', 'tjsp'],
      Icons.menu_book_outlined, Color(0xFF10B981), 'Vunesp'),
  _Carreira('juiz', 'Juiz Substituto', ['juiz', 'magistratura'],
      Icons.balance, Color(0xFF8B5CF6), 'Magistratura'),
  _Carreira(
      'promotor',
      'Promotor de Justiça',
      ['promotor', 'ministério público', 'ministerio publico', 'mpe'],
      Icons.gavel,
      Color(0xFFEF4444),
      'Ministério Público'),
];

const _disciplinasFiltro = <String>[
  'Ética Profissional',
  'Direito Constitucional',
  'Direito Civil',
  'Direito Processual Civil',
  'Direito Penal',
  'Direito Processual Penal',
  'Direito Administrativo',
  'Direito Tributário',
  'Direito do Trabalho',
  'Direito Processual do Trabalho',
  'Direito Empresarial',
  'Direitos Humanos',
  'Direito Internacional',
  'Direito Ambiental',
  'Direito da Criança e do Adolescente',
  'Direito do Consumidor',
  'Direito Financeiro',
  'Direito Previdenciário',
  'Direito Eleitoral',
  'Língua Portuguesa',
  'Raciocínio Lógico',
  'Informática',
  'Legislação Especial',
  'Legislação de Trânsito',
];

class TelaSimuladosPrimePagina extends StatefulWidget {
  const TelaSimuladosPrimePagina({super.key, this.gateway});
  final QuestoesFlashcardsGateway? gateway;
  @override
  State<TelaSimuladosPrimePagina> createState() => _State();
}

class _State extends State<TelaSimuladosPrimePagina> {
  QuestoesFlashcardsGateway get _gateway =>
      widget.gateway ?? SupabaseQuestoesFlashcardsGateway();
  SupabaseClient? get _db {
    if (supabaseAnonKeyVacatio.isEmpty) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  bool _carregando = true;
  bool _abrindo = false;
  List<Map<String, dynamic>> _provas = const [];
  List<Map<String, dynamic>> _historico = const [];
  int _totalQuestoes = 0;
  // Totais da conta inteira, separados da lista de exibicao:
  // historico mostra os 50 recentes, total vem de count exact
  // e somas de leitura leve paginada completa.
  int? _totalHistoricoConta;
  int? _acertosConta;
  int? _feitasConta;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  static const _chaveCacheCatalogo = 'simulados_catalogo_cache_v2_reais';

  /// Regra 502: abrir Simulados e instantaneo. Cache do aparelho pinta
  /// na hora e a rede atualiza atras com UMA consulta (RPC
  /// simulados_catalogo: provas, exame e contagem juntos) em paralelo
  /// com o historico. Antes eram 94 contagens separadas mais 3
  /// consultas em fila, 97 idas ao servidor, e a tela travava.
  Future<void> _carregar() async {
    final prefs = await SharedPreferences.getInstance();
    if (_provas.isEmpty) {
      final cache = prefs.getString(_chaveCacheCatalogo);
      if (cache != null && cache.isNotEmpty) {
        try {
          final lista = (jsonDecode(cache) as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .where(ehSimuladoReal)
              .toList();
          if (lista.isNotEmpty && mounted) {
            setState(() {
              _provas = lista;
              _totalQuestoes =
                  lista.fold<int>(0, (a, e) => a + _i(e['questoes_count']));
              _carregando = false;
            });
          }
        } catch (_) {}
      }
    }
    final db = _db;
    var provas = _provas;
    var historico = <Map<String, dynamic>>[];
    if (db != null) {
      final uid = db.auth.currentUser?.id;
      final resultados = await Future.wait<Object?>([
        () async {
          try {
            final rows = await db.rpc('simulados_catalogo');
            return (rows as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          } catch (erro, stack) {
            registrarErroEstudos(erro, stack, 'simulados_prime_pagina');
            return null;
          }
        }(),
        () async {
          if (uid == null) return null;
          try {
            // Uma leitura paginada leve serve recentes e somas:
            // a consulta separada dos 50 recentes repetia as
            // mesmas linhas da primeira pagina.
            final resultadosHistorico = await Future.wait<Object?>([
              db
                  .from('user_simulados_historico')
                  .count(CountOption.exact)
                  .eq('user_id', uid),
              paginarPostgrest(
                (inicio, fim) => db
                    .from('user_simulados_historico')
                    .select(
                        'simulado_id, total_questoes, acertos, status, started_at')
                    .eq('user_id', uid)
                    .order('started_at', ascending: false)
                    .order('simulado_id', ascending: false)
                    .range(inicio, fim),
              ),
            ]);
            final todas = resultadosHistorico[1] as List<Map<String, dynamic>>;
            final recentes =
                todas.where(ehSimuladoReal).take(50).toList();
            return (
              recentes: recentes,
              total: resultadosHistorico[0] as int,
              acertos: todas.fold<int>(0, (s, h) => s + _i(h['acertos'])),
              feitas:
                  todas.fold<int>(0, (s, h) => s + _i(h['total_questoes'])),
            );
          } catch (erro, stack) {
            registrarErroEstudos(erro, stack, 'simulados_prime_pagina');
            return null;
          }
        }(),
      ]);
      final novas = resultados[0] as List<Map<String, dynamic>>?;
      if (novas != null && novas.isNotEmpty) {
        provas = novas;
        await prefs.setString(_chaveCacheCatalogo, jsonEncode(novas));
      }
      final daConta = resultados[1]
          as ({List<Map<String, dynamic>> recentes, int total, int acertos, int feitas})?;
      if (daConta != null) {
        historico = daConta.recentes;
        _totalHistoricoConta = daConta.total;
        _acertosConta = daConta.acertos;
        _feitasConta = daConta.feitas;
      }
    }
    if (historico.isEmpty) {
      final feitos = prefs.getInt('simulados_resolvidos_local') ?? 0;
      if (feitos > 0) {
        historico = [
          {'total_questoes': 0, 'acertos': 0, 'local': feitos}
        ];
        _totalHistoricoConta = null;
        _acertosConta = null;
        _feitasConta = null;
      }
    }
    if (!mounted) return;
    setState(() {
      _provas = provas;
      _historico = historico;
      _totalQuestoes =
          provas.fold<int>(0, (a, e) => a + _i(e['questoes_count']));
      _carregando = false;
    });
  }

  int _questoesDaProva(Map<String, dynamic> prova) =>
      _i(prova['questoes_count']);

  int get _resolvidos =>
      _totalHistoricoConta ??
      _historico.fold<int>(
          0, (s, h) => s + (_i(h['local']) > 0 ? _i(h['local']) : 1));
  int get _acertos =>
      _acertosConta ?? _historico.fold<int>(0, (s, h) => s + _i(h['acertos']));
  int get _feitas =>
      _feitasConta ??
      _historico.fold<int>(0, (s, h) => s + _i(h['total_questoes']));
  int get _pct => _feitas == 0 ? 0 : (_acertos * 100 / _feitas).round();

  // Indice de busca memoizado por identidade do catalogo:
  // buscaProvaSimulado monta titulo com regex, e era refeito
  // por prova, por carreira e por tecla.
  List<Map<String, dynamic>>? _provasMemoFonte;
  List<String> _buscaProvasMemo = const [];
  final _carreiraMemo = <String, List<Map<String, dynamic>>>{};
  Map<String, List<Map<String, dynamic>>>? _gruposMemo;

  void _invalidarMemoProvas() {
    if (identical(_provasMemoFonte, _provas)) return;
    _provasMemoFonte = _provas;
    _buscaProvasMemo = [
      for (final p in _provas)
        normalizarTextoBuscaEstudos(buscaProvaSimulado(p)),
    ];
    _carreiraMemo.clear();
    _gruposMemo = null;
  }

  static final _buscaPorProva = Expando<String>('buscaProvaSimulado');

  String _buscaNormalizadaProva(Map<String, dynamic> prova) =>
      _buscaPorProva[prova] ??=
          normalizarTextoBuscaEstudos(buscaProvaSimulado(prova));

  Map<String, List<Map<String, dynamic>>> get _gruposCargo {
    _invalidarMemoProvas();
    return _gruposMemo ??= agruparSimuladosPorCargo(_provas);
  }

  List<Map<String, dynamic>> _provasDaCarreira(_Carreira c) {
    _invalidarMemoProvas();
    return _carreiraMemo.putIfAbsent(c.id, () {
      final saida = <Map<String, dynamic>>[];
      for (var i = 0; i < _provas.length; i++) {
        if (c.termos.any(_buscaProvasMemo[i].contains)) {
          saida.add(_provas[i]);
        }
      }
      return saida;
    });
  }

  Future<void> _iniciar({
    Map<String, dynamic>? prova,
    List<String> disciplinas = const [],
    int? quantidade,
  }) async {
    if (_abrindo) return;
    HapticFeedback.mediumImpact();
    setState(() => _abrindo = true);
    try {
      var lista = <QuestaoPrime>[];
      final db = _db;
      if (db != null && prova != null) {
        // Prova real de concurso mora em questoes, agrupada por prova,
        // ano, cargo e banca (regra 505). OAB mora em
        // simulado_questions. So colunas da sessao e paginas de 500 em
        // paralelo, servidor corta em 1.000 por resposta.
        final deQuestoes = _s(prova['fonte_tipo']) == 'questoes';
        const colunasSimulado =
            'id, text, options, correct_comment, incorrect_comment, '
            'image_url, disciplina, assunto, gabarito, numero_questao, '
            'base_legal, topico';
        const colunasQuestoes =
            'id, enunciado, alt_a, alt_b, alt_c, alt_d, alt_e, '
            'gabarito_oficial, gabarito_comentado, comentario_ia, '
            'disciplina, assunto, tema_central, ano, banca, cargo, prova, '
            'texto_associado, imagem_url';
        final totalProva = _questoesDaProva(prova);
        final alvo = quantidade == null
            ? (totalProva > 0 ? totalProva : 500)
            : quantidade;
        final paginas = (alvo / 500).ceil().clamp(1, 10);
        final partes = await Future.wait([
          for (var pg = 0; pg < paginas; pg++)
            if (deQuestoes)
              db
                  .from('questoes')
                  .select(colunasQuestoes)
                  .eq('ativo', true)
                  .inFilter('origem_conteudo', ['concursos', 'policiais'])
                  .eq('prova', _s(prova['prova_chave']))
                  .eq('ano', _i(prova['year']))
                  .eq('cargo', _s(prova['cargo_original']))
                  .eq('banca', _s(prova['banca']))
                  .order('id', ascending: true)
                  .range(pg * 500, pg * 500 + 499)
            else
              db
                  .from('simulado_questions')
                  .select(colunasSimulado)
                  .eq('simulado_id', prova['id'])
                  .order('numero_questao', ascending: true)
                  .range(pg * 500, pg * 500 + 499),
        ]);
        lista = [
          for (final rows in partes)
            ...(rows as List)
                .whereType<Map>()
                .map((e) {
                  final m = Map<String, dynamic>.from(e);
                  // Certo e Errado gravado c e e vira a e b das
                  // alternativas Certo e Errado, sem quebrar gabarito.
                  if (_s(m['alt_a']).toLowerCase() == 'certo' &&
                      _s(m['alt_b']).toLowerCase() == 'errado') {
                    final g = _s(m['gabarito_oficial']).toLowerCase();
                    if (g == 'c') m['gabarito_oficial'] = 'a';
                    if (g == 'e') m['gabarito_oficial'] = 'b';
                  }
                  return QuestaoPrime.fromJson(m);
                })
                .where((q) => q.valida && q.alternativas.containsKey(q.gabarito))
                .where((q) =>
                    disciplinas.isEmpty ||
                    disciplinas.any((d) => _s(q.disciplina)
                        .toLowerCase()
                        .contains(d.toLowerCase().replaceFirst('direito ', '')))),
        ];
        if (quantidade != null && lista.length > quantidade) {
          lista = lista.take(quantidade).toList();
        }
      }
      if (lista.isEmpty && prova == null) {
        lista = await _gateway.questoes(
          FiltroQuestoesPrime(
            quantidade: quantidade ?? 20,
            disciplinas: disciplinas,
          ),
        );
      }
      if (!mounted) return;
      if (lista.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'As questões desta edição ainda estão sendo sincronizadas '
              'na base de dados.',
            ),
          ),
        );
        return;
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('simulados_resolvidos_local',
          (prefs.getInt('simulados_resolvidos_local') ?? 0) + 1);
      final uid = db?.auth.currentUser?.id;
      if (db != null && uid != null) {
        try {
          await db.from('user_simulados_historico').insert({
            'user_id': uid,
            'simulado_id': _s(prova?['fonte_tipo']) == 'questoes' ? null : prova?['id'],
            'total_questoes': lista.length,
            'acertos': 0,
            'status': 'em_andamento',
            'started_at': DateTime.now().toIso8601String(),
          });
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'simulados_prime_pagina');
        }
      }
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ContagemInicioPraticar(
            titulo: 'Simulado',
            cor: _roxo,
            filho: TelaQuestoesPrime(
            praticar: true,
            modoSimulado: true,
            tituloSessao:
                prova == null ? 'Simulado' : tituloProvaSimulado(prova),
            gateway: widget.gateway,
            iniciais: lista,
            ),
          ),
        ),
      );
      await _carregar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não carregou o simulado agora. $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _abrindo = false);
    }
  }

  Widget _stat(String rotulo, String valor, VoidCallback onTap) => Expanded(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(rotulo,
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        color: Colors.white70)),
                const Icon(Icons.chevron_right,
                    size: 14, color: Colors.white54),
              ]),
              Text(valor,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      );

  Widget _hero() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              colors: [_roxo, _roxoEscuro, Color(0xFF4C1D95)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        ),
        child: Column(children: [
          Stack(children: [
            Positioned.fill(
                child: Align(
                    alignment: Alignment.centerRight,
                    child: FractionallySizedBox(
                        widthFactor: .44,
                        child: Image.asset(
                            'assets/images/praticar/praticar-simulados.webp',
                            cacheWidth: 360,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                            alignment: Alignment.bottomRight,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink())))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(children: [
                // Icone direto sobre o painel, sem quadrado atras, regra 529.
                const SizedBox(
                  width: 72,
                  height: 72,
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.timer_outlined, size: 28),
                        Text('OFICIAL',
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFFE9D5FF))),
                      ]),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: 48),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(TextSpan(children: [
                            TextSpan(
                                text: 'SIMULADOS ',
                                style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    fontStyle: FontStyle.italic)),
                            TextSpan(
                                text: 'TREINO REAL',
                                style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w300,
                                    color: Color(0xFFE9D5FF))),
                          ])),
                          Text('Resolva no tempo real da prova e revise cada erro.',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  TextStyle(color: Colors.white, fontSize: 12)),
                        ]),
                  ),
                ),
              ]),
            ),
          ]),
          Container(
            decoration: const BoxDecoration(
                color: Colors.black45,
                border: Border(top: BorderSide(color: Colors.white12))),
            child: Row(children: [
              _stat('SIMULADOS', '${_provas.length}',
                  () => _abrirProvas()),
              _stat('QUESTÕES',
                  _totalQuestoes == 0 ? '—' : _fmt(_totalQuestoes),
                  () => _abrirProvas()),
              _stat('RESOLVIDOS', '$_resolvidos',
                  () => _abrirHistorico('historico')),
            ]),
          ),
        ]),
      );

  // Atalho no padrao unico do Pratique e fixe, regra 538, mesmo
  // tamanho de Flashcards e Questoes, icone na cor da funcao.
  Widget _atalho(
          String id, String rotulo, IconData icone, VoidCallback onTap) =>
      AtalhoPraticarEstudos(
        key: Key('simulado-atalho-$id'),
        titulo: rotulo,
        icone: Icon(icone, size: 28, color: const Color(0xFFC4B5FD)),
        onTap: onTap,
      );

  void _folha({required String titulo, required Widget child}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF101012),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      color: _roxo,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(titulo,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(c),
                    icon: const Icon(Icons.close),
                  ),
                ]),
              ),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }

  // Atalho abre pagina dedicada empurrada, com titulo, voltar e
  // busca propria, ordem de Wesley em 2026-12-23. Antes Historico,
  // Provas Oficiais, Revisao e Desempenho abriam folha por cima do
  // hub, e Revisao e Desempenho repetiam a lista do Historico.
  void _paginaAtalho(
    String titulo,
    String dicaBusca,
    String chaveBusca,
    Widget Function(String busca, VoidCallback atualizar) builder,
  ) =>
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PaginaAtalhoPraticarEstudos(
            titulo: titulo,
            dicaBusca: dicaBusca,
            chaveBusca: Key(chaveBusca),
            builder: (_, busca, atualizar) => builder(busca, atualizar),
          ),
        ),
      );

  void _abrirProvas({_Carreira? carreira}) {
    final base = carreira == null ? _provas : _provasDaCarreira(carreira);
    _paginaAtalho(
      'PROVAS OFICIAIS',
      'Buscar por cargo, título, órgão, banca ou ano',
      'simulado-provas-busca',
      (busca, atualizar) {
        final termo = normalizarTextoBuscaEstudos(busca);
        final filtradas = base
            .where((prova) =>
                termo.isEmpty ||
                _buscaNormalizadaProva(prova).contains(termo))
            .toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            const Text(
              'Escolha uma edição oficial para resolver no app ou ver gabarito.',
              style: TextStyle(color: corMutedTexto, fontSize: 12),
            ),
            const SizedBox(height: 10),
            Text(
              'Mostrando ${filtradas.length} de ${base.length} provas oficiais',
              style: const TextStyle(color: corMutedTexto, fontSize: 11.5),
            ),
            const SizedBox(height: 12),
            if (filtradas.isEmpty)
              VazioAtalhoPraticarEstudos(
                texto: base.isEmpty
                    ? 'Nenhuma prova oficial cadastrada no banco novo ainda.'
                    : 'Nenhuma prova encontrada para essa busca.',
                icone: Icons.note_alt_outlined,
              )
            else
              for (final prova in filtradas)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .04),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: corBorda),
                    ),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              detalheProvaSimulado(
                                  prova, _questoesDaProva(prova)),
                              style: const TextStyle(
                                color: Color(0xFFA78BFA),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tituloProvaSimulado(prova),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_s(prova['gabarito_url']).startsWith('http'))
                        IconButton(
                          tooltip: 'Gabarito PDF',
                          onPressed: () => launchUrl(
                            Uri.parse(_s(prova['gabarito_url'])),
                            mode: LaunchMode.externalApplication,
                          ),
                          icon: const Icon(Icons.description_outlined,
                              color: Color(0xFF34D399)),
                        ),
                      FilledButton.icon(
                        key: Key('simulado-iniciar-${prova['id']}'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _roxo,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _abrindo
                            ? null
                            : () async {
                                final futuro = _iniciar(prova: prova);
                                atualizar();
                                await futuro;
                                atualizar();
                              },
                        icon: const Icon(Icons.play_circle_outline, size: 17),
                        label: const Text('Iniciar'),
                      ),
                    ]),
                  ),
                ),
          ],
        );
      },
    );
  }

  Map<String, dynamic>? _provaDoHistorico(Map<String, dynamic> h) =>
      _provas.where((p) => _s(p['id']) == _s(h['simulado_id'])).firstOrNull;

  String _tituloHistorico(Map<String, dynamic> h) {
    final prova = _provaDoHistorico(h);
    if (prova != null) return tituloProvaSimulado(prova);
    return _i(h['total_questoes']) == 0
        ? 'Simulado resolvido neste aparelho'
        : '${_i(h['acertos'])} de ${_i(h['total_questoes'])} acertos';
  }

  String _subtituloHistorico(Map<String, dynamic> h) {
    final status = _s(h['status']) == 'em_andamento'
        ? 'Em andamento, toque para retomar a edição'
        : _s(h['status']).isEmpty
            ? 'Sessão salva'
            : 'Finalizado';
    if (_i(h['total_questoes']) == 0) return status;
    return '$status · ${_i(h['acertos'])} de ${_i(h['total_questoes'])} acertos';
  }

  List<Map<String, dynamic>> _historicoFiltrado(String busca) {
    final termo = normalizarTextoBuscaEstudos(busca);
    return [
      for (final h in _historico)
        if (termo.isEmpty ||
            normalizarTextoBuscaEstudos(
                    '${_tituloHistorico(h)} ${_subtituloHistorico(h)}')
                .contains(termo))
          h,
    ];
  }

  Widget _tileHistorico(Map<String, dynamic> h, VoidCallback atualizar) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: corBorda),
          ),
          tileColor: Colors.white.withValues(alpha: .04),
          leading:
              const Icon(Icons.timer_outlined, color: Color(0xFFA78BFA)),
          title: Text(
            _tituloHistorico(h),
            style: const TextStyle(fontWeight: FontWeight.w400),
          ),
          subtitle: Text(_subtituloHistorico(h)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            final prova = _provaDoHistorico(h);
            if (prova == null) return;
            final futuro = _iniciar(prova: prova);
            atualizar();
            await futuro;
            atualizar();
          },
        ),
      );

  Widget _vazioHistorico(String tipo, String busca) =>
      VazioAtalhoPraticarEstudos(
        texto: _historico.isNotEmpty
            ? 'Nenhuma sessão encontrada para essa busca.'
            : switch (tipo) {
                'revisao' =>
                  'Nenhum simulado para revisar ainda. Inicie um simulado e ele aparece aqui para retomar.',
                'desempenho' =>
                  'Nenhuma questão de simulado respondida ainda. Seu desempenho aparece aqui depois do primeiro simulado.',
                _ =>
                  'Nenhuma sessão salva ainda. Inicie um simulado para ela aparecer aqui.',
              },
        icone: switch (tipo) {
          'revisao' => Icons.replay_outlined,
          'desempenho' => Icons.bar_chart_outlined,
          _ => Icons.history,
        },
      );

  void _abrirHistorico(String tipo) {
    final (titulo, dica, chave) = switch (tipo) {
      'desempenho' => (
          'DESEMPENHO',
          'Buscar no desempenho',
          'simulados-desempenho-busca'
        ),
      'revisao' => ('REVISÃO', 'Buscar para revisar', 'simulados-revisao-busca'),
      _ => ('HISTÓRICO', 'Buscar no histórico', 'simulados-historico-busca'),
    };
    _paginaAtalho(
      titulo,
      dica,
      chave,
      (busca, atualizar) {
        var lista = _historicoFiltrado(busca);
        if (tipo == 'revisao') {
          // Em andamento primeiro, para retomar sem procurar.
          lista = [
            ...lista.where((h) => _s(h['status']) == 'em_andamento'),
            ...lista.where((h) => _s(h['status']) != 'em_andamento'),
          ];
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            if (tipo == 'desempenho') ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_roxo, _roxoEscuro, Color(0xFF4C1D95)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'APROVEITAMENTO',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                    Text(
                      '$_pct%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _feitas == 0
                          ? 'Nenhuma questão de simulado respondida ainda.'
                          : '$_acertos acertos em $_feitas questões, '
                              'em $_resolvidos simulados.',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              // Motion studio: nivel pelos acertos reais e ranking
              // das sessoes reais, maior pontuacao primeiro.
              BarraNivelMotion(pontos: _acertos, pontosPorNivel: 50),
              if (_historico.isNotEmpty) ...[
                const SizedBox(height: 18),
                RankingMotion(
                  entradas: [
                    for (final h in ([..._historico]
                          ..sort((a, b) =>
                              _i(b['acertos']).compareTo(_i(a['acertos']))))
                        .take(5))
                      EntradaRankingEstudos(
                        id: '${h['simulado_id']}',
                        nome: '${h['simulado_id']}',
                        pontos: _i(h['acertos']),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              const Text(
                'Sessões',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
            ] else if (tipo == 'revisao') ...[
              const Text(
                'Retome o simulado em andamento ou refaça uma edição já resolvida.',
                style: TextStyle(color: corMutedTexto, height: 1.45),
              ),
              const SizedBox(height: 14),
            ] else ...[
              const Text(
                'Suas sessões salvas, toque para retomar a edição.',
                style: TextStyle(color: corMutedTexto, height: 1.45),
              ),
              const SizedBox(height: 14),
            ],
            if (lista.isEmpty)
              _vazioHistorico(tipo, busca)
            else
              for (final h in lista) _tileHistorico(h, atualizar),
          ],
        );
      },
    );
  }

  void _abrirFiltroRapido() {
    final exames = <String, List<Map<String, dynamic>>>{};
    for (final p in _provas) {
      final nome = cargoSimulado(p).isEmpty ? 'Geral' : cargoSimulado(p);
      exames.putIfAbsent(nome, () => []).add(p);
    }
    var cargo = exames.isEmpty ? '' : exames.keys.first;
    String? ano;
    final disciplinas = <String>{};
    var modoEstudo = false;
    int? quantidade;
    _folha(
      titulo: 'Filtro Rápido de Simulados',
      child: StatefulBuilder(
        builder: (c, setLocal) {
          final provasCargo = exames[cargo] ?? const [];
          final anos = provasCargo
              .map((p) => _s(p['year']))
              .where((e) => e.isNotEmpty)
              .toSet()
              .toList()
            ..sort((a, b) => b.compareTo(a));
          Widget passo(int n, String rotulo, String dica, Widget corpo) =>
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .04),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: corBorda),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: _roxo,
                          shape: BoxShape.circle,
                        ),
                        child: Text('$n',
                            style: const TextStyle(
                                fontWeight: FontWeight.w400, fontSize: 13)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(rotulo,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w400)),
                            Text(dica,
                                style: const TextStyle(
                                    color: corMutedTexto, fontSize: 12)),
                          ],
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    corpo,
                  ],
                ),
              );
          Widget chips(List<String> opcoes, bool Function(String) ativo,
                  void Function(String) tocar) =>
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final o in opcoes)
                    ChoiceChip(
                      label: Text(o),
                      selected: ativo(o),
                      selectedColor: _roxo,
                      onSelected: (_) => setLocal(() => tocar(o)),
                    ),
                ],
              );
          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              const Text(
                'Escolha cargo, edição e disciplinas para começar.',
                style: TextStyle(color: corMutedTexto, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              passo(
                1,
                'Escolher Cargo',
                cargo.isEmpty
                    ? 'Nenhuma prova cadastrada ainda'
                    : '$cargo, ${provasCargo.length} provas oficiais',
                chips(exames.keys.toList(), (o) => o == cargo, (o) {
                  cargo = o;
                  ano = null;
                }),
              ),
              passo(
                2,
                'Edição / Ano da Prova',
                ano ?? 'Mais Recente (Recomendado)',
                chips(
                  ['Mais Recente (Recomendado)', ...anos],
                  (o) => o == (ano ?? 'Mais Recente (Recomendado)'),
                  (o) => ano = o.startsWith('Mais') ? null : o,
                ),
              ),
              passo(
                3,
                'Disciplinas',
                disciplinas.isEmpty
                    ? 'Todas as matérias oficiais'
                    : '${disciplinas.length} matéria(s) selecionada(s)',
                chips(
                  _disciplinasFiltro,
                  disciplinas.contains,
                  (o) => disciplinas.contains(o)
                      ? disciplinas.remove(o)
                      : disciplinas.add(o),
                ),
              ),
              passo(
                4,
                'Modo de Prova',
                modoEstudo
                    ? 'Modo Estudo (Comentários Rápidos)'
                    : 'Simulado Real (Tempo Oficial 5h)',
                chips(
                  const ['Oficial', 'Estudo'],
                  (o) => (o == 'Estudo') == modoEstudo,
                  (o) => modoEstudo = o == 'Estudo',
                ),
              ),
              passo(
                5,
                'Quantidade',
                quantidade == null
                    ? 'Prova completa da edição'
                    : '$quantidade questões',
                chips(
                  const ['Completa', '20', '50', '80'],
                  (o) => o == (quantidade?.toString() ?? 'Completa'),
                  (o) => quantidade = int.tryParse(o),
                ),
              ),
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  key: const Key('simulado-filtro-iniciar'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _roxo,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _abrindo
                      ? null
                      : () {
                          final prova = provasCargo
                                  .where((p) =>
                                      ano == null || _s(p['year']) == ano)
                                  .firstOrNull ??
                              provasCargo.firstOrNull;
                          Navigator.pop(c);
                          _iniciar(
                            prova: prova,
                            disciplinas: disciplinas.toList(),
                            quantidade: quantidade,
                          );
                        },
                  icon: const Icon(Icons.play_arrow),
                  label: const Text(
                    'Iniciar Simulado',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF181819),
        appBar: AppBar(
          backgroundColor: const Color(0xFF181819),
          elevation: 0,
          leadingWidth: larguraLeadingBotaoVoltarEstudos,
          leading: leadingBotaoVoltarEstudos(onPressed: () => Navigator.of(context).maybePop()),
          title: const Text('SIMULADOS',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.4)),
          centerTitle: true,
          actions: const [SizedBox(width: larguraLeadingBotaoVoltarEstudos)],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: _carregando
                ? const Center(child: CircularProgressIndicator())
                : ListView(padding: EdgeInsets.zero, children: [
                    _hero(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 20, 14, 110),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                  color: corCard.withValues(alpha: .6),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: corBorda)),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      Container(
                                        width: 4,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          color: _roxo,
                                          borderRadius:
                                              BorderRadius.circular(99),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      const Text('Praticar Simulados',
                                          style: TextStyle(
                                              fontSize: 19,
                                              fontWeight: FontWeight.w700)),
                                    ]),
                                    const SizedBox(height: 6),
                                    const Padding(
                                      padding: EdgeInsets.only(left: 14),
                                      child: Text(
                                        'Escolha filtros personalizados e comece sua rotina de resolução.',
                                        style: TextStyle(
                                            color: corMutedTexto, fontSize: 12),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 60,
                                      child: FilledButton.icon(
                                        key: const Key('simulado-iniciar'),
                                        style: FilledButton.styleFrom(
                                            backgroundColor: _roxo,
                                            shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(16))),
                                        onPressed: _abrindo
                                            ? null
                                            : _abrirFiltroRapido,
                                        icon: const Icon(Icons.filter_alt),
                                        label: Text(
                                            _abrindo
                                                ? 'Carregando'
                                                : 'Filtro Rápido',
                                            style: const TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w700)),
                                      ),
                                    ),
                                  ]),
                            ),
                            const SizedBox(height: 16),
                            Row(children: [
                              _atalho('historico', 'Histórico', Icons.history,
                                  () => _abrirHistorico('historico')),
                              _atalho(
                                  'provas',
                                  'Provas Oficiais',
                                  Icons.note_alt_outlined,
                                  () => _abrirProvas()),
                              _atalho('revisao', 'Revisão', Icons.replay,
                                  () => _abrirHistorico('revisao')),
                              _atalho('desempenho', 'Desempenho',
                                  Icons.bar_chart,
                                  () => _abrirHistorico('desempenho')),
                            ]),
                            const SizedBox(height: 26),
                            Row(children: [
                              Container(
                                width: 4,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: _roxo,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'SIMULADOS POR CARGO',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.4,
                                  color: corMutedTexto,
                                ),
                              ),
                            ]),
                            const SizedBox(height: 12),
                            if (_provas.isEmpty)
                              const Text(
                                'Nenhuma prova cadastrada no banco novo ainda. '
                                'O Filtro Rápido usa o banco de questões.',
                                style: TextStyle(
                                    color: corMutedTexto, height: 1.5),
                              )
                            else
                              for (final grupo
                                  in _gruposCargo.entries)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: InkWell(
                                    key: Key('simulado-cargo-card-${grupo.key}'),
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => TelaSimuladosCargo(
                                          cargo: grupo.key,
                                          provas: grupo.value,
                                          questoesDaProva: _questoesDaProva,
                                          aoIniciar: (prova) =>
                                              _iniciar(prova: prova),
                                        ),
                                      ),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: corSuperficieLista,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                            color: corBordaLista),
                                      ),
                                      child: Row(children: [
                                        // Icone solto sem quadrado atras,
                                        // regras 387 e 538.
                                        const Icon(Icons.work_outline,
                                            size: 30,
                                            color: Color(0xFFC4B5FD)),
                                        const SizedBox(width: 14),
                                        Expanded(
                                            child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                              Text(grupo.key,
                                                  style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w400)),
                                              const SizedBox(height: 3),
                                              Text(
                                                  '${grupo.value.length} simulados • ${_fmt(grupo.value.fold<int>(0, (a, e) => a + _questoesDaProva(e)))} questões',
                                                  style: const TextStyle(
                                                      color: Color(0xFFC4B5FD),
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w400)),
                                            ])),
                                        const Text('Ver simulados',
                                            style: TextStyle(
                                                color: Color(0xFFC4B5FD),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w400)),
                                        const Icon(Icons.chevron_right,
                                            color: corMutedTexto),
                                      ]),
                                    ),
                                  ),
                                ),
                          ]),
                    ),
                  ]),
          ),
        ),
      );
}

/// Tela do cargo: lista os simulados daquele cargo para fazer, com
/// busca e lista preguicosa, so monta o que aparece.
class TelaSimuladosCargo extends StatefulWidget {
  const TelaSimuladosCargo({
    super.key,
    required this.cargo,
    required this.provas,
    required this.questoesDaProva,
    required this.aoIniciar,
  });
  final String cargo;
  final List<Map<String, dynamic>> provas;
  final int Function(Map<String, dynamic>) questoesDaProva;
  final void Function(Map<String, dynamic>) aoIniciar;
  @override
  State<TelaSimuladosCargo> createState() => _TelaSimuladosCargoState();
}

class _TelaSimuladosCargoState extends State<TelaSimuladosCargo> {
  String _busca = '';
  @override
  Widget build(BuildContext context) {
    final lista = _busca.isEmpty
        ? widget.provas
        : widget.provas
            .where((p) => buscaProvaSimulado(p).contains(_busca.toLowerCase()))
            .toList();
    return Scaffold(
      backgroundColor: const Color(0xFF181819),
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: const Color(0xFF181819),
        elevation: 0,
        title: Text(widget.cargo.toUpperCase(),
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 1.6)),
        centerTitle: true,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: TextField(
                key: const Key('simulado-cargo-busca'),
                onChanged: (v) => setState(() => _busca = v),
                decoration: InputDecoration(
                  hintText: 'Buscar simulado, edição ou ano...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: .05),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: corBorda),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: corBorda),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('${lista.length} simulados de ${widget.cargo}',
                    style:
                        const TextStyle(color: corMutedTexto, fontSize: 12)),
              ),
            ),
            Expanded(
              child: lista.isEmpty
                  ? const Center(
                      child: Text('Nenhum simulado encontrado.',
                          style: TextStyle(color: corMutedTexto)))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 110),
                      itemCount: lista.length,
                      itemBuilder: (_, i) {
                        final prova = lista[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            key: Key('simulado-cargo-item-${prova['id']}'),
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => widget.aoIniciar(prova),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: corSuperficieLista,
                                borderRadius: BorderRadius.circular(16),
                                border:
                                    Border.all(color: corBordaLista),
                              ),
                              child: Row(children: [
                                const Icon(Icons.timer_outlined,
                                    size: 30, color: Color(0xFFC4B5FD)),
                                const SizedBox(width: 14),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Text(
                                          '${i + 1}. ${tituloProvaSimulado(prova)}',
                                          style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w400)),
                                      const SizedBox(height: 3),
                                      Text(
                                          detalheProvaSimulado(prova,
                                              widget.questoesDaProva(prova)),
                                          style: const TextStyle(
                                              color: Color(0xFFC4B5FD),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w400)),
                                    ])),
                                const Text('Iniciar',
                                    style: TextStyle(
                                        color: Color(0xFFC4B5FD),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400)),
                                const Icon(Icons.chevron_right,
                                    color: corMutedTexto),
                              ]),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}
