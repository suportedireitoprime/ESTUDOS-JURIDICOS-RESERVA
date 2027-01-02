// Videoaulas APP.PRIME: catalogos, categorias, busca, favoritos,
// progresso e player. Banco Supabase Estudos primeiro, reserva real
// embutida de 100 aulas quando preview sem chave ou tabela ausente.
import 'registro_erros.dart';
import 'tema_estudos.dart' show leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos, BotaoVoltarEstudos;
import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'motion_navegacao_estudos.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'design_vacatio.dart';
import 'zoom_entrada_capa.dart';
import 'r2_compartilhado.dart';
import 'metricas_supabase.dart';
import 'paginacao_postgrest.dart';
import 'google_leitura.dart';
import 'google_servicos.dart';
import 'transicoes_pagina.dart';
import 'videoaulas_catalogo.dart';

export 'videoaulas_catalogo.dart';

const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _borda = Color(0xFF2A2A30);
const _muted = Color(0xFFA1A1AA);
const _vermelho = Color(0xFFE61942);

SupabaseClient? get _db {
  if (supabaseAnonKeyVacatio.isEmpty) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}

class TelaVideoaulas extends StatefulWidget {
  const TelaVideoaulas({super.key});
  @override
  State<TelaVideoaulas> createState() => _TelaVideoaulasState();
}

class _TelaVideoaulasState extends State<TelaVideoaulas> {
  // Cache de catálogo entre aberturas da rota. Sem ele, voltar para
  // Videoaulas repetia reserva, quatro consultas e indexação.
  static List<AulaVideo>? _cacheAulas;
  static DateTime? _cacheEm;

  List<AulaVideo> _aulas = const [];
  Map<String, List<AulaVideo>> _porCatalogo = const {};
  Map<String, List<AulaVideo>> _porArea = const {};
  Set<String> _favoritas = {};
  Set<String> _concluidas = {};
  List<String> _recentes = [];
  String _catalogo = 'areas';
  String _area = 'Todas';
  String _filtro = 'Todas';
  String _busca = '';
  Timer? _buscaTimer;
  bool _carregando = true;
  String _fonte = 'reserva embutida';

  @override
  void initState() {
    super.initState();
    final cache = _cacheAulas;
    if (cache != null && cache.isNotEmpty) {
      _definirAulas(cache, atualizarTela: false);
      _carregando = false;
      _fonte = 'catálogo em cache';
    }
    _carregar();
  }

  @override
  void dispose() {
    _buscaTimer?.cancel();
    super.dispose();
  }

  void _definirAulas(List<AulaVideo> aulas,
      {bool atualizarTela = true, bool doBanco = false}) {
    final ordenadas = [...aulas]
      ..sort((a, b) {
        final c = a.catalogo.compareTo(b.catalogo);
        return c != 0 ? c : a.ordem.compareTo(b.ordem);
      });
    final porCatalogo = <String, List<AulaVideo>>{};
    final porArea = <String, List<AulaVideo>>{};
    for (final aula in ordenadas) {
      porCatalogo.putIfAbsent(aula.catalogo, () => []).add(aula);
      if (aula.catalogo == 'areas') {
        final nomeArea = _nomeAreaDaAula(aula);
        if (nomeArea != null) {
          porArea.putIfAbsent(nomeArea, () => []).add(aula);
        }
      }
    }
    _aulas = ordenadas;
    _porCatalogo = porCatalogo;
    _porArea = porArea;
    _cacheAulas = ordenadas;
    // So o catalogo do banco carimba o prazo de 10 minutos. A
    // reserva embutida carimbava tambem e a proxima abertura
    // pulava o banco achando o cache fresco.
    if (doBanco) _cacheEm = DateTime.now();
    if (atualizarTela && mounted) setState(() {});
  }

  Future<List<AulaVideo>> _lerCatalogoBanco(
      SupabaseClient db, CatalogoVideoaulas catalogo) async {
    // Colunas explícitas e sem `descricao`: select('*') trazia a
    // descrição longa do YouTube de 1.085 aulas só para montar lista.
    final thumbCol = catalogo.id == 'areas' ? 'thumb' : 'thumbnail';
    final colunas = [
      'id',
      'video_id',
      'titulo',
      'sobre_aula',
      'duracao_segundos',
      'ordem',
      thumbCol,
      if (catalogo.temAreas) 'area',
    ].join(',');
    try {
      // Catalogo passa de 1000 aulas: range em loop, limit
      // maior era cortado pelo PostgREST e o total da tela
      // nascia errado.
      final linhas = await paginarPostgrest(
        (inicio, fim) => db
            .from(catalogo.tabela)
            .select(colunas)
            .order('ordem', ascending: true)
            .order('id', ascending: true)
            .range(inicio, fim)
            .timeout(const Duration(seconds: 12)),
      );
      return [
        for (final linha in linhas)
          AulaVideo.fromJson(
              catalogo.id, Map<String, dynamic>.from(linha)),
      ].where((a) => a.videoId.isNotEmpty).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _carregar() async {
    final prefsFuture = SharedPreferences.getInstance();
    final reservaFuture = () async {
      try {
        final bruto = await rootBundle
            .loadString('assets/videoaulas/catalogo_reserva.json');
        return [
          for (final item in jsonDecode(bruto) as List)
            AulaVideo.fromJson(
                '', Map<String, dynamic>.from(item as Map)),
        ].where((a) => a.videoId.isNotEmpty).toList();
      } catch (_) {
        return <AulaVideo>[];
      }
    }();
    final prefs = await prefsFuture;
    _favoritas = (prefs.getStringList('videoaulas_favoritas_v1') ?? []).toSet();
    _concluidas =
        (prefs.getStringList('videoaulas_concluidas_v1') ?? []).toSet();
    _recentes = prefs.getStringList('videoaulas_recentes_v1') ?? [];

    final cacheValido = _cacheAulas != null &&
        _cacheEm != null &&
        DateTime.now().difference(_cacheEm!) < const Duration(minutes: 10);
    if (!cacheValido) {
      final reserva = await reservaFuture;
      if (mounted && reserva.isNotEmpty && _aulas.length < reserva.length) {
        _definirAulas(reserva, atualizarTela: false);
      }
      if (mounted) {
        setState(() {
          // A reserva já abre a tela. O banco atualiza por trás,
          // sem segurar a rota num spinner.
          _carregando = _aulas.isEmpty;
          if (_fonte != 'catálogo em cache') _fonte = 'reserva embutida';
        });
      }
    } else if (mounted) {
      setState(() => _carregando = false);
    }

    final db = _db;
    if (db == null || cacheValido) return;
    final catalogosFuture = Future.wait([
      for (final catalogo in catalogosVideoaulas)
        _lerCatalogoBanco(db, catalogo),
    ]);
    final user = db.auth.currentUser;
    final contaFuture = () async {
      if (user == null) return;
      try {
        final respostas = await Future.wait([
          paginarPostgrest(
            (inicio, fim) => db
                .from('videoaulas_favoritos')
                .select('video_id,tabela')
                .eq('user_id', user.id)
                .order('tabela', ascending: true)
                .order('video_id', ascending: true)
                .range(inicio, fim),
          ),
          paginarPostgrest(
            (inicio, fim) => db
                .from('videoaulas_progresso')
                .select('video_id,tabela,concluida')
                .eq('user_id', user.id)
                .order('tabela', ascending: true)
                .order('video_id', ascending: true)
                .range(inicio, fim),
          ),
        ]).timeout(const Duration(seconds: 12));
        for (final f in respostas[0]) {
          final cat = catalogosVideoaulas
              .where((c) => c.tabela == textoVideoaulasCatalogo(f['tabela']))
              .firstOrNull;
          if (cat != null) _favoritas.add('${cat.id}:${textoVideoaulasCatalogo(f['video_id'])}');
        }
        for (final prog in respostas[1]) {
          if (prog['concluida'] == true) {
            final cat = catalogosVideoaulas
                .where((c) => c.tabela == textoVideoaulasCatalogo(prog['tabela']))
                .firstOrNull;
            if (cat != null) {
              _concluidas.add('${cat.id}:${textoVideoaulasCatalogo(prog['video_id'])}');
            }
          }
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'videoaulas'); }
    }();

    final catalogos = await catalogosFuture;
    await contaFuture;
    final mapa = <String, AulaVideo>{
      for (final aula in _aulas) aula.chave: aula,
    };
    var banco = 0;
    for (final aulas in catalogos) {
      for (final aula in aulas) {
        mapa[aula.chave] = aula;
        banco++;
      }
    }
    if (!mounted) return;
    if (banco > 0) {
      _definirAulas(mapa.values.toList(), atualizarTela: false, doBanco: true);
      _fonte = 'banco Supabase Estudos';
    }
    setState(() => _carregando = false);
  }

  Future<void> _salvarLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'videoaulas_favoritas_v1', _favoritas.toList());
    await prefs.setStringList(
        'videoaulas_concluidas_v1', _concluidas.toList());
    await prefs.setStringList('videoaulas_recentes_v1', _recentes);
  }

