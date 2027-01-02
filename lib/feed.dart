import 'registro_erros.dart';
import 'dart:convert';

import 'package:flutter/painting.dart' show WebHtmlElementStrategy;
import 'package:material_ui/material_ui.dart';
import 'motion_navegacao_estudos.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'tema_estudos.dart' show BotaoVoltarEstudos, alturaCabecalhoFixoEstudos;
import 'feed_dados.dart';
export 'feed_dados.dart';
import 'main.dart'
    show
        VacatioNav,
        buscarTabelaFeed,
        corBorda,
        corCard,
        corFundo,
        corMuted,
        corMutedTexto,
        corPrincipal,
        corTexto,
        margemSeguranca,
        supabaseAnonKey;

/// Feed de noticias juridicas no celular, em lista limpa.
///
/// Cabecalho fixo, faixa de 5 dias e todas as noticias em lista de
/// cards deitados encostando nas bordas, sem capa principal de
/// destaque abaixo dos dias, ordem de Mason em 2026-12-17. Abrir a
/// noticia sobe a folha de leitura a 90% da tela.
///
/// Fonte de dados: tabela noticias_juridicas do Supabase, a mesma
/// que a funcao de feed do Supabase Estudos vai alimentar e manter
/// com no maximo 15 dias, apagando as antigas. Fontes conferidas no
/// APP.PRIME: Migalhas, Gran OAB
/// (https://oab.grancursosonline.com.br/blog/feed/) e Gran
/// Concursos (https://blog.grancursosonline.com.br/feed/), coluna
/// fonte com valores migalhas, gran_oab e gran_concursos. A lista
/// pede conteudo_md porque a capa pode estar so na primeira imagem
/// dele quando imagem_url vem vazia. O texto e descartado logo
/// apos extrair a capa e o cache guarda so a URL da capa. Lido e
/// favorito usam
/// as chaves locais noticias_read_v1 e noticias_fav_v1 e o lido
/// sincroniza em artigos_visualizacoes quando ha sessao.

// Padroes de linha do markdown da noticia, criados uma vez e
// reusados em todo build, nunca recriados linha a linha.
final _tituloMarkdownFeed = RegExp(r'^(#{1,6})\s+(.*)$');
final _itemMarkdownFeed = RegExp(r'^[-*•]\s+(.*)$');
final _numeradoMarkdownFeed = RegExp(r'^(\d+)[.)]\s+(.*)$');

class TelaFeed extends StatefulWidget {
  const TelaFeed({super.key, this.carregar, this.noticiaIdInicial});
  final CarregadorFeed? carregar;

  /// Deep link /noticias?id= e /ir/noticia/:id abre a folha da
  /// noticia direto, igual ao real.
  final String? noticiaIdInicial;
  @override
  State<TelaFeed> createState() => _TelaFeedState();
}

class _TelaFeedState extends State<TelaFeed> {
  List<NoticiaFeed> _noticias = const [];
  bool _carregando = true;
  bool _erro = false;
  bool _semChave = false;
  bool _usandoCache = false;
  bool _infoAberta = false;
  String _dia = '';
  // Dia vigente sempre selecionado ao abrir, ordem de Mason em
  // 2026-12-21 pelo print com HOJE 21 na faixa e DOM 20 marcado:
  // sem escolha da pessoa, o dia efetivo e hoje, inclusive se a
  // tela atravessar a meia-noite aberta. Tocar num dia ou em Ver
  // todas as datas marca a escolha e ela passa a mandar.
  bool _diaEscolhido = false;
  String get _diaEfetivo =>
      _diaEscolhido ? _dia : ymdFeed(DateTime.now());
  AreaNoticiaFeed _area = AreaNoticiaFeed.todas;
  Set<String> _lidas = {};
  Set<String> _favoritas = {};

  // Filtradas, datas com noticia e contagens por area memoizadas
  // numa passagem, refeitas so quando a lista, o dia, a area ou
  // o minuto mudam. O minuto entra na chave porque o corte de
  // 15 dias do filtro anda com o relogio. Antes cada build
  // filtrava duas vezes e contava area por area varrendo o dia.
  List<NoticiaFeed>? _cacheNoticias;
  String? _cacheChave;
  List<NoticiaFeed> _filtradasMemo = const [];
  Set<String> _datasMemo = const {};
  Map<AreaNoticiaFeed, int> _contagensMemo = const {};

  void _atualizarMemo(DateTime agora) {
    final chave =
        '${_diaEfetivo}|${_area.name}|${agora.year}-${agora.month}-${agora.day}-${agora.hour}-${agora.minute}';
    if (identical(_cacheNoticias, _noticias) && _cacheChave == chave) {
      return;
    }
    _cacheNoticias = _noticias;
    _cacheChave = chave;
    _datasMemo =
        _noticias.map((n) => ymdFeed(n.dataPublicacao)).toSet();
    final doDia = filtrarNoticiasFeed(_noticias, _diaEfetivo);
    _contagensMemo = {
      for (final area in AreaNoticiaFeed.values)
        area: doDia.where(area.aceita).length,
    };
    // Todas reaproveita a lista do dia ja filtrada e ordenada no
    // ciclo de fontes, sem filtrar a segunda vez.
    _filtradasMemo = _area == AreaNoticiaFeed.todas
        ? doDia
        : filtrarNoticiasFeed(_noticias, _diaEfetivo, area: _area);
  }

