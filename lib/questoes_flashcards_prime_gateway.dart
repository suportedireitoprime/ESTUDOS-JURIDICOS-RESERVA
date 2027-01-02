// Parte de questoes_flashcards_prime.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar questoes_flashcards_prime.dart.

part of 'questoes_flashcards_prime.dart';

abstract class QuestoesFlashcardsGateway {
  Future<List<String>> areasQuestoes();
  Future<List<QuestaoPrime>> questoes(FiltroQuestoesPrime filtro);
  Future<void> registrarQuestao(
    QuestaoPrime q,
    String alternativa,
    bool acertou,
    int tempoMs,
  );
  Future<List<String>> areasFlashcards();
  Future<List<String>> temasFlashcards(String area);
  // Regra 663: temas so da lei, filtrando lei_slug no servidor.
  Future<List<String>> temasFlashcardsLei(String leiSlug);
  Future<Map<String, dynamic>> contagensFiltroFlashcards({
    String? segmento,
    String? area,
    String? materia,
  }) async => const {};
  Future<List<FlashcardPrime>> flashcards(FiltroFlashcardsPrime filtro);
  Future<void> registrarFlashcard(FlashcardPrime c, String status);
  Future<void> salvarCaderno(
    String nome,
    FiltroQuestoesPrime filtro, {
    String descricao = 'Caderno personalizado',
    String cor = '#8B5CF6',
  });
}

class SupabaseQuestoesFlashcardsGateway implements QuestoesFlashcardsGateway {
  SupabaseClient? get _db {
    if (supabaseAnonKeyVacatio.isEmpty) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<Object?> _rpc(String nome, [Map<String, dynamic>? params]) async {
    final db = _db;
    if (db == null)
      throw StateError('Chave publica nao configurada nesta build.');
    return db.rpc(nome, params: params).timeout(const Duration(seconds: 15));
  }

  @override
  Future<List<String>> areasQuestoes() async {
    try {
      final rows = _linhas(
        await _rpc('questoes_areas', {'_nivel': null, '_cargo_id': null}),
      );
      final areas =
          rows
              .map((r) => _s(r['area'] ?? r['disciplina']))
              .where((e) => e.isNotEmpty)
              .toSet()
              .toList()
            ..sort();
      if (areas.isNotEmpty) return areas;
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'questoes_flashcards_prime'); }
    final db = _db;
    if (db == null) return const [];
    try {
      // Reserva sem esconder area: distinct andando pela
      // disciplina ordenada, uma linha por area com gt da
      // anterior. Ler 1000 linhas so trazia as primeiras
      // areas em ordem de gravacao.
      final areas = <String>{};
      String? ultima;
      for (var volta = 0; volta < 500; volta++) {
        var q = db
            .from('questoes')
            .select('disciplina')
            .not('disciplina', 'is', null);
        if (ultima != null) q = q.gt('disciplina', ultima);
        final rows = _linhas(
          await q.order('disciplina', ascending: true).limit(1),
        );
        if (rows.isEmpty) break;
        final disciplina = _s(rows.first['disciplina']);
        if (disciplina.isEmpty || disciplina == ultima) break;
        areas.add(disciplina);
        ultima = disciplina;
      }
      return areas.toList()..sort();
    } catch (_) {
      return const [];
    }
  }

  List<QuestaoPrime> _semDuplicadas(List<QuestaoPrime> lista) {
    final vistos = <String>{};
    return lista.where((q) => q.id.isEmpty || vistos.add(q.id)).toList();
  }

  bool _segmentoCombina(QuestaoPrime q, List<String> segmentos) {
    if (segmentos.isEmpty) return true;
    final campo = [
      q.segmento,
      q.cargo,
      q.nivel,
      q.orgao,
      q.prova,
    ].map(_s).join(' ').toLowerCase();
    // A RPC questoes_filtrar ja filtra o segmento no banco e pode nao
    // devolver o campo. Sem campo, nao desfazer o filtro do servidor.
    if (campo.trim().isEmpty) return true;
    return segmentos.any(
      (segmento) => segmentoQuestaoPrimeCombina(campo, segmento),
    );
  }

  List<QuestaoPrime> _filtrarLocal(
    List<QuestaoPrime> lista,
    FiltroQuestoesPrime f, {
    bool limitar = true,
  }) {
    bool contem(List<String> valores, String? campo) =>
        valores.isEmpty ||
        valores.any((v) => _s(campo).toLowerCase().contains(v.toLowerCase()));
    var out = _semDuplicadas(lista)
        .where(
          (q) =>
              contem(f.disciplinas, q.disciplina) &&
              (f.materias.isEmpty ||
                  f.materias.any(
                    (m) => _s(q.tema).toLowerCase() == m.toLowerCase(),
                  )) &&
              (f.assuntos.isEmpty ||
                  f.assuntos.any(
                    (a) => _s(q.assunto).toLowerCase() == a.toLowerCase(),
                  )) &&
              contem(f.bancas, q.banca) &&
              (f.anos.isEmpty || f.anos.contains(q.ano)) &&
              _segmentoCombina(q, f.segmentos) &&
              (f.area == null ||
                  _s(q.disciplina)
                      .toLowerCase()
                      .contains(f.area!.toLowerCase())),
        )
        .toList();
    if (f.embaralhado) out.shuffle(Random());
    return limitar ? out.take(f.quantidade).toList() : out;
  }