  Future<void> _alternarFavorita(AulaVideo aula) async {
    final favorita = _favoritas.contains(aula.chave);
    setState(() => favorita
        ? _favoritas.remove(aula.chave)
        : _favoritas.add(aula.chave));
    await _salvarLocal();
    final db = _db;
    final user = db?.auth.currentUser;
    if (db == null || user == null) return;
    try {
      if (favorita) {
        await db
            .from('videoaulas_favoritos')
            .delete()
            .eq('user_id', user.id)
            .eq('tabela', aula.catalogoInfo.tabela)
            .eq('video_id', aula.videoId);
      } else {
        await db.from('videoaulas_favoritos').insert({
          'user_id': user.id,
          'tabela': aula.catalogoInfo.tabela,
          'registro_id': aula.id,
          'video_id': aula.videoId,
          'titulo': aula.titulo,
          'area': aula.area,
          'thumb': aula.thumb,
        });
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'videoaulas'); }
  }

  Future<void> _alternarConcluida(AulaVideo aula) async {
    final concluida = _concluidas.contains(aula.chave);
    setState(() => concluida
        ? _concluidas.remove(aula.chave)
        : _concluidas.add(aula.chave));
    await _salvarLocal();
    final db = _db;
    final user = db?.auth.currentUser;
    if (db == null || user == null) return;
    try {
      await db.from('videoaulas_progresso').upsert({
        'user_id': user.id,
        'tabela': aula.catalogoInfo.tabela,
        'registro_id': aula.id,
        'video_id': aula.videoId,
        'concluida': !concluida,
        'tempo_atual': 0,
      });
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'videoaulas'); }
  }

  Future<void> _abrir(AulaVideo aula) async {
    setState(() {
      _recentes.remove(aula.chave);
      _recentes.insert(0, aula.chave);
      _recentes = _recentes.take(30).toList();
    });
    unawaited(_salvarLocal());
    registrarUsoFuncao('videoaulas', referencia: aula.chave);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _TelaPlayerVideoaula(
          aula: aula,
          favoritas: _favoritas,
          concluidas: _concluidas,
          onFavorita: _alternarFavorita,
          onConcluida: _alternarConcluida,
        ),
      ),
    );
    if (mounted) setState(() {});
  }


  /// Cada aula pertence a uma única área. Antes, qualquer termo solto
  /// do título contava a mesma aula em várias áreas, por exemplo
  /// Responsabilidade Criminal Ambiental em Penal e Ambiental, e
  /// Responsabilidade Civil do Estado em Civil e Administrativo.
  /// Agora vence o termo mais específico, o mais longo.
  String? _nomeAreaDaAula(AulaVideo aula) {
    final areaBanco = normalizarTextoVideoaulas(aula.area);
    for (final area in areasVideoaulas) {
      if (areaBanco == normalizarTextoVideoaulas(area.nome)) return area.nome;
    }
    final generica = areaBanco == 'areas do direito';
    final texto = generica ? normalizarTextoVideoaulas(aula.titulo) : areaBanco;
    String? melhor;
    var melhorPontos = 0;
    for (final area in areasVideoaulas) {
      for (final termo in area.termos) {
        final t = normalizarTextoVideoaulas(termo);
        if (texto.contains(t) && t.length > melhorPontos) {
          melhor = area.nome;
          melhorPontos = t.length;
        }
      }
    }
    return melhor;
  }

  List<AulaVideo> _aulasCatalogo(String id) => _porCatalogo[id] ?? const [];

  List<AulaVideo> _aulasArea(AreaVideoaulas area) =>
      _porArea[area.nome] ?? const [];

  Future<void> _abrirArea(AreaVideoaulas area) async {
    _catalogo = 'areas';
    _area = area.nome;
    _filtro = 'Todas';
    final aulasArea = _aulasArea(area);
    await Navigator.push(
      context,
      RotaPaginaEstudos<void>(
        builder: (_) => _TelaAreaVideoaulas(
          area: area,
          aulas: aulasArea,
          favoritas: _favoritas,
          concluidas: _concluidas,
          fonte: _fonte,
          onAbrir: _abrir,
          onFavorita: _alternarFavorita,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  List<AulaVideo> get _filtradas {
    final busca = normalizarTextoVideoaulas(_busca);
    Iterable<AulaVideo> base;
    if (_filtro == 'Favoritas') {
      base = _aulas.where((a) => _favoritas.contains(a.chave));
    } else if (_filtro == 'Continuar') {
      final porChave = {for (final a in _aulas) a.chave: a};
      base = [
        for (final chave in _recentes)
          if (porChave[chave] != null) porChave[chave]!,
      ];
    } else if (_area != 'Todas' && _catalogo == 'areas') {
      base = _aulasArea(
          areasVideoaulas.firstWhere((a) => a.nome == _area));
    } else {
      base = _aulasCatalogo(_catalogo);
    }
    return base.where((a) {
      if (_filtro == 'Concluídas' && !_concluidas.contains(a.chave)) {
        return false;
      }
      return busca.isEmpty || a.buscaNormalizada.contains(busca);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (!ServicosGoogleEstudos.funcaoAtiva('videoaulas')) {
      return const TelaFuncaoDesligadaGoogle(nome: 'Videoaulas');
    }
    final catalogo =
        catalogosVideoaulas.firstWhere((c) => c.id == _catalogo);
    final filtradas = _filtradas;
    final iniciantes = _aulasCatalogo('iniciante');
    final mostrandoBusca = _busca.trim().isNotEmpty || _filtro != 'Todas';
    final tituloLista = _filtro != 'Todas'
        ? _filtro
        : _area != 'Todas'
            ? _area
            : catalogo.titulo;
    return Scaffold(
      backgroundColor: _fundo,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Painel e busca encaixados igual ao Início: busca
                  // sobe 32 por trás dos cantos arredondados do painel.
                  Stack(clipBehavior: Clip.none, children: [
                    Padding(
                      padding: EdgeInsets.only(
                          top: topoBuscaEncaixadaPainelEstudos(context)),
                      child: _BuscaVideoaulas(
                        valor: _busca,
                        onChanged: (v) {
                          _buscaTimer?.cancel();
                          _buscaTimer = Timer(
                              const Duration(milliseconds: 180), () {
                            if (mounted) setState(() => _busca = v);
                          });
                        },
                        onLimpar: () {
                          _buscaTimer?.cancel();
                          setState(() => _busca = '');
                        },
                      ),
                    ),
                    CapaVideoaulasPrime(
                      onVoltar: () => Navigator.maybePop(context),
                    ),
                  ]),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                    child: Row(
                      key: const Key('videoaulas-filtros-linha'),
                      children: [
                        for (final f in const [
                          'Todas',
                          'Continuar',
                          'Favoritas',
                          'Concluídas'
                        ]) ...[
                          Expanded(
                            child: ChoiceChip(
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(f, maxLines: 1),
                              ),
                              selected: _filtro == f,
                              onSelected: (_) =>
                                  setState(() => _filtro = f),
                              selectedColor: _vermelho,
                              backgroundColor: _card,
                              showCheckmark: false,
                              labelPadding:
                                  const EdgeInsets.symmetric(horizontal: 2),
                              labelStyle: TextStyle(
                                  color: _filtro == f
                                      ? Colors.white
                                      : _muted,
                                  fontWeight: FontWeight.w400),
                              side: const BorderSide(color: _borda),
                            ),
                          ),
                          if (f != 'Concluídas') const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  if (!mostrandoBusca) ...[
                    const SizedBox(height: 26),
                    _CabecalhoSecaoVideoaulas(
                      titulo: 'Para Iniciantes',
                      subtitulo: 'Fundamentos do Direito do zero',
                      acao: 'Ver todas',
                      onAcao: () => setState(() {
                        _catalogo = 'iniciante';
                        _area = 'Todas';
                      }),
                    ),
                    const SizedBox(height: 12),
                    if (_carregando)
                      const SizedBox(
                        height: 210,
                        child: Center(
                            child: CarregandoGotasMotion(
                                tamanho: 56, cor: _vermelho)),
                      )
                    else
                      SizedBox(
                        key: const Key('videoaulas-iniciantes-carrossel'),
                        height: 224,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          scrollCacheExtent:
                              const ScrollCacheExtent.pixels(180),
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 4),
                          itemCount: iniciantes.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 14),
                          itemBuilder: (_, i) => _CardCarrosselVideoaula(
                            aula: iniciantes[i],
                            numero: i + 1,
                            concluida:
                                _concluidas.contains(iniciantes[i].chave),
                            onTap: () => _abrir(iniciantes[i]),
                          ),
                        ),
                      ),
                    const SizedBox(height: 28),
                    const _CabecalhoSecaoVideoaulas(
                      titulo: 'Áreas do Direito',
                      subtitulo: 'Escolha uma área e estude pela trilha',
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Column(
                        key: const Key('videoaulas-areas-lista'),
                        children: [
                          for (var i = 0;
                              i < areasVideoaulas.length;
                              i++) ...[
                            Builder(builder: (_) {
                              final area = areasVideoaulas[i];
                              final aulasArea = _aulasArea(area);
                              final feitas = aulasArea
                                  .where(
                                      (a) => _concluidas.contains(a.chave))
                                  .length;
                              return _CardAreaVideoaulas(
                                area: area,
                                total: aulasArea.length,
                                feitas: feitas,
                                selecionada: _catalogo == 'areas' &&
                                    _area == area.nome,
                                onTap: () => _abrirArea(area),
                              );
                            }),
                            if (i < areasVideoaulas.length - 1)
                              const SizedBox(height: 12),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    const _CabecalhoSecaoVideoaulas(
                      titulo: 'Preparação OAB',
                      subtitulo: 'Prova objetiva e peça prático-profissional',
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        children: [
                          for (final c in catalogosVideoaulas.skip(2)) ...[
                            Expanded(
                              child: SizedBox(
                                height: 132,
                                child: _CardCategoria(
                                  catalogo: c,
                                  total: _aulasCatalogo(c.id).length,
                                  feitas: _aulasCatalogo(c.id)
                                      .where((a) =>
                                          _concluidas.contains(a.chave))
                                      .length,
                                  selecionado: _catalogo == c.id,
                                  onTap: () => setState(() {
                                    _catalogo = c.id;
                                    _area = 'Todas';
                                    _filtro = 'Todas';
                                  }),
                                ),
                              ),
                            ),
                            if (c.id == 'oab-primeira-fase')
                              const SizedBox(width: 12),
                          ],
                        ],
                      ),
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 28, 18, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tituloLista,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(
                            '${filtradas.length} aulas · Fonte: $_fonte',
                            style: const TextStyle(color: _muted)),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_carregando)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(
                      child:
                          CarregandoGotasMotion(tamanho: 44, cor: _vermelho)),
                ),
              )
            else if (filtradas.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'Nenhuma videoaula encontrada. Tente outra busca ou área.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 15),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 110),
                sliver: SliverList.separated(
                  itemCount: filtradas.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final aula = filtradas[i];
                    return _CardAulaVideo(
                      aula: aula,
                      favorita: _favoritas.contains(aula.chave),
                      concluida: _concluidas.contains(aula.chave),
                      onTap: () => _abrir(aula),
                      onFavorita: () => _alternarFavorita(aula),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tela completa da área, aberta da direita para a esquerda ao
/// tocar numa linha da lista de Áreas do Direito.
class _TelaAreaVideoaulas extends StatefulWidget {
  const _TelaAreaVideoaulas({
    required this.area,
    required this.aulas,
    required this.favoritas,
    required this.concluidas,
    required this.fonte,
    required this.onAbrir,
    required this.onFavorita,
  });
  final AreaVideoaulas area;
  final List<AulaVideo> aulas;
  final Set<String> favoritas, concluidas;
  final String fonte;
  final Future<void> Function(AulaVideo) onAbrir, onFavorita;
  @override
  State<_TelaAreaVideoaulas> createState() => _TelaAreaVideoaulasState();
}

class _TelaAreaVideoaulasState extends State<_TelaAreaVideoaulas> {
  @override
  Widget build(BuildContext context) {
    final area = widget.area;
    final feitas =
        widget.aulas.where((a) => widget.concluidas.contains(a.chave)).length;
    final pct = widget.aulas.isEmpty ? 0.0 : feitas / widget.aulas.length;
    return Scaffold(
      key: Key('videoaulas-area-tela-${area.nome}'),
      backgroundColor: _fundo,
      body: SafeArea(
        top: false,
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: alturaPainelImagemEstudos(context),
                  decoration: const BoxDecoration(
                    color: Color(0xFF050505),
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(32)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(fit: StackFit.expand, children: [
                    area.capaUrl.startsWith('assets/')
                        ? Image.asset(area.capaUrl,
                            cacheWidth: 1080,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _fallbackCapaArea(area))
                        : Image.network(area.capaUrl,
                            cacheWidth: 1080,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _fallbackCapaArea(area)),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Color(0xE6000000),
                            Color(0x66000000),
                            Colors.transparent
                          ],
                          stops: [0, .55, 1],
                        ),
                      ),
                    ),
                    const Positioned.fill(
                        child: BrilhoAmbiente(
                            veuLeitura: true,
                            protegerTituloEsquerda: true)),
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BotaoVoltarEstudos(
                                onPressed: () =>
                                    Navigator.maybePop(context)),
                            const Spacer(),
                            Text(area.nome,
                                maxLines: 2,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontFamily: 'PlayfairDisplay',
                                    fontSize: 30,
                                    height: 1.05,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Text(
                              widget.aulas.isEmpty
                                  ? 'Aguardando aulas do banco'
                                  : widget.aulas.length == 1
                                      ? '1 videoaula · $feitas concluída'
                                      : '${widget.aulas.length} videoaulas · $feitas concluídas',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13.5),
                            ),
                            const SizedBox(height: 12),
                            BarraFluxoMotion(
                                valor: pct,
                                altura: 6,
                                cor: area.cor,
                                corCompleta: area.cor,
                                corTrilha: Colors.white24,
                                mostrarRotulo: false,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 24, 18, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Videoaulas da área',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('Fonte: ${widget.fonte}',
                          style: const TextStyle(color: _muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (widget.aulas.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(28, 20, 28, 110),
                child: Text(
                  'Ainda não há videoaulas desta área no catálogo carregado. Quando o banco de Videoaulas estiver importado, elas aparecem aqui.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 15, height: 1.45),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 110),
              sliver: SliverList.separated(
                itemCount: widget.aulas.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final aula = widget.aulas[i];
                  return _CardAulaVideo(
                    aula: aula,
                    favorita: widget.favoritas.contains(aula.chave),
                    concluida: widget.concluidas.contains(aula.chave),
                    onTap: () async {
                      await widget.onAbrir(aula);
                      if (mounted) setState(() {});
                    },
                    onFavorita: () async {
                      await widget.onFavorita(aula);
                      if (mounted) setState(() {});
                    },
                  );
                },
              ),
            ),
        ]),
      ),
    );
  }
}

class _BotaoCircular extends StatelessWidget {
  const _BotaoCircular(
      {required this.icone, required this.rotulo, required this.onTap});
  final IconData icone;
  final String rotulo;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.black.withValues(alpha: .45),
        shape: const CircleBorder(),
        child: IconButton(
            tooltip: rotulo,
            onPressed: onTap,
            icon: Icon(icone, color: Colors.white)),
      );
}

class _CardCategoria extends StatelessWidget {
  const _CardCategoria({
    required this.catalogo,
    required this.total,
    required this.feitas,
    required this.selecionado,
    required this.onTap,
  });
  final CatalogoVideoaulas catalogo;
  final int total, feitas;
  final bool selecionado;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : feitas / total;
    return InkWell(
      key: Key('videoaulas-categoria-${catalogo.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            catalogo.cor,
            Color.lerp(catalogo.cor, Colors.black, .55)!
          ]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selecionado ? Colors.white : Colors.transparent,
              width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(catalogo.icone, color: Colors.white, size: 24),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(catalogo.titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700)),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(total == 0 ? 'Aguardando banco' : '$total aulas',
                  maxLines: 1,
                  style: const TextStyle(color: Colors.white70)),
            ),
            const SizedBox(height: 6),
            BarraFluxoMotion(
                valor: pct,
                altura: 6,
                cor: Colors.white,
                corCompleta: Colors.white,
                corTrilha: Colors.white24,
                mostrarRotulo: false,
              ),
          ],
        ),
      ),
    );
  }
}


class _CabecalhoSecaoVideoaulas extends StatelessWidget {
  const _CabecalhoSecaoVideoaulas({
    required this.titulo,
    required this.subtitulo,
    this.acao,
    this.onAcao,
  });
  final String titulo, subtitulo;
  final String? acao;
  final VoidCallback? onAcao;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 4,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo.toUpperCase(),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(subtitulo,
                      style: const TextStyle(color: _muted, fontSize: 12.5)),
                ],
              ),
            ),
            if (acao != null)
              TextButton.icon(
                onPressed: onAcao,
                icon: const Icon(Icons.chevron_right, size: 18),
                label: Text(acao!),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white70,
                  backgroundColor: Colors.white.withValues(alpha: .05),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
          ],
        ),
      );
}