  @override
  void initState() {
    super.initState();
    _carregar();
    _carregarMarcas();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = false;
      _semChave = false;
    });
    try {
      final lista = await (widget.carregar ?? carregarNoticiasFeed)();
      if (!mounted) return;
      if (lista.isNotEmpty) await salvarCacheFeed(lista);
      if (!mounted) return;
      setState(() {
        _noticias = lista;
        _carregando = false;
        _usandoCache = false;
      });
      final inicial = widget.noticiaIdInicial;
      if (inicial != null && inicial.isNotEmpty) {
        for (final n in lista) {
          if (n.id == inicial || n.idBanco == inicial) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _abrir(n);
            });
            break;
          }
        }
      }
    } catch (e) {
      final cache = _noticias.isEmpty ? await lerCacheFeed() : _noticias;
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _semChave = e is FeedSemChavePublica;
        _usandoCache = cache.isNotEmpty;
        if (cache.isNotEmpty) _noticias = cache;
        _erro = cache.isEmpty;
      });
    }
  }

  Future<Set<String>> _lerConjunto(String chave) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(chave);
      if (bruto == null) return {};
      return (jsonDecode(bruto) as List).map((e) => e.toString()).toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> _salvarConjunto(String chave, Set<String> valores) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(chave, jsonEncode(valores.toList()));
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'feed'); }
  }

  Future<void> _carregarMarcas() async {
    final lidas = await _lerConjunto('noticias_read_v1');
    final favoritas = await _lerConjunto('noticias_fav_v1');
    if (!mounted) return;
    setState(() {
      _lidas = lidas;
      _favoritas = favoritas;
    });
    // Sync do lido por pessoa, igual ao useNoticiaTracking.ts.
    if (supabaseAnonKey.isEmpty) return;
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;
      final rows = await buscarTabelaFeed('artigos_visualizacoes',
          select: 'numero_artigo',
          ordem: 'visualizado_em',
          descendente: true,
          filtros: {
            'user_id': user.id,
            'tabela_codigo': 'noticia',
            'origem': 'noticia_lida',
          },
          limite: 1000);
      final remotas = rows.map((r) => sFeed(r['numero_artigo'])).toSet()
        ..remove('');
      final faltantes = lidas.difference(remotas);
      final unidas = {...lidas, ...remotas};
      await _salvarConjunto('noticias_read_v1', unidas);
      if (faltantes.isNotEmpty) {
        await Supabase.instance.client.from('artigos_visualizacoes').insert([
          for (final id in faltantes)
            {
              'user_id': user.id,
              'tabela_codigo': 'noticia',
              'numero_artigo': id,
              'origem': 'noticia_lida',
              'visualizado_em': DateTime.now().toUtc().toIso8601String(),
            }
        ]);
      }
      if (mounted) setState(() => _lidas = unidas);
    } catch (_) {
      // Sem sessao ou sem rede, a reserva local continua valendo.
    }
  }

  void _marcarLida(NoticiaFeed n) {
    if (_lidas.contains(n.id)) return;
    setState(() => _lidas = {..._lidas, n.id});
    _salvarConjunto('noticias_read_v1', _lidas);
    if (supabaseAnonKey.isEmpty) return;
    () async {
      try {
        final user = Supabase.instance.client.auth.currentUser;
        if (user == null) return;
        await Supabase.instance.client.from('artigos_visualizacoes').insert({
          'user_id': user.id,
          'tabela_codigo': 'noticia',
          'numero_artigo': n.id,
          'origem': 'noticia_lida',
          'visualizado_em': DateTime.now().toUtc().toIso8601String(),
        });
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'feed'); }
    }();
  }

  void _alternarFavorita(NoticiaFeed n) {
    setState(() {
      _favoritas = {..._favoritas};
      if (!_favoritas.remove(n.id)) _favoritas.add(n.id);
    });
    _salvarConjunto('noticias_fav_v1', _favoritas);
  }

  void _abrir(NoticiaFeed n) {
    _marcarLida(n);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FolhaNoticia(
        noticia: n,
        favorita: _favoritas.contains(n.id),
        onFavoritar: () => _alternarFavorita(n),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now();
    final dias = diasFeed(agora);
    _atualizarMemo(agora);
    final datasComNoticia = _datasMemo;
    final filtradas = _filtradasMemo;
    // Lista tudo, sem capa principal de destaque abaixo dos dias.
    final lista = filtradas;

    return Column(children: [
      _cabecalho(),
      Expanded(
        child: CustomScrollView(
          // Folga limitada para rolagem suave, sem montar as
          // ate 60 noticias.
          cacheExtent: 900,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      corPrincipal.withValues(alpha: 0.30),
                      corPrincipal.withValues(alpha: 0.15),
                      corFundo,
                    ],
                  ),
                ),
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(children: [
                  if (_infoAberta) _painelInfo(),
                  _faixaDias(dias, agora, datasComNoticia),
                  _rotuloData(agora),
                  _alternanciaAreas(),
                ]),
              ),
            ),
            // Lista encosta nas bordas; so os estados respeitam a
            // margem de 16. Sliver builder monta so os cards
            // perto da tela, nao as ate 60 noticias de uma vez.
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            SliverList.builder(
              itemCount: lista.length,
              itemBuilder: (context, indice) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _itemLista(lista[indice]),
              ),
            ),
            if (filtradas.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: margemSeguranca),
                  child: _carregando
                      ? _esqueleto()
                      : _erro
                          ? _estadoErro()
                          : _estadoVazio(),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    ]);
  }

  /// PageHeader do real: fixo no topo, 64 de altura, voltar circular
  /// de 48, titulo e subtitulo centralizados, info a direita.
  Widget _cabecalho() => Container(
        constraints:
            const BoxConstraints(minHeight: alturaCabecalhoFixoEstudos),
        decoration: const BoxDecoration(
          color: corFundo,
          border: Border(bottom: BorderSide(color: corBorda)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: margemSeguranca),
        child: Row(children: [
          BotaoVoltarEstudos(onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  VacatioNav.trocarAba?.call(0);
                }
              }),
          const Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Notícias Jurídicas',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: corTexto)),
              Text('Migalhas, Gran OAB e Gran Concursos, o que importa hoje.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: corMutedTexto)),
            ]),
          ),
          Material(
            color: _infoAberta ? corPrincipal : corMuted,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => setState(() => _infoAberta = !_infoAberta),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(Icons.info_outline,
                    size: 16,
                    color: _infoAberta ? Colors.white : corMutedTexto),
              ),
            ),
          ),
        ]),
      );

  Widget _painelInfo() => Container(
        margin: const EdgeInsets.fromLTRB(margemSeguranca, 4, margemSeguranca, 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: corCard.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: corPrincipal.withValues(alpha: 0.3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.info_outline, size: 16, color: corPrincipal),
            SizedBox(width: 8),
            Text('Notícias Jurídicas',
                style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: corTexto)),
          ]),
          const SizedBox(height: 8),
          const Text(
              'Acompanhe em tempo real as novidades, análises e desdobramentos do mundo jurídico, do Migalhas, da Gran OAB e da Gran Concursos.',
              style: TextStyle(fontSize: 12.5, height: 1.55, color: corMutedTexto)),
          const SizedBox(height: 8),
          const Text(
              'Filtre pelos dias da semana acima para estudar as matérias e decisões mais recentes.',
              style: TextStyle(fontSize: 12.5, height: 1.55, color: corMutedTexto)),
        ]),
      );

  Widget _faixaDias(
      List<DateTime> dias, DateTime agora, Set<String> datasComNoticia) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
      child: Row(children: [
        for (var i = 0; i < dias.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(child: _botaoDia(dias[i], i == 0 ? null : dias[i - 1], agora, datasComNoticia)),
        ],
      ]),
    );
  }

  Widget _botaoDia(DateTime dia, DateTime? anterior, DateTime agora,
      Set<String> datasComNoticia) {
    final chave = ymdFeed(dia);
    final selecionado = _diaEfetivo == chave;
    final temNoticia = datasComNoticia.contains(chave);
    final mudouMes = anterior == null || anterior.month != dia.month;
    final corTextoDia = selecionado ? Colors.black : corTexto;
    return Stack(clipBehavior: Clip.none, children: [
      Material(
        color: selecionado ? corPrincipal : corCard.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: ValueKey('feed-dia-$chave'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() {
            _dia = chave;
            _diaEscolhido = true;
          }),
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(rotuloDiaFeed(dia, agora),
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: selecionado
                          ? Colors.black
                          : corTexto.withValues(alpha: 0.85))),
              const SizedBox(height: 4),
              Text('${dia.day}',
                  style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 20,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      color: corTextoDia)),
              if (temNoticia && !selecionado) ...[
                const SizedBox(height: 4),
                Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                        color: corPrincipal, shape: BoxShape.circle)),
              ],
            ]),
          ),
        ),
      ),
      if (mudouMes)
        Positioned(
          top: -8,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selecionado
                    ? corPrincipal
                    : corPrincipal.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(mesesFeed[dia.month - 1],
                  style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: selecionado ? Colors.black : corPrincipal)),
            ),
          ),
        ),
    ]);
  }

  Widget _rotuloData(DateTime agora) {
    final data = _diaEfetivo.isEmpty
        ? agora
        : DateTime.tryParse('${_diaEfetivo}T00:00:00') ?? agora;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Row(children: [
        const Icon(Icons.calendar_month_outlined, size: 14, color: corPrincipal),
        const SizedBox(width: 8),
        Expanded(
          child: Text(dataCompletaFeed(data),
              style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 12,
                  color: corPrincipal)),
        ),
        if (_usandoCache)
          const Text('Últimas salvas', style: TextStyle(fontSize: 11, color: corMutedTexto)),
        if (_diaEfetivo.isNotEmpty)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() {
              _dia = '';
              _diaEscolhido = true;
            }),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 16),
              child: Text('Ver todas as datas',
                  style: TextStyle(fontSize: 11, color: corMutedTexto)),
            ),
          ),
      ]),
    );
  }

  /// Menu de alternancia logo abaixo da data: Todas, Juridicas,
  /// Concursos e OAB, com contagem real do dia escolhido. A
  /// fileira encosta na direita, sem margem final, e o proximo
  /// item fica cortado em tela estreita ou fonte ampliada.
  Widget _alternanciaAreas() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SingleChildScrollView(
        key: const Key('feed-alternancia-areas'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: margemSeguranca),
        child: Row(children: [
          for (final area in AreaNoticiaFeed.values) ...[
            _botaoArea(area, _contagensMemo[area] ?? 0),
            const SizedBox(width: 8),
          ],
        ]),
      ),
    );
  }

  Widget _botaoArea(AreaNoticiaFeed area, int total) {
    final selecionada = _area == area;
    return Material(
      color: selecionada ? corPrincipal : corCard.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        key: ValueKey('feed-area-${area.name}'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => setState(() => _area = area),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
                color: selecionada
                    ? corPrincipal
                    : corBorda.withValues(alpha: 0.8)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(area.rotulo,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: selecionada ? Colors.white : corTexto)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selecionada
                    ? Colors.white.withValues(alpha: 0.22)
                    : corMuted,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('$total',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: selecionada ? Colors.white : corMutedTexto)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _tagLida(bool lida, {bool compacta = false}) => Container(
        padding: EdgeInsets.symmetric(
            horizontal: compacta ? 6 : 8, vertical: compacta ? 1 : 2),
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
            Icon(Icons.check,
                size: compacta ? 10 : 12, color: const Color(0xFF6EE7B7))
          else
            Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                    color: Color(0xFF60A5FA), shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(lida ? 'LIDO' : 'NÃO LIDO',
              style: TextStyle(
                  fontSize: compacta ? 8.5 : 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: lida
                      ? const Color(0xFF6EE7B7)
                      : Colors.white.withValues(alpha: 0.85))),
        ]),
      );

  Widget _capaReservaFeed() => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              corPrincipal.withValues(alpha: 0.35),
              corPrincipal.withValues(alpha: 0.08),
            ],
          ),
        ),
        child: const Center(
            child: Icon(Icons.newspaper_outlined,
                size: 30, color: corPrincipal)),
      );

  /// Item da lista do real: card deitado encostando nas bordas,
  /// miniatura de 112 a esquerda em altura cheia, titulo de 3
  /// linhas e meta com hora e fonte. Sem capa real, reserva
  /// elegante na mesma miniatura, sem inventar imagem.
  Widget _itemLista(NoticiaFeed n) {
    final lida = _lidas.contains(n.id);
    return Material(
          key: ValueKey('feed-item-${n.id}'),
          color: corCard,
          child: InkWell(
            onTap: () => _abrir(n),
            child: Container(
              decoration: const BoxDecoration(
                border: Border.symmetric(
                    horizontal: BorderSide(color: corBorda)),
              ),
              // Miniatura posicionada na altura toda do card sem
              // IntrinsicHeight: quem manda na altura e a coluna
              // de texto, igual ao desenho de antes, sem a
              // passagem extra de medicao intrinseca por card.
              child: Stack(children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 112,
                  child: Stack(fit: StackFit.expand, children: [
                    imagemCapaFeed(n.capa,
                        reserva: _capaReservaFeed(), larguraCache: 336),
                    Positioned(
                        left: 6,
                        bottom: 6,
                        child: _tagLida(lida, compacta: true)),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(126, 14, 14, 14),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(n.titulo,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 14.5,
                                height: 1.35,
                                color: corTexto)),
                        const SizedBox(height: 8),
                        Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(Icons.schedule,
                                    size: 12, color: corPrincipal),
                                const SizedBox(width: 4),
                                Text(horaFeed(n.dataPublicacao),
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w400,
                                        color: corPrincipal)),
                              ]),
                              Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                      color: corMutedTexto
                                          .withValues(alpha: 0.4),
                                      shape: BoxShape.circle)),
                              Row(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(Icons.balance,
                                    size: 12, color: corMutedTexto),
                                const SizedBox(width: 4),
                                Text(n.rotuloFonte,
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w400,
                                        color: corMutedTexto)),
                              ]),
                            ]),
                      ]),
                ),
              ]),
            ),
          ),
        );
  }

  Widget _esqueleto() => EsqueletoBrilhoMotion(
        carregando: true,
        corBase: corMuted,
        corBrilho: corMutedTexto,
        filho: const SizedBox.shrink(),
        esqueleto: Column(children: [
        for (var i = 0; i < 4; i++) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: corCard.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: corBorda.withValues(alpha: 0.4)),
            ),
            child: Row(children: [
              Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                      color: corMuted,
                      borderRadius: BorderRadius.circular(12))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                          height: 16,
                          width: 220,
                          decoration: BoxDecoration(
                              color: corMuted,
                              borderRadius: BorderRadius.circular(6))),
                      const SizedBox(height: 8),
                      Container(
                          height: 16,
                          width: 140,
                          decoration: BoxDecoration(
                              color: corMuted,
                              borderRadius: BorderRadius.circular(6))),
                    ]),
              ),
            ]),
          ),
          const SizedBox(height: 12),
        ],
        ]),
      );

  Widget _estadoErro() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        decoration: BoxDecoration(
          color: corPrincipal.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: corPrincipal.withValues(alpha: 0.3)),
        ),
        child: Column(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
                color: corPrincipal.withValues(alpha: 0.15),
                shape: BoxShape.circle),
            child: const Icon(Icons.error_outline, size: 24, color: corPrincipal),
          ),
          const SizedBox(height: 12),
          Text(
              _semChave
                  ? 'Notícias aguardando ligação'
                  : 'Não foi possível carregar as notícias',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: corTexto)),
          const SizedBox(height: 4),
          Text(
              _semChave
                  ? 'Este preview ainda está sem a chave pública do Supabase Estudos. Quando ela entrar, as notícias da tabela aparecem aqui.'
                  : 'A busca falhou, não é falta de notícia. Verifique sua conexão e tente de novo.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: corMutedTexto)),
          const SizedBox(height: 12),
          BotaoMagneticoMotion(
            aoTocar: _carregar,
            alcance: 6,
            cor: corPrincipal,
            preenchimento:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            rotuloSemantico: 'Tentar novamente',
            filho: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.refresh, size: 16, color: Colors.white),
              SizedBox(width: 8),
              Text('Tentar novamente',
                  style: TextStyle(color: Colors.white)),
            ]),
          ),
        ]),
      );

  Widget _estadoVazio() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        decoration: BoxDecoration(
          color: corCard.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: corBorda.withValues(alpha: 0.6)),
        ),
        child: Column(children: [
          Container(
            width: 56,
            height: 56,
            decoration:
                const BoxDecoration(color: corMuted, shape: BoxShape.circle),
            child: const Icon(Icons.newspaper_outlined,
                size: 28, color: corMutedTexto),
          ),
          const SizedBox(height: 12),
          Text(
              _area == AreaNoticiaFeed.todas
                  ? 'Nenhuma notícia nesta data'
                  : 'Nenhuma notícia de ${_area.rotulo} nesta data',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: corTexto)),
          const SizedBox(height: 4),
          Text(
              _area == AreaNoticiaFeed.todas
                  ? 'Não encontramos notícias publicadas para o dia selecionado. Tente selecionar outra data ou tocar em ver todas as datas.'
                  : 'Não encontramos notícias de ${_area.rotulo} para o dia selecionado. Toque em Todas para ver o conjunto inteiro ou escolha outra data.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: corMutedTexto)),
        ]),
      );
}

