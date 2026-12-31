// Feed desktop convertido do Vacatio real: pages/Feed.tsx no
// desktop, com painel azul cobalto proprio, carrossel de dias reais
// com noticia, grade de Noticias Juridicas e folha de leitura
// subindo de baixo. A fonte e a mesma do lib/feed.dart, tabela
// noticias_juridicas no Supabase da VPS, com as mesmas consultas do
// real: datas leves ate 800 linhas para montar os dias, 24 noticias
// do dia escolhido ou 12 em Todas. A lista pede conteudo_md porque
// a capa pode estar so na primeira imagem dele quando imagem_url
// vem vazia, e o texto e descartado apos extrair a capa.
//
// Posts Resumidos entram abaixo das noticias somente quando a
// tabela posts_resumidos responde com linhas, mesma consulta do
// PostsResumidosCarousel.tsx. Sem tabela ou sem linha, a secao nao
// aparece e nada e inventado. Visto usa a mesma chave local do
// FeedPosts.tsx (vacatio:posts_resumidos_vistos) e sincroniza em
// posts_resumidos_vistos quando ha sessao.
import 'registro_erros.dart';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_config.dart';
import 'design_vacatio.dart' show BrilhoAmbiente;
import 'feed_posts_modelo.dart';
import 'motion_cenas_estudos.dart';
export 'feed_posts_modelo.dart';
import 'feed.dart'
    show
        AreaNoticiaFeed,
        AreaNoticiaFeedX,
        NoticiaFeed,
        TextoNoticiaMarkdown,
        imagemCapaFeed,
        ordenarNoticiasTodasFeed,
        ymdFeed;

const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _borda = Color(0x14FFFFFF);
const _azulPainel = Color(0xFF0B192C);
const _azul = Color(0xFF2563EB);
const _azulClaro = Color(0xFF60A5FA);
const _azulTexto = Color(0xFF93C5FD);
const _muted = Color(0x8CFFFFFF);

const _semanas = ['DOM', 'SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB'];
const _meses = [
  'JAN', 'FEV', 'MAR', 'ABR', 'MAI', 'JUN',
  'JUL', 'AGO', 'SET', 'OUT', 'NOV', 'DEZ'
];
const _mesesCurtos = [
  'jan', 'fev', 'mar', 'abr', 'mai', 'jun',
  'jul', 'ago', 'set', 'out', 'nov', 'dez'
];
const _mesesLongos = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
  'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
];
const _semanasLongas = [
  'domingo', 'segunda-feira', 'terça-feira', 'quarta-feira',
  'quinta-feira', 'sexta-feira', 'sábado'
];

String _txt(Object? v) => v?.toString().trim() ?? '';

class DiaFeedDesktop {
  const DiaFeedDesktop({required this.ymd, required this.total});
  final String ymd;
  final int total;

  DateTime get data => DateTime.parse('${ymd}T00:00:00');
}

/// Agrupa as datas reais com noticia e conta por dia, igual ao
/// diasDisponiveis do Feed.tsx.
List<DiaFeedDesktop> agruparDiasFeedDesktop(List<DateTime> datas) {
  final mapa = <String, int>{};
  for (final data in datas) {
    final ymd = ymdFeed(data.toLocal());
    mapa[ymd] = (mapa[ymd] ?? 0) + 1;
  }
  final lista = mapa.entries
      .map((e) => DiaFeedDesktop(ymd: e.key, total: e.value))
      .toList()
    ..sort((a, b) => b.ymd.compareTo(a.ymd));
  return lista;
}

/// Dia vigente sempre selecionado ao abrir, ordem de Mason em
/// 2026-12-21, igual ao mobile: sem escolha da pessoa, o dia
/// efetivo e hoje mesmo sem noticia ainda hoje, nunca o dia mais
/// recente disfarcado de hoje. Escolha da pessoa, inclusive
/// Todas com '', manda depois do toque.
String diaEfetivoFeedDesktop(
    List<DiaFeedDesktop> dias, String? selecionado, DateTime agora) {
  if (selecionado != null) return selecionado;
  return ymdFeed(agora);
}

/// Grade do real: 3 colunas no lg e 4 no xl.
int colunasGradeFeedDesktop(double largura) => largura >= 1280 ? 4 : 3;

String rotuloDataFeedDesktop(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} de ${_mesesCurtos[d.month - 1]}';

String dataLongaFeedDesktop(DateTime d) =>
    '${_semanasLongas[d.weekday % 7]}, ${d.day} de ${_mesesLongos[d.month - 1]}';

String dataCompletaFeedDesktop(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} de ${_mesesLongos[d.month - 1]} de ${d.year}';

void _exigirChave() {
  if (supabaseAnonKeyVacatio.isEmpty) {
    throw StateError('Chave publica nao configurada nesta build.');
  }
}

