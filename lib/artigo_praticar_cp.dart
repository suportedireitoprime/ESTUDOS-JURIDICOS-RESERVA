// Praticar do artigo, piloto Código Penal arts. 1º a 5º.
//
// Erro corrigido: o Praticar do artigo abria Questões genéricas,
// Flashcards caía na lista geral de opções e Lições abria só a aula
// guiada. Nada era filtrado pelo artigo, então histórico e nota do
// artigo não existiam. Aqui as três frentes usam o mesmo acervo da
// função geral, com os mesmos IDs da migration 029 e da reserva
// embutida, e o histórico volta para o artigo e para as páginas
// gerais de Questões e Flashcards.
import 'registro_erros.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'artigo_praticar_cp_conteudo.dart';
import 'auth_config.dart';
import 'contagem_inicio_praticar.dart';
import 'design_vacatio.dart'
    show PesoNormalSemNegritoForcadoEstudos, voltarEstudos;
import 'metricas_supabase.dart';
import 'questoes_flashcards_prime.dart';
import 'tema_estudos.dart';

String _s(Object? v) => v?.toString().trim() ?? '';
int _i(Object? v) => v is num ? v.toInt() : int.tryParse(_s(v)) ?? 0;
List<Map<String, dynamic>> _linhas(Object? v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : const [];
List<String> _textos(Object? v) =>
    v is List ? v.map(_s).where((e) => e.isNotEmpty).toList() : const [];

class ExercicioLicaoCp {
  const ExercicioLicaoCp(this.dados);
  final Map<String, dynamic> dados;
  String get tipo => _s(dados['tipo']);
  String get parte => _s(dados['parte']);
  String get enunciado => _s(dados['enunciado']);
  String get explicacao => _s(dados['explicacao']);
  String get texto => _s(dados['texto']);
  String get resposta => _s(dados['resposta']);
  List<String> get opcoes => _textos(dados['opcoes']);
  List<String> get itens => _textos(dados['itens']);
  List<String> get categorias => _textos(dados['categorias']);
  List<String> get respostas => _textos(dados['respostas']);
  List<String> get ordem => _textos(dados['ordem']);
  List<String> get grade => _textos(dados['grade']);
  List<String> get palavras => _textos(dados['palavras']);
}

class LicaoArtigoCp {
  const LicaoArtigoCp({
    required this.id,
    required this.titulo,
    required this.tituloPai,
    required this.exercicios,
  });
  final String id;
  final String titulo;
  final String tituloPai;
  final List<ExercicioLicaoCp> exercicios;
}

class ArtigoPraticarCp {
  const ArtigoPraticarCp({
    required this.numero,
    required this.titulo,
    required this.tema,
    required this.texto,
    required this.questoes,
    required this.flashcards,
    required this.licao,
    this.leiNome = 'Código Penal',
    this.rotuloArtigo = '',
  });
  final int numero;
  final String titulo;
  final String tema;
  final String texto;
  final List<QuestaoPrime> questoes;
  final List<FlashcardPrime> flashcards;
  final LicaoArtigoCp licao;

  /// Regra 650: o mesmo player da trilha piloto serve a Lei
  /// Seca interativa de qualquer lei, com o nome da lei dela.
  final String leiNome;
  final String rotuloArtigo;
  String get rotulo =>
      rotuloArtigo.isNotEmpty ? rotuloArtigo : 'Art. $numeroº';
  String get assunto => '$leiNome, $rotulo, $titulo';
}

QuestaoPrime _questaoDoConteudo(
  Map<String, dynamic> q,
  Map<String, dynamic> a,
) {
  final numero = _i(a['numero']);
  final alternativas = _textos(q['alternativas']);
  final incorretas = q['incorretas'] is Map
      ? Map<String, dynamic>.from(q['incorretas'] as Map)
      : const <String, dynamic>{};
  final linhasIncorretas = [
    for (final letra in const ['a', 'b', 'c', 'd'])
      if (_s(incorretas[letra]).isNotEmpty)
        '${letra.toUpperCase()}) ${_s(incorretas[letra])}',
  ].join('\n');
  final correta = _s(q['correta']);
  return QuestaoPrime(
    id: _s(q['id']),
    enunciado: _s(q['enunciado']),
    alternativas: {
      for (var i = 0; i < alternativas.length; i++) 'abcd'[i]: alternativas[i],
    },
    gabarito: 'abcd'[_i(q['gabarito']).clamp(0, 3)],
    disciplina: 'Direito Penal',
    assunto: 'Código Penal, Art. $numeroº, ${_s(a['titulo'])}',
    tema: _s(a['tema']),
    nivel: 'Conceitual, ${_s(q['nivel'])}',
    banca: 'Conceitual',
    orgao: 'Estudos Jurídicos',
    prova: 'Questões conceituais do artigo',
    textoAssociado: _s(a['texto']),
    explicacao: '$correta\n\nAlternativas incorretas:\n$linhasIncorretas',
    comentarioIncorretas: linhasIncorretas,
    segmento: 'conceituais',
    cargo: 'Conceitual, Código Penal, Art. $numeroº',
    origem: 'questoes',
  );
}

FlashcardPrime _flashcardDoConteudo(
  Map<String, dynamic> c,
  Map<String, dynamic> a,
) {
  final numero = _i(a['numero']);
  return FlashcardPrime(
    id: _s(c['id']),
    pergunta: _s(c['pergunta']),
    resposta: _s(c['resposta']),
    area: 'Direito Penal',
    tema: 'Código Penal, Art. $numeroº, ${_s(a['titulo'])}',
    subtema: _s(c['parte']),
    exemplo: _s(c['exemplo']),
    baseLegal: _s(c['base_legal']),
    dica: _s(c['dica']),
    reforco: _s(c['dica']),
    artigoNumero: '$numero',
    tipo: 'conceitual',
  );
}

List<ArtigoPraticarCp>? _cacheArtigos;

/// Reserva embutida do piloto. Os IDs são os mesmos da migration 029,
/// então responder aqui grava no mesmo banco da função Questões e o
/// progresso de flashcard cai no mesmo card da função Flashcards.
List<ArtigoPraticarCp> artigosPraticarCp() {
  final cache = _cacheArtigos;
  if (cache != null) return cache;
  final raiz = Map<String, dynamic>.from(
    jsonDecode(conteudoPraticarCpJson) as Map,
  );
  final artigos = [
    for (final bruto in _linhas(raiz['artigos']))
      () {
        final licao = Map<String, dynamic>.from(bruto['licao'] as Map);
        return ArtigoPraticarCp(
          numero: _i(bruto['numero']),
          titulo: _s(bruto['titulo']),
          tema: _s(bruto['tema']),
          texto: _s(bruto['texto']),
          questoes: [
            for (final q in _linhas(bruto['questoes']))
              _questaoDoConteudo(q, bruto),
          ],
          flashcards: [
            for (final c in _linhas(bruto['flashcards']))
              _flashcardDoConteudo(c, bruto),
          ],
          licao: LicaoArtigoCp(
            id: _s(licao['id']),
            titulo: _s(licao['titulo']),
            tituloPai: _s(licao['titulo_pai']),
            exercicios: [
              for (final e in _linhas(licao['exercicios'])) ExercicioLicaoCp(e),
            ],
          ),
        );
      }(),
  ]..sort((a, b) => a.numero.compareTo(b.numero));
  return _cacheArtigos = artigos;
}

ArtigoPraticarCp? artigoPraticarCp(int numero) {
  for (final artigo in artigosPraticarCp()) {
    if (artigo.numero == numero) return artigo;
  }
  return null;
}

/// Estrelas da lição na mecânica Lei Seca do APP.PRIME: 1 por
/// concluir, 2 com 70% ou mais e 3 com todos os acertos.
int estrelasLicaoCp(int pontuacao) =>
    pontuacao >= 100 ? 3 : (pontuacao >= 70 ? 2 : 1);

class _BancoPraticarCp {
  SupabaseClient? get db {
    if (supabaseAnonKeyVacatio.isEmpty) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String? get userId => db?.auth.currentUser?.id;

  /// Lê as linhas reais do banco pelos mesmos IDs. Sem migration
  /// aplicada, sem login ou sem rede, devolve a reserva embutida e a
  /// tela diz a fonte com honestidade, sem fingir banco ativado.
  Future<({List<ArtigoPraticarCp> artigos, bool doBanco})> carregarArtigos(
    List<ArtigoPraticarCp> reserva,
  ) async {
    final banco = db;
    if (banco == null) return (artigos: reserva, doBanco: false);
    try {
      final idsQuestoes = [
        for (final a in reserva)
          for (final q in a.questoes) q.id,
      ];
      final idsCards = [
        for (final a in reserva)
          for (final c in a.flashcards) c.id,
      ];
      final respostas = await Future.wait([
        banco
            .from('questoes')
            .select()
            .inFilter('id', idsQuestoes)
            .limit(idsQuestoes.length)
            .timeout(const Duration(seconds: 12)),
        banco
            .from('flashcards_cards')
            .select()
            .inFilter('id', idsCards)
            .limit(idsCards.length)
            .timeout(const Duration(seconds: 12)),
        banco
            .from('lei_seca_licoes')
            .select()
            .eq('lei_slug', 'cp')
            .inFilter('artigo_numero', const ['1', '2', '3', '4', '5'])
            .limit(50)
            .timeout(const Duration(seconds: 12)),
      ]);
      final questoesBanco = {
        for (final r in _linhas(respostas[0])) _s(r['id']): r,
      };
      final cardsBanco = {
        for (final r in _linhas(respostas[1])) _s(r['id']): r,
      };
      final licoesBanco = {
        for (final r in _linhas(respostas[2])) _s(r['artigo_numero']): r,
      };
      var achou = 0;
      final artigos = [
        for (final a in reserva)
          ArtigoPraticarCp(
            numero: a.numero,
            titulo: a.titulo,
            tema: a.tema,
            texto: a.texto,
            questoes: [
              for (final q in a.questoes)
                () {
                  final linha = questoesBanco[q.id];
                  if (linha == null) return q;
                  final doBanco = QuestaoPrime.fromJson(linha);
                  if (!doBanco.valida) return q;
                  achou++;
                  return doBanco;
                }(),
            ],
            flashcards: [
              for (final c in a.flashcards)
                () {
                  final linha = cardsBanco[c.id];
                  if (linha == null) return c;
                  final doBanco = FlashcardPrime.fromJson(linha);
                  if (!doBanco.valido) return c;
                  achou++;
                  return doBanco;
                }(),
            ],
            licao: () {
              final linha = licoesBanco['${a.numero}'];
              final exercicios = _linhas(linha?['exercicios']);
              if (linha == null || exercicios.length != 8) return a.licao;
              achou++;
              return LicaoArtigoCp(
                id: _s(linha['id']).isEmpty ? a.licao.id : _s(linha['id']),
                titulo: _s(linha['titulo']).isEmpty
                    ? a.licao.titulo
                    : _s(linha['titulo']),
                tituloPai: _s(linha['titulo_pai']).isEmpty
                    ? a.licao.tituloPai
                    : _s(linha['titulo_pai']),
                exercicios: [for (final e in exercicios) ExercicioLicaoCp(e)],
              );
            }(),
          ),
      ];
      return (artigos: artigos, doBanco: achou > 0);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'artigo_praticar_cp_banco');
      return (artigos: reserva, doBanco: false);
    }
  }

  Future<List<Map<String, dynamic>>> prefsLista(String chave) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      return _linhas(jsonDecode(prefs.getString(chave) ?? '[]'));
    } catch (_) {
      return const [];
    }
  }

  Future<void> salvarPrefs(String chave, Object valor) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(chave, jsonEncode(valor));
  }

  Future<List<Map<String, dynamic>>> historicoBanco(String tabela) async {
    final banco = db;
    final uid = userId;
    if (banco == null || uid == null) return const [];
    try {
      return _linhas(
        await banco
            .from(tabela)
            .select()
            .eq('user_id', uid)
            .order('data_ultimo_acesso', ascending: false)
            .limit(60)
            .timeout(const Duration(seconds: 10)),
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'artigo_praticar_cp_historico');
      return const [];
    }
  }

  Future<Map<String, Map<String, dynamic>>> progressoLicoes() async {
    final local = await prefsLista('lei_seca_progresso_cp_v1');
    final mapa = <String, Map<String, dynamic>>{
      for (final r in local)
        if (_s(r['licao_id']).isNotEmpty) _s(r['licao_id']): r,
    };
    final banco = db;
    final uid = userId;
    if (banco != null && uid != null) {
      try {
        // Paginado de 1000 em 1000: progresso de licoes passa do
        // teto do PostgREST e corte silencioso escondia estrelas.
        final linhas = <Map<String, dynamic>>[];
        for (var inicio = 0; ; inicio += 1000) {
          final lote = _linhas(
            await banco
                .from('lei_seca_progresso')
                .select()
                .eq('user_id', uid)
                .range(inicio, inicio + 999)
                .timeout(const Duration(seconds: 10)),
          );
          linhas.addAll(lote);
          if (lote.length < 1000) break;
        }
        for (final linha in linhas) {
          final id = _s(linha['licao_id']);
          if (id.isEmpty) continue;
          final atual = mapa[id] ?? const <String, dynamic>{};
          mapa[id] = {
            ...atual,
            ...linha,
            'estrelas': max(_i(atual['estrelas']), _i(linha['estrelas'])),
            'melhor_pontuacao': max(
              _i(atual['melhor_pontuacao']),
              _i(linha['melhor_pontuacao']),
            ),
            'tentativas': max(_i(atual['tentativas']), _i(linha['tentativas'])),
            'concluida':
                atual['concluida'] == true || linha['concluida'] == true,
          };
        }
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'artigo_praticar_cp_progresso');
      }
    }
    return mapa;
  }

  Future<void> salvarProgressoLicao(Map<String, dynamic> progresso) async {
    final mapa = await progressoLicoes();
    mapa[_s(progresso['licao_id'])] = progresso;
    await salvarPrefs('lei_seca_progresso_cp_v1', mapa.values.toList());
    final banco = db;
    final uid = userId;
    if (banco == null || uid == null) return;
    try {
      await banco.from('lei_seca_progresso').upsert({
        'user_id': uid,
        'licao_id': progresso['licao_id'],
        'estrelas': progresso['estrelas'],
        'concluida': progresso['concluida'],
        'tentativas': progresso['tentativas'],
        'melhor_pontuacao': progresso['melhor_pontuacao'],
        'vidas_restantes': progresso['vidas_restantes'],
        'concluida_em': progresso['concluida_em'],
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,licao_id');
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'artigo_praticar_cp_progresso');
    }
  }
}