/// Texto da noticia respeitando o Markdown da raspagem, correcao
/// de Mason em 2026-12-20. Antes a folha passava limparMarkdown e
/// jogava tudo num SelectableText unico com altura 1.75: o negrito
/// da fonte sumia, titulo e lista viravam texto corrido e cada
/// paragrafo, separado por linha em branco no conteudo_md, abria
/// um buraco duplo na tela. Agora cada bloco e um paragrafo com
/// respiro unico de 12, sem linha vazia no comeco nem no fim,
/// negrito, italico, titulo, lista e link renderizados de
/// verdade, sem asterisco cru para a pessoa. Paragrafo sem
/// marcacao da fonte ganha negrito so no essencial, data, prazo,
/// valor, vagas e edital, sem pintar o texto inteiro.
class TextoNoticiaMarkdown extends StatelessWidget {
  const TextoNoticiaMarkdown({
    super.key,
    required this.texto,
    this.tamanhoFonte = 17,
  });

  final String texto;
  final double tamanhoFonte;

  /// Repara link Markdown partido pela raspagem, correcao de Mason
  /// em 2026-12-21 pelo print do Concurso PF: a URL vinha quebrada
  /// em duas linhas, `[Concurso PF](https://\nwww...)`, a regex
  /// inline nao casava e o link inteiro caia cru na tela. Tambem
  /// cobre link com titulo, entre < >, de referencia e dentro de
  /// negrito ou italico, sempre virando `[texto](url)` limpo.
  static String _repararLinks(String bruto) {
    var t = bruto;
    // Referencia: [texto][id] com definicao [id]: url em outra linha.
    final referencias = <String, String>{};
    t = t.replaceAllMapped(
        RegExp(r'^[ \t]*\[([^\]]+)\]:[ \t]*<?(https?://[^\s>]+)>?[^\n]*$',
            multiLine: true), (m) {
      referencias[m.group(1)!.trim().toLowerCase()] = m.group(2)!;
      return '';
    });
    if (referencias.isNotEmpty) {
      t = t.replaceAllMapped(RegExp(r'\[([^\]]*)\]\[([^\]]*)\]'), (m) {
        final id = (m.group(2)!.isEmpty ? m.group(1)! : m.group(2)!)
            .trim()
            .toLowerCase();
        final url = referencias[id];
        return url == null ? m.group(0)! : '[${m.group(1)}]($url)';
      });
    }
    // Link inline partido: espaco ou quebra entre ] e (, dentro do
    // texto ou dentro da URL, titulo opcional depois da URL.
    // Rotulo vazio ou so simbolo, print de Mason em 2026-12-21 com
    // `[ ](https://s.migalhas.com.br/S/D04910)` cru na tela: a
    // regex exigia texto dentro dos colchetes e o link escapava.
    t = t.replaceAllMapped(RegExp(r'\[([^\]]*)\]\s*\(\s*([^)]*?)\s*\)'),
        (m) {
      var destino = m.group(2)!.trim();
      // Titulo do link: url "titulo" ou url 'titulo'.
      destino = destino
          .replaceAll(RegExp(r'''\s+["'][^"']*["']\s*$'''), '')
          .replaceAll(RegExp(r'\s+'), '')
          .replaceAll(RegExp(r'^<|>$'), '');
      if (!destino.startsWith('http://') &&
          !destino.startsWith('https://')) {
        return m.group(0)!;
      }
      var rotulo = m
          .group(1)!
          .replaceAll(RegExp(r'\s+'), ' ')
          .replaceAll(RegExp(r'^\*\*|\*\*$'), '')
          .replaceAll(RegExp(r'^__|^_|__$|_$'), '')
          .trim();
      // Sem letra nem numero no rotulo, o link ganha nome legivel
      // em vez de sumir ou aparecer cru.
      if (!RegExp(r'[A-Za-z0-9À-ÿ]').hasMatch(rotulo)) {
        rotulo = 'Abrir link';
      }
      return '[$rotulo]($destino)';
    });
    // Negrito ou italico por fora do link: **[texto](url)**.
    t = t.replaceAllMapped(
        RegExp(r'(\*\*|__|\*|_)(\[[^\]]+\]\(https?://[^)\s]+\))\1'),
        (m) => m.group(2)!);
    // Autolink entre sinais: <https://...>
    t = t.replaceAllMapped(RegExp(r'<(https?://[^\s>]+)>'),
        (m) => '[${m.group(1)}](${m.group(1)})');
    return t;
  }

