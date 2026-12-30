// Parte de questoes_prime_pagina.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar questoes_prime_pagina.dart.

part of 'questoes_prime_pagina.dart';

class TelaQuestoesPrimePagina extends StatefulWidget {
  const TelaQuestoesPrimePagina({
    super.key,
    this.praticar = false,
    this.gateway,
    this.carregarContagensFiltro,
  });
  final bool praticar;
  final QuestoesFlashcardsGateway? gateway;

  /// Fonte das contagens da gaveta. Sem ela, vale a RPC e a agregacao
  /// direta da tabela questoes. Existe para a trava de teste provar a
  /// gaveta com contagem real de materia sem segmento, sem banco.
  final Future<Map<String, dynamic>> Function(
    List<String>,
    List<String>,
    List<String>,
    List<String>,
    List<int>,
    List<String>,
  )?
  carregarContagensFiltro;
  @override
  State<TelaQuestoesPrimePagina> createState() => _PaginaState();
}

class _PaginaState extends State<TelaQuestoesPrimePagina> {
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

  int _aba = 0;
  // A pagina abre automaticamente ja desenhada e o dado real entra por
  // cima quando chega, sem botao de carregar e sem spinner de tela cheia.
  bool _abrindo = false;
  bool _abrindoFiltro = false;
  bool _desempenhoCarregado = false;
  int _cargaGeracao = 0;
  final _nomeCadernoCtrl = TextEditingController();
  // Menu de alternancia das areas: grupo escolhido, busca que atravessa
  // todos os grupos e limite de linhas montadas de uma vez, para Todas
  // com 141 areas nao travar a abertura. Tudo local, sem rede.
  String _modoRapidoQuestoes = 'todos';
  final _buscaAreasCtrl = TextEditingController();
  String _buscaAreas = '';
  int _limiteAreas = 30;
  bool _mostrarTodasLeis = false;
  List<Map<String, dynamic>> _areas = _areasReservaQuestoes;
  // Null ate cache real ou RPC responder: total omitido na
  // tela, nunca reserva datada exibida como fato atual.
  int? _disponiveis;
  Map<String, dynamic> _desempenho = const {};
  List<Map<String, dynamic>> _cadernos = const [];
  List<Map<String, dynamic>> _historico = const [];
  List<Map<String, dynamic>> _desafios = const [];
  String _trilha = 'pendentes';
  Map<String, dynamic>? _lembrete;
  List<Map<String, dynamic>> _lembretesLocal = const [];
  Set<String> _favoritas = {};
  final _linhasFiltroCache = <String, Future<List<Map<String, dynamic>>>>{};
  // Contagens do filtro prontas antes do toque: cache em memoria por
  // combinacao, cache no aparelho da abertura anterior e prefetch em
  // segundo plano por materia. Sem isto, o Segmento nascia sem numero
  // e so mostrava a quantidade depois da RPC ou da agregacao terminar.
  final _contagensFiltroCache = <String, Map<String, dynamic>>{};
  final _contagensFiltroEmVoo = <String, Future<Map<String, dynamic>>>{};
  // Combinacoes ja conferidas no banco nesta abertura: voltar
  // ao mesmo passo da gaveta nao dispara a RPC de varredura
  // de novo, a contagem nao muda no meio da escolha.
  final _contagensFrescasNestaAbertura = <String>{};
  bool _prefetchContagensRodando = false;
  // Listas derivadas memoizadas: busca por tecla nao pode
  // renormalizar 141 areas, remontar decks e reordenar leis a
  // cada quadro. Invalida quando _areas troca ou a busca muda.
  List<Map<String, dynamic>>? _areasMemoFonte;
  String _areasMemoBusca = '';
  List<Map<String, dynamic>>? _areasVisiveisMemo;
  List<Map<String, dynamic>>? _leisMemo;
  List<Map<String, dynamic>>? _decksMemo;