class _CardCarrosselVideoaula extends StatelessWidget {
  const _CardCarrosselVideoaula({
    required this.aula,
    required this.numero,
    required this.concluida,
    required this.onTap,
  });
  final AulaVideo aula;
  final int numero;
  final bool concluida;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 244,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(fit: StackFit.expand, children: [
                    Image.network(
                      aula.thumb,
                      cacheWidth: 732,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => ColoredBox(
                        color: const Color(0xFF1E3A8A),
                        child: const Icon(Icons.play_circle_fill,
                            color: Colors.white, size: 42),
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xCC000000)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: _SeloVideoaula(
                          texto: '#${numero.toString().padLeft(2, '0')}',
                          cor: const Color(0xFFF59E0B)),
                    ),
                    Positioned(
                      right: 10,
                      top: 10,
                      child: _SeloVideoaula(
                        texto: concluida
                            ? 'Concluída'
                            : aula.duracao.isEmpty
                                ? 'Assistir'
                                : aula.duracao,
                        cor: concluida
                            ? const Color(0xFF16A34A)
                            : Colors.black,
                      ),
                    ),
                    const Center(
                      child: Icon(Icons.play_circle_fill,
                          color: Colors.white, size: 44),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 9),
              Text(aula.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      height: 1.25,
                      fontWeight: FontWeight.w400)),
              const SizedBox(height: 3),
              Text(aula.canal.isEmpty ? aula.area : aula.canal,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 12)),
            ],
          ),
        ),
      );
}