  /// Normaliza o conteudo_md: HTML da fonte vira Markdown, imagem
  /// sai porque a capa ja aparece no topo, quebra tripla ou maior
  /// vira uma separacao so de paragrafo e as pontas ficam limpas.
  static String normalizar(String bruto) {
    var t = bruto.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    t = t
        .replaceAllMapped(
            RegExp(r'<(strong|b)>([\s\S]*?)</\1>', caseSensitive: false),
            (m) => '**${m.group(2)!.trim()}**')
        .replaceAllMapped(
            RegExp(r'<(em|i)>([\s\S]*?)</\1>', caseSensitive: false),
            (m) => '*${m.group(2)!.trim()}*')
        .replaceAllMapped(
            RegExp(r'<a[^>]+href=["\x27]([^"\x27]+)["\x27][^>]*>([\s\S]*?)</a>',
                caseSensitive: false),
            (m) => '[${m.group(2)!.trim()}](${m.group(1)})')
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</(p|div|section|article|li)>',
            caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r' *\n *'), '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    t = _repararLinks(t)
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    return t;
  }

  static final _essencial = RegExp(
    r'(R\$\s?[\d.]+(?:,\d{2})?'
    r'|\d{1,2}/\d{1,2}(?:/\d{2,4})?'
    r'|\d{1,2} de (?:janeiro|fevereiro|março|marco|abril|maio|junho|julho|agosto|setembro|outubro|novembro|dezembro)(?: de \d{4})?'
    r'|\d[\d.]*\s+vagas?'
    r'|[Ee]dital\s+(?:n[ºo.]?\s*)?[\d./-]+'
    r'|inscrições até [^,.;]+'
    r'|prazo (?:final )?até [^,.;]+)',
  );

  static final _inlinePadrao = RegExp(
    r'\[([^\]]+)\]\((https?://(?:[^\s()]|\([^\s()]*\))+)\)'
    r'|\*\*([^*]+)\*\*'
    r'|__([^_]+)__'
    r'|\*([^*\n]+)\*'
    r'|_([^_\n]+)_'
    r'|`([^`\n]+)`'
    r'|(https?://(?:[^\s()]|\([^\s()]*\))+)',
  );

  Future<void> _abrirLink(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    var abriu = false;
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      try {
        abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'feed-link');
      }
    }
    if (!abriu && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir este link agora.')),
      );
    }
  }

  List<InlineSpan> _trechos(
      BuildContext context, String linha, TextStyle base) {
    final temMarcacao = linha.contains('**') || linha.contains('__');
    final spans = <InlineSpan>[];
    void comum(String trecho) {
      if (trecho.isEmpty) return;
      if (temMarcacao) {
        spans.add(TextSpan(text: trecho, style: base));
        return;
      }
      var resto = trecho;
      while (resto.isNotEmpty) {
        final m = _essencial.firstMatch(resto);
        if (m == null) {
          spans.add(TextSpan(text: resto, style: base));
          break;
        }
        if (m.start > 0) {
          spans.add(TextSpan(text: resto.substring(0, m.start), style: base));
        }
        spans.add(TextSpan(text: m.group(0), style: base));
        resto = resto.substring(m.end);
      }
    }

    var resto = linha;
    while (resto.isNotEmpty) {
      final m = _inlinePadrao.firstMatch(resto);
      if (m == null) {
        comum(resto);
        break;
      }
      if (m.start > 0) comum(resto.substring(0, m.start));
      if (m.group(1) != null) {
        final url = m.group(2)!;
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: GestureDetector(
            onTap: () => _abrirLink(context, url),
            child: Text(m.group(1)!,
                style: base.copyWith(
                    color: corPrincipal,
                    fontWeight: FontWeight.w400,
                    decoration: TextDecoration.none)),
          ),
        ));
      } else if (m.group(3) != null || m.group(4) != null) {
        spans.add(TextSpan(
            text: m.group(3) ?? m.group(4),
            style: base.copyWith(fontWeight: FontWeight.w400)));
      } else if (m.group(5) != null || m.group(6) != null) {
        spans.add(TextSpan(
            text: m.group(5) ?? m.group(6),
            style: base.copyWith(fontStyle: FontStyle.italic)));
      } else if (m.group(7) != null) {
        spans.add(TextSpan(
            text: m.group(7),
            style: base.copyWith(fontFamily: 'monospace')));
      } else if (m.group(8) != null) {
        var url = m.group(8)!;
        var pontuacao = '';
        while (url.isNotEmpty && '.,;:'.contains(url[url.length - 1])) {
          pontuacao = url[url.length - 1] + pontuacao;
          url = url.substring(0, url.length - 1);
        }
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: GestureDetector(
            onTap: () => _abrirLink(context, url),
            child: Text(url,
                style: base.copyWith(
                    color: corPrincipal,
                    fontWeight: FontWeight.w400,
                    decoration: TextDecoration.none)),
          ),
        ));
        if (pontuacao.isNotEmpty) {
          spans.add(TextSpan(text: pontuacao, style: base));
        }
      }
      resto = resto.substring(m.end);
    }
    return spans;
  }

  Widget _rico(BuildContext context, String linha, TextStyle base) =>
      Text.rich(
          TextSpan(children: _trechos(context, linha, base)), style: base);

  @override
  Widget build(BuildContext context) {
    // Sem negrito no texto principal, ordem de Mason em 2026-12-21:
    // peso normal explicito, senao herda o peso de cima e o corpo
    // inteiro le como negrito no mobile.
    final base = TextStyle(
        fontSize: tamanhoFonte,
        height: 1.6,
        fontWeight: FontWeight.w400,
        color: corTexto.withValues(alpha: 0.9));
    final blocos = <Widget>[];
    final paragrafos = normalizar(texto).split('\n\n');
    for (final paragrafo in paragrafos) {
      final linhas =
          paragrafo.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty);
      // Linha simples quebrada pela raspagem e continuacao do mesmo
      // paragrafo, nao paragrafo novo: junta com espaco para o texto
      // fluir e nenhum link ou frase nascer partido na tela.
      final pendente = <String>[];
      void fecharPendente() {
        if (pendente.isEmpty) return;
        blocos.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _rico(context, pendente.join(' '), base),
        ));
        pendente.clear();
      }

      for (final linha in linhas) {
        final titulo = _tituloMarkdownFeed.firstMatch(linha);
        final item = _itemMarkdownFeed.firstMatch(linha);
        final numerado = _numeradoMarkdownFeed.firstMatch(linha);
        if (titulo != null) {
          fecharPendente();
          blocos.add(Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 12),
            child: _rico(
                context,
                titulo.group(2)!,
                base.copyWith(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: tamanhoFonte + 4,
                    height: 1.3,
                    fontWeight: FontWeight.w400,
                    color: Colors.white)),
          ));
        } else if (item != null || numerado != null) {
          fecharPendente();
          blocos.add(Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                  width: 26,
                  child: Text(item != null ? '•' : '${numerado!.group(1)}.',
                      style: base.copyWith(
                          color: corPrincipal, fontWeight: FontWeight.w400))),
              Expanded(
                  child: _rico(context,
                      item?.group(1) ?? numerado!.group(2)!, base)),
            ]),
          ));
        } else if (linha.startsWith('> ')) {
          fecharPendente();
          blocos.add(Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: corPrincipal, width: 3)),
            ),
            child: _rico(context, linha.substring(2), base),
          ));
        } else {
          pendente.add(linha);
        }
      }
      fecharPendente();
    }
    if (blocos.isEmpty) {
      return Text('Conteúdo não disponível.', style: base);
    }
    return SelectionArea(
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: blocos),
    );
  }
}