/// Datas reais com noticia, so a coluna de data, ate 800 linhas.
Future<List<DiaFeedDesktop>> carregarDiasFeedDesktop() async {
  _exigirChave();
  final data = await Supabase.instance.client
      .from('noticias_juridicas')
      .select('data_publicacao')
      .not('data_publicacao', 'is', null)
      .order('data_publicacao', ascending: false)
      .limit(800)
      .timeout(const Duration(seconds: 12));
  final datas = <DateTime>[];
  for (final linha in (data as List).cast<Map<String, dynamic>>()) {
    final parsed = DateTime.tryParse(_txt(linha['data_publicacao']));
    if (parsed != null) datas.add(parsed);
  }
  return agruparDiasFeedDesktop(datas);
}

/// Select da listagem desktop. conteudo_md entra porque imagem_url
/// pode vir vazia e a capa estar na primeira imagem do conteudo,
/// caso real das 30 linhas conferidas. Sem ele, a grade cai no
/// icone de jornal no lugar da capa.
const selectNoticiasFeedDesktop =
    'id, titulo, imagem_url, categoria, data_publicacao, resumo, fonte, link, conteudo_md';

/// Reserva para banco ainda sem a coluna fonte, mantendo conteudo_md
/// para a capa continuar saindo do conteudo.
const selectNoticiasFeedDesktopSemFonte =
    'id, titulo, imagem_url, categoria, data_publicacao, resumo, link, conteudo_md';

Future<dynamic> _buscarNoticiasFeedDesktop(String select, String dia,
    {String? fonte}) {
  dynamic q = Supabase.instance.client
      .from('noticias_juridicas')
      .select(select)
      .order('data_publicacao', ascending: false);
  if (fonte != null) q = q.eq('fonte', fonte);
  if (dia.isNotEmpty) {
    final inicio = DateTime.parse('${dia}T00:00:00');
    final fim = inicio.add(const Duration(days: 1));
    q = q
        .gte('data_publicacao', inicio.toUtc().toIso8601String())
        .lt('data_publicacao', fim.toUtc().toIso8601String())
        .limit(fonte == null ? 24 : 12);
  } else {
    q = q.limit(fonte == null ? 12 : 8);
  }
  return q.timeout(const Duration(seconds: 12));
}

/// Noticias do dia escolhido, 24, ou Todas, 12. Os tetos baixos ja
/// limitam o peso de trazer conteudo_md para extrair a capa. Se o
/// banco ainda nao tiver a coluna fonte, repete sem ela.
Future<List<NoticiaFeed>> carregarNoticiasFeedDesktop(String dia) async {
  _exigirChave();
  List<Map<String, dynamic>> linhas;
  try {
    // Uma consulta por fonte: Concursos frequente nao ocupa a
    // grade inteira e Migalhas e OAB continuam presentes.
    final porFonte = await Future.wait([
      for (final fonte in const ['migalhas', 'gran_concursos', 'gran_oab'])
        _buscarNoticiasFeedDesktop(selectNoticiasFeedDesktop, dia,
            fonte: fonte),
    ]);
    linhas = [
      for (final parte in porFonte)
        ...(parte as List).cast<Map<String, dynamic>>()
    ];
  } catch (_) {
    final data =
        await _buscarNoticiasFeedDesktop(selectNoticiasFeedDesktopSemFonte, dia);
    linhas = (data as List).cast<Map<String, dynamic>>();
  }
  final vistos = <String>{};
  final noticias = linhas
      .map(NoticiaFeed.deLinha)
      .where((n) => n.titulo.isNotEmpty)
      .where((n) => n.link.isEmpty || vistos.add(n.link))
      .toList()
    ..sort((a, b) => b.dataPublicacao.compareTo(a.dataPublicacao));
  return noticias;
}

/// Texto completo ao abrir, mesma busca sob demanda do real.
Future<String?> carregarConteudoNoticiaDesktop(NoticiaFeed noticia) async {
  _exigirChave();
  final data = await Supabase.instance.client
      .from('noticias_juridicas')
      .select('conteudo_md')
      .eq('id', noticia.idBanco)
      .limit(1)
      .timeout(const Duration(seconds: 12));
  final linhas = (data as List).cast<Map<String, dynamic>>();
  if (linhas.isEmpty) return null;
  final md = _txt(linhas.first['conteudo_md']);
  return md.isEmpty ? null : md;
}

typedef CarregadorDiasFeedDesktop = Future<List<DiaFeedDesktop>> Function();
typedef CarregadorNoticiasFeedDesktop = Future<List<NoticiaFeed>> Function(
    String dia);
typedef CarregadorConteudoFeedDesktop = Future<String?> Function(
    NoticiaFeed noticia);
typedef CarregadorPostsFeedDesktop = Future<List<PostResumidoFeed>> Function();

/// Tela do Feed em tela larga. Quem integra decide o breakpoint,
/// 1024 igual ao use-desktop do real, e mostra TelaFeed do
/// lib/feed.dart abaixo disso.
class TelaFeedDesktop extends StatefulWidget {
  const TelaFeedDesktop({
    super.key,
    this.onVerTodas,
    this.carregarDias,
    this.carregarNoticias,
    this.carregarConteudo,
    this.carregarPosts,
  });

  /// Botao Ver todas do real leva para /noticias.
  final VoidCallback? onVerTodas;
  final CarregadorDiasFeedDesktop? carregarDias;
  final CarregadorNoticiasFeedDesktop? carregarNoticias;
  final CarregadorConteudoFeedDesktop? carregarConteudo;
  final CarregadorPostsFeedDesktop? carregarPosts;