final _bancoCp = _BancoPraticarCp();

Map<String, dynamic> _questaoHistoricoJson(QuestaoPrime q) => {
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
  'incorrect_comment': q.comentarioIncorretas,
  'segmento': q.segmento,
  'cargo': q.cargo,
};

String _dataCurta(Object? valor) {
  final data = DateTime.tryParse(_s(valor))?.toLocal();
  if (data == null) return '';
  String dois(int n) => n.toString().padLeft(2, '0');
  return '${dois(data.day)}/${dois(data.month)}/${data.year} às ${dois(data.hour)}:${dois(data.minute)}';
}

DateTime _dataSessao(Map<String, dynamic> s) =>
    DateTime.tryParse(
      _s(s['data_ultimo_acesso'] ?? s['dataUltimoAcesso'] ?? s['data_inicio']),
    ) ??
    DateTime.fromMillisecondsSinceEpoch(0);

List<Map<String, dynamic>> _mesclarSessoes(
  List<Map<String, dynamic>> local,
  List<Map<String, dynamic>> banco,
) {
  final mapa = <String, Map<String, dynamic>>{};
  for (final s in [...local, ...banco]) {
    final id = _s(s['sessao_id'] ?? s['id']);
    if (id.isEmpty) continue;
    final atual = mapa[id];
    if (atual == null || _dataSessao(s).isAfter(_dataSessao(atual))) {
      mapa[id] = {...?atual, ...s, 'id': id, 'sessao_id': id};
    }
  }
  return mapa.values.toList()
    ..sort((a, b) => _dataSessao(b).compareTo(_dataSessao(a)));
}