/// Botao flutuante vermelho da leitura da noticia, ordem de Mason
/// em 2026-12-20: voltar ao topo e fechar na cor vermelha da
/// familia do aplicativo, icone branco legivel, alvo de 48.
class BotaoFlutuanteNoticia extends StatelessWidget {
  const BotaoFlutuanteNoticia({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.onTap,
  });

  final IconData icone;
  final String rotulo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: rotulo,
      button: true,
      child: Material(
        color: corPrincipal,
        shape: const CircleBorder(),
        elevation: 6,
        shadowColor: Colors.black.withValues(alpha: 0.45),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(icone, size: 24, color: Colors.white)),
        ),
      ),
    );
  }
}

/// Folha de leitura do real (NoticiaViewerSheet): sobe de baixo a
/// 90% da tela, capa de 32% com fechar e favoritar, barra de acoes
/// (fonte, comentarios, compartilhar, original) e texto completo
/// buscado sob demanda em conteudo_md. Sem audio no real.
class _FolhaNoticia extends StatefulWidget {
  const _FolhaNoticia(
      {required this.noticia, required this.favorita, required this.onFavoritar});
  final NoticiaFeed noticia;
  final bool favorita;
  final VoidCallback onFavoritar;
  @override
  State<_FolhaNoticia> createState() => _FolhaNoticiaState();
}