  @override
  State<TelaFeedDesktop> createState() => _TelaFeedDesktopState();
}

class _TelaFeedDesktopState extends State<TelaFeedDesktop> {
  static const _kLidas = 'noticias_read_v1';
  static const _kVistos = 'vacatio:posts_resumidos_vistos';

  List<DiaFeedDesktop> _dias = const [];
  List<NoticiaFeed> _noticias = const [];
  List<PostResumidoFeed> _posts = const [];
  String? _diaSelecionado;
  AreaNoticiaFeed _area = AreaNoticiaFeed.todas;
  bool _carregando = true;
  bool _erro = false;
  bool _mostrarTodosPosts = false;
  Set<String> _lidas = {};
  Map<String, bool> _vistos = {};
  final _trilhoDias = ScrollController();

  String get _diaEfetivo =>
      diaEfetivoFeedDesktop(_dias, _diaSelecionado, DateTime.now());

  @override
  void initState() {
    super.initState();
    _carregar();
    _carregarMarcas();
  }

  @override
  void dispose() {
    _trilhoDias.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = false;
    });
    try {
      final dias = await (widget.carregarDias ?? carregarDiasFeedDesktop)();
      if (!mounted) return;
      setState(() => _dias = dias);
      await _carregarNoticias();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = _noticias.isEmpty;
      });
    }
    // Posts resumidos sao secao opcional, erro aqui nao derruba o Feed.
    try {
      final posts =
          await (widget.carregarPosts ?? carregarPostsResumidosFeed)();
      if (mounted) setState(() => _posts = posts);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'feed_desktop'); }
  }

  Future<void> _carregarNoticias() async {
    setState(() {
      _carregando = true;
      _erro = false;
    });
    try {
      final noticias = await (widget.carregarNoticias ??
          carregarNoticiasFeedDesktop)(_diaEfetivo);
      if (!mounted) return;
      setState(() {
        _noticias = noticias;
        _carregando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = true;
      });
    }
  }

  Future<void> _carregarMarcas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final brutoLidas = prefs.getString(_kLidas);
      final brutoVistos = prefs.getString(_kVistos);
      if (!mounted) return;
      setState(() {
        if (brutoLidas != null) {
          _lidas =
              (jsonDecode(brutoLidas) as List).map((e) => '$e').toSet();
        }
        if (brutoVistos != null) {
          _vistos = (jsonDecode(brutoVistos) as Map)
              .map((k, v) => MapEntry('$k', v == true));
        }
      });
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'feed_desktop'); }
    // Vistos da conta, igual ao FeedPosts.tsx.
    if (supabaseAnonKeyVacatio.isEmpty) return;
    try {
      final usuario = Supabase.instance.client.auth.currentUser;
      if (usuario == null) return;
      final data = await Supabase.instance.client
          .from('posts_resumidos_vistos')
          .select('post_id, visto')
          .eq('user_id', usuario.id)
          .limit(1000)
          .timeout(const Duration(seconds: 12));
      final mesclado = {..._vistos};
      for (final linha in (data as List).cast<Map<String, dynamic>>()) {
        mesclado[_txt(linha['post_id'])] = linha['visto'] == true;
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kVistos, jsonEncode(mesclado));
      if (mounted) setState(() => _vistos = mesclado);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'feed_desktop'); }
  }

  bool _lida(NoticiaFeed noticia) =>
      _lidas.contains(noticia.id) || _lidas.contains(noticia.idBanco);

  Future<void> _marcarLida(NoticiaFeed noticia) async {
    if (_lida(noticia)) return;
    setState(() => _lidas = {..._lidas, noticia.idBanco});
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLidas, jsonEncode(_lidas.toList()));
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'feed_desktop'); }
  }

  Future<void> _alternarVisto(PostResumidoFeed post) async {
    final proximo = !(_vistos[post.id] ?? false);
    setState(() => _vistos = {..._vistos, post.id: proximo});
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kVistos, jsonEncode(_vistos));
      if (supabaseAnonKeyVacatio.isEmpty) return;
      final usuario = Supabase.instance.client.auth.currentUser;
      if (usuario == null) return;
      await Supabase.instance.client.from('posts_resumidos_vistos').upsert({
        'user_id': usuario.id,
        'post_id': post.id,
        'visto': proximo,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,post_id');
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'feed_desktop'); }
  }

  void _abrirNoticia(NoticiaFeed noticia) {
    _marcarLida(noticia);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FolhaNoticiaDesktop(
        noticia: noticia,
        lida: true,
        carregarConteudo:
            widget.carregarConteudo ?? carregarConteudoNoticiaDesktop,
      ),
    );
  }

  void _abrirPost(PostResumidoFeed post) {
    if (!(_vistos[post.id] ?? false)) _alternarVisto(post);
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Fechar post',
      barrierColor: _fundo,
      pageBuilder: (contexto, _, __) => VisualizadorPostResumidoVacatio(
        post: post,
        onFechar: () => Navigator.of(contexto).pop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final margem = largura >= 1024 ? 32.0 : 24.0;
    return Container(
      color: _fundo,
      child: ListView(padding: EdgeInsets.zero, children: [
        _painelAzul(context),
        Padding(
          padding: EdgeInsets.fromLTRB(margem, 20, margem, 48),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1360),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_dias.isNotEmpty) ...[
                      _carrosselDias(),
                      const SizedBox(height: 20),
                    ],
                    _cabecalhoNoticias(),
                    const SizedBox(height: 14),
                    _alternanciaAreas(),
                    const SizedBox(height: 16),
                    _gradeNoticias(largura),
                    if (_posts.isNotEmpty) ...[
                      const SizedBox(height: 36),
                      _secaoPosts(),
                    ],
                  ]),
            ),
          ),
        ),
      ]),
    );
  }

  /// Painel hero azul cobalto do Feed.tsx: fundo #0B192C, veu
  /// azul, icone de jornal dourado, selo Em Tempo Real, titulo
  /// serifado italico e subtitulo com barrinha azul. A imagem
  /// feed-hero-noticias.webp do real nao existe nos assets deste
  /// app, entao o painel usa degradê azul na mesma paleta, sem
  /// reaproveitar capa de outra tela.
  Widget _painelAzul(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 215, maxHeight: 235),
      decoration: const BoxDecoration(
        color: _azulPainel,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
              color: Color(0x99000000), blurRadius: 24, offset: Offset(0, 12))
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xF00B192C),
                  Color(0x8C1D4ED8),
                  Color(0xE0081224),
                ],
                stops: [0, 0.55, 1],
              ),
            ),
          ),
        ),
        const Positioned.fill(child: BrilhoAmbiente(prata: true)),
        Positioned(
          right: 40,
          top: 24,
          child: Icon(Icons.newspaper_outlined,
              size: 120, color: Colors.white.withValues(alpha: 0.06)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 20, 32, 20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 576),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.newspaper_outlined,
                      size: 36, color: Color(0xFFFDE68A)),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                          color:
                              const Color(0xFF60A5FA).withValues(alpha: 0.35)),
                    ),
                    child: const Text('EM TEMPO REAL',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 2.2,
                            color: _azulTexto)),
                  ),
                  const SizedBox(height: 8),
                  const Text('Feed Jurídico',
                      style: TextStyle(
                        fontFamily: 'PlayfairDisplay',
                        fontStyle: FontStyle.italic,
                        fontSize: 32,
                        fontWeight: FontWeight.w600,
                        height: 1,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                              color: Color(0x99000000),
                              blurRadius: 8,
                              offset: Offset(0, 2))
                        ],
                      )),
                  const SizedBox(height: 10),
                  // Altura intrinseca: a barrinha estica ate a altura do
                  // texto; sem ele, stretch em Column pede altura infinita.
                  IntrinsicHeight(
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                    Container(
                        width: 2,
                        decoration: BoxDecoration(
                            color: _azulClaro.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(999))),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                          'Principais decisões, julgamentos e atualizações do Direito brasileiro.',
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontStyle: FontStyle.italic,
                            fontSize: 14,
                            height: 1.4,
                            color: Color(0xD9FFFFFF),
                          )),
                    ),
                        ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _carrosselDias() {
    final hoje = ymdFeed(DateTime.now());
    final efetivo = _diaEfetivo;
    return Row(children: [
      const Icon(Icons.calendar_month_outlined, size: 16, color: _azulClaro),
      const SizedBox(width: 8),
      _setaDias(Icons.chevron_left, -320),
      const SizedBox(width: 8),
      Expanded(
        child: SingleChildScrollView(
          controller: _trilhoDias,
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _botaoTodas(efetivo.isEmpty),
            for (final dia in _dias) ...[
              const SizedBox(width: 6),
              _botaoDia(dia, efetivo == dia.ymd, dia.ymd == hoje),
            ],
          ]),
        ),
      ),
      const SizedBox(width: 8),
      _setaDias(Icons.chevron_right, 320),
    ]);
  }

  Widget _setaDias(IconData icone, double deslocamento) => Material(
        color: Colors.white.withValues(alpha: 0.05),
        shape: CircleBorder(
            side: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            if (!_trilhoDias.hasClients) return;
            final alvo = (_trilhoDias.offset + deslocamento)
                .clamp(0.0, _trilhoDias.position.maxScrollExtent);
            _trilhoDias.animateTo(alvo,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut);
          },
          child: SizedBox(
              width: 28,
              height: 28,
              child: Icon(icone, size: 16, color: _muted)),
        ),
      );

  Widget _botaoTodas(bool selecionado) => Material(
        color: selecionado ? _azul : _card,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            setState(() => _diaSelecionado = '');
            _carregarNoticias();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: selecionado
                      ? const Color(0xFF3B82F6)
                      : Colors.white.withValues(alpha: 0.08)),
            ),
            child: Text('TODAS',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: selecionado ? Colors.white : _muted)),
          ),
        ),
      );

  Widget _botaoDia(DiaFeedDesktop dia, bool selecionado, bool ehHoje) {
    final data = dia.data;
    return Material(
      color: selecionado ? _azul : _card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() => _diaSelecionado = dia.ymd);
          _carregarNoticias();
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 52),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: selecionado
                    ? const Color(0xFF3B82F6)
                    : Colors.white.withValues(alpha: 0.08)),
          ),
          child: Stack(clipBehavior: Clip.none, children: [
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text(ehHoje ? 'HOJE' : _semanas[data.weekday % 7],
                  style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: selecionado
                          ? Colors.white.withValues(alpha: 0.85)
                          : Colors.white.withValues(alpha: 0.45))),
              RichText(
                text: TextSpan(children: [
                  TextSpan(
                      text: '${data.day}',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          color: selecionado ? Colors.white : _azulClaro)),
                  TextSpan(
                      text: ' ${_meses[data.month - 1]}',
                      style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w400,
                          color: selecionado
                              ? Colors.white.withValues(alpha: 0.85)
                              : Colors.white.withValues(alpha: 0.45))),
                ]),
              ),
              Text(
                  '${dia.total} ${dia.total == 1 ? 'notícia' : 'notícias'}',
                  style: TextStyle(
                      fontSize: 9,
                      color: selecionado
                          ? Colors.white.withValues(alpha: 0.8)
                          : Colors.white.withValues(alpha: 0.4))),
            ]),
            if (ehHoje && !selecionado)
              const Positioned(
                top: -2,
                right: -4,
                child: SizedBox(
                  width: 6,
                  height: 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        color: Color(0xFF3B82F6), shape: BoxShape.circle),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _cabecalhoNoticias() {
    final efetivo = _diaEfetivo;
    return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                        width: 3,
                        height: 20,
                        decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6),
                            borderRadius: BorderRadius.circular(999))),
                    const SizedBox(width: 10),
                    const Text('NOTÍCIAS JURÍDICAS',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: Colors.white)),
                  ]),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.only(left: 13),
                    child: Text(
                        efetivo.isEmpty
                            ? 'Notícias do mundo jurídico em tempo real'
                            : 'Notícias de ${dataLongaFeedDesktop(DateTime.parse('${efetivo}T00:00:00'))}',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0x8CFFFFFF))),
                  ),
                ]),
          ),
          if (widget.onVerTodas != null)
            Material(
              color: _azul.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: widget.onVerTodas,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: const Color(0xFF3B82F6)
                            .withValues(alpha: 0.35)),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Ver todas',
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                            color: _azulTexto)),
                    SizedBox(width: 4),
                    Icon(Icons.chevron_right, size: 14, color: _azulTexto),
                  ]),
                ),
              ),
            ),
        ]);
  }

  /// Mesma alternancia do celular, abaixo do cabecalho com a
  /// data: Todas, Juridicas, Concursos e OAB, com contagem real
  /// das noticias carregadas para o dia.
  Widget _alternanciaAreas() {
    return SingleChildScrollView(
      key: const Key('feed-desktop-alternancia-areas'),
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final area in AreaNoticiaFeed.values) ...[
          _botaoArea(area, _noticias.where(area.aceita).length),
          const SizedBox(width: 8),
        ],
      ]),
    );
  }

  Widget _botaoArea(AreaNoticiaFeed area, int total) {
    final selecionada = _area == area;
    return Material(
      color: selecionada ? _azul : _card,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        key: ValueKey('feed-desktop-area-${area.name}'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => setState(() => _area = area),
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
                color: selecionada
                    ? const Color(0xFF3B82F6)
                    : Colors.white.withValues(alpha: 0.10)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(area.rotulo,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: selecionada ? Colors.white : _muted)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selecionada
                    ? Colors.white.withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('$total',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: selecionada ? Colors.white : _azulTexto)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _gradeNoticias(double largura) {
    if (_carregando && _noticias.isEmpty) {
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 8,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: colunasGradeFeedDesktop(largura),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          mainAxisExtent: 262,
        ),
        itemBuilder: (_, __) => Container(
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borda),
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                    height: 160,
                    color: Colors.white.withValues(alpha: 0.06)),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                            height: 14,
                            decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(4))),
                        const SizedBox(height: 8),
                        FractionallySizedBox(
                          widthFactor: 0.66,
                          child: Container(
                              height: 14,
                              decoration: BoxDecoration(
                                  color:
                                      Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(4))),
                        ),
                      ]),
                ),
              ]),
        ),
      );
    }
    // Regra 522: Todas no ciclo 2 Juridicas, 1 Concursos, 1 OAB.
    // Aba pura so do proprio tipo, ja vem mais recente primeiro.
    final visiveis = _area == AreaNoticiaFeed.todas
        ? ordenarNoticiasTodasFeed(_noticias)
        : _noticias.where(_area.aceita).toList();
    if (_erro || visiveis.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _borda),
        ),
        child: Column(children: [
          // Fatia decorativa motion: curvas de nivel no estado
          // vazio, faixa limitada e pausando fora de vista.
          const CenaPausavelMotion(
            filho: ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              child: SizedBox(
                height: 132,
                width: double.infinity,
                child: CurvasNivelMotion(
                  mostrarPicos: false,
                  corLinha: Color(0xFF60A5FA),
                  corBaixa: Color(0xFF172554),
                  corAlta: Color(0xFF1E3A8A),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Icon(Icons.newspaper_outlined,
              size: 32, color: Color(0x9960A5FA)),
          const SizedBox(height: 12),
          Text(
              _erro
                  ? 'Não foi possível carregar as notícias agora.'
                  : _area != AreaNoticiaFeed.todas
                      ? 'Nenhuma notícia de ${_area.rotulo} neste dia. Toque em Todas para ver o conjunto inteiro.'
                      : _diaEfetivo.isNotEmpty
                          ? 'Nenhuma notícia neste dia.'
                          : 'Nenhuma notícia publicada no momento.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 14, color: Color(0xB3FFFFFF))),
          const SizedBox(height: 12),
          Material(
            color: _azul.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: _carregar,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                      color:
                          const Color(0xFF3B82F6).withValues(alpha: 0.35)),
                ),
                child: const Text('Tentar de novo',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: _azulTexto)),
              ),
            ),
          ),
        ]),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: visiveis.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: colunasGradeFeedDesktop(largura),
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        mainAxisExtent: 262,
      ),
      itemBuilder: (_, i) => _cartaoNoticia(visiveis[i]),
    );
  }

  Widget _cartaoNoticia(NoticiaFeed noticia) {
    final lida = _lida(noticia);
    return Material(
      color: _card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _abrirNoticia(noticia),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borda),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 160,
                  child: Stack(fit: StackFit.expand, children: [
                    // Capa normalizada do feed.dart: caminho
                    // relativo e http tambem entram, sem o corte
                    // antigo que so aceitava comeco com http.
                    imagemCapaFeed(noticia.capa,
                        reserva: _capaVaziaNoticia(), larguraCache: 720),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.15)),
                        ),
                        child: Text(noticia.categoria.toUpperCase(),
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.6,
                                color: _azulTexto)),
                      ),
                    ),
                    Positioned(top: 10, right: 10, child: _tagLida(lida)),
                  ]),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(noticia.titulo,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w400,
                                    height: 1.35,
                                    color: Colors.white)),
                          ),
                          Row(children: [
                            const Icon(Icons.access_time,
                                size: 14, color: Color(0x73FFFFFF)),
                            const SizedBox(width: 4),
                            Text(rotuloDataFeedDesktop(noticia.dataPublicacao),
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0x73FFFFFF))),
                            const Spacer(),
                            const Icon(Icons.arrow_outward,
                                size: 16, color: _azulClaro),
                          ]),
                        ]),
                  ),
                ),
              ]),
        ),
      ),
    );
  }

  Widget _capaVaziaNoticia() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x332563EB), _card],
          ),
        ),
        child: const Center(
            child: Icon(Icons.newspaper_outlined,
                size: 32, color: Color(0x9960A5FA))),
      );

  Widget _tagLida(bool lida) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: lida
              ? const Color(0xFF10B981).withValues(alpha: 0.2)
              : Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: lida
                  ? const Color(0xFF34D399).withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.3)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (lida)
            const Icon(Icons.check, size: 12, color: Color(0xFF6EE7B7))
          else
            Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                    color: _azulClaro, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(lida ? 'LIDO' : 'NÃO LIDO',
              style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: lida
                      ? const Color(0xFF6EE7B7)
                      : Colors.white.withValues(alpha: 0.85))),
        ]),
      );

  /// Posts Resumidos do carrossel real, com Ver todos abrindo a
  /// lista do FeedPosts.tsx na mesma tela.
  Widget _secaoPosts() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                      width: 3,
                      height: 20,
                      decoration: BoxDecoration(
                          color: const Color(0xFFE61942),
                          borderRadius: BorderRadius.circular(999))),
                  const SizedBox(width: 10),
                  const Text('POSTS RESUMIDOS',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: Colors.white)),
                ]),
                const SizedBox(height: 4),
                const Padding(
                  padding: EdgeInsets.only(left: 13),
                  child: Text('Toque para passar os slides estilo carrossel',
                      style:
                          TextStyle(fontSize: 12, color: Color(0x8CFFFFFF))),
                ),
              ]),
        ),
        Material(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () =>
                setState(() => _mostrarTodosPosts = !_mostrarTodosPosts),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border:
                    Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(_mostrarTodosPosts ? 'Ver menos' : 'Ver todos',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: Colors.white)),
                const SizedBox(width: 4),
                Icon(
                    _mostrarTodosPosts
                        ? Icons.keyboard_arrow_up
                        : Icons.chevron_right,
                    size: 14,
                    color: Colors.white),
              ]),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 16),
      if (_mostrarTodosPosts)
        for (final post in _posts) ...[
          _linhaPost(post),
          const SizedBox(height: 10),
        ]
      else
        SizedBox(
          height: 372,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            cacheExtent: 180,
            itemCount: _posts.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, i) => _cartaoPost(_posts[i]),
          ),
        ),
    ]);
  }

  Widget _capaPost(PostResumidoFeed post, {double? altura}) {
    final url = post.capaUrl.startsWith('http')
        ? post.capaUrl
        : post.slides.isNotEmpty && post.slides.first.startsWith('http')
            ? post.slides.first
            : '';
    if (url.isEmpty) {
      return Container(
        height: altura,
        color: const Color(0xFF2E3036),
        child: const Center(
            child: Icon(Icons.layers_outlined,
                size: 32, color: Color(0x66FFFFFF))),
      );
    }
    return Image.network(url,
        height: altura,
        width: double.infinity,
        cacheWidth: 720,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
              height: altura,
              color: const Color(0xFF2E3036),
              child: const Center(
                  child: Icon(Icons.image_not_supported_outlined,
                      size: 28, color: Color(0x66FFFFFF))),
            ));
  }

  Widget _cartaoPost(PostResumidoFeed post) {
    return SizedBox(
      width: 260,
      child: InkWell(
        onTap: () => _abrirPost(post),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            height: 325,
            decoration: BoxDecoration(
              color: const Color(0xFF2E3036),
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(fit: StackFit.expand, children: [
              _capaPost(post),
              if (post.totalEfetivo > 1)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.15)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.layers_outlined,
                          size: 14, color: Color(0xFFE61942)),
                      const SizedBox(width: 4),
                      Text('${post.totalEfetivo}',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: Colors.white)),
                    ]),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          Text(post.titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Colors.white)),
          if (post.subtitulo.isNotEmpty)
            Text(post.subtitulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11.5, color: Color(0x8CFFFFFF))),
        ]),
      ),
    );
  }

  /// Linha do FeedPosts.tsx: capa 64x80, titulo, subtitulo e selo
  /// Visto ou Nao visto que alterna sem abrir o post.
  Widget _linhaPost(PostResumidoFeed post) {
    final visto = _vistos[post.id] ?? false;
    return Material(
      color: const Color(0xFF2E3036),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _abrirPost(post),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Row(children: [
            Container(
              width: 64,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF2E3036),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              clipBehavior: Clip.antiAlias,
              child: _capaPost(post, altura: 80),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                            color: Colors.white)),
                    if (post.subtitulo.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(post.subtitulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: Color(0x8CFFFFFF))),
                    ],
                  ]),
            ),
            const SizedBox(width: 12),
            Material(
              color: visto
                  ? const Color(0xFF10B981).withValues(alpha: 0.2)
                  : Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => _alternarVisto(post),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: visto
                            ? const Color(0xFF34D399).withValues(alpha: 0.5)
                            : Colors.white.withValues(alpha: 0.15)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(
                        visto
                            ? Icons.check_circle_outline
                            : Icons.circle_outlined,
                        size: 14,
                        color: visto
                            ? const Color(0xFF34D399)
                            : Colors.white.withValues(alpha: 0.45)),
                    const SizedBox(width: 6),
                    Text(visto ? 'Visto' : 'Não visto',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: visto
                                ? const Color(0xFF6EE7B7)
                                : Color(0x8CFFFFFF))),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Folha de leitura do desktop: sobe de baixo, largura maxima de