class TelaPraticarArtigoCp extends StatefulWidget {
  const TelaPraticarArtigoCp({super.key, required this.numero, this.gateway});
  final int numero;
  final QuestoesFlashcardsGateway? gateway;
  @override
  State<TelaPraticarArtigoCp> createState() => _TelaPraticarArtigoCpState();
}

class _TelaPraticarArtigoCpState extends State<TelaPraticarArtigoCp> {
  late ArtigoPraticarCp _artigo;
  bool _doBanco = false;
  bool _carregandoHistorico = true;
  List<Map<String, dynamic>> _sessoesQuestoes = const [];
  List<Map<String, dynamic>> _sessoesFlashcards = const [];
  Map<String, Map<String, dynamic>> _progresso = const {};

  @override
  void initState() {
    super.initState();
    _artigo = artigoPraticarCp(widget.numero) ?? artigosPraticarCp().first;
    unawaited(_carregar());
  }

  bool _ehDoArtigo(Map<String, dynamic> s) {
    if (_i(s['artigo_cp_numero']) == _artigo.numero) return true;
    final texto = [
      s['filtro_aplicado'],
      s['filtroAplicado'],
      s['contexto'],
      s['query_string'],
    ].map(_s).join(' ');
    return texto.contains('Código Penal, ${_artigo.rotulo}') ||
        texto.contains('artigo_cp=${_artigo.numero}');
  }

  Future<void> _carregar() async {
    final reserva = artigosPraticarCp();
    final resultados = await Future.wait<dynamic>([
      _bancoCp.carregarArtigos(reserva),
      _bancoCp.prefsLista('APP_PRIME_SESSOES_HISTORICO'),
      _bancoCp.historicoBanco('questoes_sessoes_historico'),
      _bancoCp.prefsLista('APP_PRIME_FLASHCARDS_SESSOES'),
      _bancoCp.historicoBanco('flashcards_sessoes_historico'),
      _bancoCp.progressoLicoes(),
    ]);
    if (!mounted) return;
    final carga =
        resultados[0] as ({List<ArtigoPraticarCp> artigos, bool doBanco});
    setState(() {
      _artigo = carga.artigos.firstWhere(
        (a) => a.numero == widget.numero,
        orElse: () => _artigo,
      );
      _doBanco = carga.doBanco;
      _sessoesQuestoes = _mesclarSessoes(
        resultados[1] as List<Map<String, dynamic>>,
        resultados[2] as List<Map<String, dynamic>>,
      ).where(_ehDoArtigo).toList();
      _sessoesFlashcards = _mesclarSessoes(
        resultados[3] as List<Map<String, dynamic>>,
        resultados[4] as List<Map<String, dynamic>>,
      ).where(_ehDoArtigo).toList();
      _progresso = resultados[5] as Map<String, Map<String, dynamic>>;
      _carregandoHistorico = false;
    });
  }

  Map<String, dynamic>? get _ultimaQuestao =>
      _sessoesQuestoes.isEmpty ? null : _sessoesQuestoes.first;
  Map<String, dynamic>? get _ultimoFlashcard =>
      _sessoesFlashcards.isEmpty ? null : _sessoesFlashcards.first;
  Map<String, dynamic>? get _progressoLicao => _progresso[_artigo.licao.id];

  String get _resumoQuestoes {
    final s = _ultimaQuestao;
    if (s == null) {
      return _carregandoHistorico
          ? 'Carregando seu histórico'
          : 'Você ainda não fez questões deste artigo';
    }
    final respostas = s['respostas'] is Map
        ? Map<String, dynamic>.from(s['respostas'] as Map)
        : const <String, dynamic>{};
    final respondidas = max(_i(s['respondidas']), respostas.length);
    final acertos = _i(s['acertos']);
    final nota = respondidas == 0 ? 0 : (acertos * 100 / respondidas).round();
    final estado = s['concluida'] == true ? 'Nota' : 'Em andamento';
    return '$estado $nota% · $acertos de $respondidas acertos · ${_dataCurta(s['data_ultimo_acesso'] ?? s['dataUltimoAcesso'])}';
  }

  String get _resumoFlashcards {
    final s = _ultimoFlashcard;
    if (s == null) {
      return _carregandoHistorico
          ? 'Carregando seu histórico'
          : 'Você ainda não revisou os flashcards deste artigo';
    }
    final revisados = _i(s['cards_revisados'] ?? s['cardsRevisados']);
    final compreendidos = _i(s['compreendidos']);
    final revisar = _i(s['revisar']);
    final nota = revisados == 0 ? 0 : (compreendidos * 100 / revisados).round();
    return 'Nota $nota% · $compreendidos compreendidos · $revisar para revisar · ${_dataCurta(s['data_ultimo_acesso'] ?? s['dataUltimoAcesso'])}';
  }

  String get _resumoLicao {
    final p = _progressoLicao;
    if (p == null || _i(p['tentativas']) == 0) {
      return _carregandoHistorico
          ? 'Carregando seu progresso'
          : 'Você ainda não fez a lição deste artigo';
    }
    return 'Melhor nota ${_i(p['melhor_pontuacao'])}% · ${_i(p['estrelas'])} de 3 estrelas · ${_i(p['tentativas'])} tentativa${_i(p['tentativas']) == 1 ? '' : 's'}';
  }