class _FolhaNoticiaState extends State<_FolhaNoticia> {
  String? _textoCompleto;
  String? _capaDoConteudo;
  bool _carregandoTexto = false;
  bool _fonteAberta = false;
  double _fonte = 17;
  late bool _favorita = widget.favorita;
  int _comentarios = 0;
  final _rolagem = ScrollController();
  bool _rolouBastante = false;
  bool _passouDaCapa = false;

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(_ouvirRolagem);
    _carregarTexto();
    _contarComentarios();
  }

  double _alturaTela = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _alturaTela = MediaQuery.sizeOf(context).height;
  }

  void _ouvirRolagem() {
    if (!_rolagem.hasClients || !mounted) return;
    final posicao = _rolagem.position.pixels;
    final capa = _alturaTela * 0.32;
    final passou = posicao > capa;
    final bastante = posicao > 700;
    if (passou != _passouDaCapa || bastante != _rolouBastante) {
      setState(() {
        _passouDaCapa = passou;
        _rolouBastante = bastante;
      });
    }
  }

  @override
  void dispose() {
    _rolagem.removeListener(_ouvirRolagem);
    _rolagem.dispose();
    super.dispose();
  }

  Future<void> _carregarTexto() async {
    setState(() => _carregandoTexto = true);
    try {
      final rows = await buscarTabelaFeed('noticias_juridicas',
          select: 'conteudo_md, imagem_url',
          filtros: {'id': widget.noticia.idBanco},
          limite: 1);
      if (mounted && rows.isNotEmpty) {
        final md = sFeed(rows.first['conteudo_md']);
        // Sem capa na coluna, a primeira imagem real do conteudo
        // vira a capa da folha, sem inventar imagem.
        final capa = widget.noticia.capa == null
            ? capaNoticiaFeedDeLinha({
                ...rows.first,
                'link': widget.noticia.link,
                'fonte': widget.noticia.fonte,
              })
            : null;
        setState(() {
          if (md.isNotEmpty) _textoCompleto = md;
          _capaDoConteudo = capa;
        });
      }
    } catch (_) {
      // Mantem o resumo, como o real quando o markdown nao vem.
    } finally {
      if (mounted) setState(() => _carregandoTexto = false);
    }
  }

  Future<void> _contarComentarios() async {
    try {
      final rows = await buscarTabelaFeed('noticias_comentarios',
          select: 'id',
          filtros: {'noticia_ref': widget.noticia.id},
          limite: 100);
      if (mounted) setState(() => _comentarios = rows.length);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'feed'); }
  }

  Widget _botaoRedondo(IconData icone,
      {required VoidCallback onTap,
      Color fundo = const Color(0xF21C1C1C),
      Color cor = corTexto,
      bool borda = true,
      String? rotulo}) {
    return Semantics(
      label: rotulo,
      button: true,
      child: Material(
        color: fundo,
        shape: CircleBorder(
            side: borda
                ? const BorderSide(color: corBorda)
                : BorderSide.none),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
              width: 48, height: 48, child: Icon(icone, size: 20, color: cor)),
        ),
      ),
    );
  }

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  Future<void> _compartilharNoticia() async {
    final n = widget.noticia;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: n.link.isEmpty ? n.titulo : '${n.titulo}\n${n.link}',
          subject: n.titulo,
        ),
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'feed-compartilhar');
      _aviso('Não foi possível abrir o compartilhamento agora.');
    }
  }

  Future<void> _abrirOriginal() async {
    final uri = Uri.tryParse(widget.noticia.link.trim());
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      _aviso('Esta notícia não tem link da fonte para abrir.');
      return;
    }
    try {
      final abriu = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!abriu) {
        _aviso('Não foi possível abrir a notícia na fonte agora.');
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'feed-abrir-original');
      _aviso('Não foi possível abrir a notícia na fonte agora.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.noticia;
    final altura = MediaQuery.sizeOf(context).height;
    final texto = (_textoCompleto?.isNotEmpty ?? false)
        ? _textoCompleto!
        : (n.resumo.isEmpty ? 'Conteúdo não disponível.' : n.resumo);
    final d = n.dataPublicacao;
    return Container(
      key: const Key('feed-folha-noticia'),
      height: altura * 0.9,
      decoration: const BoxDecoration(
        color: corCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        ListView(
        controller: _rolagem,
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          // Regra 609: capa e barra de acoes moram no mesmo bloco
          // de layout. Antes a barra era desenhada 24 acima do
          // lugar dela com Transform.translate dentro da lista:
          // a metade de cima dos botoes ficava fora da area de
          // toque e o centro nao respondia. Agora o bloco reserva
          // os 24 de sobreposicao e todo botao recebe o toque.
          SizedBox(
            height: altura * 0.32 + 24,
            child: Stack(children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: altura * 0.32,
                child: Stack(fit: StackFit.expand, children: [
              imagemCapaFeed(n.capa ?? _capaDoConteudo,
                  reserva: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          corPrincipal.withValues(alpha: 0.3),
                          corPrincipal.withValues(alpha: 0.1),
                        ],
                      ),
                    ),
                    child: const Center(
                        child: Icon(Icons.newspaper_outlined,
                            size: 44, color: corPrincipal)),
                  )),
              const IgnorePointer(
                child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x55000000), Colors.transparent],
                    stops: [0, 0.28],
                  ),
                ),
                ),
              ),
              const IgnorePointer(
                child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [corCard, Color(0x881C1C1C), Colors.transparent],
                    stops: [0, 0.16, 0.38],
                  ),
                ),
                ),
              ),
              Positioned(
                top: 12,
                left: 16,
                child: _botaoRedondo(Icons.keyboard_arrow_down,
                    rotulo: 'Fechar',
                    fundo: Colors.white.withValues(alpha: 0.2),
                    cor: Colors.white,
                    onTap: () => Navigator.pop(context)),
              ),
              Positioned(
                top: 12,
                right: 16,
                child: _botaoRedondo(
                    _favorita ? Icons.favorite : Icons.favorite_border,
                    rotulo: _favorita ? 'Desfavoritar' : 'Favoritar',
                    fundo: _favorita
                        ? const Color(0xFFF43F5E)
                        : Colors.white.withValues(alpha: 0.2),
                    cor: Colors.white,
                    borda: !_favorita,
                    onTap: () {
                      setState(() => _favorita = !_favorita);
                      widget.onFavoritar();
                    }),
              ),
                ]),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xF21C1C1C),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: corBorda),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (_fonteAberta) ...[
                      IconButton(
                        tooltip: 'Diminuir tamanho do texto',
                        icon: const Icon(Icons.remove, size: 16),
                        color: corTexto,
                        onPressed: () => setState(
                            () => _fonte = (_fonte - 2).clamp(12, 24)),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text('${_fonte.round()}px',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                color: corTexto)),
                      ),
                      IconButton(
                        tooltip: 'Aumentar tamanho do texto',
                        icon: const Icon(Icons.add, size: 16),
                        color: corTexto,
                        onPressed: () => setState(
                            () => _fonte = (_fonte + 2).clamp(12, 24)),
                      ),
                      Container(width: 1, height: 20, color: corBorda),
                    ],
                    IconButton(
                      icon: const Icon(Icons.text_fields, size: 20),
                      color: corTexto,
                      tooltip: 'Ajustar tamanho do texto',
                      onPressed: () =>
                          setState(() => _fonteAberta = !_fonteAberta),
                    ),
                  ]),
                ),
                const SizedBox(width: 8),
                Stack(clipBehavior: Clip.none, children: [
                  _botaoRedondo(Icons.chat_bubble_outline,
                      rotulo: 'Comentar',
                      onTap: () => _abrirComentarios(context)),
                  if (_comentarios > 0)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        constraints:
                            const BoxConstraints(minWidth: 18, minHeight: 18),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                            color: corPrincipal, shape: BoxShape.circle),
                        child: Text(
                            _comentarios > 99 ? '99+' : '$_comentarios',
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w400,
                                color: Colors.white)),
                      ),
                    ),
                ]),
                const SizedBox(width: 8),
                _botaoRedondo(Icons.share_outlined,
                    rotulo: 'Compartilhar',
                    onTap: _compartilharNoticia),
                const SizedBox(width: 8),
                _botaoRedondo(Icons.open_in_new,
                    rotulo: 'Ver notícia na íntegra',
                    fundo: corPrincipal,
                    cor: Colors.white,
                    borda: false,
                    onTap: _abrirOriginal),
              ]),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 6, children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                      color: corPrincipal,
                      borderRadius: BorderRadius.circular(6)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.balance, size: 12, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(n.rotuloFonte.toUpperCase(),
                        style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                            color: Colors.white)),
                  ]),
                ),
                if (n.categoria.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                        color: corPrincipal.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6)),
                    child: Text(n.categoria,
                        style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w400,
                            color: corPrincipal)),
                  ),
              ]),
              const SizedBox(height: 16),
              Text(n.titulo,
                  style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 24,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: corTexto)),
              const SizedBox(height: 16),
              Row(children: [
                const Icon(Icons.schedule, size: 12, color: corMutedTexto),
                const SizedBox(width: 6),
                Text(
                    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} – ${horaFeed(d)}',
                    style:
                        const TextStyle(fontSize: 12, color: corMutedTexto)),
              ]),
              const SizedBox(height: 16),
              TextoNoticiaMarkdown(texto: texto, tamanhoFonte: _fonte),
              if (_carregandoTexto && _textoCompleto == null) ...[
                const SizedBox(height: 12),
                const Text('Carregando conteúdo completo…',
                    style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: corMutedTexto)),
              ],
              const SizedBox(height: 96),
            ]),
          ),
        ],
        ),
        if (_passouDaCapa)
          Positioned(
            top: 12,
            right: 16,
            child: BotaoFlutuanteNoticia(
              key: const Key('noticia-fechar-flutuante'),
              icone: Icons.close,
              rotulo: 'Fechar notícia',
              onTap: () => Navigator.pop(context),
            ),
          ),
        if (_rolouBastante)
          Positioned(
            right: 16,
            bottom: 24 + MediaQuery.paddingOf(context).bottom,
            child: BotaoFlutuanteNoticia(
              key: const Key('noticia-voltar-topo'),
              icone: Icons.arrow_upward,
              rotulo: 'Voltar ao topo da notícia',
              onTap: () => _rolagem.animateTo(0,
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic),
            ),
          ),
      ]),
    );
  }

  void _abrirComentarios(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FolhaComentarios(
        noticiaRef: widget.noticia.id,
        onContagem: (total) {
          if (mounted) setState(() => _comentarios = total);
        },
      ),
    );
  }
}