class _SeloVideoaula extends StatelessWidget {
  const _SeloVideoaula({required this.texto, required this.cor});
  final String texto;
  final Color cor;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: cor.withValues(alpha: .92),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white24),
        ),
        child: Text(texto,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w400)),
      );
}

Widget _fallbackCapaArea(AreaVideoaulas area) => DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          area.cor,
          Color.lerp(area.cor, Colors.black, .62)!
        ]),
      ),
      child: Icon(area.icone, color: Colors.white70, size: 52),
    );

class _CardAreaVideoaulas extends StatelessWidget {
  const _CardAreaVideoaulas({
    required this.area,
    required this.total,
    required this.feitas,
    required this.selecionada,
    required this.onTap,
  });
  final AreaVideoaulas area;
  final int total, feitas;
  final bool selecionada;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : feitas / total;
    return Material(
      color: _card,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('videoaulas-area-${area.nome}'),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selecionada ? Colors.white : _borda,
                width: selecionada ? 2 : 1),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 112,
                height: 104,
                child: Stack(fit: StackFit.expand, children: [
                  area.capaUrl.startsWith('assets/')
                      ? Image.asset(
                          area.capaUrl,
                          fit: BoxFit.cover,
                          cacheWidth: 336,
                          errorBuilder: (_, __, ___) => _fallbackCapaArea(area),
                        )
                      : Image.network(
                          area.capaUrl,
                    cacheWidth: 336,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                          area.cor,
                          Color.lerp(area.cor, Colors.black, .62)!
                        ]),
                      ),
                      child: Icon(area.icone,
                          color: Colors.white70, size: 52),
                    ),
                  ),
                ]),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Regra 701: nome da area em uma linha.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(area.nome,
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16.5,
                                height: 1.15,
                                fontWeight: FontWeight.w400)),
                      ),
                      const SizedBox(height: 5),
                      Text(
                          total == 0
                              ? 'Aguardando aulas do banco'
                              : total == 1
                                  ? '1 videoaula · $feitas concluída'
                                  : '$total videoaulas · $feitas concluídas',
                          maxLines: 2,
                          style: const TextStyle(
                              color: _muted, fontSize: 12.5, height: 1.25)),
                      const SizedBox(height: 9),
                      BarraFluxoMotion(
                          valor: pct,
                          altura: 6,
                          cor: area.cor,
                          corCompleta: area.cor,
                          corTrilha: Colors.white12,
                          mostrarRotulo: false,
                        ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: Icon(Icons.chevron_right, color: _muted, size: 24),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BuscaVideoaulas extends StatefulWidget {
  const _BuscaVideoaulas({
    required this.valor,
    required this.onChanged,
    required this.onLimpar,
  });
  final String valor;
  final ValueChanged<String> onChanged;
  final VoidCallback onLimpar;
  @override
  State<_BuscaVideoaulas> createState() => _BuscaVideoaulasState();
}

class _BuscaVideoaulasState extends State<_BuscaVideoaulas> {
  final _campo = TextEditingController();
  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Mesmo bloco, medidas e pílula da busca do Início
    // (BuscaVacatio), só que editável para filtrar as aulas.
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final campo = SizedBox(
      height: DesignVacatioTokens.alturaBusca,
      child:
            TextField(
              key: const Key('videoaulas-busca'),
              controller: _campo,
              onChanged: widget.onChanged,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Buscar videoaula, área ou canal',
                hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: .72), fontSize: 14),
                prefixIcon: Container(
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.fromLTRB(10, 10, 12, 10),
                  decoration: const BoxDecoration(
                      color: corPrincipalVacatio, shape: BoxShape.circle),
                  child: const Icon(Icons.search,
                      color: Colors.white, size: 20),
                ),
                suffixIcon: widget.valor.isEmpty
                    ? Icon(Icons.mic_none,
                        color: Colors.white.withValues(alpha: .55))
                    : IconButton(
                        tooltip: 'Limpar busca',
                        onPressed: () {
                          _campo.clear();
                          widget.onLimpar();
                        },
                        icon: const Icon(Icons.clear, color: Colors.white70),
                      ),
                filled: true,
                fillColor: const Color(0xFF09090B),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide:
                      BorderSide(color: Colors.white.withValues(alpha: .15)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide:
                      BorderSide(color: Colors.white.withValues(alpha: .15)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: _vermelho, width: 1.6),
                ),
              ),
            ),
    );
    return Container(
      key: const Key('videoaulas-busca-padrao-inicio'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B1B1F), Color(0xFF242429)],
        ),
        borderRadius: desktop
            ? BorderRadius.zero
            : const BorderRadius.vertical(
                bottom: Radius.circular(DesignVacatioTokens.raioPainel)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        const Positioned.fill(
            child: RepaintBoundary(child: BrilhoAmbiente(prata: true))),
        Padding(
          padding: desktop
              ? const EdgeInsets.fromLTRB(32, 20, 32, 20)
              : const EdgeInsets.fromLTRB(16, 48, 16, 20),
          child: desktop
              ? Row(children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Videoaulas, em segundos',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: Colors.white)),
                        SizedBox(height: 2),
                        Text(
                            'Busque por disciplina, assunto ou palavra-chave',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 12.5, color: Colors.white54)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(width: 520, child: campo),
                ])
              : Column(children: [
                  const Text('Videoaulas, em segundos',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w300,
                          letterSpacing: .5,
                          color: Colors.white)),
                  const SizedBox(height: 10),
                  campo,
                ]),
        ),
      ]),
    );
  }
}