  Future<List<QuestaoPrime>> _aplicarStatus(
    List<QuestaoPrime> lista,
    FiltroQuestoesPrime f,
  ) async {
    final status = f.status.toSet();
    if (f.modo == 'revisar') status.add('errei');
    if (f.modo == 'novas' || f.novas) status.add('nao_resolvidas');
    if (f.modo == 'favoritas') status.add('favoritas');
    if (status.isEmpty) return _filtrarLocal(lista, f);
    final favoritas =
        (await lerListaComDono('questoes_favoritas_v1')).toSet();
    final respostas = <String, bool>{};
    final db = _db;
    final uid = db?.auth.currentUser?.id;
    final precisaRespostas = status.any(
      (e) => const {
        'nao_resolvidas',
        'resolvidas',
        'acertei',
        'errei',
      }.contains(e),
    );
    if (precisaRespostas && db != null && uid != null) {
      try {
        // So as respostas das questoes da lista, filtrando no
        // servidor em lotes de ids: baixar o historico inteiro
        // com limit era cortado em 1000 e status sumia.
        final ids = lista.map((q) => q.id).where((id) => id.isNotEmpty).toSet().toList();
        final rows = <Map<String, dynamic>>[];
        for (var i = 0; i < ids.length; i += 200) {
          final lote = ids.sublist(i, min(i + 200, ids.length));
          rows.addAll(await paginarPostgrest(
            (inicio, fim) => db
                .from('questoes_respostas')
                .select('questao_id,acertou')
                .eq('user_id', uid)
                .inFilter('questao_id', lote)
                .order('questao_id', ascending: true)
                .range(inicio, fim),
          ));
        }
        for (final r in rows) {
          respostas[_s(r['questao_id'])] =
              r['acertou'] == true || _s(r['acertou']).toLowerCase() == 'true';
        }
      } catch (_) {
        // Sem leitura das respostas, status de resolucao nao pode ser
        // fingido: a lista filtrada abaixo fica vazia para esses status.
      }
    }
    bool combina(QuestaoPrime q) {
      if (status.contains('favoritas') && !favoritas.contains(q.id)) {
        return false;
      }
      final respondeu = respostas.containsKey(q.id);
      if (status.contains('nao_resolvidas') && respondeu) return false;
      if (status.contains('resolvidas') && !respondeu) return false;
      if (status.contains('acertei') && respostas[q.id] != true) return false;
      if (status.contains('errei') && respostas[q.id] != false) return false;
      return true;
    }

    final semLimite = _filtrarLocal(
      lista,
      f,
      limitar: false,
    ).where(combina).toList();
    return semLimite.take(f.quantidade).toList();
  }