  @override
  void initState() {
    super.initState();
    // Abre automaticamente: primeiro quadro e transicao livres, a busca
    // no banco comeca logo depois, em segundo plano.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carregar();
    });
  }

  @override
  void dispose() {
    _salvarContagensTimer?.cancel();
    if (_sessaoPendenteAtualizada != null) {
      unawaited(_gravarHistoricoSessaoPendente());
    }
    _nomeCadernoCtrl.dispose();
    _buscaAreasCtrl.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _prefsLista(String chave) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      return _linhas(jsonDecode(prefs.getString(chave) ?? '[]'));
    } catch (_) {
      return const [];
    }
  }

  Future<void> _salvarPrefs(String chave, Object valor) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(chave, jsonEncode(valor));
  }

  Future<void> _carregar() async {
    final geracao = ++_cargaGeracao;
    try {
      final prefs = await SharedPreferences.getInstance();
      var areas = <Map<String, dynamic>>[];
      int? disponiveis = prefs.getInt('questoes_banco_total_cache_v1');
      if (disponiveis != null && disponiveis <= 0) disponiveis = null;
      // Cache JSON das areas da abertura anterior entra antes da rede:
      // contagens reais ja aparecem sem esperar RPC nenhuma.
      try {
        final cacheAreas = _linhas(
          jsonDecode(prefs.getString('questoes_areas_cache_v1') ?? '[]'),
        ).where((a) => _s(a['area'] ?? a['disciplina']).isNotEmpty).toList();
        if (cacheAreas.isNotEmpty &&
            mounted &&
            geracao == _cargaGeracao &&
            jsonEncode(cacheAreas) != jsonEncode(_areas)) {
          setState(() {
            _areas = cacheAreas;
            _disponiveis = disponiveis;
          });
        }
      } catch (_) {
        // Cache quebrado nao segura a abertura; a reserva ja esta na tela.
      }
      // Contagens de segmento da abertura anterior entram junto, antes
      // da rede: tocar numa materia e abrir Segmento ja mostra a
      // quantidade disponivel de cada segmento no primeiro quadro.
      try {
        final cacheContagens = jsonDecode(
          prefs.getString('questoes_filtro_contagens_cache_v3') ??
              prefs.getString('questoes_filtro_contagens_cache_v1') ??
              '{}',
        );
        if (cacheContagens is Map) {
          for (final e in cacheContagens.entries) {
            if (e.value is Map && (e.value as Map).isNotEmpty) {
              final contagem = Map<String, dynamic>.from(e.value as Map);
              final assuntosCache = contagem['assuntos'];
              // Cache antigo podia guardar 43.996 assuntos e quase
              // 2 MB. Ele nunca volta para a tela nem para o disco.
              if (assuntosCache is Map && assuntosCache.length > 1000) {
                contagem['assuntos'] = <String, dynamic>{};
              }
              _contagensFiltroCache[_s(e.key)] = contagem;
            }
          }
        }
      } catch (_) {
        // Cache de contagens quebrado so perde o atalho, nunca a tela.
      }
      var desempenho = <String, dynamic>{};
      var desempenhoCarregado = false;
      var cadernos = <Map<String, dynamic>>[];
      var historico = <Map<String, dynamic>>[];
      var desafios = <Map<String, dynamic>>[];
      Map<String, dynamic>? lembrete;
      var lembretesLocal = <Map<String, dynamic>>[];
      final db = _db;
      final uid = db?.auth.currentUser?.id;
      // Cada busca com prazo proprio e reserva honesta: uma consulta lenta
      // ou uma tabela ausente nao segura as outras nem a pagina, que ja
      // abriu desenhada. Antes eram 7 esperas em fila atras de um spinner.
      Future<T> tentar<T>(Future<T> Function() busca, T reserva) async {
        try {
          return await busca().timeout(const Duration(seconds: 10));
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'questoes_prime_pagina');
          return reserva;
        }
      }

      // Favoritas do aparelho valem na hora. As da conta paginam
      // feature_usage e entram por cima quando voltam, sem
      // segurar areas, desempenho e historico atras delas.
      _favoritas = {
        ...(prefs.getStringList('questoes_favoritas_v1') ?? const []),
      };
      unawaited(() async {
        final daConta = await tentar<Set<String>>(
          () => lerFavoritosConta('questao'),
          <String>{},
        );
        if (!mounted || geracao != _cargaGeracao || daConta.isEmpty) return;
        final juntas = {..._favoritas, ...daConta};
        if (juntas.length != _favoritas.length) {
          setState(() => _favoritas = juntas);
        }
      }());
      List<Map<String, dynamic>> ordenarAreas(
        List<Map<String, dynamic>> lista,
      ) =>
          lista
              .where((a) => _s(a['area'] ?? a['disciplina']).isNotEmpty)
              .toList()
            ..sort((a, b) {
              final t = _i(b['total'] ?? b['total_questoes'])
                  .compareTo(_i(a['total'] ?? a['total_questoes']));
              return t != 0
                  ? t
                  : _s(a['area'] ?? a['disciplina'])
                        .compareTo(_s(b['area'] ?? b['disciplina']));
            });
      if (db != null) {
        final areasFuture = tentar<List<Map<String, dynamic>>>(
          () async => _linhas(
            await db.rpc(
              'questoes_areas',
              params: {'_nivel': null, '_cargo_id': null},
            ),
          ),
          const [],
        );
        // Areas e total do banco entram assim que a RPC delas
        // volta. Antes esperavam a consulta mais lenta do lote,
        // cadernos, historico e lembretes, com prazo de 10s cada.
        unawaited(
          areasFuture.then((lista) {
            if (!mounted || geracao != _cargaGeracao || lista.isEmpty) {
              return;
            }
            final ordenadas = ordenarAreas(lista);
            final total = ordenadas.fold<int>(
              0,
              (s, a) => s + _i(a['total'] ?? a['total_questoes']),
            );
            if (jsonEncode(ordenadas) == jsonEncode(_areas) &&
                (total <= 0 || total == _disponiveis)) {
              return;
            }
            setState(() {
              _areas = ordenadas;
              if (total > 0) _disponiveis = total;
            });
          }),
        );
        final resultados = await Future.wait<Object?>([
          areasFuture,
          uid == null
              ? Future<(Map<String, dynamic>, bool)>.value((
                  <String, dynamic>{},
                  false,
                ))
              : tentar<(Map<String, dynamic>, bool)>(() async {
                  final d = await db.rpc('questoes_desempenho');
                  return (
                    d is Map
                        ? Map<String, dynamic>.from(d)
                        : d is List && d.isNotEmpty
                        ? Map<String, dynamic>.from(d.first as Map)
                        : <String, dynamic>{},
                    true,
                  );
                }, (const {}, false)),
          uid == null
              ? Future<List<Map<String, dynamic>>>.value(const [])
              : tentar<List<Map<String, dynamic>>>(
                  () async => _linhas(
                    await db
                        .from('questoes_cadernos')
                        .select()
                        .eq('user_id', uid)
                        .order('created_at', ascending: false)
                        .limit(100),
                  ),
                  const [],
                ),
          uid == null
              ? Future<List<Map<String, dynamic>>>.value(const [])
              : tentar<List<Map<String, dynamic>>>(
                  () async => _linhas(
                    await db
                        .from('questoes_sessoes_historico')
                        .select()
                        .eq('user_id', uid)
                        .order('data_ultimo_acesso', ascending: false)
                        .limit(30),
                  ),
                  const [],
                ),
          Future<List<Map<String, dynamic>>>.value(const []), // regra 681: desafios escondidos, sem RPC
          uid == null
              ? Future<Map<String, dynamic>?>.value(null)
              : tentar<Map<String, dynamic>?>(() async {
                  final row = await db
                      .from('questoes_lembretes')
                      .select()
                      .eq('user_id', uid)
                      .maybeSingle();
                  return row == null ? null : Map<String, dynamic>.from(row);
                }, null),
          uid == null
              ? Future<List<Map<String, dynamic>>>.value(const [])
              : tentar<List<Map<String, dynamic>>>(
                  () async => _linhas(
                    await db
                        .from('location_reminders')
                        .select('id,label,address,radius_m,active')
                        .eq('user_id', uid)
                        .limit(50),
                  ),
                  const [],
                ),
        ]);
        areas = resultados[0] as List<Map<String, dynamic>>;
        final desempenhoResultado =
            resultados[1] as (Map<String, dynamic>, bool);
        desempenho = desempenhoResultado.$1;
        desempenhoCarregado = desempenhoResultado.$2;
        cadernos = resultados[2] as List<Map<String, dynamic>>;
        historico = resultados[3] as List<Map<String, dynamic>>;
        desafios = resultados[4] as List<Map<String, dynamic>>;
        lembrete = resultados[5] as Map<String, dynamic>?;
        lembretesLocal = resultados[6] as List<Map<String, dynamic>>;
      }
      if (areas.isEmpty) {
        try {
          areas = (await _gateway.areasQuestoes())
              .map((n) => <String, dynamic>{'area': n})
              .toList();
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'questoes_prime_pagina');
        }
      }
      // Reserva honesta sem chave no preview: nomes das areas, sem contagem
      // inventada. Com banco, a RPC questoes_areas traz total real por area.
      if (areas.isEmpty) {
        areas = [for (final a in _areasReservaQuestoes) Map.of(a)];
      }
      final totalAreas = areas.fold<int>(
        0,
        (s, a) => s + _i(a['total'] ?? a['total_questoes']),
      );
      if (totalAreas > 0) {
        // Leitura real do banco ao logar/com chave substitui a reserva.
        disponiveis = totalAreas;
        await prefs.setInt('questoes_banco_total_cache_v1', disponiveis);
        unawaited(
          prefs.setString('questoes_areas_cache_v1', jsonEncode(areas)),
        );
      }
      // Sem total real, disponiveis segue nulo e a tela omite
      // o numero. A reserva datada _totalBancoReservaDatada de
      // _dataTotalBancoReserva nao vira fato na tela.
      // Progresso real por area: questoes_desempenho.por_area traz
      // total respondido e acertos da conta em cada area. Sem login,
      // sem chave ou sem RPC, a barra fica vazia e honesta, sem
      // percentual inventado.
      final desempenhoPorArea = <String, Map<String, dynamic>>{
        for (final a in _linhas(desempenho['por_area']))
          if (_chaveArea(_s(a['area'] ?? a['disciplina'])).isNotEmpty)
            _chaveArea(_s(a['area'] ?? a['disciplina'])): a,
      };
      for (final area in areas) {
        final nome = _s(area['area'] ?? area['disciplina']);
        final progresso = desempenhoPorArea[_chaveArea(nome)];
        final respondidasRpc = _i(
          area['respondidas'] ??
              area['total_respondidas'] ??
              area['respondidas_area'],
        );
        area['respondidas'] = progresso == null
            ? respondidasRpc
            : _i(progresso['respondidas'] ?? progresso['total']);
        area['acertos_area'] = progresso == null
            ? _i(area['acertos'])
            : _i(progresso['acertos']);
      }
      if (cadernos.isEmpty) {
        final locais =
            prefs.getStringList('questoes_cadernos_locais_v1') ?? const [];
        cadernos = locais
            .map((e) {
              try {
                return Map<String, dynamic>.from(jsonDecode(e) as Map);
              } catch (_) {
                return <String, dynamic>{};
              }
            })
            .where((e) => e.isNotEmpty)
            .toList();
      }
      if (!mounted || geracao != _cargaGeracao) return;
      final areasOrdenadas = ordenarAreas(areas);
      setState(() {
        _desempenhoCarregado = desempenhoCarregado;
        // Catalogo igual nao troca a lista: trocar a referencia a
        // cada carga remontava os cards e piscava a tela.
        if (jsonEncode(areasOrdenadas) != jsonEncode(_areas)) {
          _areas = areasOrdenadas;
        }
        _disponiveis = disponiveis;
        _desempenho = desempenho;
        _cadernos = cadernos;
        _historico = historico;
        _desafios = desafios;
        _lembrete = lembrete;
        _lembretesLocal = lembretesLocal;
      });
      // Prefetch das contagens por materia em segundo plano, uma de
      // cada vez com respiro entre elas: quando a pessoa tocar numa
      // materia, o Segmento ja nasce com a quantidade de cada segmento,
      // sem esperar RPC nem agregacao na hora do toque.
      unawaited(_prefetchContagensFiltro());
      if (historico.isEmpty) {
        // Historico local e JSON que pode passar de MB com as questoes das
        // sessoes: decodifica depois, fora da abertura, e so entra se nada
        // mais ocupou o historico nesse meio tempo.
        unawaited(() async {
          await Future<void>.delayed(const Duration(milliseconds: 700));
          final local = await _prefsLista('APP_PRIME_SESSOES_HISTORICO');
          if (mounted &&
              geracao == _cargaGeracao &&
              _historico.isEmpty &&
              local.isNotEmpty) {
            setState(() => _historico = local);
          }
        }());
      }
    } catch (_) {
      // A pagina ja abriu desenhada com cache e reserva. Falha
      // da atualizacao em segundo plano nao apaga nada da tela.
    }
  }

  // ignore: unused_element, regra 681 desafios escondidos, vivo por dentro
  Future<void> _fecharDiasDesafios(List<Map<String, dynamic>> lista) async {
    final db = _db;
    final uid = db?.auth.currentUser?.id;
    if (db == null || uid == null) return;
    final hoje = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    final trilhas = lista.map((d) => _s(d['trilha'])).toSet();
    for (final trilha in trilhas) {
      final ativo = lista.where(
        (d) =>
            _s(d['trilha']) == trilha &&
            _b(d['desbloqueado']) &&
            _s(d['status']) != 'concluido',
      );
      if (ativo.isEmpty) continue;
      final d = ativo.first;
      if (_i(d['respondidas_hoje']) < _i(d['meta_diaria'])) continue;
      try {
        final prog = await db
            .from('questoes_desafios_progresso')
            .select()
            .eq('user_id', uid)
            .eq('desafio_id', d['desafio_id'])
            .maybeSingle();
        if (_s(prog?['ultimo_dia_contado']) == hoje) continue;
        final dias = (_i(prog?['dias_concluidos']) + 1).clamp(
          0,
          _i(d['dias']) == 0 ? 999 : _i(d['dias']),
        );
        await db.from('questoes_desafios_progresso').upsert({
          if (prog?['id'] != null) 'id': prog!['id'],
          'user_id': uid,
          'desafio_id': d['desafio_id'],
          'dias_concluidos': dias,
          'ultimo_dia_contado': hoje,
          'status': dias >= _i(d['dias']) ? 'concluido' : 'ativo',
          'concluido_em': dias >= _i(d['dias'])
              ? DateTime.now().toUtc().toIso8601String()
              : null,
        }, onConflict: 'user_id,desafio_id');
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'questoes_prime_pagina');
      }
    }
  }

  Future<List<QuestaoPrime>> _favoritasQuestoes() async {
    final ids = _favoritas.toList();
    if (ids.isEmpty) return const [];
    final db = _db;
    if (db == null) return const [];
    final porId = <String, QuestaoPrime>{};
    for (var i = 0; i < ids.length; i += 100) {
      final lote = ids.skip(i).take(100).toList();
      // As duas tabelas do lote em paralelo e so com as colunas
      // da sessao, nunca a linha inteira em fila por lote.
      await Future.wait([
        for (final tabela in const ['questoes', 'aprender_blocos'])
          () async {
            try {
              final rows = _linhas(
                await db
                    .from(tabela)
                    .select(
                      tabela == 'questoes'
                          ? colunasQuestaoPrimeEstudos
                          : 'id,payload,resposta_correta',
                    )
                    .inFilter('id', lote),
              );
              for (final q
                  in rows.map(QuestaoPrime.fromJson).where((q) => q.valida)) {
                porId.putIfAbsent(q.id, () => q);
              }
            } catch (erro, stack) {
              registrarErroEstudos(erro, stack, 'questoes_prime_pagina');
            }
          }(),
      ]);
    }
    return [
      for (final id in ids)
        if (porId[id] != null) porId[id]!,
    ];
  }

  Timer? _gravarHistoricoTimer;
  String? _sessaoPendenteId;
  Map<String, dynamic>? _sessaoPendenteAtualizada;

  /// Grava de verdade o que a sessao deixou pendente: JSON do
  /// historico inteiro no aparelho e espelho na conta. So roda
  /// agrupado, nunca a cada resposta ou a cada avancar.
  Future<void> _gravarHistoricoSessaoPendente() async {
    _gravarHistoricoTimer?.cancel();
    _gravarHistoricoTimer = null;
    final id = _sessaoPendenteId;
    final atualizada = _sessaoPendenteAtualizada;
    if (id == null || atualizada == null) return;
    _sessaoPendenteId = null;
    _sessaoPendenteAtualizada = null;
    try {
      await _salvarPrefs('APP_PRIME_SESSOES_HISTORICO', _historico);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'questoes_prime_pagina');
    }
    final db = _db;
    final uid = db?.auth.currentUser?.id;
    if (db != null && uid != null) {
      try {
        await db.from('questoes_sessoes_historico').upsert({
          'sessao_id': id,
          'user_id': uid,
          'data_inicio': atualizada['data_inicio'] ?? atualizada['dataInicio'],
          'data_ultimo_acesso': atualizada['data_ultimo_acesso'],
          'filtro_aplicado':
              atualizada['filtroAplicado'] ?? atualizada['filtro_aplicado'],
          'questoes': atualizada['questoes'],
          'respostas': atualizada['respostas'],
          'idx': atualizada['idx'],
          'streak': atualizada['streak'] ?? 0,
          'contexto': atualizada['contexto'] ?? 'pratica',
        }, onConflict: 'sessao_id,user_id');
      } catch (_) {
        // Espelho local ja gravado; a conta sincroniza na proxima abertura.
      }
    }
  }

  void _atualizarHistoricoSessao(
    String id,
    Map<String, String> respostas,
    int indice,
    bool concluida,
  ) {
    final agora = DateTime.now().toIso8601String();
    var atualizada = <String, dynamic>{};
    final hist = _historico.map((s) {
      if (_s(s['sessao_id'] ?? s['id']) != id) return s;
      final questoes = _linhas(s['questoes']);
      final acertos = questoes.where((q) {
        final qid = _s(q['id']);
        return respostas[qid] != null &&
            respostas[qid] == _s(q['gabarito']).toLowerCase();
      }).length;
      atualizada = {
        ...s,
        'respostas': respostas,
        'idx': indice,
        'dataUltimoAcesso': agora,
        'data_ultimo_acesso': agora,
        'concluida': concluida,
        'acertos': acertos,
        'respondidas': respostas.length,
      };
      return atualizada;
    }).toList();
    if (atualizada.isEmpty) return;
    // Memoria na hora, sem redesenhar a pagina escondida atras
    // da sessao. A gravacao agrupa toques seguidos: antes cada
    // responder e cada avancar codificava o JSON das 30 sessoes
    // com as questoes inteiras e subia a sessao toda de novo,
    // disputando quadro com o feedback e com a proxima questao.
    _historico = hist;
    _sessaoPendenteId = id;
    _sessaoPendenteAtualizada = atualizada;
    _gravarHistoricoTimer?.cancel();
    if (concluida) {
      unawaited(_gravarHistoricoSessaoPendente());
    } else {
      _gravarHistoricoTimer = Timer(
        const Duration(milliseconds: 700),
        () => unawaited(_gravarHistoricoSessaoPendente()),
      );
    }
  }

  Future<void> _praticar(
    FiltroQuestoesPrime filtro, {
    String? rotulo,
    List<QuestaoPrime>? prontas,
    String? sessaoExistenteId,
    Map<String, String> respostasIniciais = const {},
    int indiceInicial = 0,
  }) async {
    if (_abrindo) return;
    setState(() => _abrindo = true);
    final id =
        sessaoExistenteId ?? DateTime.now().millisecondsSinceEpoch.toString();
    var rotaAberta = true;

    // Sessao no historico so nasce com a lista real na mao, e o
    // JSON inteiro com o espelho no banco salvam em segundo
    // plano, nunca segurando a abertura nem o toque.
    void registrarSessao(List<QuestaoPrime> lista) {
      if (lista.isEmpty || !rotaAberta) return;
      final existente = _historico.where(
        (s) => _s(s['sessao_id'] ?? s['id']) == id,
      );
      final sessao = <String, dynamic>{
        if (existente.isNotEmpty) ...existente.first,
        'id': id,
        'sessao_id': id,
        'dataInicio': existente.isNotEmpty
            ? existente.first['dataInicio'] ?? existente.first['data_inicio']
            : DateTime.now().toIso8601String(),
        'data_inicio': existente.isNotEmpty
            ? existente.first['data_inicio'] ?? existente.first['dataInicio']
            : DateTime.now().toIso8601String(),
        'dataUltimoAcesso': DateTime.now().toIso8601String(),
        'data_ultimo_acesso': DateTime.now().toIso8601String(),
        'filtroAplicado':
            rotulo ??
            [
              filtro.area,
              if (filtro.segmentos.isNotEmpty) filtro.segmentos.join(', '),
              if (filtro.disciplinas.isNotEmpty) filtro.disciplinas.join(', '),
              if (filtro.modo == 'revisar') 'Revisão de erros',
              if (filtro.modo == 'novas') 'Questões novas',
              if (filtro.modo == 'favoritas' ||
                  filtro.status.contains('favoritas'))
                'Favoritas',
              '${lista.length} questões',
            ].where((e) => _s(e).isNotEmpty).join(' · '),
        'filtro_aplicado': rotulo ?? 'Questões',
        'questoes': lista.map(_questaoJson).toList(),
        'respostas': respostasIniciais,
        'idx': indiceInicial,
        'streak': existente.isNotEmpty ? existente.first['streak'] ?? 0 : 0,
        'contexto': 'pratica',
        'filtro': filtro.toJson(),
        'concluida': false,
        'respondidas': respostasIniciais.length,
      };
      final hist = [
        sessao,
        ..._historico.where((s) => _s(s['sessao_id'] ?? s['id']) != id),
      ].take(30).toList();
      _historico = hist;
      unawaited(() async {
        try {
          await _salvarPrefs('APP_PRIME_SESSOES_HISTORICO', hist);
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'questoes_prime_pagina');
        }
        final db = _db;
        final uid = db?.auth.currentUser?.id;
        if (db != null && uid != null) {
          try {
            await db
                .from('questoes_sessoes_historico')
                .upsert({
                  'sessao_id': id,
                  'user_id': uid,
                  'data_inicio': sessao['data_inicio'],
                  'data_ultimo_acesso': sessao['data_ultimo_acesso'],
                  'filtro_aplicado': sessao['filtroAplicado'],
                  'questoes': sessao['questoes'],
                  'respostas': respostasIniciais,
                  'idx': indiceInicial,
                  'streak': sessao['streak'] ?? 0,
                  'contexto': sessao['contexto'] ?? 'pratica',
                }, onConflict: 'sessao_id,user_id')
                .timeout(const Duration(seconds: 10));
          } catch (erro, stack) {
            registrarErroEstudos(erro, stack, 'questoes_prime_pagina');
          }
        }
      }());
    }

    Future<List<QuestaoPrime>> buscar() async {
      final bruta = filtro.modo == 'favoritas'
          ? await _favoritasQuestoes()
          : await _gateway.questoes(filtro);
      final vistos = <String>{};
      final lista = bruta.where((q) => q.valida && vistos.add(q.id)).toList();
      registrarSessao(lista);
      return lista;
    }

    // A busca dispara no toque e roda durante a contagem 3, 2, 1.
    // Antes o toque esperava a busca inteira na pagina, com o
    // botao em carregando, e so depois a contagem comecava: os
    // dois tempos somavam. Agora vale o maior dos dois.
    Future<List<QuestaoPrime>>? primeiraBusca;
    if (prontas == null) {
      primeiraBusca = buscar();
      // Se a pessoa voltar durante a contagem, o erro da busca
      // nao fica sem dono. A sessao continua recebendo o mesmo
      // resultado quando ela monta depois do Ja.
      unawaited(primeiraBusca.then((_) {}, onError: (_) {}));
    } else {
      final vistos = <String>{};
      registrarSessao(
        prontas.where((q) => q.valida && vistos.add(q.id)).toList(),
      );
    }
    try {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ContagemInicioPraticar(
            titulo: 'Questões',
            cor: corPrincipal,
            filho: TelaQuestoesPrime(
              praticar: widget.praticar,
              gateway: widget.gateway,
              iniciais: prontas,
              carregarIniciais: prontas == null
                  ? () {
                      final busca = primeiraBusca;
                      primeiraBusca = null;
                      return busca ?? buscar();
                    }
                  : null,
              favoritasIniciais: _favoritas,
              filtroInicial: filtro,
              respostasIniciais: respostasIniciais,
              indiceInicial: indiceInicial,
              aoAtualizarSessao: (respostas, indice, concluida) {
                _atualizarHistoricoSessao(id, respostas, indice, concluida);
              },
            ),
          ),
        ),
      );
      rotaAberta = false;
      // Grava o que a sessao deixou pendente antes de reler tudo,
      // para a releitura nao passar por cima da ultima resposta.
      await _gravarHistoricoSessaoPendente();
      await _carregar();
    } finally {
      rotaAberta = false;
      if (mounted) setState(() => _abrindo = false);
    }
  }

  /// Reserva paginada da RPC, somente das disciplinas escolhidas.
  /// Antes baixava ate 40.000 linhas de todas as materias e agregava
  /// na thread da tela, disputando quadro com o toque em Assuntos.
  /// Direito Penal inteiro tem 2.059 linhas no banco conferido em
  /// 2026-12-24, entao tres paginas resolvem sem travar a interface.
  Future<List<Map<String, dynamic>>> _linhasQuestoesParaContagens(
    SupabaseClient db,
    List<String> disciplinas,
  ) {
    final chave = jsonEncode(disciplinas);
    return _linhasFiltroCache.putIfAbsent(chave, () async {
      try {
        final linhas = <Map<String, dynamic>>[];
        const pagina = 1000;
        const teto = 6000;
        for (var inicio = 0; inicio < teto; inicio += pagina) {
          final lote = _linhas(
            await db
                .from('questoes')
                .select(
                  'disciplina,assunto,tema_central,banca,ano,cargo,nivel,orgao,prova',
                )
                .inFilter('disciplina', disciplinas)
                .order('id')
                .range(inicio, inicio + pagina - 1)
                .timeout(const Duration(seconds: 8)),
          );
          linhas.addAll(lote);
          if (lote.length < pagina) break;
        }
        return linhas;
      } catch (_) {
        _linhasFiltroCache.remove(chave);
        rethrow;
      }
    });
  }

  String _chaveContagensFiltro(
    List<String> segmentos,
    List<String> disciplinas,
    List<String> materias,
    List<String> assuntos,
    List<int> anos,
    List<String> bancas,
  ) => jsonEncode([segmentos, disciplinas, materias, assuntos, anos, bancas]);

  /// Contagem ja pronta para a gaveta nascer com numero, sem esperar
  /// rede: vale a combinacao inicial da materia tocada ou do filtro
  /// geral. Sem cache, devolve vazio e a gaveta busca como antes.
  Map<String, dynamic> _contagensIniciaisFiltro(String? areaFixa) {
    final chave = _chaveContagensFiltro(
      const [],
      areaFixa == null ? const [] : [areaFixa],
      const [],
      const [],
      const [],
      const [],
    );
    return _contagensFiltroCache[chave] ?? const {};
  }

  Timer? _salvarContagensTimer;

  void _agendarSalvarContagensFiltroCache() {
    // Prefetch aquece materia por materia: salvar o cache inteiro a
    // cada uma codificava JSON repetido na thread da tela.
    _salvarContagensTimer?.cancel();
    _salvarContagensTimer = Timer(
      const Duration(milliseconds: 900),
      () => unawaited(_salvarContagensFiltroCache()),
    );
  }

  Future<void> _salvarContagensFiltroCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // So as combinacoes iniciais, geral e por materia, vao para o
      // aparelho: sao as que precisam nascer prontas no Segmento.
      final iniciais = <String, Map<String, dynamic>>{
        for (final e in _contagensFiltroCache.entries)
          if (e.key.startsWith('[[],')) e.key: e.value,
      };
      await prefs.setString(
        'questoes_filtro_contagens_cache_v3',
        jsonEncode({
          for (final e in iniciais.entries)
            e.key: {
              ...e.value,
              if (e.value['assuntos'] is Map &&
                  (e.value['assuntos'] as Map).length > 1000)
                'assuntos': <String, dynamic>{},
            },
        }),
      );
    } catch (_) {
      // Sem salvar, o cache em memoria continua valendo nesta abertura.
    }
  }

  /// Aquece as contagens do filtro geral e de cada materia, uma de
  /// cada vez com respiro, depois que a pagina ja abriu. Nunca segura
  /// a tela nem a transicao: e trabalho de fundo com pausa entre
  /// materias, e combinacao ja em cache nao busca de novo.
  Future<void> _prefetchContagensFiltro() async {
    if (_prefetchContagensRodando) return;
    _prefetchContagensRodando = true;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      // Sao 141 disciplinas no banco. Aquecer todas disparava 142
      // RPCs de varredura e disputava rede e banco com o filtro da
      // pessoa. So o provavel proximo passo aquece: o geral e as
      // 3 materias da frente. O resto nasce do cache do aparelho
      // e revalida no toque, com a contagem pronta na tela.
      final materias = <String?>[
        null,
        for (final a in _areas.take(3))
          if (_s(a['area'] ?? a['disciplina']).isNotEmpty)
            _s(a['area'] ?? a['disciplina']),
      ];
      for (final materia in materias) {
        if (!mounted) return;
        final disciplinas = materia == null ? <String>[] : [materia];
        // Mesmo com cache da abertura anterior, atualiza em segundo
        // plano: a tela mostra o numero pronto na hora e o numero
        // novo entra por cima quando chega, sem apagar o antigo.
        // atualizar true e o prazo do cache: sem ele a contagem
        // da primeira abertura ficava para sempre.
        await _contagensFiltroQuestoes(
          const [],
          disciplinas,
          const [],
          const [],
          const [],
          const [],
          atualizar: true,
        );
        await Future<void>.delayed(const Duration(milliseconds: 350));
      }
    } finally {
      _prefetchContagensRodando = false;
    }
  }

  /// Contagens com cache e voo unico: combinacao repetida devolve na
  /// hora a contagem pronta e duas aberturas ao mesmo tempo esperam a
  /// mesma busca, nunca duas RPCs iguais disputando com a transicao.
  Future<Map<String, dynamic>> _contagensFiltroQuestoes(
    List<String> segmentos,
    List<String> disciplinas,
    List<String> materias,
    List<String> assuntos,
    List<int> anos,
    List<String> bancas, {
    bool atualizar = false,
  }) {
    final chave = _chaveContagensFiltro(
      segmentos,
      disciplinas,
      materias,
      assuntos,
      anos,
      bancas,
    );
    final pronta = _contagensFiltroCache[chave];
    if (pronta != null &&
        pronta.isNotEmpty &&
        (!atualizar || _contagensFrescasNestaAbertura.contains(chave))) {
      return Future.value(pronta);
    }
    final emVoo = _contagensFiltroEmVoo[chave];
    if (emVoo != null) return emVoo;
    final busca =
        _buscarContagensFiltroQuestoes(
          segmentos,
          disciplinas,
          materias,
          assuntos,
          anos,
          bancas,
        ).then((data) {
          _contagensFiltroEmVoo.remove(chave);
          if (data.isNotEmpty) {
            _contagensFiltroCache[chave] = data;
            _contagensFrescasNestaAbertura.add(chave);
            if (segmentos.isEmpty &&
                materias.isEmpty &&
                assuntos.isEmpty &&
                bancas.isEmpty) {
              _agendarSalvarContagensFiltroCache();
            }
          }
          return data;
        });
    _contagensFiltroEmVoo[chave] = busca;
    return busca;
  }

  /// Contagens da gaveta: RPC primeiro. Sem RPC, agrega direto da tabela
  /// questoes, entao assuntos, bancas e anos da disciplina selecionada
  /// aparecem de verdade, sem opcao inventada.
  Future<Map<String, dynamic>> _buscarContagensFiltroQuestoes(
    List<String> segmentos,
    List<String> disciplinas,
    List<String> materias,
    List<String> assuntos,
    List<int> anos,
    List<String> bancas,
  ) async {
    final fonte = widget.carregarContagensFiltro;
    if (fonte != null) {
      return fonte(segmentos, disciplinas, materias, assuntos, anos, bancas);
    }
    final db = _db;
    if (db == null) return const {};
    try {
      final data = await db
          .rpc(
            'questoes_filtro_counts',
            params: {
              '_segmentos': segmentos.isEmpty ? null : segmentos,
              '_disciplinas': disciplinas.isEmpty ? null : disciplinas,
              '_materias': materias.isEmpty ? null : materias,
              '_assuntos': assuntos.isEmpty ? null : assuntos,
              '_anos': anos.isEmpty ? null : anos,
              '_bancas': bancas.isEmpty ? null : bancas,
            },
          )
          .timeout(const Duration(seconds: 8));
      final mapa = data is Map
          ? Map<String, dynamic>.from(data)
          : data is List && data.isNotEmpty && data.first is Map
          ? Map<String, dynamic>.from(data.first as Map)
          : const <String, dynamic>{};
      if (mapa.isNotEmpty) return mapa;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'questoes_filtro_counts');
      // RPC ausente ou com erro cai na agregacao direta abaixo.
    }
    if (disciplinas.isEmpty) return const {};
    try {
      final linhas = await _linhasQuestoesParaContagens(db, disciplinas);
      if (linhas.isEmpty) return const {};
      return contagensFiltroQuestoesPrime(
        linhas,
        segmentos: segmentos,
        disciplinas: disciplinas,
        materias: materias,
        assuntos: assuntos,
        anos: anos,
        bancas: bancas,
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'questoes_contagens_fallback');
      return const {};
    }
  }

  Future<FiltroQuestoesPrime?> _filtroSheet({
    String? areaFixa,
    FiltroQuestoesPrime? inicial,
  }) {
    // Igual ao APP.PRIME (QuestoesFiltroSheet.tsx): gaveta entra da direita
    // para a esquerda, tela completa, passos numerados e selecoes proprias.
    // Nao usa folha de baixo para cima.
    return showGeneralDialog<FiltroQuestoesPrime>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Fechar filtros',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (c, _, __) => _FiltroQuestoesGaveta(
        areaFixa: areaFixa,
        inicial: inicial,
        areas: _areas,
        totalBanco: _disponiveis,
        // Nasce com a contagem pronta do cache e atualiza por cima em
        // segundo plano, sem apagar numero nem destravar segmento
        // zerado enquanto a contagem nova nao chega.
        contagensIniciais: inicial == null
            ? _contagensIniciaisFiltro(areaFixa)
            : const {},
        carregarContagens:
            (segmentos, disciplinas, materias, assuntos, anos, bancas) =>
                _contagensFiltroQuestoes(
                  segmentos,
                  disciplinas,
                  materias,
                  assuntos,
                  anos,
                  bancas,
                  atualizar: true,
                ),
      ),
      transitionBuilder: (c, anim, _, child) {
        final curva = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(curva),
          child: child,
        );
      },
    );
  }

  Future<void> _filtroRapido({String? area}) async {
    if (_abrindoFiltro || _abrindo) return;
    _abrindoFiltro = true;
    try {
      final filtro = await _filtroSheet(areaFixa: area);
      if (filtro != null) await _praticar(filtro);
    } finally {
      _abrindoFiltro = false;
    }
  }

  // Area tocada abre a escolha, ordem de Mason em 2026-12-21: Trilhas
  // ou Filtro, igual Flashcards. Antes caia direto no filtro.
  void _modalAreaQuestao(Map<String, dynamic> area) {
    final nome = _s(area['area'] ?? area['disciplina']);
    final total = _i(area['total'] ?? area['total_questoes']);
    final respondidas = _i(area['respondidas']);
    // Provavel proximo passo aquece enquanto a escolha esta
    // aberta: Trilhas e Filtro usam a mesma contagem da area.
    unawaited(
      _contagensFiltroQuestoes(
        const [],
        [nome],
        const [],
        const [],
        const [],
        const [],
      ).then((_) {}, onError: (_) {}),
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corFundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Icon(_iconeArea(nome), size: 44, color: const Color(0xFFFB7185)),
              const SizedBox(height: 12),
              Text(
                nome,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                total > 0
                    ? '${_fmt(total)} questões · ${_fmt(respondidas)} respondidas'
                    : 'Questões desta área no banco',
                style: const TextStyle(color: corMutedTexto),
              ),
              const SizedBox(height: 24),
              _linhaAcaoAreaQuestao(
                Icons.route_outlined,
                const Color(0xFFFB7185),
                'Trilhas',
                'Assuntos em ordem, bolinha, estrelas e porcentagem',
                () {
                  Navigator.pop(context);
                  _abrirTrilhaQuestao(area);
                },
                chave: 'questoes-area-trilhas',
              ),
              const SizedBox(height: 12),
              _linhaAcaoAreaQuestao(
                Icons.filter_alt_outlined,
                const Color(0xFFF59E0B),
                'Filtro',
                'Escolha segmento, assuntos, status e quantidade',
                () {
                  Navigator.pop(context);
                  _filtroRapido(area: nome);
                },
                chave: 'questoes-area-filtro',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linhaAcaoAreaQuestao(
    IconData icone,
    Color cor,
    String titulo,
    String sub,
    VoidCallback onTap, {
    required String chave,
  }) => InkWell(
    key: Key(chave),
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: corFundoPraticar,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: corBordaPraticar),
      ),
      child: Row(
        children: [
          Icon(icone, color: cor, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(fontWeight: FontWeight.w400),
                ),
                Text(
                  sub,
                  style: const TextStyle(color: corMutedTexto, fontSize: 12),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: corMutedTexto),
        ],
      ),
    ),
  );

  Future<void> _abrirTrilhaQuestao(Map<String, dynamic> area) async {
    final nome = _s(area['area'] ?? area['disciplina']);
    final totalArea = _i(area['total'] ?? area['total_questoes']);
    // A rota abre no toque com esqueleto e as etapas entram no
    // mesmo lugar. Antes o toque fechava a folha e nada
    // acontecia ate a contagem voltar, ate 8s de RPC ou mais
    // na agregacao de reserva, parecendo travamento.
    final carregando = _etapasTrilhaQuestao(nome, totalArea);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            FutureBuilder<
              (List<EtapaTrilhaPraticar>, Map<String, List<String>>)
            >(
              future: carregando,
              builder: (context, snapshot) {
                final dados = snapshot.data;
                if (dados == null) {
                  return Scaffold(
                    backgroundColor: corFundo,
                    body: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'Voltar',
                                  onPressed: () =>
                                      Navigator.maybePop(context),
                                  icon: const Icon(Icons.arrow_back),
                                ),
                                Expanded(
                                  child: Text(
                                    'Trilhas · $nome',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            const Padding(
                              padding: EdgeInsets.only(left: 12),
                              child: EsqueletoListaEstudos(linhas: 6),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
                final (etapas, assuntosPorEtapa) = dados;
                return TelaTrilhaPraticar(
                  titulo: 'Trilhas · $nome',
                  subtitulo:
                      'Siga as etapas nesta ordem. Acertou tudo, 3 estrelas.',
                  cor: const Color(0xFFE11D48),
                  chaveProgresso: 'trilha_questoes_${_chaveArea(nome)}_v1',
                  etapas: etapas,
                  rotuloItem: 'questões',
                  onEtapa: (etapa) async {
                    await _praticar(
                      FiltroQuestoesPrime(
                        area: nome,
                        disciplinas: [nome],
                        assuntos: assuntosPorEtapa[etapa.id] ?? const [],
                        quantidade: etapa.total < 20 ? etapa.total : 20,
                      ),
                      rotulo: 'Trilha · $nome · ${etapa.titulo}',
                    );
                    if (_historico.isEmpty) return null;
                    final sessao = _historico.first;
                    final respostas = sessao['respostas'];
                    final feitos = respostas is Map ? respostas.length : 0;
                    if (feitos == 0) return null;
                    return ResultadoEtapaTrilha(
                      feitos: feitos,
                      acertos: _i(sessao['acertos']),
                    );
                  },
                );
              },
            ),
      ),
    );
  }

  Future<(List<EtapaTrilhaPraticar>, Map<String, List<String>>)>
  _etapasTrilhaQuestao(String nome, int totalArea) async {
    var etapas = <EtapaTrilhaPraticar>[];
    final assuntosPorEtapa = <String, List<String>>{};
    try {
      final counts = await _contagensFiltroQuestoes(
        const [],
        [nome],
        const [],
        const [],
        const [],
        const [],
      );
      final assuntos = counts['assuntos'];
      if (assuntos is Map) {
        final principais = <String, int>{};
        for (final e in assuntos.entries) {
          final bruto = _s(e.key);
          final principal = bruto.split(' > ').first.trim();
          if (principal.isEmpty) continue;
          principais[principal] = (principais[principal] ?? 0) + _i(e.value);
          assuntosPorEtapa.putIfAbsent(principal, () => []).add(bruto);
        }
        // Regra 568: trilha em ordem crescente do assunto ou
        // artigo, nunca pela quantidade de questoes.
        int numeroAssunto(String t) =>
            int.tryParse(RegExp(r'(\d+)').firstMatch(t)?.group(1) ?? '') ??
            1 << 30;
        final ordenados = principais.entries.toList()
          ..sort((a, b) {
            final c = numeroAssunto(a.key).compareTo(numeroAssunto(b.key));
            return c != 0 ? c : a.key.compareTo(b.key);
          });
        etapas = [
          for (final e in ordenados)
            if (e.value > 0)
              EtapaTrilhaPraticar(
                id: e.key,
                titulo: e.key,
                subtitulo: 'Etapa de questões deste assunto',
                capitulo:
                    RegExp(
                      r'^(cap[ií]tulo|t[ií]tulo)[^·:]*',
                      caseSensitive: false,
                    ).firstMatch(e.key)?.group(0)?.trim() ??
                    '',
                total: e.value,
              ),
        ];
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'questoes_trilha');
    }
    if (etapas.isEmpty && totalArea > 0) {
      // Sem assunto do banco, a trilha anda em etapas de 20 questões
      // da área, nunca inventando assunto.
      final quantas = (totalArea / 20).ceil();
      etapas = [
        for (var i = 0; i < quantas; i++)
          EtapaTrilhaPraticar(
            id: 'etapa-${i + 1}',
            titulo: 'Etapa ${i + 1}',
            subtitulo: 'Questões da área em ordem',
            total: i == quantas - 1 ? totalArea - i * 20 : 20,
          ),
      ];
    }
    return (etapas, assuntosPorEtapa);
  }

  Widget _hero() {
    final total = _i(_desempenho['total']);
    final acertos = _i(_desempenho['acertos']);
    final pct = total == 0
        ? 0
        : (acertos.clamp(0, total) * 100 / total).round();
    Widget stat(
      String rotulo,
      String valor,
      VoidCallback fn, {
      Color cor = Colors.white,
    }) => Expanded(
      child: InkWell(
        onTap: fn,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        rotulo,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 14,
                    color: Colors.white54,
                  ),
                ],
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  valor,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: cor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE11D48), Color(0xFFBE123C), Color(0xFF881337)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FractionallySizedBox(
                    widthFactor: .44,
                    child: Image.asset(
                      'assets/images/praticar/praticar-questoes.webp',
                      cacheWidth: 360,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                      alignment: Alignment.bottomRight,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Row(
                  children: [
                    // Circulo direto sobre o painel, sem quadrado atras, regra 529.
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 64,
                            height: 64,
                            child: CircularProgressIndicator(
                              value: pct / 100,
                              strokeWidth: 4.5,
                              color: Colors.white,
                              backgroundColor: Colors.white24,
                            ),
                          ),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$pct%',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              const Text(
                                'ACERTO',
                                style: TextStyle(
                                  fontSize: 7,
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFFFECDD3),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 48),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'QUESTÕES',
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 24,
                                  height: 1.05,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                            const FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'COMENTADAS',
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 24,
                                  height: 1.05,
                                  fontWeight: FontWeight.w300,
                                  color: Color(0xFFFECDD3),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Resolva, entenda o erro e fixe o conteúdo.',
                              maxLines: 2,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Container(
            decoration: const BoxDecoration(
              color: Colors.black45,
              border: Border(top: BorderSide(color: Colors.white12)),
            ),
            child: Row(
              children: [
                stat(
                  'RESPONDIDAS',
                  _desempenhoCarregado ? _fmt(total) : '...',
                  _historicoPagina,
                ),
                stat(
                  'TAXA DE ACERTO',
                  _desempenhoCarregado ? '$pct%' : '...',
                  _desempenhoPagina,
                  cor: const Color(0xFFFB7185),
                ),
                stat(
                  'BANCO TOTAL',
                  _disponiveis == null ? '...' : _fmt(_disponiveis!),
                  _desempenhoPagina,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Atalho no padrao unico do Pratique e fixe, regra 538, mesmo
  // tamanho e desenho de Flashcards, icone na cor da funcao.
  Widget _atalho(
    String titulo,
    IconData icone,
    VoidCallback onTap,
  ) => AtalhoPraticarEstudos(
    key: Key(
      'questoes-atalho-${normalizarTextoBuscaEstudos(titulo).replaceAll(' ', '-')}',
    ),
    titulo: titulo,
    icone: Icon(icone, size: 28, color: const Color(0xFFFB7185)),
    onTap: onTap,
  );

  // Card de area no padrao unico, regra 538: icone solto na cor da
  // materia sem quadrado atras, porcentagem e barra no vermelho da
  // funcao, linha de progresso inteira sem o Ver temas cortado.
  Widget _cardAreaQuestao(
    Map<String, dynamic> area, {
    VoidCallback? onTapCard,
    String? tituloLei,
    bool compacto = false,
    // Regra 637: nas categorias, Codigos, Estatutos e
    // irmas, o botao e Acessar e abre a lei nos titulos,
    // nao Continuar praticando direto.
    bool acessarTitulos = false,
    // Mesma materia aparece em Leis mais cobradas, na escolha
    // da categoria e em Materias ao mesmo tempo. Sem sufixo,
    // barra, porcentagem e botao repetem a mesma chave na
    // arvore e nenhum finder sabe qual card e qual.
    String sufixoChave = '',
  }) {
    final total = _i(area['total'] ?? area['total_questoes']);
    final respondidas = _i(area['respondidas']);
    final fracao = total == 0
        ? 0.0
        : (respondidas / total).clamp(0.0, 1.0).toDouble();
    final percentual = (fracao * 100).round();
    final nome = _s(area['area'] ?? area['disciplina']);
    return CardAreaPraticarEstudos(
      compacto: compacto,
      titulo: tituloLei ?? nome,
      icone: _iconeArea(nome),
      corIcone: corAreaFlashcard(nome),
      corFuncao: const Color(0xFFFB7185),
      linhaProgresso: total > 0
          ? '${_fmt(respondidas)} de ${_fmt(total)} respondidas'
          : respondidas > 0
          ? '${_fmt(respondidas)} respondidas · total aguardando banco'
          : 'Progresso aguardando banco',
      percentual: total > 0 ? '$percentual%' : '-%',
      chavePercentual: Key(
        'questoes-progresso-percentual-${_chaveArea(nome)}$sufixoChave',
      ),
      chaveBarra: Key('questoes-progresso-${_chaveArea(nome)}$sufixoChave'),
      fracao: fracao,
      semanticaProgresso: total > 0
          ? 'Progresso em $nome: $respondidas de $total questões respondidas, $percentual por cento'
          : respondidas > 0
          ? 'Progresso em $nome: $respondidas questões respondidas, total aguardando dados do banco'
          : 'Progresso em $nome aguardando dados do banco',
      onTap: onTapCard ?? () => _modalAreaQuestao(area),
      acao: _botaoAreaQuestao(
        area,
        acessarTitulos: acessarTitulos,
        sufixoChave: sufixoChave,
      ),
    );
  }

  // Acao da lista de areas no padrao unico, regra 538: pilula na
  // cor da funcao, rotulo nascendo do progresso real.
  Widget _botaoAreaQuestao(
    Map<String, dynamic> area, {
    bool acessarTitulos = false,
    String sufixoChave = '',
  }) {
    final nome = _s(area['area'] ?? area['disciplina']);
    final total = _i(area['total'] ?? area['total_questoes']);
    final respondidas = _i(area['respondidas']);
    final rotulo = acessarTitulos
        ? 'Acessar'
        : total > 0 && respondidas >= total
        ? 'Revisar'
        : respondidas > 0
        ? 'Continuar'
        : 'Praticar';
    // Botao da lista pratica direto em 1 toque, regra 553. Tocar no
    // card continua abrindo Trilhas ou Filtro, no maximo 2 cliques.
    return BotaoAreaPraticarEstudos(
      key: Key('questoes-area-iniciar-${_chaveArea(nome)}$sufixoChave'),
      rotulo: rotulo,
      cor: corQuestoesEstudos,
      onTap: () {
        if (_abrindo) return;
        if (acessarTitulos) {
          _abrirTrilhaQuestao(area);
          return;
        }
        _praticar(
          FiltroQuestoesPrime(
            disciplinas: [nome],
            modo: _modoRapidoQuestoes == 'todos'
                ? 'sortear'
                : _modoRapidoQuestoes,
            novas: _modoRapidoQuestoes == 'novas',
          ),
          rotulo: nome,
        );
      },
    );
  }

  // Leis mais cobradas, regra 571: area juridica do banco
  // ligada a lei principal dela, ordem pela contagem real de
  // questoes da area, nome completo da lei e posicao do
  // ranking compartilhado. Area sem lei principal fica so em
  // Materias, nada inventado.
  String? _slugLeiAreaQuestao(String nome) {
    final n = _normalizarNomeArea(nome);
    const mapa = <String, String>{
      'direito constitucional': 'cf',
      'direito civil': 'cc',
      'direito processual civil': 'cpc',
      'direito tributario': 'ctn',
      'direito administrativo': 'lei-servidor',
      'direito processual penal': 'cpp',
      'direito do trabalho': 'clt',
      'direito empresarial': 'lei-sa',
      'direito penal': 'cp',
      'direito previdenciario': 'lei-beneficios',
      'direito financeiro e economico': 'lei-lrf',
      'direitos humanos': 'cadh',
      'direito ambiental': 'lei-meio-ambiente',
      'direito processual do trabalho': 'clt',
      'direito do consumidor': 'cdc',
      'etica profissional': 'estatuto-oab',
      'direito eleitoral': 'ce',
      'eca': 'estatuto-eca',
      'legislacao de transito': 'ctb',
      'direito notarial e registral': 'lei-registros-publicos',
      'direito internacional': 'cadh',
      'direito da crianca e do adolescente': 'estatuto-eca',
      'estatuto da pessoa idosa': 'estatuto-idoso',
      'direito agrario': 'estatuto-terra',
      'direito digital e lgpd': 'lei-lgpd',
      'direito municipal': 'estatuto-cidade',
      'direito imobiliario': 'lei-inquilinato',
      'direito da saude': 'lsus',
      'direito maritimo e aeronautico': 'cba',
    };
    return mapa[n];
  }

  void _invalidarMemoAreas() {
    if (!identical(_areasMemoFonte, _areas) ||
        _areasMemoBusca != _buscaAreas) {
      _areasMemoFonte = _areas;
      _areasMemoBusca = _buscaAreas;
      _areasVisiveisMemo = null;
      _leisMemo = null;
      _decksMemo = null;
    }
  }

  List<Map<String, dynamic>> _leisMaisCobradasQuestoes() {
    _invalidarMemoAreas();
    final pronta = _leisMemo;
    if (pronta != null) return pronta;
    final busca = _normalizarNomeArea(_buscaAreas);
    final leis =
        [
          for (final a in _areas)
            if (_slugLeiAreaQuestao(_s(a['area'] ?? a['disciplina'])) != null &&
                (busca.isEmpty ||
                    _normalizarNomeArea(
                      nomeCompletoLeiEstudos(
                        _slugLeiAreaQuestao(_s(a['area'] ?? a['disciplina']))!,
                        '',
                      ),
                    ).contains(busca) ||
                    _normalizarNomeArea(_s(a['area'] ?? a['disciplina']))
                        .contains(busca)))
              a,
        ]..sort((a, b) {
          final totalA = _i(a['total'] ?? a['total_questoes']);
          final totalB = _i(b['total'] ?? b['total_questoes']);
          final c = totalB.compareTo(totalA);
          if (c != 0) return c;
          return compararLeisMaisCobradasEstudos(
            _slugLeiAreaQuestao(_s(a['area'] ?? a['disciplina']))!,
            '',
            _slugLeiAreaQuestao(_s(b['area'] ?? b['disciplina']))!,
            '',
          );
        });
    return _leisMemo = leis;
  }

  // Materias da busca, na ordem que ja veio do banco, maior
  // contagem primeiro. Sem alternancia abaixo da busca, regra 553.
  List<Map<String, dynamic>> _areasVisiveisQuestoes() {
    _invalidarMemoAreas();
    final pronta = _areasVisiveisMemo;
    if (pronta != null) return pronta;
    final busca = _normalizarNomeArea(_buscaAreas);
    if (busca.isEmpty) return _areasVisiveisMemo = _areas;
    return _areasVisiveisMemo = [
      for (final a in _areas)
        if (_normalizarNomeArea(_s(a['area'] ?? a['disciplina']))
            .contains(busca))
          a,
    ];
  }

  // Deck de leis do carrossel, regra 553: soma real das areas do
  // grupo, progresso respondidas sobre total e acerto da conta.
  // Grupo sem area no banco nasce honesto, sem contagem inventada.
  Map<String, dynamic> _deckQuestoes(
    String titulo,
    bool Function(String nome) entra,
  ) {
    final areas = [
      for (final a in _areas)
        if (entra(_s(a['area'] ?? a['disciplina']))) a,
    ];
    int soma(String chave) => areas.fold(0, (t, a) => t + _i(a[chave]));
    final total = areas.fold<int>(
      0,
      (t, a) => t + _i(a['total'] ?? a['total_questoes']),
    );
    return {
      'titulo': titulo,
      'disciplinas': [for (final a in areas) _s(a['area'] ?? a['disciplina'])],
      'total': total,
      'respondidas': soma('respondidas'),
      'acertos': soma('acertos_area'),
    };
  }

  List<Map<String, dynamic>> _decksQuestoes() {
    _invalidarMemoAreas();
    final pronta = _decksMemo;
    if (pronta != null) return pronta;
    bool tem(String nome, List<String> partes) =>
        partes.any(_normalizarNomeArea(nome).contains);
    bool estatuto(String n) => tem(n, [
      'eca',
      'crianca e do adolescente',
      'pessoa idosa',
      'pessoa com deficiencia',
    ]);
    bool penais(String n) => tem(n, [
      'legislacao extravagante',
      'direito penal comum',
      'lei penal especial',
      'leis penais especiais',
    ]);
    bool oab(String n) => tem(n, ['etica profissional', 'estatuto da oab']);
    // Regra 566: sem Jurisprudencia, Sumulas ja sao a
    // jurisprudencia. Predicados exclusivos por prioridade para
    // nao contar a mesma area em dois decks.
    return _decksMemo = [
      _deckQuestoes('Constituição', (n) => tem(n, ['constitucional'])),
      _deckQuestoes(
        'Códigos',
        (n) =>
            !tem(n, ['constitucional']) &&
            !penais(n) &&
            tem(n, [
              'penal',
              'civil',
              'trabalho',
              'tributario',
              'consumidor',
              'eleitoral',
              'militar',
              'empresarial',
              'transito',
              'processual',
            ]),
      ),
      _deckQuestoes('Estatutos', estatuto),
      _deckQuestoes('Súmulas', (n) => tem(n, ['sumula'])),
      _deckQuestoes('Leis Penais Especiais', penais),
      _deckQuestoes(
        'Leis Especiais',
        (n) =>
            grupoAreaQuestaoEstudos(n) == 'Leis especiais' &&
            !estatuto(n) &&
            !penais(n) &&
            !oab(n),
      ),
      _deckQuestoes('OAB', oab),
    ];
  }

  // Tela de escolha da lei, regra 557: categoria no carrossel,
  // lei ou area especifica so aqui, contagem e porcentagem, e
  // a escolhida abre as trilhas dela. Botao pratica direto.
  void _escolhaLeiQuestoes(Map<String, dynamic> deck) {
    final titulo = _s(deck['titulo']);
    final disciplinas = _lista(deck['disciplinas']);
    _paginaAtalho(
      titulo.toUpperCase(),
      'Buscar lei ou matéria',
      'questoes-escolha-${_chaveArea(titulo)}-busca',
      (busca, atualizar) {
        final termo = normalizarTextoBuscaEstudos(busca);
        final areas = [
          for (final a in _areas)
            if (disciplinas.contains(_s(a['area'] ?? a['disciplina'])) &&
                (termo.isEmpty ||
                    normalizarTextoBuscaEstudos(
                      _s(a['area'] ?? a['disciplina']),
                    ).contains(termo)))
              a,
        ];
        if (areas.isEmpty) {
          return const VazioAtalhoPraticarEstudos(
            texto: 'Sem questões nesta categoria ainda.',
          );
        }
        return ListView(
          key: Key('questoes-escolha-${_chaveArea(titulo)}'),
          children: [
            for (final area in areas) ...[
              _cardAreaQuestao(
                area,
                onTapCard: () => _abrirTrilhaQuestao(area),
                acessarTitulos: true,
                sufixoChave: '-escolha',
              ),
              const SizedBox(height: respiroItemPraticarEstudos),
            ],
          ],
        );
      },
    );
  }

  Widget _cardDeckQuestao(Map<String, dynamic> deck, List<Color> cores) {
    final titulo = _s(deck['titulo']);
    final total = _i(deck['total']);
    final respondidas = _i(deck['respondidas']);
    final acertos = _i(deck['acertos']);
    final disciplinas = _lista(deck['disciplinas']);
    final fracao = total == 0
        ? 0.0
        : (respondidas / total).clamp(0.0, 1.0).toDouble();
    final pctAcerto = respondidas == 0
        ? null
        : (acertos.clamp(0, respondidas) * 100 / respondidas).round();
    return DeckCategoriaPraticarEstudos(
      key: Key('questoes-deck-${_chaveArea(titulo)}'),
      titulo: titulo,
      sub: total > 0
          ? '${_fmt(total)} questões'
          : disciplinas.isEmpty
          ? 'Sem questões ainda'
          : 'Contagem aguardando banco',
      detalhe: pctAcerto == null
          ? 'Sem respostas ainda'
          : '$pctAcerto% de acerto',
      fracao: fracao,
      cores: cores,
      icone: Icons.menu_book_outlined,
      rotuloAcao: 'Escolher lei',
      onTap: _abrindo ? null : () => _escolhaLeiQuestoes(deck),
    );
  }

  void _continuarQuestao() {
    final sessao = _historico.firstOrNull;
    final questoes = sessao == null
        ? const <QuestaoPrime>[]
        : _linhas(sessao['questoes'])
              .map(QuestaoPrime.fromJson)
              .where((q) => q.valida)
              .toList();
    if (sessao == null || questoes.isEmpty) {
      _praticar(const FiltroQuestoesPrime(), rotulo: 'Continuar');
      return;
    }
    final respostas = sessao['respostas'] is Map
        ? Map<String, dynamic>.from(sessao['respostas'] as Map)
        : const <String, dynamic>{};
    _praticar(
      _filtroDeJson(sessao['filtro']),
      rotulo: _s(sessao['filtroAplicado'] ?? sessao['filtro_aplicado']),
      prontas: questoes,
      sessaoExistenteId: _s(sessao['sessao_id'] ?? sessao['id']),
      respostasIniciais: {
        for (final e in respostas.entries) _s(e.key): _s(e.value).toLowerCase(),
      },
      indiceInicial: _i(sessao['idx']),
    );
  }

  Widget _inicio() => ListView(
    padding: EdgeInsets.zero,
    cacheExtent: 180,
    children: [
      _hero(),
      Padding(
        padding: EdgeInsets.fromLTRB(
          margemPaginaPraticarEstudos(context),
          20,
          margemPaginaPraticarEstudos(context),
          110,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Mesmo cabecalho de Flashcards, regra 538.
            CabecalhoHubPraticarEstudos(
              titulo: 'Praticar Questões',
              subtitulo: 'Escolha filtros personalizados e comece sua rotina de resolução.',
              cor: corQuestoesEstudos,
              chaveFiltro: const Key('questoes-filtro-rapido'),
              filtroCarregando: _abrindo,
              onFiltroRapido: _abrindo ? null : () => _filtroRapido(),
            ),
            const SizedBox(height: respiroBlocoPraticarEstudos),
            Row(
              children: [
                _atalho('Histórico', Icons.history, _historicoPagina),
                _atalho('Cadernos', Icons.note_alt_outlined, _cadernosPagina),
                _atalho('Revisão', Icons.refresh, _revisaoPagina),
                _atalho('Desempenho', Icons.bar_chart, _desempenhoPagina),
              ],
            ),
            const SizedBox(height: respiroBlocoPraticarEstudos),
            BuscaPraticarEstudos(
              key: const Key('questoes-busca-areas'),
              dica: 'Buscar matéria ou lei',
              controller: _buscaAreasCtrl,
              mostrarLimpar: _buscaAreas.isNotEmpty,
              onLimpar: () => setState(() {
                _buscaAreasCtrl.clear();
                _buscaAreas = '';
                _limiteAreas = 30;
              }),
              onChanged: (v) => setState(() {
                _buscaAreas = v;
                _limiteAreas = 30;
              }),
            ),
            const SizedBox(height: respiroSecaoPraticarEstudos),
            // Carrossel de decks igual Aprenda em audio, regra 553:
            // leis em cards antes das materias, barra de
            // porcentagem no meio, praticar em 1 toque.
            const TituloListaPraticarEstudos(
              texto: 'DECKS POR CATEGORIA',
              cor: corQuestoesEstudos,
              direita: 'Toque e escolha a lei',
            ),
            const SizedBox(height: respiroItemPraticarEstudos),
            SizedBox(
              height: alturaDeckPraticarEstudos(context),
              child: ListView(
                key: const Key('questoes-carrossel-decks'),
                scrollDirection: Axis.horizontal,
                children: [
                  for (final (i, deck) in _decksQuestoes().indexed)
                    _cardDeckQuestao(
                      deck,
                      const [
                        [Color(0xFF0EA5E9), Color(0xFF0C4A6E)],
                        [Color(0xFFE11D48), Color(0xFF881337)],
                        [Color(0xFF059669), Color(0xFF064E3B)],
                        [Color(0xFF7C3AED), Color(0xFF4C1D95)],
                        [Color(0xFFBE123C), Color(0xFF4C0519)],
                        [Color(0xFFD97706), Color(0xFF78350F)],
                        [Color(0xFF0891B2), Color(0xFF164E63)],
                      ][i % 7],
                    ),
                ],
              ),
            ),
            const SizedBox(height: respiroSecaoPraticarEstudos),
            const TituloListaPraticarEstudos(
              texto: 'LEIS MAIS COBRADAS',
              cor: corQuestoesEstudos,
              direita: 'OAB e concurso',
            ),
            const SizedBox(height: respiroItemPraticarEstudos),
            const Text(
              criterioLeisMaisCobradasEstudos,
              maxLines: 1,
              style: TextStyle(color: corMutedTexto, height: 1.25),
            ),
            const SizedBox(height: respiroItemPraticarEstudos),
            Builder(
              builder: (context) {
                final leis = _leisMaisCobradasQuestoes();
                final visiveis =
                    _mostrarTodasLeis || _buscaAreas.trim().isNotEmpty
                    ? leis
                    : leis.take(10).toList();
                if (visiveis.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Nenhuma lei com esse nome.',
                      style: TextStyle(color: corMutedTexto),
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final area in visiveis) ...[
                      _cardAreaQuestao(
                        area,
                        compacto: true,
                        sufixoChave: '-lei',
                        tituloLei:
                            '${posicaoLeiMaisCobradaEstudos(_slugLeiAreaQuestao(_s(area['area'] ?? area['disciplina']))!)} · ${nomeCompletoLeiEstudos(_slugLeiAreaQuestao(_s(area['area'] ?? area['disciplina']))!, _s(area['area'] ?? area['disciplina']))}',
                        onTapCard: () => _abrirTrilhaQuestao(area),
                      ),
                      const SizedBox(height: respiroItemPraticarEstudos),
                    ],
                    if (leis.length > 10 && _buscaAreas.trim().isEmpty)
                      OutlinedButton(
                        key: const Key('questoes-leis-mais-cobradas-todas'),
                        onPressed: () => setState(
                          () => _mostrarTodasLeis = !_mostrarTodasLeis,
                        ),
                        child: Text(
                          _mostrarTodasLeis
                              ? 'Mostrar menos'
                              : 'Mostrar todas as ${leis.length} leis',
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: respiroSecaoPraticarEstudos),
            TituloListaPraticarEstudos(
              texto: _buscaAreas.trim().isEmpty
                  ? 'MATÉRIAS (${_areas.length})'
                  : 'MATÉRIAS (${_areasVisiveisQuestoes().length} de ${_areas.length})',
              cor: corQuestoesEstudos,
              direita: 'Praticar direto no botão',
            ),
            const SizedBox(height: respiroItemPraticarEstudos),
            if (_areas.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Text(
                  'Áreas aguardando ligação com o banco. Entre na conta e tente de novo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: corMutedTexto),
                ),
              )
            else if (_areasVisiveisQuestoes().isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Text(
                  'Nenhuma matéria com esse nome. Limpe a busca e tente de novo.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: corMutedTexto),
                ),
              ),
            for (final area in _areasVisiveisQuestoes().take(_limiteAreas))
              Padding(
                key: ValueKey(
                  'questoes-area-${_chaveArea(_s(area['area'] ?? area['disciplina']))}',
                ),
                padding: const EdgeInsets.only(
                  bottom: respiroItemPraticarEstudos,
                ),
                child: RepaintBoundary(child: _cardAreaQuestao(area)),
              ),
            if (_areasVisiveisQuestoes().length > _limiteAreas)
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 6),
                child: OutlinedButton(
                  key: const Key('questoes-areas-mostrar-mais'),
                  onPressed: () => setState(() => _limiteAreas += 40),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFB7185),
                    side: const BorderSide(color: corBordaPraticar),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Mostrar mais (${_areasVisiveisQuestoes().length - _limiteAreas} restantes)',
                    style: const TextStyle(fontWeight: FontWeight.w400),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );

  // Atalho abre o conteudo dedicado em folha de baixo para
  // cima ate 90%, fundo ofuscado e botao abaixar a direita,
  // regra 569, emenda a regra 548. Titulo, busca propria e
  // rolagem continuam os mesmos dentro da folha.
  void _paginaAtalho(
    String titulo,
    String dicaBusca,
    String chaveBusca,
    Widget Function(String busca, VoidCallback atualizar) builder,
  ) => abrirFolhaAtalhoEstudos(
    context,
    builder: (_) => PaginaAtalhoPraticarEstudos(
      titulo: titulo,
      dicaBusca: dicaBusca,
      chaveBusca: Key(chaveBusca),
      builder: (_, busca, atualizar) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        child: builder(busca, atualizar),
      ),
    ),
  );

  Future<void> _criarCaderno(
    String nome,
    String descricao,
    String cor,
    FiltroQuestoesPrime filtro,
  ) async {
    final nomeLimpo = nome.trim();
    if (nomeLimpo.isEmpty) return;
    // Uma gravacao so: o gateway grava o espelho local e a conta.
    // Antes a pagina inseria na conta de novo e duplicava o caderno.
    await _gateway.salvarCaderno(
      nomeLimpo,
      filtro,
      descricao: descricao,
      cor: cor,
    );
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Caderno “$nomeLimpo” salvo')));
    }
    await _carregar();
  }

  Future<bool> _confirmar(String titulo, String texto, String acao) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(titulo),
        content: Text(texto),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(acao),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _removerCaderno(Map<String, dynamic> c) async {
    if (!await _confirmar(
      'Excluir caderno?',
      'O caderno “${_s(c['nome'])}” sai da sua lista.',
      'Excluir',
    )) {
      return;
    }
    final db = _db;
    final id = _s(c['id']);
    if (db != null && id.isNotEmpty && !id.startsWith('local-')) {
      try {
        await db.from('questoes_cadernos').delete().eq('id', id);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Não excluiu o caderno na conta agora. Tente de novo.',
              ),
            ),
          );
        }
        return;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    final locais = prefs.getStringList('questoes_cadernos_locais_v1') ?? [];
    locais.removeWhere((e) {
      try {
        final m = Map<String, dynamic>.from(jsonDecode(e) as Map);
        return _s(m['id']) == id ||
            (_s(m['nome']) == _s(c['nome']) &&
                jsonEncode(m['filtros']) == jsonEncode(c['filtros']));
      } catch (_) {
        return false;
      }
    });
    await prefs.setStringList('questoes_cadernos_locais_v1', locais);
    if (mounted) {
      setState(
        () => _cadernos = _cadernos
            .where(
              (e) =>
                  !(_s(e['id']) == id && id.isNotEmpty) &&
                  !(_s(e['nome']) == _s(c['nome']) &&
                      jsonEncode(e['filtros']) == jsonEncode(c['filtros'])),
            )
            .toList(),
      );
    }
    await _carregar();
  }

  Widget _cadernosPage(String busca, VoidCallback? atualizar) {
    final nomeCtrl = _nomeCadernoCtrl;
    const modelos = [
      (
        'Meu caderno de Penal',
        'Direito Penal do zero ao avançado',
        '#EF4444',
        FiltroQuestoesPrime(disciplinas: ['Direito Penal']),
      ),
      (
        'Caderno da faculdade',
        'Só questões conceituais da matéria',
        '#22C55E',
        FiltroQuestoesPrime(segmentos: ['conceituais']),
      ),
      (
        'Caderno de concurso',
        'Questões de concursos de todas as bancas',
        '#3B82F6',
        FiltroQuestoesPrime(segmentos: ['concursos']),
      ),
      (
        'Caderno da OAB',
        'Exame de Ordem (FGV)',
        '#8B5CF6',
        FiltroQuestoesPrime(segmentos: ['oab']),
      ),
      (
        'Meus erros',
        'Volte no que você errou',
        '#F59E0B',
        FiltroQuestoesPrime(modo: 'revisar'),
      ),
    ];
    final termo = normalizarTextoBuscaEstudos(busca);
    final modelosVisiveis = [
      for (final m in modelos)
        if (termo.isEmpty ||
            normalizarTextoBuscaEstudos('${m.$1} ${m.$2}').contains(termo))
          m,
    ];
    final cadernosVisiveis = [
      for (final c in _cadernos)
        if (termo.isEmpty ||
            normalizarTextoBuscaEstudos(
              '${_s(c['nome'])} ${_s(c['descricao'])}',
            ).contains(termo))
          c,
    ];
    return ListView(
      children: [
        const Text(
          'Monte seus blocos de estudo',
          style: TextStyle(color: corMutedTexto),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: corFundoPraticar,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: corBordaPraticar),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Novo caderno',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
              ),
              const Text(
                'Dê um nome e escolha os filtros.',
                style: TextStyle(color: corMutedTexto, fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nomeCtrl,
                decoration: const InputDecoration(
                  hintText: 'Ex.: Meu caderno de Constitucional',
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: () async {
                    if (nomeCtrl.text.trim().isEmpty) return;
                    if (_abrindoFiltro) return;
                    _abrindoFiltro = true;
                    try {
                      final filtro = await _filtroSheet();
                      if (filtro != null) {
                        await _criarCaderno(
                          nomeCtrl.text.trim(),
                          'Caderno personalizado',
                          '#8B5CF6',
                          filtro,
                        );
                        nomeCtrl.clear();
                        atualizar?.call();
                      }
                    } finally {
                      _abrindoFiltro = false;
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text(
                    'Escolher filtros e salvar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Modelos',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        if (modelosVisiveis.isEmpty && cadernosVisiveis.isEmpty)
          VazioAtalhoPraticarEstudos(
            texto: termo.isEmpty
                ? 'Você ainda não tem cadernos. Crie um do zero ou use um modelo.'
                : 'Nenhum caderno ou modelo encontrado para essa busca.',
            icone: Icons.note_alt_outlined,
          )
        else
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.35,
            children: [
              for (final m in modelosVisiveis)
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () async {
                    await _criarCaderno(m.$1, m.$2, m.$3, m.$4);
                    atualizar?.call();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: corFundoPraticar,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: corBordaPraticar),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          color: Color(0xFFEAB308),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          m.$1,
                          style: const TextStyle(fontWeight: FontWeight.w400),
                        ),
                        Text(
                          m.$2,
                          style: const TextStyle(
                            color: corMutedTexto,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 22),
        const Text(
          'Meus cadernos',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        if (cadernosVisiveis.isEmpty && modelosVisiveis.isNotEmpty)
          VazioAtalhoPraticarEstudos(
            texto: _cadernos.isEmpty
                ? 'Você ainda não tem cadernos. Crie um do zero ou use um modelo.'
                : 'Nenhum caderno seu encontrado para essa busca.',
            icone: Icons.note_alt_outlined,
          ),
        for (final c in cadernosVisiveis)
          Padding(
            padding: const EdgeInsets.only(bottom: respiroItemPraticarEstudos),
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: corBordaPraticar),
              ),
              tileColor: corFundoPraticar,
              leading: const Icon(
                Icons.menu_book_outlined,
                color: Color(0xFF8B5CF6),
              ),
              title: Text(
                _s(c['nome']),
                style: const TextStyle(fontWeight: FontWeight.w400),
              ),
              subtitle: Text(
                _s(c['descricao']).isEmpty
                    ? 'Caderno personalizado'
                    : _s(c['descricao']),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Excluir caderno',
                    onPressed: () async {
                      await _removerCaderno(c);
                      atualizar?.call();
                    },
                    icon: const Icon(Icons.delete_outline),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              onTap: () async {
                await _praticar(
                  _filtroDeJson(c['filtros']),
                  rotulo: _s(c['nome']),
                );
                atualizar?.call();
              },
            ),
          ),
      ],
    );
  }

  Widget _desafiosPage() {
    final trilhas = <String, String>{};
    for (final d in _desafios) {
      trilhas[_s(d['trilha'])] = _s(d['trilha_label']).isEmpty
          ? _s(d['trilha'])
          : _s(d['trilha_label']);
    }
    final pendentes = <Map<String, dynamic>>[];
    for (final trilha in trilhas.keys) {
      final ativo = _desafios.where(
        (d) =>
            _s(d['trilha']) == trilha &&
            _b(d['desbloqueado']) &&
            _s(d['status']) != 'concluido',
      );
      if (ativo.isNotEmpty) pendentes.add(ativo.first);
    }
    final lista = _trilha == 'pendentes'
        ? pendentes
        : _trilha == 'conquistas'
        ? _desafios.where((d) => _s(d['status']) == 'concluido').toList()
        : _desafios.where((d) => _s(d['trilha']) == _trilha).toList();
    return ListView(
      children: [
        const Text(
          'Desafios',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
        ),
        const Text(
          'Constância vale mais que pressa',
          style: TextStyle(color: corMutedTexto),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final aba in [
                ('pendentes', 'Pendentes'),
                ...trilhas.entries.map((e) => (e.key, e.value)),
                ('conquistas', 'Conquistas'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChipGrupoPraticarEstudos(
                    rotulo: aba.$2,
                    selecionado: _trilha == aba.$1,
                    cor: corPrincipal,
                    onTap: () => setState(() => _trilha = aba.$1),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (lista.isEmpty)
          Text(
            _trilha == 'conquistas'
                ? 'Nenhuma medalha ainda. Conclua um desafio para ver sua primeira conquista aqui.'
                : 'Nenhum desafio disponível agora. Entre na conta para carregar suas trilhas.',
            style: const TextStyle(color: corMutedTexto, height: 1.45),
          ),
        for (final d in lista)
          Padding(
            padding: const EdgeInsets.only(bottom: respiroItemPraticarEstudos),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: corFundoPraticar,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: corBordaPraticar),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _s(d['status']) == 'concluido'
                            ? Icons.emoji_events
                            : Icons.local_fire_department,
                        color: const Color(0xFFEAB308),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _s(d['titulo']),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      Text(
                        '${_i(d['respondidas_hoje'])}/${_i(d['meta_diaria'])} hoje',
                        style: const TextStyle(color: corMutedTexto),
                      ),
                    ],
                  ),
                  if (_s(d['subtitulo']).isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      _s(d['subtitulo']),
                      style: const TextStyle(color: corMutedTexto),
                    ),
                  ],
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: _i(d['dias']) == 0
                        ? 0
                        : (_i(d['dias_concluidos']) / _i(d['dias'])).clamp(
                            0,
                            1,
                          ),
                    color: corPrincipal,
                    backgroundColor: corBordaPraticar,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_s(d['trilha_label'])} · ${_i(d['dias_concluidos'])} de ${_i(d['dias'])} dias · ${_s(d['nivel'])}',
                    style: const TextStyle(color: corMutedTexto, fontSize: 12),
                  ),
                  if (_s(d['status']) != 'concluido') ...[
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: !_b(d['desbloqueado'])
                          ? null
                          : () => _praticar(
                              FiltroQuestoesPrime(
                                area: _s(d['area']).isEmpty
                                    ? null
                                    : _s(d['area']),
                                quantidade:
                                    (_i(d['meta_diaria']) -
                                            _i(d['respondidas_hoje']))
                                        .clamp(1, 50),
                              ),
                              rotulo: _s(d['titulo']),
                            ),
                      child: Text(
                        _b(d['desbloqueado']) ? 'Praticar' : 'Bloqueado',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _desempenhoPage(String busca) {
    final total = _i(_desempenho['total']);
    final acertos = _i(_desempenho['acertos']).clamp(0, total);
    final pct = total == 0 ? 0 : (acertos * 100 / total).round();
    final porArea = <String, Map<String, dynamic>>{};
    for (final a in _linhas(_desempenho['por_area'])) {
      final nome = _s(a['area'] ?? a['disciplina']);
      if (nome.isEmpty) continue;
      final atual = porArea[nome] ?? {'area': nome, 'total': 0, 'acertos': 0};
      atual['total'] = _i(atual['total']) + _i(a['total']);
      atual['acertos'] = _i(atual['acertos']) + _i(a['acertos']);
      porArea[nome] = atual;
    }
    final termo = normalizarTextoBuscaEstudos(busca);
    final areas =
        porArea.values
            .where(
              (a) =>
                  termo.isEmpty ||
                  normalizarTextoBuscaEstudos(_s(a['area'])).contains(termo),
            )
            .toList()
          ..sort((a, b) => _i(b['total']).compareTo(_i(a['total'])));
    final ordenadas = [...areas]
      ..sort((a, b) {
        double pctArea(Map<String, dynamic> x) => _i(x['total']) == 0
            ? 0
            : _i(x['acertos']).clamp(0, _i(x['total'])) / _i(x['total']);
        final porPct = pctArea(b).compareTo(pctArea(a));
        return porPct != 0 ? porPct : _i(b['total']).compareTo(_i(a['total']));
      });
    final hojeDia = DateTime.now();
    final evolucao = List<int>.filled(30, 0);
    for (final sessao in _historico) {
      final data = DateTime.tryParse(
        _s(sessao['dataUltimoAcesso'] ?? sessao['data_ultimo_acesso']),
      );
      if (data == null) continue;
      final diasAtras = DateTime(
        hojeDia.year,
        hojeDia.month,
        hojeDia.day,
      ).difference(DateTime(data.year, data.month, data.day)).inDays;
      if (diasAtras >= 0 && diasAtras < 30) {
        evolucao[29 - diasAtras] += _i(sessao['respondidas']);
      }
    }
    final diasAtivos = evolucao.where((v) => v > 0).length;
    var sequencia = 0;
    for (var i = 29; i >= 0 && evolucao[i] > 0; i--) {
      sequencia++;
    }
    return ListView(
      children: [
        const Text(
          'Seus números, com gráficos organizados por área.',
          style: TextStyle(color: corMutedTexto, height: 1.35),
        ),
        const SizedBox(height: respiroBlocoPraticarEstudos),
        DesempenhoGraficosEstudos(
          cor: corPrincipal,
          pct: pct,
          resumo: total == 0
              ? 'Responda algumas questões para ver seu aproveitamento aqui.'
              : '$acertos acertos em $total questões respondidas.',
          metricas: [
            MetricaDesempenhoEstudos(
              'Respondidas',
              _fmt(total),
              Icons.gps_fixed,
            ),
            MetricaDesempenhoEstudos(
              'Acertos',
              _fmt(acertos),
              Icons.check_circle_outline,
            ),
            MetricaDesempenhoEstudos(
              'Hoje',
              _fmt(_i(_desempenho['hoje'])),
              Icons.calendar_today_outlined,
            ),
            MetricaDesempenhoEstudos(
              'Sequência',
              '$sequencia dias',
              Icons.local_fire_department_outlined,
            ),
            MetricaDesempenhoEstudos(
              'Dias ativos em 30',
              '$diasAtivos',
              Icons.date_range_outlined,
            ),
            MetricaDesempenhoEstudos(
              'Simulados',
              _fmt(_i(_desempenho['simulados'])),
              Icons.timer_outlined,
            ),
          ],
          evolucao: evolucao,
          rotuloEvolucao: 'Questões por dia',
          tituloBarras: 'Por área, do maior acerto ao menor',
          barras: [
            for (final a in ordenadas)
              BarraDesempenhoEstudos(
                _s(a['area']),
                _i(a['total']) == 0
                    ? 0
                    : (_i(a['acertos']).clamp(0, _i(a['total'])) /
                              _i(a['total']))
                          .clamp(0.0, 1.0),
                '${_i(a['acertos']).clamp(0, _i(a['total']))} de ${_i(a['total'])} corretas',
              ),
          ],
          vazioBarras: porArea.isEmpty
              ? 'Responda algumas questões para ver seu desempenho por área.'
              : 'Nenhuma área encontrada para essa busca.',
          certoRotulo: 'Acertos',
          certo: acertos,
          erradoRotulo: 'Erros',
          errado: total - acertos,
        ),
      ],
    );
  }

  Future<void> _removerHistorico(Map<String, dynamic> s) async {
    if (!await _confirmar(
      'Excluir sessão?',
      'Esta sessão sai do seu histórico de questões.',
      'Excluir',
    )) {
      return;
    }
    final id = _s(s['sessao_id'] ?? s['id']);
    final db = _db;
    final uid = db?.auth.currentUser?.id;
    if (db != null && uid != null) {
      try {
        await db
            .from('questoes_sessoes_historico')
            .delete()
            .eq('sessao_id', id)
            .eq('user_id', uid);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Não excluiu a sessão na conta agora. Tente de novo.',
              ),
            ),
          );
        }
        return;
      }
    }
    final hist = _historico
        .where((e) => _s(e['sessao_id'] ?? e['id']) != id)
        .toList();
    await _salvarPrefs('APP_PRIME_SESSOES_HISTORICO', hist);
    if (mounted) setState(() => _historico = hist);
  }

  Widget _historicoPage(String busca, VoidCallback? atualizar) {
    final termo = normalizarTextoBuscaEstudos(busca);
    final sessoes = [
      for (final sessao in _historico)
        if (termo.isEmpty ||
            normalizarTextoBuscaEstudos(
              '${_s(sessao['filtroAplicado'] ?? sessao['filtro_aplicado'])} '
              '${_s(sessao['dataUltimoAcesso'] ?? sessao['data_ultimo_acesso'])}',
            ).contains(termo))
          sessao,
    ];
    return ListView(
      children: [
        const Text(
          'Suas sessões salvas, toque para continuar de onde parou.',
          style: TextStyle(color: corMutedTexto),
        ),
        const SizedBox(height: 14),
        if (sessoes.isEmpty)
          VazioAtalhoPraticarEstudos(
            texto: _historico.isEmpty
                ? 'Nenhum histórico ainda. Seus exercícios salvos e sessões iniciadas aparecerão aqui.'
                : 'Nenhuma sessão encontrada para essa busca.',
            icone: Icons.history,
          ),
        for (final s in sessoes)
          Builder(
            builder: (context) {
              final questoes = _linhas(s['questoes']);
              final respostas = s['respostas'] is Map
                  ? Map<String, dynamic>.from(s['respostas'] as Map)
                  : const <String, dynamic>{};
              final respondidas = respostas.length;
              final acertos = questoes.where((q) {
                final qid = _s(q['id']);
                return _s(respostas[qid]).toLowerCase() ==
                    _s(q['gabarito']).toLowerCase();
              }).length;
              final concluida =
                  _b(s['concluida']) ||
                  (questoes.isNotEmpty && respondidas >= questoes.length);
              final dataBruta = _s(
                s['dataUltimoAcesso'] ?? s['data_ultimo_acesso'],
              );
              final data = DateTime.tryParse(dataBruta)?.toLocal();
              final dataTexto = data == null
                  ? ''
                  : '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')} ${data.hour.toString().padLeft(2, '0')}:${data.minute.toString().padLeft(2, '0')}';
              return Padding(
                padding: const EdgeInsets.only(
                  bottom: respiroItemPraticarEstudos,
                ),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: corBordaPraticar),
                  ),
                  tileColor: corFundoPraticar,
                  title: Text(
                    _s(s['filtroAplicado'] ?? s['filtro_aplicado']).isEmpty
                        ? 'Sessão de questões'
                        : _s(s['filtroAplicado'] ?? s['filtro_aplicado']),
                    style: const TextStyle(fontWeight: FontWeight.w400),
                  ),
                  subtitle: Text(
                    '${concluida ? 'Concluída' : 'Continuar'} · $respondidas de ${questoes.length} respondidas · $acertos acertos${dataTexto.isEmpty ? '' : ' · $dataTexto'}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        concluida
                            ? Icons.replay_circle_filled_outlined
                            : Icons.play_circle_outline,
                        color: corPrincipalClara,
                      ),
                      IconButton(
                        tooltip: 'Excluir sessão',
                        onPressed: () async {
                          await _removerHistorico(s);
                          atualizar?.call();
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                  onTap: () async {
                    final lista = questoes
                        .map(QuestaoPrime.fromJson)
                        .where((q) => q.valida)
                        .toList();
                    if (lista.isEmpty) return;
                    await _praticar(
                      _filtroDeJson(s['filtro']),
                      rotulo: _s(s['filtroAplicado'] ?? s['filtro_aplicado']),
                      prontas: lista,
                      sessaoExistenteId: _s(s['sessao_id'] ?? s['id']),
                      respostasIniciais: {
                        for (final e in respostas.entries)
                          _s(e.key): _s(e.value).toLowerCase(),
                      },
                      indiceInicial: _i(s['idx']),
                    );
                    atualizar?.call();
                  },
                ),
              );
            },
          ),
      ],
    );
  }

  // Revisao dedicada: resumo dos erros, botao para revisar tudo e
  // areas com mais erros, busca filtrando a lista. Tocar numa area
  // revisa so os erros dela, sem apagar progresso nem historico.
  Widget _revisaoPage(String busca, VoidCallback? atualizar) {
    final total = _i(_desempenho['total']);
    final acertos = _i(_desempenho['acertos']).clamp(0, total);
    final erros = total - acertos;
    final porArea = <String, Map<String, dynamic>>{};
    for (final a in _linhas(_desempenho['por_area'])) {
      final nome = _s(a['area'] ?? a['disciplina']);
      if (nome.isEmpty) continue;
      final atual = porArea[nome] ?? {'area': nome, 'total': 0, 'acertos': 0};
      atual['total'] = _i(atual['total']) + _i(a['total']);
      atual['acertos'] = _i(atual['acertos']) + _i(a['acertos']);
      porArea[nome] = atual;
    }
    final termo = normalizarTextoBuscaEstudos(busca);
    final areasComErros =
        porArea.values
            .where((a) => _i(a['total']) - _i(a['acertos']) > 0)
            .where(
              (a) =>
                  termo.isEmpty ||
                  normalizarTextoBuscaEstudos(_s(a['area'])).contains(termo),
            )
            .toList()
          ..sort(
            (a, b) => (_i(b['total']) - _i(b['acertos'])).compareTo(
              _i(a['total']) - _i(a['acertos']),
            ),
          );
    return ListView(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF7F1D1D), Color(0xFFDC2626), Color(0xFFF87171)],
            ),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.refresh, color: Colors.white, size: 34),
              const SizedBox(height: 10),
              Text(
                erros > 0
                    ? '$erros ${erros == 1 ? 'questão para revisar' : 'questões para revisar'}'
                    : 'Sua revisão está em dia!',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Volte no que você errou e fixe de vez.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF7F1D1D),
                  ),
                  onPressed: () async {
                    await _praticar(
                      const FiltroQuestoesPrime(modo: 'revisar'),
                      rotulo: 'Revisão de erros',
                    );
                    atualizar?.call();
                  },
                  child: const Text(
                    'Revisar agora',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Áreas com mais erros',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        if (areasComErros.isEmpty)
          VazioAtalhoPraticarEstudos(
            texto: porArea.isEmpty
                ? 'Responda algumas questões e os erros para revisar aparecem aqui por área.'
                : termo.isEmpty
                ? 'Nenhum erro registrado por área. Sua revisão está em dia.'
                : 'Nenhuma área com erros encontrada para essa busca.',
            icone: Icons.refresh,
          )
        else
          for (final a in areasComErros)
            Padding(
              padding: const EdgeInsets.only(
                bottom: respiroItemPraticarEstudos,
              ),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: corBordaPraticar),
                ),
                tileColor: corFundoPraticar,
                leading: Icon(
                  _iconeArea(_s(a['area'])),
                  color: corPrincipalClara,
                ),
                title: Text(
                  _s(a['area']),
                  style: const TextStyle(fontWeight: FontWeight.w400),
                ),
                subtitle: Text(
                  '${_i(a['total']) - _i(a['acertos'])} erros em ${_i(a['total'])} respondidas',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await _praticar(
                    FiltroQuestoesPrime(
                      modo: 'revisar',
                      disciplinas: [_s(a['area'])],
                      // A RPC de revisao nao filtra area, o filtro
                      // local fecha depois, entao pede lote maior.
                      quantidade: 100,
                    ),
                    rotulo: 'Revisão de ${_s(a['area'])}',
                  );
                  atualizar?.call();
                },
              ),
            ),
      ],
    );
  }

  Future<void> _salvarLembrete(
    bool ativo,
    String hora,
    List<int> dias,
    int meta,
  ) async {
    final db = _db;
    final uid = db?.auth.currentUser?.id;
    final payload = <String, dynamic>{
      'ativo': ativo,
      'horario': hora,
      'dias_semana': dias,
      'meta_diaria': meta,
    };
    if (db != null && uid != null) {
      try {
        if (_lembrete?['id'] != null) {
          await db
              .from('questoes_lembretes')
              .update(payload)
              .eq('id', _lembrete!['id']);
        } else {
          await db.from('questoes_lembretes').insert({
            'user_id': uid,
            ...payload,
          });
        }
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'questoes_prime_pagina');
      }
    }
    await _salvarPrefs('questoes_lembrete_local_v1', payload);
    await _carregar();
  }

  Widget _lembretesPage() {
    var ativo = _b(_lembrete?['ativo']);
    var hora = _s(_lembrete?['horario']).isEmpty
        ? '19:00'
        : _s(_lembrete?['horario']).substring(0, 5);
    var dias = _lista(_lembrete?['dias_semana'])
        .map(int.tryParse)
        .whereType<int>()
        .toSet();
    if (dias.isEmpty) dias = {1, 2, 3, 4, 5};
    var meta = _i(_lembrete?['meta_diaria']) == 0
        ? 20
        : _i(_lembrete?['meta_diaria']);
    return StatefulBuilder(
      builder: (context, setLocal) => ListView(
        children: [
          const Text(
            'Lembretes',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const Text(
            'Hora de praticar questões',
            style: TextStyle(color: corMutedTexto),
          ),
          const SizedBox(height: 18),
          SwitchListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: corBordaPraticar),
            ),
            tileColor: corFundoPraticar,
            title: const Text(
              'Lembrete por horário',
              style: TextStyle(fontWeight: FontWeight.w400),
            ),
            subtitle: Text('Todos os dias selecionados às $hora'),
            value: ativo,
            onChanged: (v) => setLocal(() => ativo = v),
          ),
          const SizedBox(height: 14),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: corBordaPraticar),
            ),
            tileColor: corFundoPraticar,
            leading: const Icon(Icons.schedule),
            title: const Text('Horário'),
            trailing: Text(
              hora,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            onTap: () async {
              final partes = hora.split(':');
              final escolhido = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(
                  hour: int.tryParse(partes.first) ?? 19,
                  minute: int.tryParse(partes.last) ?? 0,
                ),
              );
              if (escolhido != null) {
                setLocal(
                  () => hora =
                      '${escolhido.hour.toString().padLeft(2, '0')}:${escolhido.minute.toString().padLeft(2, '0')}',
                );
              }
            },
          ),
          const SizedBox(height: 16),
          const Text(
            'Dias da semana',
            style: TextStyle(fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final d in const [
                (1, 'Seg'),
                (2, 'Ter'),
                (3, 'Qua'),
                (4, 'Qui'),
                (5, 'Sex'),
                (6, 'Sáb'),
                (7, 'Dom'),
              ])
                FilterChip(
                  label: Text(d.$2),
                  selected: dias.contains(d.$1),
                  onSelected: (v) =>
                      setLocal(() => v ? dias.add(d.$1) : dias.remove(d.$1)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Meta diária',
            style: TextStyle(fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final n in const [10, 20, 30, 50])
                ChoiceChip(
                  label: Text('$n questões'),
                  selected: meta == n,
                  onSelected: (_) => setLocal(() => meta = n),
                  selectedColor: corPrincipal,
                ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () async {
              await _salvarLembrete(ativo, hora, dias.toList()..sort(), meta);
              if (mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Lembrete salvo')));
              }
            },
            child: const Text('Salvar lembrete'),
          ),
          if (_lembretesLocal.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              'Lembretes por local',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            for (final r in _lembretesLocal)
              ListTile(
                leading: const Icon(Icons.place_outlined),
                title: Text(_s(r['label'])),
                subtitle: Text(_s(r['address'])),
                trailing: Switch(
                  value: _b(r['active']),
                  onChanged: (v) async {
                    final db = _db;
                    if (db != null) {
                      try {
                        await db
                            .from('location_reminders')
                            .update({'active': v})
                            .eq('id', r['id']);
                      } catch (erro, stack) {
                        registrarErroEstudos(
                          erro,
                          stack,
                          'questoes_prime_pagina',
                        );
                      }
                    }
                    _carregar();
                  },
                ),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Atalhos empurram pagina dedicada. A troca de aba ficou so
    // para Desafios e Lembretes, que seguem sem entrada visivel
    // como antes, e so a pagina atual monta a cada build.
    final paginaAtual = switch (_aba) {
      1 => _cadernosPage('', null),
      2 => _desafiosPage(),
      3 => _desempenhoPage(''),
      4 => _historicoPage('', null),
      5 => _lembretesPage(),
      _ => _inicio(),
    };
    return Scaffold(
      backgroundColor: const Color(0xFF181819),
      appBar: AppBar(
        backgroundColor: const Color(0xFF181819),
        elevation: 0,
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(
          onPressed: () => _aba == 0
              ? Navigator.of(context).maybePop()
              : setState(() => _aba = 0),
        ),
        title: Text(
          widget.praticar ? 'PRATICAR' : 'QUESTÕES',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: 2.4,
          ),
        ),
        centerTitle: true,
        actions: const [SizedBox(width: larguraLeadingBotaoVoltarEstudos)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            children: [
              // Atualizacao em segundo plano, discreta: a pagina ja abriu.
              // Sem barra de carregamento na abertura, regra 529:
              // atualizacao em segundo plano nao aparece para a pessoa.
              const SizedBox(height: 2),
              Expanded(
                child: _aba == 0
                    ? paginaAtual
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
                        child: paginaAtual,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