class _CardAulaVideo extends StatelessWidget {
  const _CardAulaVideo({
    required this.aula,
    required this.favorita,
    required this.concluida,
    required this.onTap,
    required this.onFavorita,
  });
  final AulaVideo aula;
  final bool favorita, concluida;
  final VoidCallback onTap, onFavorita;
  @override
  Widget build(BuildContext context) => Material(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _borda),
            ),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Stack(children: [
                  Image.network(
                    aula.thumb,
                    width: 132,
                    height: 82,
                    cacheWidth: 396,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 132,
                      height: 82,
                      color: aula.catalogoInfo.cor,
                      child: const Icon(Icons.play_circle_fill,
                          color: Colors.white, size: 38),
                    ),
                  ),
                  const Positioned.fill(
                    child: Center(
                      child: Icon(Icons.play_circle_fill,
                          color: Colors.white, size: 34),
                    ),
                  ),
                  if (aula.duracao.isNotEmpty)
                    Positioned(
                      right: 5,
                      bottom: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(5)),
                        child: Text(aula.duracao,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 10.5)),
                      ),
                    ),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(aula.area,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: aula.catalogoInfo.cor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400)),
                    const SizedBox(height: 3),
                    Text(aula.titulo,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            height: 1.25,
                            fontWeight: FontWeight.w400)),
                    if (concluida) ...[
                      const SizedBox(height: 6),
                      const Row(children: [
                        Icon(Icons.check_circle,
                            color: Color(0xFF22C55E), size: 15),
                        SizedBox(width: 4),
                        Text('Concluída',
                            style: TextStyle(
                                color: Color(0xFF22C55E),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400)),
                      ]),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: favorita ? 'Remover dos favoritos' : 'Favoritar',
                onPressed: onFavorita,
                icon: Icon(
                  favorita ? Icons.favorite : Icons.favorite_border,
                  color: favorita ? _vermelho : _muted,
                ),
              ),
            ]),
          ),
        ),
      );
}