/// 672px, capa de 224px, categoria, tag de lido, data, titulo,
/// texto completo e botao da materia original.
class _FolhaNoticiaDesktop extends StatefulWidget {
  const _FolhaNoticiaDesktop({
    required this.noticia,
    required this.lida,
    required this.carregarConteudo,
  });
  final NoticiaFeed noticia;
  final bool lida;
  final CarregadorConteudoFeedDesktop carregarConteudo;
  @override
  State<_FolhaNoticiaDesktop> createState() => _FolhaNoticiaDesktopState();
}

class _FolhaNoticiaDesktopState extends State<_FolhaNoticiaDesktop> {
  String? _conteudo;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final conteudo = await widget.carregarConteudo(widget.noticia);
      if (!mounted) return;
      setState(() {
        _conteudo = conteudo;
        _carregando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.noticia;
    final altura = MediaQuery.sizeOf(context).height;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints:
            BoxConstraints(maxWidth: 672, maxHeight: altura * 0.92),
        decoration: const BoxDecoration(
          color: Color(0xFF2E3036),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: Color(0x26FFFFFF)),
            left: BorderSide(color: Color(0x26FFFFFF)),
            right: BorderSide(color: Color(0x26FFFFFF)),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          ListView(padding: EdgeInsets.zero, shrinkWrap: true, children: [
            SizedBox(
              height: 224,
              child: Stack(fit: StackFit.expand, children: [
                imagemCapaFeed(n.capa,
                    reserva: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0x332563EB), Color(0xFF121215)],
                        ),
                      ),
                      child: const Center(
                          child: Icon(Icons.newspaper_outlined,
                              size: 40, color: Color(0x9960A5FA))),
                    )),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x66000000),
                          Colors.transparent,
                          Color(0xFF121215),
                        ],
                        stops: [0, 0.45, 1],
                      ),
                    ),
                  ),
                ]),
              ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3B82F6)
                                  .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: const Color(0xFF60A5FA)
                                      .withValues(alpha: 0.35)),
                            ),
                            child: Text(n.categoria.toUpperCase(),
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.6,
                                    color: _azulTexto)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981)
                                  .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: const Color(0xFF34D399)
                                      .withValues(alpha: 0.5)),
                            ),
                            child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(widget.lida ? Icons.check : Icons.circle,
                                      size: widget.lida ? 12 : 6,
                                      color: widget.lida
                                          ? const Color(0xFF6EE7B7)
                                          : _azulClaro),
                                  const SizedBox(width: 4),
                                  Text(widget.lida ? 'LIDO' : 'NÃO LIDO',
                                      style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.6,
                                          color: Color(0xFF6EE7B7))),
                                ]),
                          ),
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.access_time,
                                size: 14, color: Color(0x8CFFFFFF)),
                            const SizedBox(width: 4),
                            Text(dataCompletaFeedDesktop(n.dataPublicacao),
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0x8CFFFFFF))),
                          ]),
                        ]),
                    const SizedBox(height: 16),
                    Text(n.titulo,
                        style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            height: 1.35,
                            color: Colors.white)),
                    const SizedBox(height: 16),
                    if (_conteudo != null && _conteudo!.isNotEmpty)
                      TextoNoticiaMarkdown(texto: _conteudo!, tamanhoFonte: 16)
                    else if (_carregando)
                      const Text('Carregando a notícia completa...',
                          style: TextStyle(
                              fontSize: 14, color: Color(0x80FFFFFF)))
                    else
                      Text(
                          n.resumo.isEmpty
                              ? 'Confira a íntegra desta notícia jurídica clicando no link abaixo.'
                              : n.resumo,
                          style: const TextStyle(
                              fontSize: 15,
                              height: 1.65,
                              color: Color(0xCCFFFFFF))),
                    if (n.link.startsWith('http')) ...[
                      const SizedBox(height: 20),
                      Material(
                        color: _azul,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => launchUrl(Uri.parse(n.link),
                              mode: LaunchMode.externalApplication),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Ler matéria original',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w400,
                                          color: Colors.white)),
                                  SizedBox(width: 8),
                                  Icon(Icons.open_in_new,
                                      size: 14, color: Colors.white),
                                ]),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ]),
            ),
          ]),
          Positioned(
            top: 16,
            right: 16,
            child: Material(
              color: Colors.black.withValues(alpha: 0.6),
              shape: CircleBorder(
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.2))),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.pop(context),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(Icons.close, size: 20, color: Colors.white),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Visualizador de slides do post resumido: paginas horizontais,
/// progresso e fechar, no espirito do PostsResumidosViewer.tsx.
/// Sem slides na tabela, mostra a capa e avisa com honestidade.
class VisualizadorPostResumidoVacatio extends StatefulWidget {
  const VisualizadorPostResumidoVacatio(
      {required this.post, required this.onFechar});
  final PostResumidoFeed post;
  final VoidCallback onFechar;
  @override
  State<VisualizadorPostResumidoVacatio> createState() =>
      VisualizadorPostResumidoVacatioState();
}