  Future<List<QuestaoPrime>> _questoesFavoritas() async {
    final ids = mesclarFavoritos(
      daConta: await lerFavoritosConta('questao'),
      doAparelho:
          (await lerListaComDono('questoes_favoritas_v1')).toSet(),
      excluidos: (await lerListaComDono('questoes_favoritas_excluidas_v1'))
          .toSet(),
    ).toList();
    final db = _db;
    if (ids.isEmpty || db == null) return const [];
    final porId = <String, QuestaoPrime>{};
    for (var i = 0; i < ids.length; i += 100) {
      final lote = ids.skip(i).take(100).toList();
      // As duas tabelas do lote em paralelo e so com as colunas
      // da sessao. Antes eram duas esperas em fila por lote,
      // baixando a linha inteira de cada favorita.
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
            } catch (erro, stack) { registrarErroEstudos(erro, stack, 'questoes_flashcards_prime'); }
          }(),
      ]);
    }
    return [
      for (final id in ids)
        if (porId[id] != null) porId[id]!,
    ];
  }

  List<String> _variantesSlugLeiPrime(String slug) {
    final limpo = slug.toLowerCase();
    return switch (limpo) {
      'cf88' => const ['cf88', 'cf'],
      'cf' => const ['cf', 'cf88'],
      _ => [limpo],
    };
  }

  /// Atlas, regra 588: consulta só do artigo escolhido. Sem
  /// resultado exato, volta vazio honesto, nunca questão de
  /// outro artigo para encher a sessão.
  Future<List<QuestaoPrime>> _questoesArtigoExato(FiltroQuestoesPrime f) async {
    final db = _db;
    if (db == null) throw StateError('Chave publica nao configurada nesta build.');
    const selects = [
      'id,cargo,cargo_id,nivel,disciplina,assunto,tema_central,ano,banca,orgao,prova,texto_associado,imagem_url,enunciado,alt_a,alt_b,alt_c,alt_d,alt_e,gabarito_oficial,gabarito_comentado,comentario_ia,correct_comment,incorrect_comment,base_legal,lei_slug,artigo_numero',
      colunasQuestaoPrimeEstudos,
    ];
    Object? ultimoErro;
    var consultaOk = false;
    final porId = <String, QuestaoPrime>{};
    for (final select in selects) {
      // Lei e artigo filtram no servidor e a leitura pagina
      // completa: limit de 2000 era cortado em 1000 e a
      // questao do artigo podia ficar fora da pagina.
      // Exato primeiro: lei_slug e artigo_numero no servidor.
      // A busca ampla por trecho em base_legal varre a tabela
      // inteira paginando todo art. parecido, entao ela so roda
      // como reserva quando o exato nao achou nada.
      // Variantes do slug, cf e cf88, tambem no exato: sem isto
      // o slug gravado na outra forma caia na varredura ampla
      // de base_legal, a consulta mais pesada da rota.
      final consultasExatas = <Future<List<Map<String, dynamic>>> Function()>[
        for (final slug in _variantesSlugLeiPrime(f.leiSlug!)) ...[
            () => paginarPostgrest(
                  (inicio, fim) => db
                      .from('questoes')
                      .select(select)
                      .eq('lei_slug', slug)
                      .eq('artigo_numero', f.artigoNumero!)
                      .order('id', ascending: true)
                      .range(inicio, fim),
                ),
            () => paginarPostgrest(
                  (inicio, fim) => db
                      .from('questoes')
                      .select(select)
                      .eq('lei_slug', slug)
                      .eq('artigo_numero', '${f.artigoNumero}')
                      .order('id', ascending: true)
                      .range(inicio, fim),
                ),
          ],
      ];
      final consultasAmplas = <Future<List<Map<String, dynamic>>> Function()>[
        () => paginarPostgrest(
              (inicio, fim) => db
                  .from('questoes')
                  .select(select)
                  .ilike('base_legal', '%art%${f.artigoNumero}%')
                  .order('id', ascending: true)
                  .range(inicio, fim),
              limiteTotal: 1000,
            ),
        if (f.materia != null && f.materia!.isNotEmpty)
          () => paginarPostgrest(
                (inicio, fim) => db
                    .from('questoes')
                    .select(select)
                    .ilike('disciplina', '%${f.materia}%')
                    .ilike('base_legal', '%art%${f.artigoNumero}%')
                    .order('id', ascending: true)
                    .range(inicio, fim),
              ),
        if (f.leiNome != null && f.leiNome!.isNotEmpty)
          () => paginarPostgrest(
                (inicio, fim) => db
                    .from('questoes')
                    .select(select)
                    .ilike('base_legal', '%${f.leiNome}%')
                    .ilike('base_legal', '%art%${f.artigoNumero}%')
                    .order('id', ascending: true)
                    .range(inicio, fim),
              ),
      ];
      // Para na primeira consulta que acha questao do artigo.
      // Antes as duas formas do numero rodavam sempre, dobrando
      // a espera da abertura, e as amplas seguintes eram
      // subconjunto da primeira ampla, varredura repetida sem
      // trazer linha nova. Ampla seguinte so entra se a
      // anterior falhar de verdade.
      Future<void> rodar(
        List<Future<List<Map<String, dynamic>>> Function()> consultas, {
        bool pararAoAchar = false,
        bool pararAoResponder = false,
      }) async {
        for (final consulta in consultas) {
          var respondeu = false;
          try {
            final rows = await consulta()
                .timeout(const Duration(seconds: 20));
            consultaOk = true;
            respondeu = true;
            for (final q in rows
                .map(QuestaoPrime.fromJson)
                .where((q) => q.valida)
                .where((q) => questaoCombinaLeiArtigoPrime(
                      q,
                      leiSlug: f.leiSlug!,
                      artigo: f.artigoNumero!,
                      leiNome: f.leiNome,
                      materia: f.materia,
                      artigoRotulo: f.artigoRotulo,
                    ))) {
              porId[q.id] = q;
            }
          } catch (e) {
            ultimoErro = e;
          }
          if (pararAoAchar && porId.isNotEmpty) return;
          if (pararAoResponder && respondeu) return;
        }
      }

      await rodar(consultasExatas, pararAoAchar: true);
      if (porId.isEmpty) {
        await rodar(consultasAmplas, pararAoResponder: true);
      }
      if (consultaOk) break;
    }
    if (!consultaOk && ultimoErro != null) throw ultimoErro!;
    final lista = porId.values.toList();
    if (f.embaralhado) lista.shuffle(Random());
    return f.quantidadeTodas ? lista : lista.take(f.quantidade).toList();
  }

  Future<List<FlashcardPrime>> _flashcardsArtigoExato(
    FiltroFlashcardsPrime f,
  ) async {
    final db = _db;
    if (db == null) throw StateError('Chave publica nao configurada nesta build.');
    const selects = [
      'id,area,tema,subtema,pergunta,resposta,exemplo,base_legal,dica,reforco_conteudo,artigo_numero,lei_slug,tipo',
      'id,area,tema,subtema,pergunta,resposta,exemplo,base_legal,dica,reforco_conteudo,artigo_numero,lei_slug',
      'id,area,tema,subtema,pergunta,resposta,exemplo,base_legal,artigo_numero,lei_slug',
    ];
    Object? ultimoErro;
    var consultaOk = false;
    final porId = <String, FlashcardPrime>{};
    for (final select in selects) {
      // Lei e artigo filtram no servidor, paginado completo.
      // Baixar a lei inteira com limit e filtrar o artigo no
      // aparelho perdia card fora das primeiras 1000 linhas.
      // Exato primeiro, igual questoes: a busca ampla em
      // base_legal so roda se o exato nao achou card nenhum.
      final consultasExatas = <Future<List<Map<String, dynamic>>> Function()>[
        for (final slug in _variantesSlugLeiPrime(f.leiSlug!)) ...[
          () => paginarPostgrest(
                (inicio, fim) => db
                    .from('flashcards_cards')
                    .select(select)
                    .eq('lei_slug', slug)
                    .eq('artigo_numero', f.artigoNumero!)
                    .order('id', ascending: true)
                    .range(inicio, fim),
              ),
          () => paginarPostgrest(
                (inicio, fim) => db
                    .from('flashcards_cards')
                    .select(select)
                    .eq('lei_slug', slug)
                    .eq('artigo_numero', '${f.artigoNumero}')
                    .order('id', ascending: true)
                    .range(inicio, fim),
              ),
        ],
        if (f.artigoRotulo != null)
          for (final slug in _variantesSlugLeiPrime(f.leiSlug!))
            () => paginarPostgrest(
                  (inicio, fim) => db
                      .from('flashcards_cards')
                      .select(select)
                      .eq('lei_slug', slug)
                      .inFilter('artigo_numero', [
                        f.artigoRotulo!,
                        normalizarRotuloArtigoPrime(f.artigoRotulo),
                        normalizarRotuloArtigoPrime(f.artigoRotulo)
                            .toUpperCase(),
                      ])
                      .order('id', ascending: true)
                      .range(inicio, fim),
                ),
      ];
      final consultasAmplas = <Future<List<Map<String, dynamic>>> Function()>[
        () => paginarPostgrest(
              (inicio, fim) {
                var q = db
                    .from('flashcards_cards')
                    .select(select)
                    .ilike('base_legal', '%art%${f.artigoNumero}%');
                if (f.leiNome != null && f.leiNome!.isNotEmpty) {
                  q = q.ilike('base_legal', '%${f.leiNome}%');
                }
                return q.order('id', ascending: true).range(inicio, fim);
              },
            ),
      ];
      // Consultas exatas em paralelo: em fila eram 3 idas ao
      // servidor, 6 na Constituicao com as duas variantes de
      // slug, antes do primeiro card do artigo. Dedupe por id
      // continua valendo, escrita no mapa e atomica por card.
      Future<void> rodar(
        List<Future<List<Map<String, dynamic>>> Function()> consultas,
      ) async {
        await Future.wait([
          for (final consulta in consultas)
            () async {
              try {
                final rows = await consulta()
                .timeout(const Duration(seconds: 20));
                consultaOk = true;
                for (final c in rows
                    .map(FlashcardPrime.fromJson)
                    .where((c) => c.valido)
                    .where((c) => flashcardCombinaLeiArtigoPrime(
                          c,
                          leiSlug: f.leiSlug!,
                          artigo: f.artigoNumero!,
                          leiNome: f.leiNome,
                          artigoRotulo: f.artigoRotulo,
                        ))) {
                  porId[c.id] = c;
                }
              } catch (e) {
                ultimoErro = e;
              }
            }(),
        ]);
      }

      await rodar(consultasExatas);
      if (porId.isEmpty) await rodar(consultasAmplas);
      if (consultaOk) break;
    }
    if (!consultaOk && ultimoErro != null) throw ultimoErro!;
    final lista = porId.values.toList();
    if (f.embaralhado) lista.shuffle(Random());
    return lista.take(f.quantidade).toList();
  }

  /// Filtro avancado com pool do tamanho do uso. A RPC
  /// questoes_filtrar devolve setof questoes com limit 1000 no
  /// servidor e todas as colunas: para uma sessao de 20, o
  /// toque baixava ate 1000 questoes inteiras, com enunciado,
  /// alternativas e comentarios, e usava 20. O limite e as
  /// colunas enxutas vao na propria chamada, igual a consulta
  /// direta de reserva. Com status, o pool segue largo porque
  /// o status filtra no aparelho depois da RPC. Se a chamada
  /// enxuta falhar, a reserva direta abaixo continua valendo.
  Future<Object?> _questoesFiltrarRpc(FiltroQuestoesPrime f) async {
    final db = _db;
    if (db == null) {
      throw StateError('Chave publica nao configurada nesta build.');
    }
    final pool = f.quantidadeTodas || f.status.isNotEmpty
        ? 1000
        : min(max(f.quantidade * 4, 100), 1000);
    return db
        .rpc(
          'questoes_filtrar',
          params: {
            '_segmentos': f.segmentos.isEmpty ? null : f.segmentos,
            '_disciplinas': f.disciplinas.isEmpty ? null : f.disciplinas,
            '_materias': f.materias.isEmpty ? null : f.materias,
            '_assuntos': f.assuntos.isEmpty ? null : f.assuntos,
            '_anos': f.anos.isEmpty ? null : f.anos,
            '_bancas': f.bancas.isEmpty ? null : f.bancas,
          },
        )
        .select(
          colunasQuestaoPrimeEstudos,
        )
        .limit(pool)
        .timeout(const Duration(seconds: 15));
  }

  @override
  Future<List<QuestaoPrime>> questoes(FiltroQuestoesPrime f) async {
    if (f.artigoExato) return _questoesArtigoExato(f);
    Object? ultimoErro;
    var consultaDiretaOk = false;
    if (f.modo == 'favoritas' || f.status.contains('favoritas')) {
      final favoritas = await _questoesFavoritas();
      final filtradas = await _aplicarStatus(favoritas, f);
      if (filtradas.isNotEmpty) return filtradas;
      if (favoritas.isNotEmpty) return const [];
    }
    try {
      final data = f.modo == 'revisar'
          ? await _rpc('questoes_para_revisar', {'_limit': f.quantidade})
          : f.avancado
          ? await _questoesFiltrarRpc(f)
          : await _rpc('questoes_sortear', {
              '_nivel': null,
              '_area': f.area,
              '_cargo_id': null,
              '_limit': f.quantidade,
              '_excluir_respondidas': f.novas || f.modo == 'novas',
            });
      final lista = await _aplicarStatus(
        _linhas(data)
            .map(QuestaoPrime.fromJson)
            .where((q) => q.valida)
            .toList(),
        f,
      );
      if (lista.isNotEmpty) return lista;
    } catch (e) {
      ultimoErro = e;
    }
    final db = _db;
    if (db != null) {
      try {
        // Sem RPC, a consulta direta precisa honrar a multi-selecao da
        // gaveta. Disciplinas, bancas e anos vem exatos das opcoes, entao
        // vao em inFilter. Assunto da gaveta e o principal, que pode ser
        // trecho de assunto ou de tema_central, entao cada assunto busca
        // por trecho nas duas colunas e o _aplicarStatus fecha o filtro
        // local, inclusive status e segmento derivado.
        // Teto do PostgREST: limit acima de 1000 volta cortado
        // sem aviso, entao a reserva nunca pede mais que isso.
        final limite = min(
          f.status.isEmpty
              ? max(f.quantidade * 4, 100)
              : max(f.quantidade * 20, 1000),
          1000,
        );
        Future<List<Map<String, dynamic>>> buscar() async {
          dynamic q = db
              .from('questoes')
              .select(
                colunasQuestaoPrimeEstudos,
              );
          if (f.area != null) q = q.ilike('disciplina', '%${f.area}%');
          if (f.disciplinas.length == 1) {
            q = q.ilike('disciplina', '%${f.disciplinas.first}%');
          } else if (f.disciplinas.length > 1) {
            q = q.inFilter('disciplina', f.disciplinas);
          }
          if (f.materias.isNotEmpty) {
            q = q.inFilter('tema_central', f.materias);
          }
          if (f.assuntos.isNotEmpty) {
            q = q.inFilter('assunto', f.assuntos);
          }
          if (f.bancas.length == 1) {
            q = q.ilike('banca', '%${f.bancas.first}%');
          } else if (f.bancas.length > 1) {
            q = q.inFilter('banca', f.bancas);
          }
          if (f.anos.isNotEmpty) q = q.inFilter('ano', f.anos);
          return _linhas(await q.limit(limite));
        }

        final rows = await buscar();
        consultaDiretaOk = true;
        final lista = await _aplicarStatus(
          rows.map(QuestaoPrime.fromJson).where((e) => e.valida).toList(),
          f,
        );
        if (lista.isNotEmpty) return lista;
      } catch (e) {
        ultimoErro = e;
      }
      try {
        final rows = await buscarTabela(
          'aprender_blocos',
          select: 'id,payload,resposta_correta',
          filtros: {'tipo': 'pergunta'},
          limite: min(
            f.status.isEmpty
                ? max(f.quantidade * 4, 100)
                : max(f.quantidade * 20, 1000),
            1000,
          ),
        );
        final lista = await _aplicarStatus(
          rows.map(QuestaoPrime.fromJson).where((e) => e.valida).toList(),
          f,
        );
        if (lista.isNotEmpty) return lista;
      } catch (_) {
        // aprender_blocos opcional: a tabela pode nao existir no banco
        // novo, como no erro PGRST205 do Galaxy. Ausencia dela nunca
        // lanca nem mascara o resultado da tabela questoes.
      }
    }
    // Consulta direta respondeu e nao achou nada com esse filtro: vazio
    // honesto. RPC ausente nao vira erro para a pessoa nesse caso.
    if (consultaDiretaOk) return const [];
    if (ultimoErro != null) throw ultimoErro!;
    return const [];
  }

  Future<void> _fila(
      String chave, Map<String, dynamic> item, String dedupe) async {
    await enfileirarOffline(chave, {...item, '_dedupe': dedupe});
  }

  /// Drena as filas offline antes de registrar o novo, para o
  /// progresso antigo subir primeiro e nada ficar preso no aparelho.
  Future<void> _drenarFilas(SupabaseClient db, String userId) async {
    await drenarFilaOffline(
      'questoes_respostas_fila_v1',
      userId: userId,
      enviar: (item) => db.from('questoes_respostas').insert(item),
    );
    await drenarFilaOffline(
      'flashcards_progresso_fila_v1',
      userId: userId,
      enviar: (item) => db
          .from('flashcards_progresso')
          .upsert(item, onConflict: 'user_id,card_id'),
    );
  }

  @override
  Future<void> registrarQuestao(
    QuestaoPrime q,
    String alternativa,
    bool acertou,
    int tempoMs,
  ) async {
    final db = _db;
    final user = db?.auth.currentUser;
    final item = {
      'questao_id': q.id,
      'alternativa': alternativa,
      'acertou': acertou,
      'tempo_ms': tempoMs.clamp(0, 3600000),
      'contexto': 'pratica',
      if (user != null) 'user_id': user.id,
    };
    if (db == null || user == null || q.origem != 'questoes') {
      await _fila('questoes_respostas_fila_v1', item,
          'questao:${q.id}:$alternativa:$tempoMs');
      return;
    }
    try {
      await _drenarFilas(db, user.id);
      await db.from('questoes_respostas').insert(item);
      await registrarSessaoEstudo(
        mode: 'questoes',
        total: 1,
        correct: acertou ? 1 : 0,
        tabelaNome: q.disciplina ?? '',
        artigoNumero: q.id,
      );
      await registrarUsoFuncao(
        'questoes',
        referencia: q.id,
        segundos: tempoMs ~/ 1000,
      );
    } catch (_) {
      await _fila('questoes_respostas_fila_v1', item,
          'questao:${q.id}:$alternativa:$tempoMs');
    }
  }

  @override
  Future<List<String>> areasFlashcards() async {
    try {
      final rows = _linhas(await _rpc('flashcards_resumo_areas'));
      final areas =
          rows
              .map((r) => _s(r['area']))
              .where((e) => e.isNotEmpty)
              .toSet()
              .toList()
            ..sort();
      if (areas.isNotEmpty) return areas;
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'questoes_flashcards_prime'); }
    final db = _db;
    if (db == null) return const [];
    try {
      final rows = _linhas(
        await db.from('flashcards_areas').select('area').limit(200),
      );
      return rows
          .map((r) => _s(r['area']))
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList()
        ..sort();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<String>> temasFlashcards(String area) async {
    try {
      final rows = _linhas(await _rpc('flashcards_temas', {'_area': area}));
      // Preserva a ordem cronologica/curricular devolvida pela fonte.
      // Ordenar por nome quebrava a progressao das Trilhas.
      final temas = rows
          .map((r) => _s(r['tema']))
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();
      if (temas.isNotEmpty) return temas;
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'questoes_flashcards_prime'); }
    // RPC flashcards_temas ainda pode nao existir no Supabase Estudos.
    // Reserva real direto de flashcards_cards, sem assunto inventado.
    final db = _db;
    if (db == null) return const [];
    try {
      // Distinct andando pelo tema ordenado, uma linha por
      // tema: paginar todos os cards da area so para listar
      // tema baixava dezenas de milhares de linhas repetidas.
      // A ordem final e a da trilha, _ordenarTemasTrilha.
      final temas = <String>[];
      String? ultimo;
      for (var volta = 0; volta < 2000; volta++) {
        var q = db
            .from('flashcards_cards')
            .select('tema')
            .eq('area', area)
            .not('tema', 'is', null);
        if (ultimo != null) q = q.gt('tema', ultimo);
        final rows = _linhas(
          await q.order('tema', ascending: true).limit(1),
        );
        if (rows.isEmpty) break;
        final tema = _s(rows.first['tema']);
        if (tema.isEmpty || tema == ultimo) break;
        temas.add(tema);
        ultimo = tema;
      }
      return temas;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<String>> temasFlashcardsLei(String leiSlug) async {
    try {
      final rows =
          _linhas(await _rpc('flashcards_temas_lei', {'_lei_slug': leiSlug}));
      final temas = rows
          .map((r) => _s(r['tema']))
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();
      if (temas.isNotEmpty) return temas;
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'questoes_flashcards_prime'); }
    // Reserva paginada de 1000 em 1000 filtrando lei_slug, nunca
    // uma leitura unica cortada pelo PostgREST.
    final db = _db;
    if (db == null) return const [];
    try {
      // Distinct andando pelo tema, igual temasFlashcards:
      // uma linha por tema, nunca todos os cards da lei.
      final temas = <String>[];
      String? ultimo;
      for (var volta = 0; volta < 2000; volta++) {
        var q = db
            .from('flashcards_cards')
            .select('tema')
            .eq('lei_slug', leiSlug)
            .inFilter('tipo', const ['lei_seca', 'sumula'])
            .not('tema', 'is', null);
        if (ultimo != null) q = q.gt('tema', ultimo);
        final rows = _linhas(
          await q.order('tema', ascending: true).limit(1),
        );
        if (rows.isEmpty) break;
        final tema = _s(rows.first['tema']);
        if (tema.isEmpty || tema == ultimo) break;
        temas.add(tema);
        ultimo = tema;
      }
      return temas;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<Map<String, dynamic>> contagensFiltroFlashcards({
    String? segmento,
    String? area,
    String? materia,
  }) async {
    try {
      final data = await _rpc('flashcards_filtro_counts', {
        '_segmento': segmento,
        '_area': area,
        '_materia': materia,
      });
      final mapa = data is Map
          ? Map<String, dynamic>.from(data)
          : data is List && data.isNotEmpty && data.first is Map
          ? Map<String, dynamic>.from(data.first as Map)
          : const <String, dynamic>{};
      if (mapa.isNotEmpty) return mapa;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'flashcards_filtro_counts');
    }
    final db = _db;
    if (db == null) return const {};
    // Sem area a reserva varria o catalogo inteiro e ainda
    // parava no teto de 10.000 contando errado. Contagem
    // geral e da RPC; reserva so da area escolhida.
    if (area == null) return const {};
    // Reserva paginada por area. Direito Penal, a maior, tem 5.917
    // cards conferidos em 2026-12-24, seis paginas de 1.000 no maximo.
    final linhas = <Map<String, dynamic>>[];
    try {
      for (var inicio = 0; inicio < 10000; inicio += 1000) {
        dynamic q = db
            .from('flashcards_cards')
            .select('area,tema,subtema,lei_slug,tipo');
        if (area != null) q = q.eq('area', area);
        final lote = _linhas(
          await q.order('id').range(inicio, inicio + 999)
              .timeout(const Duration(seconds: 8)),
        );
        linhas.addAll(lote);
        if (lote.length < 1000) break;
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'flashcards_filtro_reserva');
      return const {};
    }
    bool segmentoOk(Map<String, dynamic> r, String? valor) {
      final lei = _s(r['lei_slug']).isNotEmpty;
      return switch (valor) {
        'lei_artigo' => lei,
        'materias' => !lei,
        _ => true,
      };
    }

    final segmentos = <String, int>{'materias': 0, 'lei_artigo': 0};
    final areas = <String, int>{};
    final materias = <String, int>{};
    final assuntos = <String, int>{};
    var total = 0;
    for (final r in linhas) {
      final areaLinha = _s(r['area']);
      final materiaLinha = _s(r['tema']);
      final assuntoLinha = _s(r['subtema']);
      final okSegmento = segmentoOk(r, segmento);
      final okArea = area == null || areaLinha == area;
      final okMateria = materia == null || materiaLinha == materia;
      if (okArea && okMateria) {
        final chave = _s(r['lei_slug']).isNotEmpty ? 'lei_artigo' : 'materias';
        segmentos[chave] = segmentos[chave]! + 1;
      }
      if (okSegmento && okMateria && areaLinha.isNotEmpty) {
        areas[areaLinha] = (areas[areaLinha] ?? 0) + 1;
      }
      if (okSegmento && okArea && materiaLinha.isNotEmpty) {
        materias[materiaLinha] = (materias[materiaLinha] ?? 0) + 1;
      }
      if (okSegmento && okArea && okMateria && assuntoLinha.isNotEmpty) {
        assuntos[assuntoLinha] = (assuntos[assuntoLinha] ?? 0) + 1;
      }
      if (okSegmento && okArea && okMateria) total++;
    }
    return {
      'total': total,
      'segmentos': segmentos,
      'areas': areas,
      'materias': materias,
      'assuntos': assuntos,
    };
  }

  @override
  Future<List<FlashcardPrime>> flashcards(FiltroFlashcardsPrime f) async {
    if (f.artigoExato) return _flashcardsArtigoExato(f);
    Object? ultimoErro;
    var consultaDiretaOk = false;
    bool combina(FlashcardPrime c) {
      final temaCard = _s(c.tema).toLowerCase();
      final temaOk =
          f.temasEfetivos.isEmpty ||
          f.temasEfetivos.any((tema) {
            final alvo = tema.toLowerCase();
            return temaCard.contains(alvo) || alvo.contains(temaCard);
          });
      final assuntoOk =
          f.assuntos.isEmpty ||
          f.assuntos.any(
            (a) => _s(c.subtema).toLowerCase() == a.toLowerCase(),
          );
      final segmentoOk = switch (f.segmento) {
        'lei_artigo' => _s(c.leiSlug).isNotEmpty,
        'materias' => _s(c.leiSlug).isEmpty,
        _ => true,
      };
      final leiOk = f.leiSlug == null || _s(c.leiSlug) == f.leiSlug;
      final tipoCard = _s(c.tipo).toLowerCase();
      final tipoOk =
          f.tipos.isEmpty ||
          f.tipos.any((tipo) => tipoCard.contains(tipo.toLowerCase()));
      return temaOk && assuntoOk && segmentoOk && tipoOk && leiOk;
    }

    // Regra 663: sessao da lei vai direto na tabela filtrando
    // lei_slug, a RPC de sessao nao conhece lei e misturaria a
    // materia inteira na trilha da lei.
    try {
      if (f.leiSlug != null) throw StateError('sessao por lei direta');
      final data = await _rpc('flashcards_sessao', {
        '_areas': f.area == null ? null : [f.area],
        '_temas': f.temasEfetivos.isEmpty ? null : f.temasEfetivos,
        '_modo': f.modo,
        '_deck_id': null,
        '_limit': f.quantidade,
        '_tipos': f.tipos.isEmpty ? null : f.tipos,
      });
      var lista = _linhas(data)
          .map(FlashcardPrime.fromJson)
          .where((c) => c.valido && combina(c))
          .toList();
      if (f.embaralhado) lista.shuffle(Random());
      if (lista.isNotEmpty) return lista.take(f.quantidade).toList();
    } catch (e) {
      ultimoErro = e;
    }
    final db = _db;
    if (db != null) {
      // Causa do erro da rota em 2026-12-19: a RPC flashcards_sessao
      // ainda nao existe no Supabase Estudos (404) e a tabela
      // flashcards_cards ainda nao tem a coluna tipo (migration 001
      // nao aplicada), entao a consulta direta com tipo voltava 400 e
      // nenhum card aparecia. Tentar do select completo para o minimo,
      // sem depender de coluna que o banco ainda nao tem.
      String escaparIlike(String v) =>
          v.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');
      const selects = [
        'id,area,tema,subtema,pergunta,resposta,exemplo,base_legal,dica,reforco_conteudo,artigo_numero,lei_slug,tipo',
        'id,area,tema,subtema,pergunta,resposta,exemplo,base_legal,dica,reforco_conteudo,artigo_numero,lei_slug',
        'id,area,tema,subtema,pergunta,resposta',
      ];
      for (final select in selects) {
        try {
          dynamic q = db.from('flashcards_cards').select(select);
          if (f.leiSlug != null) {
            q = q.eq('lei_slug', f.leiSlug!);
          }
          if (f.area != null) {
            q = q.ilike('area', '%${escaparIlike(f.area!)}%');
          }
          if (f.temasEfetivos.length == 1) {
            q = q.eq('tema', f.temasEfetivos.first);
          } else if (f.temasEfetivos.length > 1) {
            q = q.inFilter('tema', f.temasEfetivos);
          }
          if (f.assuntos.isNotEmpty) {
            q = q.inFilter('subtema', f.assuntos);
          }
          if (f.segmento == 'lei_artigo') {
            q = q.not('lei_slug', 'is', null);
          } else if (f.segmento == 'materias') {
            q = q.isFilter('lei_slug', null);
          }
          // Filtro ja vai no servidor, lei, area, tema, assunto e
          // segmento: baixar 500 cards inteiros para mostrar 20
          // pesava a abertura da trilha da lei, que sempre cai
          // aqui. Margem de 3 vezes basta para embaralhar e
          // descartar invalido. Pool grande so quando o corte e
          // no aparelho, modo por status ou tipo.
          final corteNoAparelho =
              f.tipos.isNotEmpty ||
              const {
                'revisar',
                'compreendidos',
                'novos',
                'novo',
              }.contains(f.modo);
          final limite = corteNoAparelho
              ? min(max(f.quantidade * 10, 500), 1000)
              : min(max(f.quantidade * 3, f.quantidade), 1000);
          final rows = _linhas(await q.limit(limite));
          consultaDiretaOk = true;
          var lista = rows
              .map(FlashcardPrime.fromJson)
              .where((c) => c.valido && combina(c))
              .toList();
          lista = await _filtrarModoFlashcards(db, lista, f.modo);
          if (f.embaralhado) lista.shuffle(Random());
          if (lista.isNotEmpty) return lista.take(f.quantidade).toList();
          break;
        } catch (e) {
          ultimoErro = e;
        }
      }
      try {
        final rows = await buscarTabela(
          'aprender_blocos',
          select: 'id,payload',
          filtros: {'tipo': 'flashcard'},
          limite: max(f.quantidade * 3, 100),
        );
        var lista = rows
            .map(FlashcardPrime.fromJson)
            .where((c) => c.valido)
            .toList();
        if (f.area != null) {
          lista = lista
              .where(
                (c) => _s(c.area).toLowerCase().contains(f.area!.toLowerCase()),
              )
              .toList();
        }
        lista = lista.where(combina).toList();
        if (f.embaralhado) lista.shuffle(Random());
        if (lista.isNotEmpty) return lista.take(f.quantidade).toList();
      } catch (_) {
        // aprender_blocos opcional: ausencia da tabela nunca lanca nem
        // mascara o resultado de flashcards_cards.
      }
    }
    if (consultaDiretaOk) return const [];
    if (ultimoErro != null) throw ultimoErro!;
    return const [];
  }

  /// Modo da sessao na consulta direta, ja que a RPC ainda nao existe:
  /// revisar e compreendidos leem o status do dono em
  /// flashcards_progresso, novos exclui quem ja tem progresso.
  Future<List<FlashcardPrime>> _filtrarModoFlashcards(
    SupabaseClient db,
    List<FlashcardPrime> lista,
    String modo,
  ) async {
    if (lista.isEmpty ||
        !const {'revisar', 'compreendidos', 'novos', 'novo'}.contains(modo)) {
      return lista;
    }
    final user = db.auth.currentUser;
    if (user == null) return lista;
    try {
      // So o progresso dos cards da lista, no servidor em
      // lotes de ids, sem corte em 1000 do historico inteiro.
      final ids = lista.map((c) => c.id).where((id) => id.isNotEmpty).toSet().toList();
      final rows = <Map<String, dynamic>>[];
      for (var i = 0; i < ids.length; i += 200) {
        final lote = ids.sublist(i, min(i + 200, ids.length));
        rows.addAll(await paginarPostgrest(
          (inicio, fim) => db
              .from('flashcards_progresso')
              .select('card_id,status')
              .eq('user_id', user.id)
              .inFilter('card_id', lote)
              .order('card_id', ascending: true)
              .range(inicio, fim),
        ));
      }
      final statusPorCard = {
        for (final r in rows) _s(r['card_id']): _s(r['status']),
      };
      return switch (modo) {
        'revisar' =>
          lista.where((c) => statusPorCard[c.id] == 'revisar').toList(),
        'compreendidos' => lista
            .where((c) => statusPorCard[c.id] == 'compreendido')
            .toList(),
        _ => lista.where((c) => !statusPorCard.containsKey(c.id)).toList(),
      };
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'questoes_flashcards_prime');
      return lista;
    }
  }

  /// Revisao espacada: Revisar volta no fim da sessao e fica agendado
  /// para amanha, Compreendi avanca na escada 1, 3, 7, 15, 30 e 60
  /// dias. Agenda salva no aparelho e, quando a migration 012 rodar,
  /// tambem na conta em flashcards_progresso.
  Future<Map<String, dynamic>> _agendaRevisaoEspacada(
    FlashcardPrime c,
    String status,
  ) async {
    const escada = [1, 3, 7, 15, 30, 60];
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> agenda = {};
    try {
      final bruto = prefs.getString('flashcards_revisao_espacada_v1');
      if (bruto != null) {
        agenda = Map<String, dynamic>.from(jsonDecode(bruto) as Map);
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'questoes_flashcards_prime');
    }
    final anterior = agenda[c.id] is Map
        ? Map<String, dynamic>.from(agenda[c.id] as Map)
        : const <String, dynamic>{};
    final repeticoes = status == 'compreendido'
        ? ((_i(anterior['repeticoes']) ?? 0) + 1)
        : 0;
    final intervalo = status == 'compreendido'
        ? escada[min(repeticoes - 1, escada.length - 1)]
        : 1;
    final proxima = DateTime.now().toUtc().add(Duration(days: intervalo));
    final registro = {
      'intervalo_dias': intervalo,
      'repeticoes': repeticoes,
      'proxima_revisao_em': proxima.toIso8601String(),
    };
    agenda[c.id] = registro;
    await prefs.setString('flashcards_revisao_espacada_v1', jsonEncode(agenda));
    return registro;
  }

  @override
  Future<void> registrarFlashcard(FlashcardPrime c, String status) async {
    final db = _db;
    final user = db?.auth.currentUser;
    final item = {
      'card_id': c.id,
      'area': c.area,
      'tema': c.tema,
      'status': status,
      'ultima_resposta_em': DateTime.now().toUtc().toIso8601String(),
      if (user != null) 'user_id': user.id,
    };
    if (db == null || user == null) {
      await _fila(
          'flashcards_progresso_fila_v1', item, 'flashcard:${c.id}');
      return;
    }
    final agenda = await _agendaRevisaoEspacada(c, status);
    try {
      await _drenarFilas(db, user.id);
      try {
        await db
            .from('flashcards_progresso')
            .upsert({...item, ...agenda}, onConflict: 'user_id,card_id');
      } catch (_) {
        // Colunas da revisao espacada ainda nao existem antes da
        // migration 012: grava o progresso sem a agenda na conta, a
        // agenda continua salva no aparelho, nunca perde o status.
        await db
            .from('flashcards_progresso')
            .upsert(item, onConflict: 'user_id,card_id');
      }
      // Metricas juntas, nao em fila: sao independentes e cada
      // ida ao servidor somava no registro da resposta.
      await Future.wait([
        registrarSessaoEstudo(
          mode: 'flashcards',
          total: 1,
          correct: status == 'compreendido' ? 1 : 0,
          tabelaNome: c.area ?? '',
          artigoNumero: c.id,
        ),
        registrarUsoFuncao('flashcards', referencia: c.id),
      ]);
    } catch (_) {
      await _fila(
          'flashcards_progresso_fila_v1', item, 'flashcard:${c.id}');
    }
  }

  @override
  Future<void> salvarCaderno(
    String nome,
    FiltroQuestoesPrime filtro, {
    String descricao = 'Caderno personalizado',
    String cor = '#8B5CF6',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final lista = prefs.getStringList('questoes_cadernos_locais_v1') ?? [];
    final filtroJson = jsonEncode(filtro.toJson());
    final jaExisteLocal = lista.any((e) {
      try {
        final m = Map<String, dynamic>.from(jsonDecode(e) as Map);
        return _s(m['nome']).toLowerCase() == nome.trim().toLowerCase() &&
            jsonEncode(m['filtros']) == filtroJson;
      } catch (_) {
        return false;
      }
    });
    if (!jaExisteLocal) {
      lista.add(
        jsonEncode({
          'id': 'local-${DateTime.now().millisecondsSinceEpoch}',
          'nome': nome.trim(),
          'descricao': descricao,
          'cor': cor,
          'filtros': filtro.toJson(),
          'created_at': DateTime.now().toUtc().toIso8601String(),
        }),
      );
      await prefs.setStringList('questoes_cadernos_locais_v1', lista);
    }
    final db = _db;
    final user = db?.auth.currentUser;
    if (db == null || user == null || jaExisteLocal) return;
    try {
      await db.from('questoes_cadernos').insert({
        'user_id': user.id,
        'nome': nome.trim(),
        'descricao': descricao,
        'cor': cor,
        'icone': 'notebook',
        'filtros': filtro.toJson(),
        'total_estimado': filtro.quantidade,
      });
    } catch (_) {
      // Espelho local acima continua valendo sem rede ou sem tabela.
    }
  }
}

Widget _chip(String texto, bool ativo, VoidCallback onTap) => ChoiceChip(
  label: Text(texto),
  selected: ativo,
  onSelected: (_) => onTap(),
  selectedColor: corPrincipal,
  labelStyle: TextStyle(color: ativo ? Colors.white : corTexto),
);

Widget _estado(String texto, {VoidCallback? tentar}) => Center(
  child: Container(
    constraints: const BoxConstraints(maxWidth: 420),
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(
      color: const Color(0xFF2E3036).withValues(alpha: .55),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: corBorda),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.auto_awesome_outlined,
            size: 32, color: corMutedTexto),
        const SizedBox(height: 12),
        const Text(
          'Nada por aqui ainda',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w400),
        ),
        const SizedBox(height: 6),
        Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: corMutedTexto, fontSize: 14, height: 1.45),
        ),
        if (tentar != null) ...[
          const SizedBox(height: 14),
          FilledButton(
              onPressed: tentar, child: const Text('Tentar novamente')),
        ],
      ],
    ),
  ),
);