class _TelaPlayerVideoaula extends StatefulWidget {
  const _TelaPlayerVideoaula({
    required this.aula,
    required this.favoritas,
    required this.concluidas,
    required this.onFavorita,
    required this.onConcluida,
  });
  final AulaVideo aula;
  final Set<String> favoritas, concluidas;
  final Future<void> Function(AulaVideo) onFavorita, onConcluida;
  @override
  State<_TelaPlayerVideoaula> createState() => _TelaPlayerVideoaulaState();
}

class _TelaPlayerVideoaulaState extends State<_TelaPlayerVideoaula> {
  final _campoFeedback = TextEditingController();
  int _minhaNota = 0;
  double _mediaNota = 0;
  int _totalNotas = 0;
  bool _mostrarOpiniao = false;
  bool _opiniaoSalva = false;
  final Set<String> _tagsOpiniao = {};

  bool get _favorita => widget.favoritas.contains(widget.aula.chave);
  bool get _concluida => widget.concluidas.contains(widget.aula.chave);
  String get _chaveNota =>
      'videoaula_nota_local_${widget.aula.catalogo}_${widget.aula.videoId}';

  @override
  void initState() {
    super.initState();
    _carregarAvaliacao();
  }

  @override
  void dispose() {
    _campoFeedback.dispose();
    super.dispose();
  }

  Future<void> _carregarAvaliacao() async {
    final prefs = await SharedPreferences.getInstance();
    _minhaNota = prefs.getInt(_chaveNota) ?? 0;
    if (_minhaNota > 0) {
      _mediaNota = _minhaNota.toDouble();
      _totalNotas = 1;
    }
    if (mounted) setState(() {});
    final db = _db;
    if (db == null) return;
    final user = db.auth.currentUser;
    try {
      // Media e total de notas saem da lista: paginada
      // completa, sem corte em 1000 avaliacoes.
      final linhas = await paginarPostgrest(
        (inicio, fim) => db
            .from('videoaula_avaliacoes')
            .select('user_id,nota')
            .eq('video_id', widget.aula.videoId)
            .eq('tabela', widget.aula.catalogoInfo.tabela)
            .order('user_id', ascending: true)
            .range(inicio, fim)
            .timeout(const Duration(seconds: 10)),
      );
      final notas = [for (final linha in linhas) inteiroVideoaulasCatalogo(linha['nota'])]
          .where((n) => n >= 1 && n <= 5)
          .toList();
      final minha = linhas.where(
          (linha) => user != null && textoVideoaulasCatalogo(linha['user_id']) == user.id);
      if (!mounted) return;
      setState(() {
        if (notas.isNotEmpty) {
          _totalNotas = notas.length;
          _mediaNota = notas.reduce((a, b) => a + b) / notas.length;
        }
        if (minha.isNotEmpty) _minhaNota = inteiroVideoaulasCatalogo(minha.first['nota']);
      });
    } catch (_) {
      // Nota local continua valendo sem rede ou tabela.
    }
  }