class VisualizadorPostResumidoVacatioState
    extends State<VisualizadorPostResumidoVacatio> {
  int _atual = 0;

  List<String> get _paginas {
    final slides = widget.post.slides
        .where((s) => s.startsWith('http'))
        .toList();
    if (slides.isNotEmpty) return slides;
    if (widget.post.capaUrl.startsWith('http')) {
      return [widget.post.capaUrl];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final paginas = _paginas;
    return Material(
      color: const Color(0xFF0B0B0D),
      child: Column(children: [
        Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0B0B0D),
            border: Border(bottom: BorderSide(color: Color(0x1AFFFFFF))),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                            color: Colors.white)),
                    if (post.subtitulo.isNotEmpty)
                      Text(post.subtitulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11, color: Color(0x8CFFFFFF))),
                  ]),
            ),
            const SizedBox(width: 12),
            Material(
              color: Colors.white.withValues(alpha: 0.1),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.onFechar,
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(Icons.close, size: 20, color: Colors.white),
                ),
              ),
            ),
          ]),
        ),
        if (paginas.length > 1)
          LinearProgressIndicator(
            value: (_atual + 1) / paginas.length,
            minHeight: 3,
            backgroundColor: Colors.white.withValues(alpha: 0.12),
            valueColor:
                const AlwaysStoppedAnimation<Color>(Color(0xFFE61942)),
          ),
        Expanded(
          child: paginas.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                        'Este post ainda não tem slides publicados na base.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 14, color: Color(0x8CFFFFFF))),
                  ),
                )
              : PageView.builder(
                  itemCount: paginas.length,
                  onPageChanged: (i) => setState(() => _atual = i),
                  itemBuilder: (_, i) => Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Image.network(paginas[i],
                          cacheWidth: 1120,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                              Icons.image_not_supported_outlined,
                              size: 40,
                              color: Color(0x66FFFFFF))),
                    ),
                  ),
                ),
        ),
        if (paginas.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 20, top: 8),
            child: Text('${_atual + 1} de ${paginas.length}',
                style: const TextStyle(
                    fontSize: 12, color: Color(0x8CFFFFFF))),
          ),
      ]),
    );
  }
}