class _FolhaComentarios extends StatefulWidget {
  const _FolhaComentarios({required this.noticiaRef, required this.onContagem});
  final String noticiaRef;
  final void Function(int) onContagem;
  @override
  State<_FolhaComentarios> createState() => _FolhaComentariosState();
}

class _FolhaComentariosState extends State<_FolhaComentarios> {
  List<Map<String, dynamic>> _comentarios = const [];
  bool _carregando = true;
  bool _enviando = false;
  final _campo = TextEditingController();

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final rows = await buscarTabelaFeed('noticias_comentarios',
          select: 'id, user_id, autor_nome, comentario, created_at',
          ordem: 'created_at',
          descendente: true,
          filtros: {'noticia_ref': widget.noticiaRef},
          limite: 100);
      if (!mounted) return;
      setState(() {
        _comentarios = rows;
        _carregando = false;
      });
      widget.onContagem(rows.length);
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _enviar() async {
    final texto = _campo.text.trim();
    if (texto.isEmpty || supabaseAnonKey.isEmpty) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Faça login para comentar')));
      return;
    }
    if (texto.length > 2000) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Comentário muito longo')));
      return;
    }
    setState(() => _enviando = true);
    try {
      final meta = user.userMetadata ?? const {};
      final autor = sFeed(meta['display_name']).isNotEmpty
          ? sFeed(meta['display_name'])
          : sFeed(meta['full_name']).isNotEmpty
              ? sFeed(meta['full_name'])
              : (user.email?.split('@').first ?? 'Usuário');
      await Supabase.instance.client.from('noticias_comentarios').insert({
        'noticia_ref': widget.noticiaRef,
        'user_id': user.id,
        'autor_nome': autor,
        'comentario': texto,
      });
      _campo.clear();
      await _carregar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erro ao enviar: $e')));
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height;
    final logado = supabaseAnonKey.isNotEmpty &&
        Supabase.instance.client.auth.currentUser != null;
    return Container(
      constraints: BoxConstraints(maxHeight: altura * 0.8),
      decoration: const BoxDecoration(
        color: corCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: corBorda)),
      ),
      padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom + 32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: corMutedTexto.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(999))),
            const Spacer(),
            Material(
              color: corPrincipal,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.pop(context),
                child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.close, size: 16, color: Colors.white)),
              ),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Row(children: [
            const Icon(Icons.chat_bubble_outline, size: 16, color: corPrincipal),
            const SizedBox(width: 8),
            Text('Comentários',
                style: const TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 18,
                    color: corTexto)),
            if (_comentarios.isNotEmpty)
              Text(' (${_comentarios.length})',
                  style: const TextStyle(fontSize: 12, color: corMutedTexto)),
          ]),
        ),
        Flexible(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            children: [
              if (logado)
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: TextField(
                      controller: _campo,
                      maxLines: 2,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                          hintText: 'Escreva um comentário…', counterText: ''),
                    ),
                  ),
                  const SizedBox(width: 8),
                  BotaoMagneticoMotion(
                    aoTocar: _enviando ? null : _enviar,
                    alcance: 4,
                    cor: corPrincipal,
                    preenchimento: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 13),
                    rotuloSemantico: 'Enviar',
                    filho: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.send, size: 14, color: Colors.white),
                          SizedBox(width: 8),
                          Text('Enviar',
                              style: TextStyle(color: Colors.white)),
                        ]),
                  ),
                ])
              else
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text('Faça login para comentar.',
                      style: TextStyle(fontSize: 12, color: corMutedTexto)),
                ),
              if (_carregando)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                      child: CarregandoGotasMotion(tamanho: 44, cor: corPrincipal)),
                )
              else if (_comentarios.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('Nenhum comentário ainda. Seja o primeiro!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: corMutedTexto)),
                )
              else
                for (final c in _comentarios)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              sFeed(c['autor_nome']).isEmpty
                                  ? 'Usuário'
                                  : sFeed(c['autor_nome']),
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: corTexto)),
                          const SizedBox(height: 2),
                          Text(sFeed(c['comentario']),
                              style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.45,
                                  color: corTexto)),
                        ]),
                  ),
            ],
          ),
        ),
      ]),
    );
  }
}