  Future<void> _avaliar(int nota) async {
    final anterior = _minhaNota;
    setState(() {
      _minhaNota = nota;
      _mostrarOpiniao = true;
      _opiniaoSalva = false;
      _tagsOpiniao.clear();
      if (_totalNotas == 0) {
        _totalNotas = 1;
        _mediaNota = nota.toDouble();
      } else if (anterior == 0) {
        _mediaNota = ((_mediaNota * _totalNotas) + nota) / (_totalNotas + 1);
        _totalNotas++;
      } else {
        _mediaNota =
            ((_mediaNota * _totalNotas) - anterior + nota) / _totalNotas;
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_chaveNota, nota);
    final db = _db;
    final user = db?.auth.currentUser;
    var sincronizado = false;
    if (db != null && user != null) {
      try {
        await db.from('videoaula_avaliacoes').upsert({
          'user_id': user.id,
          'video_id': widget.aula.videoId,
          'tabela': widget.aula.catalogoInfo.tabela,
          'nota': nota,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'user_id,tabela,video_id').timeout(
            const Duration(seconds: 10));
        sincronizado = true;
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'videoaulas'); }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(sincronizado
            ? 'Avaliação salva: $nota de 5.'
            : 'Avaliação salva neste aparelho: $nota de 5.')));
  }

  List<String> get _tagsDisponiveis => _minhaNota < 3
      ? const [
          'Ficou confuso',
          'Muito rápido',
          'Faltou exemplo',
          'Áudio ruim',
          'Vídeo travou',
          'Não era o tema',
        ]
      : const [
          'Foi bem explicado',
          'Hierarquia clara',
          'Exemplos ajudaram',
          'Ritmo bom',
          'Direto ao ponto',
          'Quero mais assim',
        ];

  Future<void> _salvarOpiniao() async {
    final feedback = _campoFeedback.text.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        '${_chaveNota}_tags', _tagsOpiniao.toList());
    await prefs.setString('${_chaveNota}_feedback', feedback);
    final db = _db;
    final user = db?.auth.currentUser;
    if (db != null && user != null) {
      try {
        await db.from('videoaula_avaliacoes').upsert({
          'user_id': user.id,
          'video_id': widget.aula.videoId,
          'tabela': widget.aula.catalogoInfo.tabela,
          'nota': _minhaNota,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'user_id,tabela,video_id').timeout(
            const Duration(seconds: 10));
      } catch (_) {
        // Colunas de opinião podem não existir ainda. A nota já foi
        // salva e a opinião fica guardada no aparelho.
      }
    }
    if (!mounted) return;
    setState(() => _opiniaoSalva = true);
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Opinião registrada. Obrigado!')));
  }

  Widget _cardOpiniao() {
    final baixa = _minhaNota < 3;
    return TamanhoMovimentoMotion(
      duracao: const Duration(milliseconds: 320),
      curva: Curves.easeOutCubic,
      alinhamento: Alignment.topCenter,
      filho: !_mostrarOpiniao
          ? const SizedBox.shrink()
          : Container(
              key: const Key('videoaulas-card-opiniao'),
              margin: const EdgeInsets.only(top: 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    baixa
                        ? 'O que faltou nesta aula?'
                        : 'O que você mais gostou?',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: 4),
                  const Text('Escolha até 3 tags.',
                      style: TextStyle(color: _muted)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final tag in _tagsDisponiveis)
                        FilterChip(
                          key: Key('videoaulas-tag-$tag'),
                          label: Text(tag),
                          selected: _tagsOpiniao.contains(tag),
                          selectedColor: _vermelho,
                          backgroundColor: _fundo,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                              color: _tagsOpiniao.contains(tag)
                                  ? Colors.white
                                  : _muted,
                              fontWeight: FontWeight.w400),
                          side: const BorderSide(color: _borda),
                          onSelected: (marcada) {
                            setState(() {
                              if (marcada) {
                                if (_tagsOpiniao.length >= 3) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(const SnackBar(
                                          content: Text(
                                              'Escolha no máximo 3 tags.')));
                                  return;
                                }
                                _tagsOpiniao.add(tag);
                              } else {
                                _tagsOpiniao.remove(tag);
                              }
                              _opiniaoSalva = false;
                            });
                          },
                        ),
                    ],
                  ),
                  if (baixa) ...[
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('videoaulas-feedback-campo'),
                      controller: _campoFeedback,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 1000,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Conte o que faltou para melhorar...',
                        hintStyle: TextStyle(color: _muted),
                        counterText: '',
                        filled: true,
                        fillColor: _fundo,
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.all(Radius.circular(14)),
                          borderSide: BorderSide(color: _borda),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.all(Radius.circular(14)),
                          borderSide: BorderSide(color: _borda),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('videoaulas-opiniao-enviar'),
                    onPressed: _opiniaoSalva ? null : _salvarOpiniao,
                    icon: Icon(_opiniaoSalva
                        ? Icons.check_circle
                        : Icons.send_outlined),
                    label: Text(_opiniaoSalva
                        ? 'Opinião registrada'
                        : 'Enviar opinião'),
                    style: FilledButton.styleFrom(
                        backgroundColor: _vermelho),
                  ),
                ],
              ),
            ),
    );
  }

  Future<void> _compartilhar() async {
    final aula = widget.aula;
    await ServicosGoogleEstudos.compartilhar(
      '${aula.titulo}\n\n${aula.descricao}\n\n'
      'Estudos Jurídicos: https://direitoprime.com.br/videoaulas\n'
      'Vídeo: https://www.youtube.com/watch?v=${aula.videoId}',
      assunto: aula.titulo,
    );
  }

  Widget _acao({
    required Key chave,
    required IconData icone,
    required String rotulo,
    required VoidCallback onTap,
    bool ativa = false,
  }) {
    return Expanded(
      child: OutlinedButton.icon(
        key: chave,
        onPressed: onTap,
        icon: Icon(icone, size: 19),
        label: Text(rotulo, maxLines: 1, overflow: TextOverflow.ellipsis),
        style: OutlinedButton.styleFrom(
          foregroundColor: ativa ? _vermelho : Colors.white,
          side: BorderSide(color: ativa ? _vermelho : _borda),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 13),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final aula = widget.aula;
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _fundo,
        foregroundColor: Colors.white,
        title: const Text('Videoaula'),
        actions: [
          IconButton(
            key: const Key('videoaulas-compartilhar-topo'),
            tooltip: 'Compartilhar aula',
            onPressed: _compartilhar,
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      // Sem margem lateral: o vídeo encosta nas bordas e já nasce
      // tocando na mesma página, sem botão iniciar.
      body: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          PlayerYouTubeInlineEstudos(
            key: ValueKey('videoaulas-player-${aula.videoId}'),
            videoId: aula.videoId,
            titulo: aula.titulo,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(aula.area,
                    style: TextStyle(
                        color: aula.catalogoInfo.cor,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                Text(aula.titulo,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        height: 1.2,
                        fontWeight: FontWeight.w700)),
                if (aula.canal.isNotEmpty || aula.duracao.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Text(
                    [aula.canal, aula.duracao]
                        .where((e) => e.isNotEmpty)
                        .join(' · '),
                    style: const TextStyle(color: _muted),
                  ),
                ],
                const SizedBox(height: 12),
                const Text('Sobre esta aula',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w400)),
                const SizedBox(height: 6),
                Text(aula.descricao,
                    key: const Key('videoaulas-descricao-propria'),
                    style: const TextStyle(color: _muted, height: 1.45)),
                const SizedBox(height: 18),
                Row(children: [
                  _acao(
                    chave: const Key('videoaulas-compartilhar'),
                    icone: Icons.share_outlined,
                    rotulo: 'Compartilhar',
                    onTap: _compartilhar,
                  ),
                  const SizedBox(width: 8),
                  _acao(
                    chave: const Key('videoaulas-favoritar'),
                    icone:
                        _favorita ? Icons.favorite : Icons.favorite_border,
                    rotulo: _favorita ? 'Favoritada' : 'Favoritar',
                    ativa: _favorita,
                    onTap: () async {
                      await widget.onFavorita(aula);
                      if (mounted) setState(() {});
                    },
                  ),
                ]),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('videoaulas-concluir'),
                    onPressed: () async {
                      await widget.onConcluida(aula);
                      if (mounted) setState(() {});
                    },
                    icon: Icon(_concluida
                        ? Icons.check_circle
                        : Icons.check_circle_outline),
                    label: Text(_concluida ? 'Concluída' : 'Concluir'),
                    style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        padding: const EdgeInsets.symmetric(vertical: 13)),
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Avalie esta aula',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  _totalNotas == 0
                      ? 'Toque nas estrelas para avaliar.'
                      : '${_mediaNota.toStringAsFixed(1).replaceAll('.', ',')} de 5 · $_totalNotas ${_totalNotas == 1 ? 'avaliação' : 'avaliações'}',
                  style: const TextStyle(color: _muted),
                ),
                const SizedBox(height: 6),
                Row(
                  key: const Key('videoaulas-avaliacao'),
                  children: [
                    for (var nota = 1; nota <= 5; nota++)
                      IconButton(
                        key: Key('videoaulas-nota-$nota'),
                        tooltip: '$nota de 5',
                        onPressed: () => _avaliar(nota),
                        icon: Icon(
                          nota <= _minhaNota
                              ? Icons.star
                              : Icons.star_border,
                          color: nota <= _minhaNota
                              ? const Color(0xFFF59E0B)
                              : _muted,
                          size: 34,
                        ),
                      ),
                  ],
                ),
                _cardOpiniao(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Painel do topo no mesmo tamanho do painel do Início: 250 mais a
/// área segura no celular e 225 no desktop, cantos inferiores de 32,
/// imagem oficial e brilho subindo de baixo para cima.
class CapaVideoaulasPrime extends StatelessWidget {
  const CapaVideoaulasPrime({
    super.key,
    required this.onVoltar,
  });
  final VoidCallback onVoltar;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final altura =
        desktop ? 225.0 : 250.0 + MediaQuery.paddingOf(context).top;
    return Container(
      key: const Key('videoaulas-capa-prime'),
      height: altura,
      decoration: const BoxDecoration(
        color: Color(0xFF050505),
        borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(DesignVacatioTokens.raioPainel)),
        boxShadow: [
          BoxShadow(
              color: Color(0xCC000000), blurRadius: 28, offset: Offset(0, 14))
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(fit: StackFit.expand, children: [
        ZoomEntradaCapa(
          alinhamento: const Alignment(.42, -.48),
          child: Image.asset(
            'assets/videoaulas/videoaulas-hero-cover.webp',
            fit: BoxFit.cover,
            // Regra 705: painel decodifica perto da largura
            // exibida, com teto para desktop.
            cacheWidth: (MediaQuery.sizeOf(context).width *
                    MediaQuery.devicePixelRatioOf(context))
                .round()
                .clamp(720, 1600),
            gaplessPlayback: true,
            alignment: const Alignment(.42, -.48),
            errorBuilder: (_, __, ___) =>
                const ColoredBox(color: Color(0xFF3B0714)),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xE6000000), Color(0x66000000), Colors.transparent],
              stops: [0, .52, 1],
            ),
          ),
        ),
        const Positioned.fill(
            child: BrilhoAmbiente(
                veuLeitura: true, protegerTituloEsquerda: true)),
        Positioned(
          left: 18,
          top: 14 + MediaQuery.paddingOf(context).top,
          child: BotaoVoltarEstudos(onPressed: onVoltar),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('Videoaulas',
                      maxLines: 1,
                      style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'PlayfairDisplay',
                          fontSize: 29,
                          height: 1.02,
                          fontWeight: FontWeight.w600,
                          shadows: [
                            Shadow(
                                color: Colors.black,
                                blurRadius: 10,
                                offset: Offset(0, 3))
                          ])),
                ),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('em Trilhas',
                      maxLines: 1,
                      style: TextStyle(
                          color: Color(0xFFFF4D6D),
                          fontFamily: 'PlayfairDisplay',
                          fontStyle: FontStyle.italic,
                          fontSize: 32,
                          height: 1.02,
                          fontWeight: FontWeight.w700,
                          shadows: [
                            Shadow(
                                color: Color(0xAAE11D48),
                                blurRadius: 16,
                                offset: Offset(0, 2))
                          ])),
                ),
                const SizedBox(height: 7),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                        width: 3,
                        height: 32,
                        child: DecoratedBox(
                            decoration:
                                BoxDecoration(color: Color(0xFFFF4D6D)))),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Aulas esquematizadas por área. Domine o Direito.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: Color(0xE6FFFFFF),
                            fontFamily: 'PlayfairDisplay',
                            fontStyle: FontStyle.italic,
                            fontSize: 13,
                            height: 1.25),
                      ),
                    ),
                  ],
                ),
              ],
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