  Future<void> _salvarSessaoQuestoes(Map<String, dynamic> sessao) async {
    final todas = await _bancoCp.prefsLista('APP_PRIME_SESSOES_HISTORICO');
    final id = _s(sessao['sessao_id']);
    final hist = [
      sessao,
      ...todas.where((s) => _s(s['sessao_id'] ?? s['id']) != id),
    ].take(30).toList();
    await _bancoCp.salvarPrefs('APP_PRIME_SESSOES_HISTORICO', hist);
    final banco = _bancoCp.db;
    final uid = _bancoCp.userId;
    if (banco == null || uid == null) return;
    try {
      await banco.from('questoes_sessoes_historico').upsert({
        'sessao_id': id,
        'user_id': uid,
        'data_inicio': sessao['data_inicio'],
        'data_ultimo_acesso': sessao['data_ultimo_acesso'],
        'filtro_aplicado': sessao['filtro_aplicado'],
        'questoes': sessao['questoes'],
        'respostas': sessao['respostas'],
        'idx': sessao['idx'],
        'streak': sessao['streak'] ?? 0,
        'contexto': sessao['contexto'],
      }, onConflict: 'sessao_id,user_id');
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'artigo_praticar_cp_questoes');
    }
  }

  Future<void> _abrirQuestoes({Map<String, dynamic>? retomar}) async {
    final agora = DateTime.now();
    final id = retomar == null
        ? agora.millisecondsSinceEpoch.toString()
        : _s(retomar['sessao_id'] ?? retomar['id']);
    final respostasBrutas = retomar?['respostas'] is Map
        ? Map<String, dynamic>.from(retomar!['respostas'] as Map)
        : const <String, dynamic>{};
    final respostas = {
      for (final e in respostasBrutas.entries) e.key: _s(e.value),
    };
    final indice = _i(retomar?['idx']).clamp(0, _artigo.questoes.length - 1);
    final filtro = FiltroQuestoesPrime(
      area: 'Direito Penal',
      disciplinas: const ['Direito Penal'],
      assuntos: [_artigo.assunto],
      bancas: const ['Conceitual'],
      segmentos: const ['conceituais'],
      quantidade: _artigo.questoes.length,
      embaralhado: false,
    );
    var sessao = <String, dynamic>{
      ...?retomar,
      'id': id,
      'sessao_id': id,
      'dataInicio':
          retomar?['dataInicio'] ??
          retomar?['data_inicio'] ??
          agora.toIso8601String(),
      'data_inicio':
          retomar?['data_inicio'] ??
          retomar?['dataInicio'] ??
          agora.toIso8601String(),
      'dataUltimoAcesso': agora.toIso8601String(),
      'data_ultimo_acesso': agora.toIso8601String(),
      'filtroAplicado':
          '${_artigo.assunto} · ${_artigo.questoes.length} questões',
      'filtro_aplicado':
          '${_artigo.assunto} · ${_artigo.questoes.length} questões',
      'questoes': _artigo.questoes.map(_questaoHistoricoJson).toList(),
      'respostas': respostas,
      'idx': indice,
      'streak': retomar?['streak'] ?? 0,
      'contexto': 'artigo_cp=${_artigo.numero}',
      'artigo_cp_numero': _artigo.numero,
      'filtro': filtro.toJson(),
      'concluida':
          retomar?['concluida'] == true &&
          respostas.length >= _artigo.questoes.length,
      'respondidas': respostas.length,
      'acertos': _artigo.questoes
          .where((q) => respostas[q.id] == q.gabarito)
          .length,
    };
    unawaited(_salvarSessaoQuestoes(sessao));
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ContagemInicioPraticar(
          titulo: 'Questões',
          cor: corPrincipal,
          filho: TelaQuestoesPrime(
            praticar: true,
            modoArtigo: true,
            gateway: widget.gateway,
            iniciais: _artigo.questoes,
            filtroInicial: filtro,
            respostasIniciais: respostas,
            indiceInicial: indice,
            aoAtualizarSessao: (novasRespostas, novoIndice, concluida) {
              sessao = {
                ...sessao,
                'respostas': novasRespostas,
                'idx': novoIndice,
                'concluida': concluida,
                'respondidas': novasRespostas.length,
                'acertos': _artigo.questoes
                    .where((q) => novasRespostas[q.id] == q.gabarito)
                    .length,
                'dataUltimoAcesso': DateTime.now().toIso8601String(),
                'data_ultimo_acesso': DateTime.now().toIso8601String(),
              };
              unawaited(_salvarSessaoQuestoes(sessao));
            },
          ),
        ),
      ),
    );
    if (mounted) unawaited(_carregar());
  }

  Future<void> _salvarSessaoFlashcards(Map<String, dynamic> sessao) async {
    final todas = await _bancoCp.prefsLista('APP_PRIME_FLASHCARDS_SESSOES');
    final id = _s(sessao['sessao_id'] ?? sessao['id']);
    final hist = [
      sessao,
      ...todas.where((s) => _s(s['sessao_id'] ?? s['id']) != id),
    ].take(30).toList();
    await _bancoCp.salvarPrefs('APP_PRIME_FLASHCARDS_SESSOES', hist);
    final banco = _bancoCp.db;
    final uid = _bancoCp.userId;
    if (banco == null || uid == null) return;
    try {
      await banco.from('flashcards_sessoes_historico').upsert({
        'sessao_id': id,
        'user_id': uid,
        'data_inicio': sessao['data_inicio'],
        'data_ultimo_acesso': sessao['data_ultimo_acesso'],
        'query_string': sessao['query_string'],
        'filtro_aplicado': sessao['filtro_aplicado'],
        'cards_revisados': sessao['cards_revisados'],
        'total_cards': sessao['total_cards'],
      }, onConflict: 'sessao_id,user_id');
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'artigo_praticar_cp_flashcards');
    }
  }

  Future<void> _abrirFlashcards() async {
    final agora = DateTime.now();
    final id = agora.millisecondsSinceEpoch.toString();
    final filtro = FiltroFlashcardsPrime(
      area: 'Direito Penal',
      tema: _artigo.assunto,
      temas: [_artigo.assunto],
      quantidade: _artigo.flashcards.length,
      embaralhado: false,
      tipos: const ['conceitual'],
    );
    var sessao = <String, dynamic>{
      'id': id,
      'sessao_id': id,
      'dataInicio': agora.toIso8601String(),
      'data_inicio': agora.toIso8601String(),
      'dataUltimoAcesso': agora.toIso8601String(),
      'data_ultimo_acesso': agora.toIso8601String(),
      'filtroAplicado':
          '${_artigo.assunto} · ${_artigo.flashcards.length} Cards',
      'filtro_aplicado':
          '${_artigo.assunto} · ${_artigo.flashcards.length} Cards',
      'query_string':
          'artigo_cp=${_artigo.numero}&area=Direito Penal&tema=${Uri.encodeComponent(_artigo.assunto)}&limite=${_artigo.flashcards.length}',
      'cardsRevisados': 0,
      'cards_revisados': 0,
      'totalCards': _artigo.flashcards.length,
      'total_cards': _artigo.flashcards.length,
      'compreendidos': 0,
      'revisar': 0,
      'concluida': false,
      'artigo_cp_numero': _artigo.numero,
    };
    unawaited(_salvarSessaoFlashcards(sessao));
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ContagemInicioPraticar(
          titulo: 'Flashcards',
          cor: const Color(0xFF38BDF8),
          filho: TelaFlashcardsPrime(
            gateway: widget.gateway,
            iniciais: _artigo.flashcards,
            filtroInicial: filtro,
            aoAtualizarSessao: (revisados, compreendidos, revisar, concluida) {
              sessao = {
                ...sessao,
                'cardsRevisados': revisados,
                'cards_revisados': revisados,
                'compreendidos': compreendidos,
                'revisar': revisar,
                'concluida': concluida,
                'dataUltimoAcesso': DateTime.now().toIso8601String(),
                'data_ultimo_acesso': DateTime.now().toIso8601String(),
              };
              unawaited(_salvarSessaoFlashcards(sessao));
            },
          ),
        ),
      ),
    );
    if (mounted) unawaited(_carregar());
  }

  Future<void> _abrirLicao() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TelaLicaoCpPlayer(
          artigo: _artigo,
          progressoInicial: _progressoLicao,
          rotuloVoltar: 'Voltar ao artigo',
        ),
      ),
    );
    if (mounted) unawaited(_carregar());
  }

  Widget _card({
    required Key chave,
    required IconData icone,
    required Color cor,
    required String titulo,
    required String quantidade,
    required String descricao,
    required String resumo,
    required String acao,
    required VoidCallback onTap,
  }) {
    return Material(
      color: corFundoPraticar,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        key: chave,
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: cor.withValues(alpha: .55)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: cor.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(icone, color: cor, size: 27),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: cor.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      quantidade,
                      style: TextStyle(
                        color: cor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                descricao,
                style: const TextStyle(color: corMutedTexto, height: 1.45),
              ),
              const SizedBox(height: 12),
              Text(resumo, style: const TextStyle(fontSize: 13.5, height: 1.4)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    acao,
                    style: TextStyle(color: cor, fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(width: 5),
                  Icon(Icons.arrow_forward, color: cor, size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _itemHistorico({
    required IconData icone,
    required Color cor,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
  }) {
    return Material(
      color: corFundoPraticar,
      borderRadius: BorderRadius.circular(16),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Icon(icone, color: cor),
        title: Text(
          titulo,
          style: const TextStyle(fontWeight: FontWeight.w400),
        ),
        subtitle: Text(subtitulo),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final historico = <Widget>[
      for (final s in _sessoesQuestoes.take(5))
        _itemHistorico(
          icone: Icons.quiz_outlined,
          cor: corPrincipal,
          titulo: s['concluida'] == true
              ? 'Questões concluídas'
              : 'Questões em andamento',
          subtitulo:
              '${_i(s['acertos'])} acertos em ${max(_i(s['respondidas']), s['respostas'] is Map ? (s['respostas'] as Map).length : 0)} respondidas · ${_dataCurta(s['data_ultimo_acesso'] ?? s['dataUltimoAcesso'])}',
          onTap: () => _abrirQuestoes(retomar: s),
        ),
      for (final s in _sessoesFlashcards.take(5))
        _itemHistorico(
          icone: Icons.style_outlined,
          cor: const Color(0xFF38BDF8),
          titulo: s['concluida'] == true
              ? 'Flashcards concluídos'
              : 'Flashcards revisados',
          subtitulo:
              '${_i(s['compreendidos'])} compreendidos · ${_i(s['revisar'])} para revisar · ${_dataCurta(s['data_ultimo_acesso'] ?? s['dataUltimoAcesso'])}',
          onTap: _abrirFlashcards,
        ),
      if (_progressoLicao != null && _i(_progressoLicao!['tentativas']) > 0)
        _itemHistorico(
          icone: Icons.school_outlined,
          cor: const Color(0xFF10B981),
          titulo: 'Lição do artigo',
          subtitulo: _resumoLicao,
          onTap: _abrirLicao,
        ),
    ];
    return Scaffold(
      backgroundColor: corFundo,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
              children: [
                Row(
                  children: [
                    BotaoVoltarEstudos(onPressed: () => voltarEstudos(context), tooltip: 'Voltar ao artigo'),
                    const Expanded(
                      child: Text(
                        'Praticar',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    '${_artigo.rotulo} · Código Penal\n${_artigo.titulo}',
                    style: const TextStyle(
                      color: corMutedTexto,
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  margin: const EdgeInsets.only(left: 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: .45),
                    ),
                  ),
                  child: Text(
                    _doBanco
                        ? 'Mesmo acervo das funções Questões, Flashcards e Lições'
                        : 'Reserva embutida com os mesmos IDs do banco compartilhado',
                    style: const TextStyle(
                      color: Color(0xFF6EE7B7),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, limites) {
                    final cards = [
                      _card(
                        chave: const Key('praticar-artigo-questoes'),
                        icone: Icons.quiz_outlined,
                        cor: corPrincipal,
                        titulo: 'Questões',
                        quantidade: '${_artigo.questoes.length}',
                        descricao: 'Do conceitual ao aprofundamento, com comentário da correta e de cada alternativa errada.',
                        resumo: _resumoQuestoes,
                        acao: _ultimaQuestao?['concluida'] == false
                            ? 'Continuar questões'
                            : 'Começar questões',
                        onTap: () => _abrirQuestoes(
                          retomar: _ultimaQuestao?['concluida'] == false
                              ? _ultimaQuestao
                              : null,
                        ),
                      ),
                      _card(
                        chave: const Key('praticar-artigo-flashcards'),
                        icone: Icons.style_outlined,
                        cor: const Color(0xFF38BDF8),
                        titulo: 'Flashcards',
                        quantidade: '${_artigo.flashcards.length}',
                        descricao: 'Vire o cartão, marque compreendido ou revisar e acompanhe sua nota.',
                        resumo: _resumoFlashcards,
                        acao: 'Revisar flashcards',
                        onTap: _abrirFlashcards,
                      ),
                      _card(
                        chave: const Key('praticar-artigo-licao'),
                        icone: Icons.school_outlined,
                        cor: const Color(0xFF10B981),
                        titulo: 'Lição',
                        quantidade:
                            '${_artigo.licao.exercicios.length} exercícios',
                        descricao: 'Trilha Lei Seca com completar, ligar ideias, classificar, organizar e caça-palavra.',
                        resumo: _resumoLicao,
                        acao: _i(_progressoLicao?['tentativas']) > 0
                            ? 'Refazer lição'
                            : 'Começar lição',
                        onTap: _abrirLicao,
                      ),
                    ];
                    if (limites.maxWidth < 760) {
                      return Column(
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            cards[i],
                            if (i < cards.length - 1)
                              const SizedBox(height: 12),
                          ],
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < cards.length; i++) ...[
                          Expanded(child: cards[i]),
                          if (i < cards.length - 1) const SizedBox(width: 12),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 28),
                const Text(
                  'Seu histórico neste artigo',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (_carregandoHistorico)
                  const Center(child: CircularProgressIndicator())
                else if (historico.isEmpty)
                  const Text(
                    'Nenhuma prática ainda. Sua nota e suas tentativas vão aparecer aqui.',
                    style: TextStyle(color: corMutedTexto, height: 1.45),
                  )
                else
                  for (var i = 0; i < historico.length; i++) ...[
                    historico[i],
                    if (i < historico.length - 1) const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TelaLicoesCpTrilha extends StatefulWidget {
  const TelaLicoesCpTrilha({super.key, this.artigoInicial});
  final int? artigoInicial;
  @override
  State<TelaLicoesCpTrilha> createState() => _TelaLicoesCpTrilhaState();
}

class _TelaLicoesCpTrilhaState extends State<TelaLicoesCpTrilha> {
  List<ArtigoPraticarCp> _artigos = artigosPraticarCp();
  Map<String, Map<String, dynamic>> _progresso = const {};
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    unawaited(_carregar());
  }

  Future<void> _carregar() async {
    final resultados = await Future.wait<dynamic>([
      _bancoCp.carregarArtigos(artigosPraticarCp()),
      _bancoCp.progressoLicoes(),
    ]);
    if (!mounted) return;
    final carga =
        resultados[0] as ({List<ArtigoPraticarCp> artigos, bool doBanco});
    setState(() {
      _artigos = carga.artigos;
      _progresso = resultados[1] as Map<String, Map<String, dynamic>>;
      _carregando = false;
    });
  }

  int get _concluidas => _artigos
      .where((a) => _progresso[a.licao.id]?['concluida'] == true)
      .length;
  int get _estrelas => _artigos.fold(
    0,
    (soma, a) => soma + _i(_progresso[a.licao.id]?['estrelas']),
  );

  Future<void> _abrir(ArtigoPraticarCp artigo) async {
    final anterior = artigo.numero > 1
        ? _artigos.where((a) => a.numero == artigo.numero - 1).firstOrNull
        : null;
    if (anterior != null &&
        _progresso[anterior.licao.id]?['concluida'] != true &&
        _progresso[artigo.licao.id]?['concluida'] != true) {
      final continuar = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Pular a lição anterior?'),
          content: Text(
            'Você ainda não concluiu a lição do ${anterior.rotulo}. Quer abrir a do ${artigo.rotulo} mesmo assim?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Voltar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Continuar'),
            ),
          ],
        ),
      );
      if (continuar != true || !mounted) return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TelaLicaoCpPlayer(
          artigo: artigo,
          progressoInicial: _progresso[artigo.licao.id],
          rotuloVoltar: 'Voltar à trilha',
        ),
      ),
    );
    if (mounted) unawaited(_carregar());
  }

  @override
  Widget build(BuildContext context) {
    final percentual = _artigos.isEmpty
        ? 0
        : (_concluidas * 100 / _artigos.length).round();
    return Scaffold(
      backgroundColor: corFundo,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
              children: [
                Row(
                  children: [
                    BotaoVoltarEstudos(onPressed: () => voltarEstudos(context)),
                    const Expanded(
                      child: Text(
                        'Lições',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 12),
                  child: Text(
                    'Código Penal, Parte Geral\nLei Seca, artigo por artigo',
                    style: TextStyle(
                      color: corMutedTexto,
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7F1D2D), Color(0xFFB91C3A)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$_concluidas de ${_artigos.length} lições concluídas · $percentual%',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: _artigos.isEmpty
                            ? 0
                            : _concluidas / _artigos.length,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(99),
                        backgroundColor: Colors.white.withValues(alpha: .22),
                        color: Colors.white,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '$_estrelas de ${_artigos.length * 3} estrelas · 40 exercícios',
                        style: const TextStyle(color: Color(0xFFFFD6DE)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (_carregando)
                  const Center(child: CircularProgressIndicator())
                else
                  for (final artigo in _artigos) ...[
                    Builder(
                      builder: (context) {
                        final progresso = _progresso[artigo.licao.id];
                        final concluida = progresso?['concluida'] == true;
                        final proxima =
                            !concluida &&
                            _artigos
                                .where((a) => a.numero < artigo.numero)
                                .every(
                                  (a) =>
                                      _progresso[a.licao.id]?['concluida'] ==
                                      true,
                                );
                        return Material(
                          color: corFundoPraticar,
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            key: Key('licao-cp-artigo-${artigo.numero}'),
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => _abrir(artigo),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: proxima
                                      ? const Color(0xFFB91C3A)
                                      : corBordaPraticar,
                                  width: proxima ? 1.6 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 54,
                                    height: 54,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: concluida
                                          ? const Color(0xFF10B981)
                                          : const Color(0xFFB91C3A),
                                      shape: BoxShape.circle,
                                    ),
                                    child: concluida
                                        ? const Icon(Icons.check, size: 28)
                                        : Text(
                                            '${artigo.numero}º',
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          artigo.licao.titulo,
                                          style: const TextStyle(
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          artigo.tema,
                                          style: const TextStyle(
                                            color: corMutedTexto,
                                            height: 1.35,
                                          ),
                                        ),
                                        const SizedBox(height: 7),
                                        Row(
                                          children: [
                                            for (var i = 0; i < 3; i++)
                                              Icon(
                                                i < _i(progresso?['estrelas'])
                                                    ? Icons.star
                                                    : Icons.star_border,
                                                size: 18,
                                                color: const Color(0xFFFACC15),
                                              ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                _i(progresso?['tentativas']) ==
                                                        0
                                                    ? '8 exercícios'
                                                    : 'Melhor nota ${_i(progresso?['melhor_pontuacao'])}% · ${_i(progresso?['tentativas'])} tentativa${_i(progresso?['tentativas']) == 1 ? '' : 's'}',
                                                style: const TextStyle(
                                                  color: corMutedTexto,
                                                  fontSize: 12.5,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Regra 680: painel de resposta da licao sobe de baixo para
// cima ao responder, fixo acima do botao Continuar. Layout
// direto, certo verde e errado vermelho, sem duplicar o
// feedback dentro da lista do exercicio.
class _PainelRespostaLicao extends StatefulWidget {
  const _PainelRespostaLicao({
    required this.acertou,
    required this.explicacao,
    required this.aoVerArtigo,
  });
  final bool acertou;
  final String explicacao;
  final VoidCallback aoVerArtigo;
  @override
  State<_PainelRespostaLicao> createState() => _PainelRespostaLicaoState();
}

class _PainelRespostaLicaoState extends State<_PainelRespostaLicao> {
  bool _subiu = false;

  @override
  void initState() {
    super.initState();
    // Nasce deslocado para baixo e sobe no quadro seguinte,
    // para o AnimatedSlide ter de onde animar.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _subiu = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cor = widget.acertou
        ? const Color(0xFF22C55E)
        : const Color(0xFFFF3B30);
    return AnimatedSlide(
      offset: _subiu ? Offset.zero : const Offset(0, 0.35),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: _subiu ? 1 : 0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        child: Container(
          key: const Key('licao-cp-explicacao'),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
          decoration: BoxDecoration(
            color: cor.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cor.withValues(alpha: .65)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    widget.acertou ? Icons.check_circle : Icons.cancel,
                    color: cor,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.acertou ? 'Você acertou!' : 'Não foi dessa vez.',
                      style: TextStyle(
                        color: cor,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: widget.aoVerArtigo,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    label: const Text('Ver artigo'),
                  ),
                ],
              ),
              if (widget.explicacao.isNotEmpty) ...[
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 132),
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        widget.explicacao,
                        style: const TextStyle(fontSize: 14, height: 1.45),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class TelaLicaoCpPlayer extends StatefulWidget {
  const TelaLicaoCpPlayer({
    super.key,
    required this.artigo,
    this.progressoInicial,
    this.rotuloVoltar = 'Voltar à trilha',
  });
  final ArtigoPraticarCp artigo;
  final Map<String, dynamic>? progressoInicial;
  final String rotuloVoltar;
  @override
  State<TelaLicaoCpPlayer> createState() => _TelaLicaoCpPlayerState();
}

class _TelaLicaoCpPlayerState extends State<TelaLicaoCpPlayer> {
  int _idx = 0;
  final List<bool> _resultados = [];
  String? _selecionado;
  final Map<int, String> _classificacoes = {};
  List<String> _ordem = const [];

  // Ligacao de termos, regra 650: termo tocado espera o
  // trecho, trechos embaralhados uma vez por exercicio.
  final Map<int, int> _ligacoes = {};
  int? _ligarTermo;
  List<int> _ligarOrdemTrechos = const [];
  final List<(int, int)> _cacaSelecionadas = [];
  final Set<String> _palavrasEncontradas = {};
  bool _verificado = false;
  bool _acertouAtual = false;
  bool _concluida = false;
  bool _salvou = false;
  int _vidas = 3;

  ExercicioLicaoCp get _exercicio =>
      widget.artigo.licao.exercicios[_idx.clamp(
        0,
        widget.artigo.licao.exercicios.length - 1,
      )];
  int get _acertos => _resultados.where((e) => e).length;
  int get _pontuacao => widget.artigo.licao.exercicios.isEmpty
      ? 0
      : (_acertos * 100 / widget.artigo.licao.exercicios.length).round();

  @override
  void initState() {
    super.initState();
    _prepararExercicio();
  }

  void _prepararExercicio() {
    _selecionado = null;
    _classificacoes.clear();
    _ligacoes.clear();
    _ligarTermo = null;
    _cacaSelecionadas.clear();
    _palavrasEncontradas.clear();
    _verificado = false;
    _acertouAtual = false;
    final exercicio = _exercicio;
    if (exercicio.tipo == 'organizar') {
      _ordem = [...exercicio.itens]
        ..shuffle(Random(widget.artigo.numero * 100 + _idx));
      if (_ordem.join('|') == exercicio.ordem.join('|') && _ordem.length > 1) {
        _ordem = [..._ordem.skip(1), _ordem.first];
      }
    } else {
      _ordem = const [];
    }
    if (exercicio.tipo == 'ligar') {
      _ligarOrdemTrechos = [
        for (var i = 0; i < exercicio.respostas.length; i++) i,
      ]..shuffle(Random(widget.artigo.numero * 100 + _idx + 7));
      if (_ligarOrdemTrechos.length > 1 &&
          _ligarOrdemTrechos.every((i) => _ligarOrdemTrechos[i] == i)) {
        _ligarOrdemTrechos = [
          ..._ligarOrdemTrechos.skip(1),
          _ligarOrdemTrechos.first,
        ];
      }
    } else {
      _ligarOrdemTrechos = const [];
    }
  }

  bool get _podeVerificar {
    if (_verificado) return false;
    return switch (_exercicio.tipo) {
      'classificar' => _classificacoes.length == _exercicio.itens.length,
      'ligar' => _ligacoes.length == _exercicio.itens.length,
      'organizar' => _ordem.length == _exercicio.ordem.length,
      'caca_palavra' =>
        _palavrasEncontradas.length == _exercicio.palavras.length,
      _ => _selecionado != null,
    };
  }

  bool _conferir() {
    final exercicio = _exercicio;
    return switch (exercicio.tipo) {
      'classificar' => [
        for (var i = 0; i < exercicio.itens.length; i++)
          _classificacoes[i] == exercicio.respostas[i],
      ].every((e) => e),
      'ligar' => [
        for (var i = 0; i < exercicio.itens.length; i++) _ligacoes[i] == i,
      ].every((e) => e),
      'organizar' => _ordem.join('|') == exercicio.ordem.join('|'),
      'caca_palavra' =>
        _palavrasEncontradas.length == exercicio.palavras.length,
      _ => _selecionado == exercicio.resposta,
    };
  }

  void _verificar() {
    if (!_podeVerificar) return;
    final acertou = _conferir();
    setState(() {
      _verificado = true;
      _acertouAtual = acertou;
      _resultados.add(acertou);
      if (!acertou && _vidas > 0) _vidas--;
    });
  }

  Future<void> _continuar() async {
    if (_idx < widget.artigo.licao.exercicios.length - 1) {
      setState(() {
        _idx++;
        _prepararExercicio();
      });
      return;
    }
    setState(() => _concluida = true);
    if (_salvou) return;
    _salvou = true;
    final anterior = widget.progressoInicial ?? const <String, dynamic>{};
    final progresso = <String, dynamic>{
      'licao_id': widget.artigo.licao.id,
      'estrelas': max(_i(anterior['estrelas']), estrelasLicaoCp(_pontuacao)),
      'concluida': true,
      'tentativas': _i(anterior['tentativas']) + 1,
      'melhor_pontuacao': max(_i(anterior['melhor_pontuacao']), _pontuacao),
      'vidas_restantes': _vidas,
      'concluida_em': DateTime.now().toUtc().toIso8601String(),
    };
    await _bancoCp.salvarProgressoLicao(progresso);
    await registrarSessaoEstudo(
      mode: 'licoes',
      total: widget.artigo.licao.exercicios.length,
      correct: _acertos,
      tabelaNome: widget.artigo.leiNome,
      artigoNumero: '${widget.artigo.numero}',
    );
    await registrarUsoFuncao('licoes', referencia: widget.artigo.licao.id);
  }

  void _refazer() {
    setState(() {
      _idx = 0;
      _resultados.clear();
      _vidas = 3;
      _concluida = false;
      _salvou = false;
      _prepararExercicio();
    });
  }

  Future<bool> _confirmarSaida() async {
    if (_concluida || (_idx == 0 && _resultados.isEmpty)) return true;
    return await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Sair da lição?'),
            content: const Text(
              'O progresso desta tentativa será perdido. Suas estrelas e sua melhor nota anteriores continuam salvas.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Continuar lição'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Sair'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _sair() async {
    if (await _confirmarSaida() && mounted) {
      Navigator.of(context).pop(_concluida ? _pontuacao : null);
    }
  }

  void _verArtigo() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141416),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(c).height * .82,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${widget.artigo.rotulo} de ${widget.artigo.leiNome}',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar artigo',
                    onPressed: () => Navigator.pop(c),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              PesoNormalSemNegritoForcadoEstudos(
                child: Text(
                  widget.artigo.texto,
                  style: const TextStyle(
                    fontFamily: 'Barlow',
                    fontSize: 15,
                    height: 1.65,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _opcao(String texto) {
    final selecionada = _selecionado == texto;
    final correta = _verificado && texto == _exercicio.resposta;
    final errada = _verificado && selecionada && !correta;
    final cor = correta
        ? const Color(0xFF22C55E)
        : errada
        ? const Color(0xFFFF3B30)
        : selecionada
        ? const Color(0xFFB91C3A)
        : corBordaPraticar;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: cor.withValues(alpha: selecionada || correta ? .14 : .04),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _verificado
              ? null
              : () => setState(() => _selecionado = texto),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cor, width: selecionada ? 1.6 : 1),
            ),
            child: Row(
              children: [
                Icon(
                  correta
                      ? Icons.check_circle
                      : errada
                      ? Icons.cancel
                      : selecionada
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: cor,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: PesoNormalSemNegritoForcadoEstudos(child: Text(texto, style: const TextStyle(fontFamily: 'Barlow', fontSize: 15, height: 1.45, fontWeight: FontWeight.w400))),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _classificar() {
    final exercicio = _exercicio;
    return Column(
      children: [
        for (var i = 0; i < exercicio.itens.length; i++) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: corFundoPraticar,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: corBordaPraticar),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PesoNormalSemNegritoForcadoEstudos(child: Text(exercicio.itens[i], style: const TextStyle(fontFamily: 'Barlow', fontSize: 15, height: 1.45, fontWeight: FontWeight.w400))),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final categoria in exercicio.categorias)
                      ChoiceChip(
                        label: Text(categoria),
                        selected: _classificacoes[i] == categoria,
                        onSelected: _verificado
                            ? null
                            : (_) => setState(
                                () => _classificacoes[i] = categoria,
                              ),
                      ),
                  ],
                ),
                if (_verificado)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _classificacoes[i] == exercicio.respostas[i]
                          ? 'Classificação correta.'
                          : 'Correto: ${exercicio.respostas[i]}',
                      style: TextStyle(
                        color: _classificacoes[i] == exercicio.respostas[i]
                            ? const Color(0xFF4ADE80)
                            : const Color(0xFFFF6B61),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  /// Ligacao de termos, regra 650: toca no termo, toca no
  /// trecho onde ele aparece. Ligacao feita mostra o numero
  /// do par nos dois lados, tocar de novo desfaz.
  Widget _ligar() {
    final exercicio = _exercicio;
    Widget cartao({
      required Key chave,
      required String texto,
      required bool ativo,
      required int? par,
      required bool? certo,
      required VoidCallback? onTap,
    }) {
      final cor = certo == true
          ? const Color(0xFF22C55E)
          : certo == false
          ? const Color(0xFFFF3B30)
          : ativo
          ? const Color(0xFFB91C3A)
          : corBordaPraticar;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: cor.withValues(alpha: ativo || certo != null ? .14 : .04),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: chave,
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cor, width: ativo ? 1.6 : 1),
              ),
              child: Row(
                children: [
                  if (par != null) ...[
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: cor,
                      child: Text(
                        '${par + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: PesoNormalSemNegritoForcadoEstudos(
                      child: Text(
                        texto,
                        style: const TextStyle(
                          fontFamily: 'Barlow',
                          fontSize: 15,
                          height: 1.45,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Termos',
          style: TextStyle(color: corMutedTexto, fontSize: 13),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < exercicio.itens.length; i++)
          cartao(
            chave: Key('licao-ligar-termo-$i'),
            texto: exercicio.itens[i],
            ativo: _ligarTermo == i,
            par: _ligacoes.containsKey(i) ? i : null,
            certo: _verificado ? _ligacoes[i] == i : null,
            onTap: _verificado
                ? null
                : () => setState(() {
                    if (_ligacoes.containsKey(i)) {
                      _ligacoes.remove(i);
                      _ligarTermo = i;
                    } else {
                      _ligarTermo = _ligarTermo == i ? null : i;
                    }
                  }),
          ),
        const SizedBox(height: 6),
        const Text(
          'Trechos do artigo',
          style: TextStyle(color: corMutedTexto, fontSize: 13),
        ),
        const SizedBox(height: 8),
        for (final j in _ligarOrdemTrechos)
          cartao(
            chave: Key('licao-ligar-trecho-$j'),
            texto: exercicio.respostas[j],
            ativo: false,
            par: _ligacoes.entries
                .where((e) => e.value == j)
                .map((e) => e.key)
                .firstOrNull,
            certo: _verificado
                ? _ligacoes.entries.any((e) => e.key == j && e.value == j)
                : null,
            onTap: _verificado || _ligarTermo == null
                ? null
                : () => setState(() {
                    _ligacoes.removeWhere((_, trecho) => trecho == j);
                    _ligacoes[_ligarTermo!] = j;
                    _ligarTermo = null;
                  }),
          ),
      ],
    );
  }

  Widget _organizar() {
    return Column(
      children: [
        for (var i = 0; i < _ordem.length; i++) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
            decoration: BoxDecoration(
              color: corFundoPraticar,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: corBordaPraticar),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: const Color(0xFFB91C3A),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: PesoNormalSemNegritoForcadoEstudos(child: Text(_ordem[i], style: const TextStyle(fontFamily: 'Barlow', fontSize: 15, height: 1.45, fontWeight: FontWeight.w400))),
                ),
                IconButton(
                  tooltip: 'Subir',
                  onPressed: _verificado || i == 0
                      ? null
                      : () => setState(() {
                          final item = _ordem.removeAt(i);
                          _ordem.insert(i - 1, item);
                        }),
                  icon: const Icon(Icons.arrow_upward),
                ),
                IconButton(
                  tooltip: 'Descer',
                  onPressed: _verificado || i == _ordem.length - 1
                      ? null
                      : () => setState(() {
                          final item = _ordem.removeAt(i);
                          _ordem.insert(i + 1, item);
                        }),
                  icon: const Icon(Icons.arrow_downward),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (_verificado && !_acertouAtual)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFF3B30).withValues(alpha: .1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Ordem correta:\n${[for (var i = 0; i < _exercicio.ordem.length; i++) '${i + 1}. ${_exercicio.ordem[i]}'].join('\n')}',
              style: const TextStyle(height: 1.5),
            ),
          ),
      ],
    );
  }

  String get _cacaAtual =>
      [for (final pos in _cacaSelecionadas) _exercicio.grade[pos.$1][pos.$2]]
          .join();

  void _tocarLetra(int linha, int coluna) {
    if (_verificado) return;
    setState(() {
      final pos = (linha, coluna);
      if (_cacaSelecionadas.isNotEmpty && _cacaSelecionadas.last == pos) {
        _cacaSelecionadas.removeLast();
        return;
      }
      if (_cacaSelecionadas.contains(pos)) return;
      _cacaSelecionadas.add(pos);
      final atual = _cacaAtual;
      for (final palavra in _exercicio.palavras) {
        if (atual == palavra && !_palavrasEncontradas.contains(palavra)) {
          _palavrasEncontradas.add(palavra);
          _cacaSelecionadas.clear();
          break;
        }
      }
    });
  }

  Widget _cacaPalavra() {
    final exercicio = _exercicio;
    final colunas = exercicio.grade.fold(
      0,
      (maior, linha) => max(maior, linha.length),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final palavra in exercicio.palavras)
              Chip(
                avatar: Icon(
                  _palavrasEncontradas.contains(palavra)
                      ? Icons.check
                      : Icons.search,
                  size: 16,
                ),
                label: Text(palavra),
                backgroundColor: _palavrasEncontradas.contains(palavra)
                    ? const Color(0xFF14532D)
                    : corFundoPraticar,
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          _palavrasEncontradas.length == exercicio.palavras.length
              ? 'Todas as palavras encontradas.'
              : 'Toque nas letras em ordem. Atual: ${_cacaAtual.isEmpty ? 'nenhuma' : _cacaAtual}',
          style: const TextStyle(color: corMutedTexto),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, limites) {
            final lado = min(42.0, limites.maxWidth / max(colunas, 1));
            return Column(
              children: [
                for (var l = 0; l < exercicio.grade.length; l++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var c = 0; c < exercicio.grade[l].length; c++)
                        Padding(
                          padding: const EdgeInsets.all(2),
                          child: Material(
                            color: _cacaSelecionadas.contains((l, c))
                                ? const Color(0xFFB91C3A)
                                : corFundoPraticar,
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => _tocarLetra(l, c),
                              child: SizedBox(
                                width: lado,
                                height: lado,
                                child: Center(
                                  child: Text(
                                    exercicio.grade[l][c],
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: _verificado || _cacaSelecionadas.isEmpty
              ? null
              : () => setState(_cacaSelecionadas.clear),
          icon: const Icon(Icons.backspace_outlined),
          label: const Text('Limpar letras'),
        ),
      ],
    );
  }

  Widget _corpoExercicio() {
    final exercicio = _exercicio;
    return switch (exercicio.tipo) {
      'classificar' => _classificar(),
      'ligar' => _ligar(),
      'organizar' => _organizar(),
      'caca_palavra' => _cacaPalavra(),
      _ => Column(
        children: [for (final opcao in exercicio.opcoes) _opcao(opcao)],
      ),
    };
  }

  Widget _fim() {
    final estrelas = estrelasLicaoCp(_pontuacao);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
      children: [
        const Icon(
          Icons.emoji_events_outlined,
          size: 72,
          color: Color(0xFFFACC15),
        ),
        const SizedBox(height: 16),
        const Text(
          'Lição concluída!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Text(
          '$_acertos de ${widget.artigo.licao.exercicios.length} acertos · nota $_pontuacao%',
          textAlign: TextAlign.center,
          style: const TextStyle(color: corMutedTexto, fontSize: 16),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Icon(
                i < estrelas ? Icons.star : Icons.star_border,
                size: 42,
                color: const Color(0xFFFACC15),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Icon(
                i < _vidas ? Icons.favorite : Icons.favorite_border,
                color: const Color(0xFFFF3B30),
              ),
          ],
        ),
        const SizedBox(height: 28),
        FilledButton.icon(
          key: const Key('licao-cp-refazer'),
          onPressed: _refazer,
          icon: const Icon(Icons.replay),
          label: const Text('Refazer lição'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(_pontuacao),
          child: Text(widget.rotuloVoltar),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.artigo.licao.exercicios.length;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _sair();
      },
      child: Scaffold(
        backgroundColor: corFundo,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: _concluida
                  ? _fim()
                  : Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: 'Sair da lição',
                                onPressed: _sair,
                                icon: const Icon(Icons.close),
                              ),
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: total == 0
                                      ? 0
                                      : (_idx + (_verificado ? 1 : 0)) / total,
                                  minHeight: 9,
                                  borderRadius: BorderRadius.circular(99),
                                  backgroundColor: corMuted,
                                  color: const Color(0xFFEC4899),
                                ),
                              ),
                              const SizedBox(width: 12),
                              for (var i = 0; i < 3; i++)
                                Icon(
                                  i < _vidas
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: const Color(0xFFFF3B30),
                                  size: 20,
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                            children: [
                              Text(
                                '${widget.artigo.rotulo} · ${_exercicio.parte}',
                                style: const TextStyle(
                                  color: Color(0xFFFF8FA3),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              const SizedBox(height: 8),
                              PesoNormalSemNegritoForcadoEstudos(
                                child: Text(
                                  _exercicio.enunciado,
                                  // Enunciado sem negrito, peso normal,
                                  // mesma regra das Questoes, sem o
                                  // empurrao da acessibilidade.
                                  style: const TextStyle(
                                    fontFamily: 'Barlow',
                                    fontSize: 17,
                                    height: 1.45,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (_exercicio.texto.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: corFundoPraticar,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: corBordaPraticar),
                                  ),
                                  child: PesoNormalSemNegritoForcadoEstudos(
                                    child: Text(
                                      _exercicio.texto,
                                      style: const TextStyle(
                                        fontFamily: 'Barlow',
                                        fontSize: 15,
                                        height: 1.55,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 20),
                              _corpoExercicio(),
                            ],
                          ),
                        ),
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Regra 680: resposta fixa embaixo,
                                // acima do Continuar, subindo ao
                                // responder. O AnimatedSize abre o
                                // espaco ancorado embaixo e o painel
                                // desliza e aparece dentro dele.
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 250),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.bottomCenter,
                                  child: _verificado
                                      ? Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 10,
                                          ),
                                          child: _PainelRespostaLicao(
                                            acertou: _acertouAtual,
                                            explicacao: _exercicio.explicacao,
                                            aoVerArtigo: _verArtigo,
                                          ),
                                        )
                                      : const SizedBox(width: double.infinity),
                                ),
                                Text(
                                  'Exercício ${_idx + 1} de $total',
                                  style: const TextStyle(
                                    color: corMutedTexto,
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  height: 52,
                                  child: FilledButton(
                                    key: Key(
                                      _verificado
                                          ? 'licao-cp-continuar'
                                          : 'licao-cp-verificar',
                                    ),
                                    onPressed: _verificado
                                        ? _continuar
                                        : (_podeVerificar ? _verificar : null),
                                    child: Text(
                                      _verificado
                                          ? (_idx == total - 1
                                                ? 'Ver resultado'
                                                : 'Continuar')
                                          : 'Verificar',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