/// Partes de tema/topico vindas do banco. O banco junta varios temas e
/// topicos com ponto e virgula e codigo no fim, por exemplo
/// "Controle da Administracao Publica (ADM-11); Servicos publicos
/// (ADM-06)". A tela mostra so o principal, o primeiro, sem o codigo, e
/// os demais ficam no expansivo do cabecalho. Ordem de Mason em
/// 2026-12-19 a partir do print com um monte de tema e de topico.
List<String> partesTemaTopicoPrime(String? valor) {
  final partes = <String>[];
  final vistos = <String>{};
  for (final bruto in _s(valor).split(RegExp(r'[;\n|]+'))) {
    var parte = bruto.trim();
    parte = parte.replaceAll(RegExp(r'\s*\([^)]*\)\s*$'), '').trim();
    parte = parte.replaceAll(RegExp(r'\s*\[[^\]]*\]\s*$'), '').trim();
    parte = parte.replaceAll(RegExp(r'[\s,.\-]+$'), '').trim();
    if (parte.isEmpty) continue;
    if (!vistos.add(parte.toLowerCase())) continue;
    partes.add(parte);
  }
  return partes;
}

String principalTemaTopicoPrime(String? valor) {
  final partes = partesTemaTopicoPrime(valor);
  return partes.isEmpty ? '' : partes.first;
}
