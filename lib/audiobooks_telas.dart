// Secao Audiobooks do Inicio, ordem de Mason em 2026-12-20: logo
// depois de Ferramentas entra so o carrossel de Audiobooks, sem
// alternancia Livros, Audiobooks e Resumos. Sao os 25 audiobooks
// completos dos classicos do Direito ja conferidos no R2, em card
// alto no fundo vermelho dos livros, capa inteira em 2/3 igual ao
// Em Alta da Biblioteca, com margem em cima, embaixo e na
// esquerda, os quatro cantos arredondados sem cortar o lado
// direito, e notas musicais subindo com elegancia no fundo.
import 'dart:async';
import 'tema_estudos.dart'
    show leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'motion_estudo_estudos.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'biblioteca_modelo.dart'
    show LivroBiblioteca, CapaLivroInternaBiblioteca;
import 'design_vacatio.dart'
    show
        BuscaListaAudioEstudos,
        EsqueletoListaAudioEstudos,
        ItemListaAudioEstudos,
        PainelAprendaAudioEstudos,
        ProgressoListaAudioEstudos,
        TituloSecaoAudioEstudos,
        acoesPadraoAudioEstudos;
import 'audiobook_catalogo_obras.dart';
import 'audiobook_delitos_penas_catalogo.dart';
import 'audiobook_imersivo.dart'
    show
        capitulosAudiobookExploradoresCavernas,
        slugAudiobookExploradoresCavernas;
import 'audiobook_delitos_penas_fundos.dart';
import 'audiobook_legenda_srt.dart';
import 'audiobook_legendas.dart';
import 'audiobooks_conta.dart';
import 'livro_audio_resumo.dart';
import 'player_global.dart';
import 'registro_erros.dart' show registrarErroEstudos;
import 'rolagem_fluida.dart'
    show
        AcoesFlutuantesVoltarPesquisarEstudos,
        BotaoVoltarTopoEstudos,
        fisicaCarrosselEstudos,
        subirEFocarBuscaEstudos;
import 'transicoes_pagina.dart' show RotaPaginaEstudos;


import 'audiobooks_secao_inicio.dart';

class TelaAudiobooksTodosInicio extends StatefulWidget {
  const TelaAudiobooksTodosInicio({
    super.key,
    required this.livros,
    required this.player,
    this.abrirLivro,
    this.abrirBiblioteca,
  });

  final List<LivroBiblioteca> livros;
  final PlayerGlobalVacatio player;
  final void Function(LivroBiblioteca livro)? abrirLivro;
  final VoidCallback? abrirBiblioteca;

  @override
  State<TelaAudiobooksTodosInicio> createState() =>
      _TelaAudiobooksTodosInicioState();
}

class _TelaAudiobooksTodosInicioState extends State<TelaAudiobooksTodosInicio> {
  final _rolagem = ScrollController();
  String _busca = '';
  Map<String, double> _progressos = const {};
  Set<String> _favoritos = {};
  List<String> _recentes = [];
  final _buscaCtrl = TextEditingController();
  final _buscaFoco = FocusNode();
  Timer? _esperaBusca;
  // Campos novos preguiçosos, regra 432.
  EstadoAudiobooksConta? _contaCache;
  EstadoAudiobooksConta get _conta =>
      _contaCache ??= const EstadoAudiobooksConta();
  set _conta(EstadoAudiobooksConta v) => _contaCache = v;
  Set<String>? _favoritosTocadosAntesCargaCache;
  Set<String> get _favoritosTocadosAntesCarga =>
      _favoritosTocadosAntesCargaCache ??= {};
  bool? _estadoCarregadoCache;
  bool get _estadoCarregado => _estadoCarregadoCache ?? false;
  set _estadoCarregado(bool v) => _estadoCarregadoCache = v;
  // Indice de livros montado uma vez, regra 704: antes cada
  // card da lista varria o catalogo inteiro da Biblioteca
  // recalculando slug com expressao regular por livro, cerca
  // de 23 ms por card medido com 544 livros, acima do quadro
  // de 16,7 ms, e a rolagem travava a cada card novo entrando
  // na tela. Mesmo indice do carrossel do Inicio, regra 689.
  Map<String, (int, LivroBiblioteca)> _indiceLivros = const {};

  void _montarIndiceLivros() {
    final indice = <String, (int, LivroBiblioteca)>{};
    for (var i = 0; i < widget.livros.length; i++) {
      final livro = widget.livros[i];
      indice.putIfAbsent(
        slugDoLivroBiblioteca(titulo: livro.titulo, pdf: livro.pdf),
        () => (i, livro),
      );
      indice.putIfAbsent(
        'titulo:${livro.titulo.toLowerCase().trim()}',
        () => (i, livro),
      );
    }
    _indiceLivros = indice;
  }

  LivroBiblioteca? _livroDe(AudiobookLivroClassico a) {
    final porSlug = _indiceLivros[a.slug];
    final porTitulo =
        _indiceLivros['titulo:${a.titulo.toLowerCase().trim()}'];
    if (porSlug == null) return porTitulo?.$2;
    if (porTitulo == null) return porSlug.$2;
    return porSlug.$1 <= porTitulo.$1 ? porSlug.$2 : porTitulo.$2;
  }

  /// Capas mini aquecidas uma a uma depois do primeiro quadro,
  /// regra 704, igual ao carrossel: decodificar capa no meio
  /// do gesto de rolar engasgava a lista na primeira passada.
  Future<void> _precarregarCapas() async {
    for (final obra in audiobooksLivrosClassicos) {
      if (!mounted) return;
      try {
        await precacheImage(
          ResizeImage(
            AssetImage(capaMiniAssetAudiobook(obra.slug)),
            width: 300,
          ),
          context,
        );
      } catch (_) {
        // Card tem reserva desenhada e da Biblioteca.
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _montarIndiceLivros();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_carregarEstado());
      unawaited(_precarregarCapas());
    });
  }

  @override
  void didUpdateWidget(TelaAudiobooksTodosInicio oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.livros, widget.livros)) {
      _montarIndiceLivros();
    }
  }

  @override
  void dispose() {
    _esperaBusca?.cancel();
    _rolagem.dispose();
    _buscaCtrl.dispose();
    _buscaFoco.dispose();
    super.dispose();
  }

  Future<void> _carregarEstado() async {
    final progressos = await carregarProgressosAudiobooksInicio();
    var favoritos = <String>{};
    var recentes = <String>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      favoritos = (prefs.getStringList('audiobooks_favoritos_v1') ?? [])
          .toSet();
      recentes = prefs.getStringList('audiobooks_recentes_v1') ?? [];
    } catch (_) {}
    if (recentes.isEmpty) {
      recentes = [
        for (final a in audiobooksLivrosClassicos)
          if ((progressos[a.slug] ?? 0) > 0) a.slug,
      ];
    }
    // Conta e a verdade, aparelho e reserva offline: sobe o que
    // so existia no aparelho e le de volta favoritos, recentes,
    // progresso, desempenho e Em Alta de todos os usuarios.
    await subirAudiobooksDoAparelho(
      favoritosAparelho: favoritos,
      recentesAparelho: recentes,
    );
    final conta = await carregarAudiobooksConta();
    if (conta.logado) {
      favoritos = {...favoritos, ...conta.favoritos};
      recentes = [
        ...conta.recentes,
        for (final slug in recentes)
          if (!conta.recentes.contains(slug)) slug,
      ].take(25).toList();
      progressos.addAll(conta.progressos);
    }
    if (!mounted) return;
    // Coracao tocado antes da carga terminar nao pode ser
    // apagado pela carga: reaplica o toque sobre o guardado.
    if (!_estadoCarregado) {
      for (final slug in _favoritosTocadosAntesCarga) {
        if (!favoritos.remove(slug)) favoritos.add(slug);
      }
      _favoritosTocadosAntesCarga.clear();
      _estadoCarregado = true;
    }
    setState(() {
      _progressos = progressos;
      _favoritos = favoritos;
      _recentes = recentes;
      _conta = conta;
    });
  }

  Future<void> _alternarFavorito(String slug) async {
    setState(() {
      if (!_favoritos.remove(slug)) _favoritos.add(slug);
    });
    unawaited(gravarFavoritoAudiobookConta(slug, _favoritos.contains(slug)));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'audiobooks_favoritos_v1',
        _favoritos.toList(),
      );
    } catch (_) {}
  }

  Future<void> _registrarRecente(String slug) async {
    _recentes = [slug, ..._recentes.where((s) => s != slug)].take(25).toList();
    // Play na conta registra em abrirAudiobookImersivoInicio.
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('audiobooks_recentes_v1', _recentes);
    } catch (_) {}
  }

  double _progressoDe(AudiobookLivroClassico a) {
    if (widget.player.faixaAtual?.id == 'audiobook:${a.slug}') {
      final duracao = widget.player.duracao?.inMilliseconds ?? 0;
      if (duracao > 0) {
        return (widget.player.posicao.inMilliseconds / duracao).clamp(0.0, 1.0);
      }
    }
    return _progressos[a.slug] ?? 0;
  }

  List<(int, AudiobookLivroClassico)> _itens() {
    final termo = slugLivroClassico(_busca.trim());
    var base = <(int, AudiobookLivroClassico)>[
      for (var i = 0; i < audiobooksLivrosClassicos.length; i++)
        (i, audiobooksLivrosClassicos[i]),
    ];
    if (termo.isEmpty) return base;
    return base
        .where(
          (e) =>
              slugLivroClassico(e.$2.titulo).contains(termo) ||
              e.$2.slug.contains(termo) ||
              slugLivroClassico(e.$2.autor).contains(termo),
        )
        .toList();
  }

  /// Busca propria dos Audiobooks, regra 465: obra, autor e
  /// capitulo de todas as obras, sem misturar outra funcao.
  /// Capitulo tocado toca play direto com a fila da obra.
  List<
    ({
      AudiobookLivroClassico obra,
      String titulo,
      String duracao,
      List<FaixaPlayerGlobal> fila,
      int indice,
    })
  >
  _capitulosBusca() {
    final termo = slugLivroClassico(_busca.trim());
    if (termo.length < 2) return const [];
    bool casa(String texto) => slugLivroClassico(texto).contains(termo);
    final saida =
        <
          ({
            AudiobookLivroClassico obra,
            String titulo,
            String duracao,
            List<FaixaPlayerGlobal> fila,
            int indice,
          })
        >[];
    for (final obra in audiobooksLivrosClassicos) {
      if (obra.slug == 'dos-delitos-e-das-penas') {
        final fila = [
          for (final item in itensAudiobookDelitosPenas)
            FaixaPlayerGlobal(
              id: 'audiobook:${obra.slug}:${item.id}',
              titulo: item.titulo,
              subtitulo: obra.titulo,
              url: item.audioUrl,
              cor: principalAudiobooksInicio,
              icone: Icons.headphones,
            ),
        ];
        for (var i = 0; i < itensAudiobookDelitosPenas.length; i++) {
          final item = itensAudiobookDelitosPenas[i];
          if (casa(item.titulo)) {
            saida.add((
              obra: obra,
              titulo: item.titulo,
              duracao: item.duracaoFormatada,
              fila: fila,
              indice: i,
            ));
          }
        }
      } else if (obra.slug == slugAudiobookExploradoresCavernas) {
        final fila = [
          for (final item in capitulosAudiobookExploradoresCavernas)
            FaixaPlayerGlobal(
              id: item.idFaixa,
              titulo: item.titulo,
              subtitulo: obra.titulo,
              url: item.audioAsset,
              cor: principalAudiobooksInicio,
              icone: Icons.headphones,
            ),
        ];
        for (
          var i = 0;
          i < capitulosAudiobookExploradoresCavernas.length;
          i++
        ) {
          final item = capitulosAudiobookExploradoresCavernas[i];
          if (casa('${item.titulo} ${item.subtitulo}')) {
            saida.add((
              obra: obra,
              titulo: item.titulo,
              duracao: '',
              fila: fila,
              indice: i,
            ));
          }
        }
      } else {
        final itens = itensAudiobookCatalogo(obra.slug)
            .where((item) => item.tocavel)
            .toList();
        final fila = [
          for (final item in itens)
            FaixaPlayerGlobal(
              id: idFaixaItemAudiobookCatalogo(item),
              titulo: item.titulo,
              subtitulo: obra.titulo,
              url: item.audioUrl,
              cor: principalAudiobooksInicio,
              icone: Icons.headphones,
            ),
        ];
        for (var i = 0; i < itens.length; i++) {
          if (casa(itens[i].titulo)) {
            saida.add((
              obra: obra,
              titulo: itens[i].titulo,
              duracao: itens[i].duracaoFormatada,
              fila: fila,
              indice: i,
            ));
          }
        }
      }
      if (saida.length >= 30) break;
    }
    return saida.take(30).toList();
  }

  Future<void> _tocarCapituloBusca(
    ({
      AudiobookLivroClassico obra,
      String titulo,
      String duracao,
      List<FaixaPlayerGlobal> fila,
      int indice,
    })
    item,
  ) async {
    // Recente e carga em paralelo com a folha, regra 484.
    unawaited(_registrarRecente(item.obra.slug));
    unawaited(widget.player.tocarFila(item.fila, indice: item.indice));
    if (mounted) await abrirFolhaPlayerGlobal(context, player: widget.player);
  }

  /// Painel padrao unico de audio a partir das Pilulas, ordem
  /// de Wesley em 2026-12-24: capa, busca encaixada e atalhos
  /// Em Alta, Favoritos, Recentes e Desempenho do componente
  /// comum, sem painel, busca ou acoes customizados aqui. A
  /// chave audiobooks mantem audiobooks-painel-padrao-aulas e
  /// as chaves audiobooks-atalho-* de antes, so a ordem muda.
  /// A contagem do selo antigo vai no subtitulo da secao,
  /// sem perder o total visivel. Buscando, os atalhos somem
  /// como antes.
  Widget _painelAudiobooks() => PainelAprendaAudioEstudos(
        chave: 'audiobooks',
        tituloPrimeiraLinha: 'Audiobooks',
        tituloSegundaLinha: 'Clássicos para ouvir',
        descricao:
            'Grandes obras do Direito narradas capítulo por capítulo.',
        imagem: 'assets/images/audiobooks-painel.webp',
        cor: principalAudiobooksInicio,
        corClara: const Color(0xFF00E5C3),
        buscaPlaceholder: 'Buscar obra, autor ou capítulo',
        buscaSubtitulo:
            'Busca só dos Audiobooks, capítulo tocado toca play direto',
        buscaController: _buscaCtrl,
        buscaFocusNode: _buscaFoco,
        onBuscaChanged: (v) {
          _esperaBusca?.cancel();
          _esperaBusca = Timer(const Duration(milliseconds: 220), () {
            if (mounted) setState(() => _busca = v);
          });
        },
        onVoltar: () => Navigator.of(context).maybePop(),
        acoes: _busca.isEmpty
            ? acoesPadraoAudioEstudos(
                onEmAlta: () => _abrirAtalho('alta'),
                onFavoritos: () => _abrirAtalho('favoritos'),
                onRecentes: () => _abrirAtalho('recentes'),
                onDesempenho: () => _abrirAtalho('desempenho'),
              )
            : const [],
      );

  AudiobookLivroClassico? _porSlug(String slug) {
    for (final a in audiobooksLivrosClassicos) {
      if (a.slug == slug) return a;
    }
    return null;
  }

  _ItemAtalhoAudiobooks _itemAtalho(
    AudiobookLivroClassico a,
    String subtitulo,
  ) => _ItemAtalhoAudiobooks(
    titulo: a.titulo,
    subtitulo: subtitulo,
    icone: Icons.headphones_outlined,
    progresso: _progressoDe(a),
    favorito: _favoritos.contains(a.slug),
    onFavorito: () => _alternarFavorito(a.slug),
    onTap: () async {
      await _registrarRecente(a.slug);
      if (!mounted) return;
      await abrirAudiobookImersivoInicio(
        context,
        audiobook: a,
        livro: _livroDe(a),
        player: widget.player,
        abrirLivro: widget.abrirLivro,
      );
      await _carregarEstado();
    },
  );

  /// Tela dedicada dos 4 atalhos abaixo da busca, ordem de
  /// Wesley em 2026-12-23 as 22:15, ordem das Pilulas desde
  /// 2026-12-24: Em Alta, Favoritos, Recentes e Desempenho,
  /// os tres ultimos da conta da pessoa e Em Alta somando todos os
  /// usuarios, conteudo real ou estado honesto, nunca folha e
  /// nunca lista fixa fingindo ser Em Alta. A tela abre na hora
  /// e os dados carregam dentro dela.
  void _abrirAtalho(String atalho) {
    final (titulo, icone) = switch (atalho) {
      'favoritos' => ('Favoritos', Icons.favorite_border),
      'recentes' => ('Recentes', Icons.history),
      'alta' => ('Em Alta', Icons.local_fire_department_outlined),
      _ => ('Desempenho nos Audiobooks', Icons.bar_chart_outlined),
    };
    Navigator.of(context).push(
      RotaPaginaEstudos<void>(
        builder: (_) => _TelaAtalhoAudiobooks(
          atalho: atalho,
          titulo: titulo,
          icone: icone,
          carregar: () async {
            await _carregarEstado();
            return _dadosAtalho(atalho);
          },
        ),
      ),
    );
  }

  (String, List<_ItemAtalhoAudiobooks>, String) _dadosAtalho(
      String atalho) {
    final iniciados = _progressos.values.where((p) => p > 0).length;
    final concluidos = _progressos.values.where((p) => p >= .99).length;
    final playsTotal = _conta.plays.values.fold<int>(0, (a, b) => a + b);
    final minutos = (_conta.segundosOuvidos.values.fold<double>(
              0,
              (a, b) => a + b,
            ) /
            60)
        .round();
    return switch (atalho) {
      'favoritos' => (
        'Guardados na sua conta, em qualquer aparelho.',
        [
          for (final slug in _favoritos)
            if (_porSlug(slug) != null)
              _itemAtalho(
                _porSlug(slug)!,
                '${_porSlug(slug)!.autor} · ${_porSlug(slug)!.duracao}',
              ),
        ],
        'Nenhum audiobook favoritado ainda. Toque no coração de uma obra para guardar na sua conta.',
      ),
      'recentes' => (
        'O que você ouviu por último, salvo na sua conta.',
        [
          for (final slug in _recentes)
            if (_porSlug(slug) != null)
              _itemAtalho(
                _porSlug(slug)!,
                (_progressos[slug] ?? 0) > 0
                    ? '${(_progressos[slug]! * 100).round()}% deste áudio · continuar'
                    : 'Continuar ouvindo',
              ),
        ],
        'Nada ouvido ainda. Comece por Em Alta e o recente aparece aqui.',
      ),
      'alta' => (
        'Soma de todos os usuários: plays e tempo ouvido de todo mundo, sem mostrar quem ouviu.',
        [
          for (final alta in _conta.emAlta)
            if (_porSlug(alta.slug) != null)
              _itemAtalho(
                _porSlug(alta.slug)!,
                '${alta.plays} plays · ${alta.ouvintes} ouvintes · ${(alta.segundos / 60).round()} min ouvidos',
              ),
        ],
        'Ainda sem plays registrados de todos os usuários. Assim que as pessoas ouvirem, o Em Alta nasce da soma real.',
      ),
      _ => (
        'Salvo na sua conta: $iniciados iniciados, $concluidos concluídos, ${_favoritos.length} favoritos, $playsTotal plays e $minutos min ouvidos, de ${audiobooksLivrosClassicos.length} audiobooks no catálogo.',
        [
          for (final slug in _recentes)
            if (_porSlug(slug) != null && (_progressos[slug] ?? 0) > 0)
              _itemAtalho(
                _porSlug(slug)!,
                '${(_progressos[slug]! * 100).round()}% deste áudio · ${_conta.plays[slug] ?? 0} plays',
              ),
        ],
        'Nenhum audiobook iniciado ainda. Seu desempenho aparece aqui e fica salvo na sua conta.',
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final itens = _itens();
    // Busca de capitulos calculada uma vez por build, antes
    // era refeita a cada item da lista.
    final capitulosBusca =
        _busca.trim().length >= 2 ? _capitulosBusca() : const [];
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 32.0 : 16.0;
    final fatorFonte = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3);
    final alturaCard = 172.0 * fatorFonte;
    final total = audiobooksLivrosClassicos.length;
    final iniciados = _progressos.values.where((v) => v > 0).length;
    final concluidos = _progressos.values.where((v) => v >= .99).length;
    return Scaffold(
      key: const Key('tela-audiobooks-todos-inicio'),
      backgroundColor: const Color(0xFF181819),
      body: Stack(children: [
        CustomScrollView(
        controller: _rolagem,
        physics: fisicaCarrosselEstudos,
        // Regra 704: cache maior monta e decodifica os
        // proximos cards antes de entrarem na tela, sem
        // construir a lista inteira de uma vez.
        scrollCacheExtent: const ScrollCacheExtent.pixels(900),
        slivers: [
          SliverToBoxAdapter(child: _painelAudiobooks()),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(margem, 10, margem, 12),
              child: TituloSecaoAudioEstudos(
                titulo: 'Todos os audiobooks',
                subtitulo: _busca.isEmpty
                    ? '$total audiobooks'
                    : '${itens.length} de $total audiobooks',
                icone: Icons.headphones_outlined,
                cor: principalAudiobooksInicio,
              ),
            ),
          ),
          if (_busca.isEmpty && _estadoCarregado)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(margem, 0, margem, 14),
                child: ProgressoListaAudioEstudos(
                  texto:
                      '$concluidos de $total concluídos · $iniciados iniciados',
                  fracao: total == 0 ? 0 : concluidos / total,
                  percentual:
                      total == 0 ? 0 : (concluidos / total * 100).round(),
                  cor: principalAudiobooksInicio,
                  chaveBarra: const Key('audiobooks-progresso-lista'),
                ),
              ),
            ),
          if (_busca.isEmpty && _estadoCarregado && total > 0)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(margem, 0, margem, 14),
                child: Column(children: [
                  // Grade de bolinhas 1 a 25 fora, ordem de
                  // Wesley em 2027-01-01: era so carimbo visual
                  // dos concluidos, sem filtro nem paginacao, e
                  // a barra de progresso acima ja conta
                  // concluidos e iniciados. Nivel pelos iniciados
                  // e torre com os titulos reais ja terminados
                  // ficam.
                  BarraNivelMotion(
                      pontos: iniciados, pontosPorNivel: 5),
                  if (itens.any((e) => _progressoDe(e.$2) >= .99)) ...[
                    const SizedBox(height: 12),
                    TorreLivrosMotion(
                      livros: [
                        for (final e in itens
                            .where((e) => _progressoDe(e.$2) >= .99)
                            .take(8))
                          LivroTorreEstudos(
                              e.$2.titulo, principalAudiobooksInicio),
                      ],
                      altura: 240,
                      rotuloSemantico: 'Audiobooks terminados',
                    ),
                  ],
                ]),
              ),
            ),
          if (capitulosBusca.isNotEmpty)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(margem, 0, margem, 18),
                  sliver: SliverList.separated(
                    itemCount: capitulosBusca.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, pos) {
                      if (pos == 0) {
                        return TituloSecaoAudioEstudos(
                          titulo: 'Capítulos, toque para ouvir',
                          subtitulo:
                              '${capitulosBusca.length} capítulos encontrados',
                          icone: Icons.play_circle_outline,
                          cor: principalAudiobooksInicio,
                        );
                      }
                      final item = capitulosBusca[pos - 1];
                      final progresso = _progressoDe(item.obra);
                      return ItemListaAudioEstudos(
                        titulo: item.titulo,
                        subtitulo:
                            '${item.obra.titulo}${item.duracao.isEmpty ? '' : ' · ${item.duracao}'}',
                        cor: principalAudiobooksInicio,
                        concluido: progresso >= .99,
                        progresso: progresso > 0 ? progresso : null,
                        favorito: _favoritos.contains(item.obra.slug),
                        onFavorito: () => _alternarFavorito(item.obra.slug),
                        chaveItem: Key(
                          'audiobooks-busca-capitulo-${item.obra.slug}-${item.indice}',
                        ),
                        chaveFavorito: Key(
                          'audiobooks-busca-capitulo-favorito-${item.obra.slug}-${item.indice}',
                        ),
                        onTap: () => _tocarCapituloBusca(item),
                      );
                    },
                  ),
                ),
              if (itens.isEmpty && capitulosBusca.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                child: Text(
                  'Nenhum audiobook ou capítulo com esse nome.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFA1A1AA)),
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margem, 0, margem, 24),
              sliver: SliverList.separated(
                key: const Key('audiobooks-todos-lista'),
                itemCount: itens.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, pos) {
                  final (indice, a) = itens[pos];
                  final livro = _livroDe(a);
                  final favorito = _favoritos.contains(a.slug);
                  // Regra 704: fronteira de pintura por card,
                  // igual ao carrossel da regra 689. Gradiente,
                  // sombra da capa e recortes do card nao
                  // repintam a cada quadro da rolagem, so
                  // compoem. Chave pelo slug reaproveita o
                  // elemento certo ao rolar de volta.
                  return RepaintBoundary(
                    key: ValueKey('audiobooks-todos-card-${a.slug}'),
                    child: SizedBox(
                    height: alturaCard,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: cartaoAudiobookInicio(
                            chave: Key('audiobooks-todos-item-$indice'),
                            indice: indice,
                            altura: alturaCard,
                            largura: MediaQuery.sizeOf(context).width - margem * 2,
                            titulo: a.titulo,
                            meta: '${a.capitulos} capítulos · ${a.duracao}',
                            livro: livro,
                            capaUrl: a.capaUrl,
                            capaMiniAsset:
                                capaMiniAssetAudiobook(a.slug),
                            progressoEscutado: _progressoDe(a),
                            onTap: () async {
                              await _registrarRecente(a.slug);
                              if (!context.mounted) return;
                              await abrirAudiobookImersivoInicio(
                                context,
                                audiobook: a,
                                livro: livro,
                                player: widget.player,
                                abrirLivro: widget.abrirLivro,
                              );
                              await _carregarEstado();
                            },
                            onVerLivro: livro == null || widget.abrirLivro == null
                                ? null
                                : () => widget.abrirLivro!(livro),
                          ),
                        ),
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: IconButton(
                            key: Key('audiobooks-favorito-$indice'),
                            tooltip: favorito
                                ? 'Remover dos favoritos'
                                : 'Favoritar audiobook',
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            onPressed: () => _alternarFavorito(a.slug),
                            icon: Icon(
                              favorito
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: favorito
                                  ? Colors.white
                                  : Colors.white70,
                            ),
                          ),
                        ),
                      ],
                    ),
                    ),
                  );
                },
              ),
            ),
        ],
        ),
        AcoesFlutuantesVoltarPesquisarEstudos(
          rolagem: _rolagem,
          cor: principalAudiobooksInicio,
          placeholder: 'Buscar obra, autor ou capítulo',
          chavePrefixo: 'audiobooks',
          onPesquisar: () => subirEFocarBuscaEstudos(_rolagem, _buscaFoco),
        ),
        BotaoVoltarTopoEstudos(
          rolagem: _rolagem,
          cor: const Color(0xFF0D9488),
          chaveBotao: const Key('voltar-topo-audiobooks'),
        ),
      ]),
    );
  }
}

/// Tela propria de imersao do audiobook aberto pelo Inicio.
/// Ordem de Mason em 2026-12-20: clicar no audiobook nao toca
/// solto no carrossel nem sobe folha, abre a tela toda dele,
/// igual ao Caso dos Exploradores de Cavernas, com a capa de
/// fundo, menu flutuante no topo, opcao Ver capitulos, duracao
/// e controles, e o audio segue no player global ao sair.
/// Item da tela dedicada de atalho dos Audiobooks.
class _ItemAtalhoAudiobooks {
  const _ItemAtalhoAudiobooks({
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    this.onTap,
    this.progresso,
    this.favorito,
    this.onFavorito,
  });
  final String titulo;
  final String subtitulo;
  final IconData icone;
  final Future<void> Function()? onTap;
  final double? progresso;
  final bool? favorito;
  final Future<void> Function()? onFavorito;
}

/// Tela dedicada de cada atalho abaixo da busca dos Audiobooks,
/// ordem das Pilulas desde 2026-12-24: Em Alta, Favoritos,
/// Recentes e Desempenho abrem tela nova com titulo proprio e
/// voltar padrao, nunca folha. Conteudo so da funcao, busca
/// propria filtrando a lista e vazio honesto. Os dados carregam
/// ja dentro da tela, sem segurar o toque na tela anterior.
class _TelaAtalhoAudiobooks extends StatefulWidget {
  const _TelaAtalhoAudiobooks({
    required this.atalho,
    required this.titulo,
    required this.icone,
    required this.carregar,
  });
  final String atalho;
  final String titulo;
  final IconData icone;
  final Future<(String, List<_ItemAtalhoAudiobooks>, String)> Function()
      carregar;
  @override
  State<_TelaAtalhoAudiobooks> createState() => _TelaAtalhoAudiobooksState();
}

class _TelaAtalhoAudiobooksState extends State<_TelaAtalhoAudiobooks> {
  late Future<(String, List<_ItemAtalhoAudiobooks>, String)> _futuro;
  final _buscaCtrl = TextEditingController();
  String _busca = '';
  final _favoritosLocais = <String, bool>{};

  @override
  void initState() {
    super.initState();
    _futuro = widget.carregar();
  }

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  String _normalizar(String texto) {
    var saida = texto.toLowerCase();
    const trocas = {
      'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e',
      'í': 'i', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ç': 'c',
    };
    trocas.forEach((de, para) => saida = saida.replaceAll(de, para));
    return saida.trim();
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 32.0 : 16.0;
    return Scaffold(
      key: Key('tela-atalho-audiobooks-${widget.atalho}'),
      backgroundColor: const Color(0xFF181819),
      appBar: AppBar(
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(
            key: Key('audiobooks-atalho-voltar-${widget.atalho}'),
            onPressed: () => Navigator.maybePop(context)),
        backgroundColor: const Color(0xFF181819),
        title: Row(children: [
          Icon(widget.icone, color: principalAudiobooksInicio, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(widget.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 18)),
          ),
        ]),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder<(String, List<_ItemAtalhoAudiobooks>, String)>(
        future: _futuro,
        builder: (context, snap) {
          final dados = snap.data;
          if (dados == null) {
            return ListView(
              padding: EdgeInsets.fromLTRB(margem, 16, margem, 110),
              children: const [EsqueletoListaAudioEstudos()],
            );
          }
          final (descricao, itens, vazio) = dados;
          final termo = _normalizar(_busca);
          final visiveis = termo.isEmpty
              ? itens
              : itens
                  .where((item) =>
                      _normalizar('${item.titulo} ${item.subtitulo}')
                          .contains(termo))
                  .toList();
          return ListView(
            padding: EdgeInsets.fromLTRB(margem, 12, margem, 110),
            children: [
              Text(descricao,
                  style: const TextStyle(
                      color: Color(0xFFB8BCC6), fontSize: 13.5, height: 1.45)),
              const SizedBox(height: 16),
              BuscaListaAudioEstudos(
                controller: _buscaCtrl,
                dica: 'Buscar em ${widget.titulo}',
                cor: principalAudiobooksInicio,
                chaveCampo: Key('audiobooks-atalho-busca-${widget.atalho}'),
                onChanged: (v) => setState(() => _busca = v),
              ),
              const SizedBox(height: 16),
              if (itens.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Text(vazio,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Color(0xFFB8BCC6), height: 1.45)),
                )
              else if (visiveis.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Text('Nenhum audiobook de ${widget.titulo} com esse nome.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Color(0xFFB8BCC6), height: 1.45)),
                )
              else
                for (var i = 0; i < visiveis.length; i++) ...[
                  ItemListaAudioEstudos(
                    titulo: visiveis[i].titulo,
                    subtitulo: visiveis[i].subtitulo,
                    cor: principalAudiobooksInicio,
                    disponivel: visiveis[i].onTap != null,
                    concluido: (visiveis[i].progresso ?? 0) >= .99,
                    progresso: (visiveis[i].progresso ?? 0) > 0
                        ? visiveis[i].progresso
                        : null,
                    favorito: visiveis[i].favorito == null
                        ? null
                        : _favoritosLocais[visiveis[i].titulo] ??
                            visiveis[i].favorito,
                    onFavorito: visiveis[i].onFavorito == null
                        ? null
                        : () async {
                            final atual =
                                _favoritosLocais[visiveis[i].titulo] ??
                                    visiveis[i].favorito ??
                                    false;
                            setState(() => _favoritosLocais[
                                visiveis[i].titulo] = !atual);
                            await visiveis[i].onFavorito!();
                          },
                    chaveItem: Key(
                        'audiobooks-atalho-item-${widget.atalho}-$i'),
                    chaveFavorito: Key(
                        'audiobooks-atalho-favorito-${widget.atalho}-$i'),
                    onTap: visiveis[i].onTap == null
                        ? null
                        : () async {
                            await visiveis[i].onTap!();
                            if (mounted) {
                              _favoritosLocais.clear();
                              setState(() => _futuro = widget.carregar());
                            }
                          },
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          );
        },
      ),
    );
  }
}

class TelaAudiobookImersivoInicio extends StatelessWidget {
  const TelaAudiobookImersivoInicio({
    super.key,
    required this.audiobook,
    required this.player,
    this.livro,
    this.abrirLivro,
    this.buscadorSrt,
  });

  final AudiobookLivroClassico audiobook;
  final PlayerGlobalVacatio player;
  final LivroBiblioteca? livro;
  final void Function(LivroBiblioteca livro)? abrirLivro;

  /// Busca do SRT da legenda. Teste injeta uma falsa; no
  /// aplicativo vale a busca real no R2 com cache.
  final BuscadorSrtAudiobook? buscadorSrt;

  @override
  Widget build(BuildContext context) {
    final a = audiobook;
    // Player unico, ordem de Wesley em 2026-12-23: as 23 obras
    // do catalogo tocam igual aos Exploradores e a Dos Delitos,
    // trechos em alternancia no topo, legenda SRT do trecho,
    // imagem de 3 momentos e chavinha olho. Dos Delitos mantem
    // catalogo, fundos e legenda proprios ja conferidos.
    final itensCatalogo = itensAudiobookCatalogo(a.slug);
    return _TelaAudioImersivaInicio(
      chave: const Key('tela-audiobook-imersivo-inicio'),
      selo: 'AUDIOBOOK',
      titulo: a.titulo,
      autor: (livro?.autor.isNotEmpty ?? false) ? livro!.autor : a.autor,
      descricao: (livro?.sobre.trim().isNotEmpty ?? false)
          ? livro!.sobre.trim()
          : a.descricao.isNotEmpty
          ? a.descricao
          : 'Audiobook completo para ouvir com calma, '
                'capítulo por capítulo, sem sair da obra.',
      destaqueTitulo: 'Começa em',
      destaque: a.capituloInicial,
      chips: [
        itensCatalogo.isNotEmpty
            ? '${itensCatalogo.length} trechos'
            : '${a.capitulos} capítulos',
        a.duracao,
      ],
      cor: principalAudiobooksInicio,
      icone: Icons.headphones_rounded,
      livro: livro,
      capaUrl: a.capaUrl,
      player: player,
      abrirLivro: abrirLivro,
      capitulosTotal: itensCatalogo.isNotEmpty
          ? itensCatalogo.length
          : a.capitulos,
      capituloInicial: a.capituloInicial,
      fundosDelitosPenas: a.slug == 'dos-delitos-e-das-penas',
      catalogoDelitosPenas: a.slug == 'dos-delitos-e-das-penas',
      slugObra: a.slug,
      itensCatalogo: itensCatalogo,
      buscadorSrt: buscadorSrt,
      legendaTrechos: legendasAudiobookInicio[a.slug] ?? const [],
      legendaPorItem: a.slug == 'dos-delitos-e-das-penas'
          ? legendasDosDelitosPorItem
          : const {},
      faixa: FaixaPlayerGlobal(
        id: 'audiobook:${a.slug}',
        titulo: a.titulo,
        subtitulo: 'Audiobook · ${a.capituloInicial} · ${a.duracao}',
        url: a.audioUrl,
        cor: principalAudiobooksInicio,
        icone: Icons.headphones_outlined,
        capaUrl: a.capaUrl.isNotEmpty
            ? a.capaUrl
            : (livro?.capa.isNotEmpty ?? false)
            ? livro!.capa
            : null,
        aoAbrir: (ctx) => abrirAudiobookImersivoInicio(
          ctx,
          audiobook: a,
          livro: livro,
          player: player,
          abrirLivro: abrirLivro,
        ),
      ),
    );
  }
}

/// Tela propria de imersao do resumo em audio aberto pelo
/// Inicio, no tipo dela: descricao da obra em destaque,
/// duracao e controles, sem fingir capitulos de audiobook.
class TelaResumoImersivoInicio extends StatelessWidget {
  const TelaResumoImersivoInicio({
    super.key,
    required this.resumo,
    required this.player,
    this.livro,
    this.abrirLivro,
  });

  final ResumoLivroClassico resumo;
  final PlayerGlobalVacatio player;
  final LivroBiblioteca? livro;
  final void Function(LivroBiblioteca livro)? abrirLivro;

  @override
  Widget build(BuildContext context) {
    final r = resumo;
    return _TelaAudioImersivaInicio(
      chave: const Key('tela-resumo-imersivo-inicio'),
      selo: 'RESUMO EM ÁUDIO',
      titulo: r.titulo,
      autor: livro?.autor ?? '',
      descricao: r.descricao,
      destaqueTitulo: 'Neste resumo',
      destaque: r.descricao,
      chips: ['Resumo em áudio', r.duracao],
      cor: corResumosAudiobooksInicio,
      icone: Icons.graphic_eq_rounded,
      livro: livro,
      player: player,
      abrirLivro: abrirLivro,
      resumo: true,
      faixa: FaixaPlayerGlobal(
        id: 'resumo-livro:${r.slug}',
        titulo: r.titulo,
        subtitulo: 'Resumo em áudio · ${r.duracao}',
        url: r.audioUrl,
        cor: corResumosAudiobooksInicio,
        icone: Icons.graphic_eq_rounded,
        resumo: r.descricao,
        aoAbrir: (ctx) => abrirUmaVezAudioEstudos(
          'resumo-imersivo:${r.slug}',
          () => Navigator.of(ctx).push<void>(
            RotaPaginaEstudos<void>(
              builder: (_) => TelaResumoImersivoInicio(
                resumo: r,
                livro: livro,
                player: player,
                abrirLivro: abrirLivro,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TelaAudioImersivaInicio extends StatefulWidget {
  const _TelaAudioImersivaInicio({
    required this.chave,
    required this.selo,
    required this.titulo,
    required this.autor,
    required this.descricao,
    required this.destaqueTitulo,
    required this.destaque,
    required this.chips,
    required this.cor,
    required this.icone,
    required this.faixa,
    required this.player,
    this.livro,
    this.capaUrl = '',
    this.abrirLivro,
    this.resumo = false,
    this.capitulosTotal = 0,
    this.capituloInicial = '',
    this.fundosDelitosPenas = false,
    this.catalogoDelitosPenas = false,
    this.legendaTrechos = const [],
    this.legendaPorItem = const {},
    this.slugObra = '',
    this.itensCatalogo = const [],
    this.buscadorSrt,
  });

  final Key chave;
  final String selo;
  final String titulo;
  final String autor;
  final String descricao;
  final String destaqueTitulo;
  final String destaque;
  final List<String> chips;
  final Color cor;
  final IconData icone;
  final FaixaPlayerGlobal faixa;
  final PlayerGlobalVacatio player;
  final LivroBiblioteca? livro;

  /// Capa real de reserva para obra sem livro na Biblioteca.
  final String capaUrl;
  final void Function(LivroBiblioteca livro)? abrirLivro;
  final bool resumo;

  /// Total de capitulos da obra e titulo do audio inicial ja
  /// catalogado. So o audiobook preenche, o resumo fica zerado
  /// e nao mostra a opcao de capitulos.
  final int capitulosTotal;
  final String capituloInicial;

  /// Dos Delitos e das Penas tem fundo proprio por capitulo e
  /// momento, 42 capitulos e 3 momentos, com a capa real da
  /// obra como reserva honesta enquanto uma imagem nao
  /// responder. Nas outras obras o fundo continua a capa real.
  final bool fundosDelitosPenas;

  /// Dos Delitos e das Penas tem os audios catalogados item a
  /// item, 47 no total com os 42 capitulos tocaveis na lista e
  /// na fila do player. Nas outras obras a lista continua
  /// honesta, com o audio inicial tocavel e os demais
  /// capitulos marcados como audio ainda nao catalogado.
  final bool catalogoDelitosPenas;

  /// Legenda real da obra, trecho a trecho, padrao unico dos
  /// Exploradores de Cavernas, ordem de Wesley em 2026-12-23.
  /// Vazia quando a obra ainda nao tem transcricao conferida:
  /// sem legenda inventada, a caixa simplesmente nao aparece.
  final List<String> legendaTrechos;

  /// Legenda por id do item do catalogo, com tempo real de
  /// cada trecho. Dos Delitos e das Penas usa esta: o player
  /// mostra a legenda do item que esta tocando, nao uma
  /// legenda unica pelo slug da obra, correcao de Wesley em
  /// 2026-12-23 pelo print sem legenda. Item sem entrada nao
  /// mostra caixa, nunca legenda inventada.
  final Map<String, List<TrechoLegendaAudiobook>> legendaPorItem;

  /// Slug e trechos catalogados da obra, player unico das 23
  /// obras: fila completa na ordem, legenda SRT remota por
  /// trecho e imagem de momento no padrao fundos do R2 com a
  /// capa real de reserva. Vazio no resumo e em Dos Delitos,
  /// que tem catalogo proprio.
  final String slugObra;
  final List<ItemAudiobookCatalogo> itensCatalogo;
  final BuscadorSrtAudiobook? buscadorSrt;

  @override
  State<_TelaAudioImersivaInicio> createState() =>
      _TelaAudioImersivaInicioState();
}

class _TelaAudioImersivaInicioState extends State<_TelaAudioImersivaInicio> {
  /// Fracao enquanto a pessoa arrasta a barra de progresso: a
  /// barra e os tempos seguem o dedo e a busca no audio so
  /// acontece ao soltar, sem engasgar o player a cada pixel.
  double? _arrastando;

  /// Capitulo cujo fundo esta na tela. Comeca na Introducao,
  /// muda ao tocar num item da lista e acompanha a fila quando
  /// ela avanca sozinha para o proximo capitulo.
  int _capituloFundo = 1;

  /// Progresso guardado desta faixa, lido antes de tocar para a
  /// barra ja nascer onde a pessoa parou e o audio continuar
  /// dali. Sem registro, comeca do zero sem inventar percentual.
  Duration _posicaoSalva = Duration.zero;
  Duration? _duracaoSalva;
  bool _progressoCarregado = false;
  int _ultimaPosicaoSalvaMs = -1;

  // Campos novos preguiçosos, regra 432: tela ja aberta no
  // preview nao pode nascer com campo nulo no hot reload.
  ScrollController? _rolagemCapitulosTopoCache;
  ScrollController get _rolagemCapitulosTopo =>
      _rolagemCapitulosTopoCache ??= ScrollController();
  Map<int, GlobalKey>? _chavesChipsCache;
  Map<int, GlobalKey> get _chavesChips =>
      _chavesChipsCache ??= <int, GlobalKey>{};
  int? _ultimoIndiceChip;
  bool? _soImagemFundoCache;
  bool get _soImagemFundo => _soImagemFundoCache ?? false;
  set _soImagemFundo(bool v) => _soImagemFundoCache = v;
  // Legenda SRT do trecho que toca, campos preguicosos regra
  // 432: carregando, pronta ou indisponivel honesto, nunca
  // legenda inventada enquanto o SRT nao responde.
  List<TrechoLegendaAudiobook>? _legendaSrtCache;
  List<TrechoLegendaAudiobook> get _legendaSrt =>
      _legendaSrtCache ?? const [];
  set _legendaSrt(List<TrechoLegendaAudiobook> v) => _legendaSrtCache = v;
  String? _legendaSrtUrlCache;
  String get _legendaSrtUrl => _legendaSrtUrlCache ?? '';
  set _legendaSrtUrl(String v) => _legendaSrtUrlCache = v;
  bool? _legendaSrtCarregandoCache;
  bool get _legendaSrtCarregando => _legendaSrtCarregandoCache ?? false;
  set _legendaSrtCarregando(bool v) => _legendaSrtCarregandoCache = v;

  PlayerGlobalVacatio get _player => widget.player;
  bool get _estaFaixa => _player.faixaAtual?.id == widget.faixa.id;

  /// Item catalogado de Dos Delitos e das Penas que esta na
  /// faixa atual do player, quando e esta obra que toca. A
  /// apresentacao usa o id antigo da obra e os demais itens o
  /// id proprio do catalogo.
  ItemAudiobookDelitosPenas? get _itemDelitosAtual {
    if (!widget.catalogoDelitosPenas) return null;
    final id = _player.faixaAtual?.id;
    if (id == null) return null;
    if (id == widget.faixa.id) {
      return itemAudiobookDelitosPenasPorId('apresentacao-do-livro');
    }
    if (id.startsWith(prefixoFaixaDelitosPenas)) {
      return itemAudiobookDelitosPenasPorId(
        id.substring(prefixoFaixaDelitosPenas.length),
      );
    }
    return null;
  }

  /// A faixa atual e desta obra, seja o audio inicial, seja um
  /// capitulo catalogado. E isto que manda em progresso, play
  /// e momento do fundo, para tocar um capitulo nao cair no
  /// estado do audio inicial.
  /// Trecho catalogado que esta na faixa atual, nas 23 obras
  /// do player unico. O primeiro trecho usa o id antigo da
  /// obra e os demais o id proprio do catalogo.
  Map<String, ItemAudiobookCatalogo>? _indiceCatalogoCache;
  List<ItemAudiobookCatalogo>? _indiceCatalogoFonteCache;

  ItemAudiobookCatalogo? get _itemCatalogoAtual {
    if (widget.itensCatalogo.isEmpty) return null;
    final id = _player.faixaAtual?.id;
    if (id == null) return null;
    // Indice direto: varrer o catalogo a cada aviso do player
    // e a cada getter do build pesava a tela imersiva.
    if (!identical(_indiceCatalogoFonteCache, widget.itensCatalogo)) {
      _indiceCatalogoFonteCache = widget.itensCatalogo;
      _indiceCatalogoCache = {
        for (final item in widget.itensCatalogo)
          idFaixaItemAudiobookCatalogo(item): item,
      };
    }
    return _indiceCatalogoCache![id];
  }

  bool get _obraAtual =>
      _estaFaixa || _itemDelitosAtual != null || _itemCatalogoAtual != null;

  /// Trecho que a tela mostra agora: o que toca, ou o primeiro
  /// da obra antes de tocar, igual Dos Delitos nasce na
  /// apresentacao.
  ItemAudiobookCatalogo? get _itemCatalogoMostrado =>
      _itemCatalogoAtual ??
      (widget.itensCatalogo.isEmpty ? null : widget.itensCatalogo.first);

  /// Trechos de legenda do item que esta tocando agora. Sem
  /// faixa desta obra ainda, a tela nasce na apresentacao,
  /// primeiro item da fila, e a legenda dela ja aparece.
  List<TrechoLegendaAudiobook> get _legendaItemAtual {
    if (widget.itensCatalogo.isNotEmpty) return _legendaSrt;
    if (widget.legendaPorItem.isEmpty) return const [];
    final id = _itemDelitosAtual?.id ?? 'apresentacao-do-livro';
    return widget.legendaPorItem[id] ?? const [];
  }

  /// Baixa a legenda SRT do trecho mostrado, com cache, e
  /// troca junto quando a fila avanca. Resposta atrasada de
  /// trecho antigo nao pinta legenda errada no trecho novo.
  Future<void> _carregarLegendaSrt() async {
    final item = _itemCatalogoMostrado;
    if (item == null) return;
    final url = item.srtUrl;
    if (url == _legendaSrtUrl &&
        (_legendaSrt.isNotEmpty || _legendaSrtCarregando)) {
      return;
    }
    _legendaSrtUrl = url;
    _legendaSrt = const [];
    _legendaSrtCarregando = true;
    if (mounted) setState(() {});
    final trechos = await CacheLegendaSrtAudiobook.carregar(
      url,
      buscador: widget.buscadorSrt,
    );
    if (!mounted || url != _legendaSrtUrl) return;
    setState(() {
      _legendaSrt = trechos;
      _legendaSrtCarregando = false;
    });
  }

  @override
  void initState() {
    super.initState();
    // Reabrir pelo miniplayer com um capitulo tocando ja nasce
    // com o fundo daquele capitulo, nao com o da Introducao.
    _capituloFundo = _itemDelitosAtual?.capituloFundo ?? 1;
    _player.addListener(_aoMudar);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _precarregarFundos();
      _centralizarChipAtual(animado: false);
      unawaited(_carregarLegendaSrt());
      unawaited(_iniciarComProgresso());
    });
  }

  Future<void> _iniciarComProgresso() async {
    var inicio = Duration.zero;
    try {
      final prefs = await SharedPreferences.getInstance();
      final posicaoMs =
          prefs.getInt(chavePosicaoProgressoAudioInicio(widget.faixa.id)) ?? 0;
      final duracaoMs =
          prefs.getInt(chaveDuracaoProgressoAudioInicio(widget.faixa.id)) ?? 0;
      if (posicaoMs > 0 && duracaoMs > 0) {
        _posicaoSalva = Duration(milliseconds: posicaoMs);
        _duracaoSalva = Duration(milliseconds: duracaoMs);
        // Quase no fim, ouvir de novo comeca do inicio em vez de
        // cair nos ultimos segundos e terminar na cara da pessoa.
        inicio = posicaoMs >= duracaoMs - 5000 ? Duration.zero : _posicaoSalva;
      }
    } catch (_) {
      // Sem acesso ao registro local, toca do inicio e a barra
      // segue o player, sem travar a tela por causa do progresso.
    }
    _progressoCarregado = true;
    if (!mounted) return;
    setState(() {});
    if (!_obraAtual) {
      // Com catalogo, a fila ja nasce com os 47 itens na ordem
      // da obra: terminar um capitulo entra no proximo e a
      // notificacao ganha anterior e proxima de verdade. Sem
      // catalogo, segue a faixa unica de hoje.
      await _player.tocarFila(
        widget.catalogoDelitosPenas
            ? _filaDelitosPenas()
            : widget.itensCatalogo.isNotEmpty
            ? _filaCatalogo()
            : [widget.faixa],
        posicaoInicial: inicio,
      );
    }
  }

  Future<void> _salvarProgresso({bool forcado = false}) async {
    final faixaAtual = _player.faixaAtual;
    if (!_progressoCarregado || faixaAtual == null || !_obraAtual) return;
    final posicaoMs = _player.posicao.inMilliseconds;
    final duracaoMs = _player.duracao?.inMilliseconds ?? 0;
    if (posicaoMs < 0 || duracaoMs <= 0) return;
    if (!forcado && (posicaoMs - _ultimaPosicaoSalvaMs).abs() < 5000) {
      return;
    }
    final deltaContaMs = _ultimaPosicaoSalvaMs < 0
        ? 0
        : (posicaoMs - _ultimaPosicaoSalvaMs).clamp(0, 30000);
    _ultimaPosicaoSalvaMs = posicaoMs;
    final slugConta = slugAudiobookDaFaixa(faixaAtual.id);
    if (slugConta != null) {
      unawaited(
        registrarProgressoAudiobookConta(
          slug: slugConta,
          posicao: _player.posicao,
          duracao: _player.duracao ?? Duration.zero,
          ouvidosDesdeUltimo: Duration(milliseconds: deltaContaMs),
        ),
      );
    }
    // A posicao salva da tela e a do audio inicial. Capitulo
    // catalogado guarda a dele na chave da propria faixa, sem
    // sobrescrever o progresso da apresentacao que o card le.
    if (_estaFaixa) {
      _posicaoSalva = _player.posicao;
      _duracaoSalva = _player.duracao;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        chavePosicaoProgressoAudioInicio(faixaAtual.id),
        posicaoMs,
      );
      await prefs.setInt(
        chaveDuracaoProgressoAudioInicio(faixaAtual.id),
        duracaoMs,
      );
    } catch (_) {
      // Falha ao guardar nao pode parar o audio nem a tela.
    }
  }

  String? _assinaturaTelaCache;

  void _aoMudar() {
    if (!mounted) return;
    // A fila avancando sozinha para o proximo capitulo troca o
    // fundo junto, igual ao toque na lista.
    final item = _itemDelitosAtual;
    if (item != null && item.capituloFundo != _capituloFundo) {
      _capituloFundo = item.capituloFundo;
      _precarregarFundos();
    }
    if (widget.itensCatalogo.isNotEmpty &&
        _itemCatalogoMostrado?.srtUrl != _legendaSrtUrl) {
      _precarregarFundos();
      unawaited(_carregarLegendaSrt());
    }
    // Freio de redesenho: a tela so redesenha quando o segundo,
    // o momento do fundo, a faixa ou o estado mudam, nao a
    // cada aviso de posicao do player.
    final assinatura =
        '${_player.faixaAtual?.id}|${_player.posicao.inSeconds}|'
        '$_momentoFundo|${_player.tocando}|${_player.carregando}|'
        '${_player.duracao?.inSeconds}';
    if (assinatura != _assinaturaTelaCache) {
      _assinaturaTelaCache = assinatura;
      setState(() {});
    }
    if (_indiceItemAtual != _ultimoIndiceChip) {
      _centralizarChipAtual();
    }
    unawaited(_salvarProgresso());
  }

  /// Indice do item que toca na lista de capitulos do topo.
  int get _indiceItemAtual {
    final catalogo = _itemCatalogoAtual;
    if (catalogo != null) return catalogo.indice;
    final item = _itemDelitosAtual;
    if (item == null) return 0;
    final indice = itensAudiobookDelitosPenas.indexWhere(
      (i) => i.id == item.id,
    );
    return indice < 0 ? 0 : indice;
  }

  /// Capitulo atual sempre visivel e centralizado na fileira
  /// do topo, igual aos Exploradores, inclusive quando a fila
  /// avanca sozinha para o proximo capitulo.
  void _centralizarChipAtual({bool animado = true, bool segundaVez = false}) {
    _ultimoIndiceChip = _indiceItemAtual;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final contexto = _chavesChips[_indiceItemAtual]?.currentContext;
      if (contexto == null) {
        // Chip longe ainda nao foi desenhado na fileira: rola
        // para perto dele, igual aos Exploradores, e centraliza
        // de verdade no quadro seguinte.
        if (!segundaVez && _rolagemCapitulosTopo.hasClients) {
          final destino = (_indiceItemAtual * 170.0).clamp(
            0.0,
            _rolagemCapitulosTopo.position.maxScrollExtent,
          );
          if (animado) {
            unawaited(
              _rolagemCapitulosTopo
                  .animateTo(
                    destino,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                  )
                  .then((_) {
                    if (mounted) {
                      _centralizarChipAtual(animado: animado, segundaVez: true);
                    }
                  }),
            );
          } else {
            _rolagemCapitulosTopo.jumpTo(destino);
            _centralizarChipAtual(animado: animado, segundaVez: true);
          }
        }
        return;
      }
      unawaited(
        Scrollable.ensureVisible(
          contexto,
          alignment: .5,
          duration: animado
              ? const Duration(milliseconds: 350)
              : Duration.zero,
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  /// Fila tocavel da obra inteira, na ordem do catalogo. A
  /// apresentacao entra com a faixa inicial de sempre, id e
  /// progresso antigos preservados, e os outros 46 itens com
  /// faixa propria, capa da obra e reabertura desta tela.
  List<FaixaPlayerGlobal> _filaDelitosPenas() => [
    for (final item in itensAudiobookDelitosPenas)
      if (item.id == 'apresentacao-do-livro')
        widget.faixa
      else
        faixaItemDelitosPenas(
          item,
          capaUrl: widget.faixa.capaUrl,
          capaAsset: widget.faixa.capaAsset,
          aoAbrir: widget.faixa.aoAbrir,
        ),
  ];

  /// Toque num item catalogado: fundo do capitulo troca na
  /// hora, o player global toca a faixa daquele item dentro da
  /// fila da obra e, se ja havia progresso guardado dele,
  /// retoma de onde a pessoa parou. Tocar no item que ja esta
  /// na faixa alterna play e pause, sem recomecar.
  Future<void> _tocarItemDelitosPenas(
    ItemAudiobookDelitosPenas item,
    int indice,
  ) async {
    setState(() => _capituloFundo = item.capituloFundo);
    _precarregarFundos();
    if (_player.faixaAtual?.id == idFaixaItemDelitosPenas(item)) {
      await _player.alternarPlayPause();
      await _salvarProgresso(forcado: true);
      return;
    }
    var inicio = Duration.zero;
    try {
      final prefs = await SharedPreferences.getInstance();
      final faixaId = idFaixaItemDelitosPenas(item);
      final posicaoMs =
          prefs.getInt(chavePosicaoProgressoAudioInicio(faixaId)) ?? 0;
      final duracaoMs =
          prefs.getInt(chaveDuracaoProgressoAudioInicio(faixaId)) ?? 0;
      if (posicaoMs > 0 && duracaoMs > 0 && posicaoMs < duracaoMs - 5000) {
        inicio = Duration(milliseconds: posicaoMs);
      }
    } catch (erro, pilha) {
      registrarErroEstudos(erro, pilha, 'audiobook-delitos-progresso-capitulo');
    }
    await _player.tocarFila(
      _filaDelitosPenas(),
      indice: indice,
      posicaoInicial: inicio,
    );
  }

  /// Fila tocavel da obra inteira do catalogo, na ordem dos
  /// trechos: terminar um entra no proximo e a notificacao
  /// ganha anterior e proxima de verdade, igual Dos Delitos.
  /// O primeiro trecho entra com a faixa inicial de sempre, id
  /// e progresso antigos preservados.
  List<FaixaPlayerGlobal> _filaCatalogo() => [
    for (final item in widget.itensCatalogo)
      if (item.indice == 0)
        widget.faixa
      else
        FaixaPlayerGlobal(
          id: idFaixaItemAudiobookCatalogo(item),
          titulo: item.titulo,
          subtitulo: widget.titulo,
          url: item.audioUrl,
          cor: principalAudiobooksInicio,
          icone: Icons.headphones_outlined,
          capaUrl: widget.faixa.capaUrl,
          capaAsset: widget.faixa.capaAsset,
          aoAbrir: widget.faixa.aoAbrir,
        ),
  ];

  /// Toque num trecho catalogado: fundo e legenda trocam na
  /// hora, o player toca a faixa daquele trecho dentro da fila
  /// da obra e retoma o progresso guardado dele. Tocar no
  /// trecho que ja esta na faixa alterna play e pause.
  Future<void> _tocarItemCatalogo(ItemAudiobookCatalogo item) async {
    if (_player.faixaAtual?.id == idFaixaItemAudiobookCatalogo(item)) {
      await _player.alternarPlayPause();
      await _salvarProgresso(forcado: true);
      return;
    }
    var inicio = Duration.zero;
    try {
      final prefs = await SharedPreferences.getInstance();
      final faixaId = idFaixaItemAudiobookCatalogo(item);
      final posicaoMs =
          prefs.getInt(chavePosicaoProgressoAudioInicio(faixaId)) ?? 0;
      final duracaoMs =
          prefs.getInt(chaveDuracaoProgressoAudioInicio(faixaId)) ?? 0;
      if (posicaoMs > 0 && duracaoMs > 0 && posicaoMs < duracaoMs - 5000) {
        inicio = Duration(milliseconds: posicaoMs);
      }
    } catch (erro, pilha) {
      registrarErroEstudos(erro, pilha, 'audiobook-catalogo-progresso');
    }
    await _player.tocarFila(
      _filaCatalogo(),
      indice: item.indice,
      posicaoInicial: inicio,
    );
    _precarregarFundos();
    unawaited(_carregarLegendaSrt());
  }

  @override
  void dispose() {
    unawaited(_salvarProgresso(forcado: true));
    _rolagemCapitulosTopoCache?.dispose();
    _player.removeListener(_aoMudar);
    super.dispose();
  }

  /// Imagem de fundo ocupando a tela toda, igual ao piloto dos
  /// Exploradores: a capa real da obra atras de tudo, com o
  /// degrade preto por cima para menu, texto e player nascerem
  /// legiveis. Sem livro no catalogo, um degrade da cor da obra
  /// assume, sem fingir capa que nao existe.
  int get _momentoFundo {
    final total = _player.duracao?.inMilliseconds ?? 0;
    if (!_obraAtual || total <= 0) return 1;
    final fracao = (_player.posicao.inMilliseconds / total).clamp(0.0, 1.0);
    return fracao < 1 / 3 ? 1 : (fracao < 2 / 3 ? 2 : 3);
  }

  /// URL da imagem do momento que esta tocando: capitulo usa o
  /// fundo dele e parte fora dos capitulos, apresentacao,
  /// sumario, frentes e apendice, usa a imagem propria dela,
  /// nunca o livro generico da Introducao, correcao de Mason
  /// em 2026-12-23 pelo print do Sumario Narrado.
  String get _urlFundoAtual {
    final item = _itemDelitosAtual;
    if (item != null && !item.ehCapitulo) {
      final url = urlFundoParteDelitosPenas(item.id, _momentoFundo);
      if (url.isNotEmpty) return url;
    }
    return urlFundoDelitosPenas(_capituloFundo, _momentoFundo);
  }

  void _precarregarFundos() {
    if (widget.itensCatalogo.isNotEmpty) {
      if (!mounted) return;
      // Os 3 momentos do trecho aberto e a abertura do
      // proximo: trocar de trecho ja encontra a imagem no
      // cache, sem esperar a rede. Imagem que ainda nao existe
      // no R2 cai na capa real de reserva, sem buraco.
      final item = _itemCatalogoMostrado;
      if (item == null) return;
      final urls = <String>[
        for (var m = 1; m <= 3; m++) item.urlFundoMomento(m),
        if (item.indice + 1 < widget.itensCatalogo.length)
          widget.itensCatalogo[item.indice + 1].urlFundoMomento(1),
      ];
      for (final url in urls) {
        unawaited(
          precacheImage(
            ResizeImage(NetworkImage(url), width: 900),
            context,
            onError: (_, _) {},
          ).catchError((_) {}),
        );
      }
      return;
    }
    if (!widget.fundosDelitosPenas || !mounted) return;
    // Os 3 momentos do item aberto e a abertura do proximo
    // capitulo: trocar de item ja encontra a imagem no cache,
    // sem fundo preto ou capa parada esperando a rede.
    final item = _itemDelitosAtual;
    final urls = <String>[
      if (item != null && !item.ehCapitulo)
        for (var m = 1; m <= momentosFundoDelitosPenas; m++)
          urlFundoParteDelitosPenas(item.id, m),
      for (var m = 1; m <= momentosFundoDelitosPenas; m++)
        urlFundoDelitosPenas(_capituloFundo, m),
      if (_capituloFundo < capitulosDelitosPenas.length)
        urlFundoDelitosPenas(_capituloFundo + 1, 1),
    ];
    for (final url in urls) {
      unawaited(
        precacheImage(
          ResizeImage(NetworkImage(url), width: 900),
          context,
          onError: (_, _) {},
        ).catchError((_) {}),
      );
    }
  }

  /// Capa real da obra como reserva honesta do fundo: livro da
  /// Biblioteca, capa catalogada ou degrade da cor da obra.
  Widget _fundoCapaReserva() {
    final livro = widget.livro;
    if (widget.capaUrl.isEmpty && livro != null) {
      return Opacity(
        opacity: .58,
        child: CapaLivroInternaBiblioteca(livro, raio: 0),
      );
    }
    if (widget.capaUrl.isNotEmpty) {
      return Image.network(
        widget.capaUrl,
        fit: BoxFit.cover,
        // Fundo de tela cheia decodifica na largura da tela,
        // nao no tamanho original da capa, regra 613.
        cacheWidth: (MediaQuery.sizeOf(context).width *
                MediaQuery.devicePixelRatioOf(context))
            .round()
            .clamp(720, 1600),
        opacity: const AlwaysStoppedAnimation(.58),
        errorBuilder: (_, _, _) =>
            const ColoredBox(color: Color(0xFF181819)),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.cor.withValues(alpha: .55),
            const Color(0xFF101014),
          ],
        ),
      ),
    );
  }

  Widget _fundo() {
    if (widget.itensCatalogo.isNotEmpty) {
      // Imagem do trecho em 3 momentos, troca pelo terco do
      // audio, cena 3 por 4 inteira no topo igual aos
      // Exploradores. Momento que ainda nao existe no R2 nao
      // vira buraco nem imagem de outro trecho: a capa real da
      // obra fica atras como reserva.
      final item = _itemCatalogoMostrado!;
      final url = item.urlFundoMomento(_momentoFundo);
      final reduzirMovimento =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      return Positioned.fill(
        key: const Key('audio-imersivo-fundo-trecho'),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _fundoCapaReserva(),
            Align(
              alignment: Alignment.topCenter,
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: AnimatedSwitcher(
                  duration: reduzirMovimento
                      ? Duration.zero
                      : const Duration(milliseconds: 900),
                  child: Image.network(
                    url,
                    key: ValueKey(url),
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    width: double.infinity,
                    height: double.infinity,
                    cacheWidth: 900,
                    gaplessPlayback: true,
                    semanticLabel:
                        'Imagem do momento $_momentoFundo de 3 '
                        'de ${item.titulo}',
                    loadingBuilder: (_, filho, progresso) =>
                        progresso == null
                        ? filho
                        : const SizedBox.shrink(),
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (widget.fundosDelitosPenas) {
      final url = _urlFundoAtual;
      final reduzirMovimento =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      return Positioned.fill(
        key: const Key('audio-imersivo-fundo-capitulo'),
        // A arte do capitulo e 900 por 1200, 3 por 4. Cover na
        // tela alta inteira ampliava e cortava as laterais, o
        // motivo do capitulo sumia e so um pedaco gigante
        // aparecia. Mesmo padrao dos Exploradores: cena 3 por 4
        // inteira no topo, degrade e player fecham o resto.
        child: Align(
          alignment: Alignment.topCenter,
          child: AspectRatio(
            aspectRatio: 3 / 4,
            child: AnimatedSwitcher(
              duration: reduzirMovimento
                  ? Duration.zero
                  : const Duration(milliseconds: 900),
              child: Image.network(
                url,
                key: ValueKey(url),
                fit: BoxFit.cover,
                alignment: Alignment.center,
                width: double.infinity,
                height: double.infinity,
                cacheWidth: 900,
                gaplessPlayback: true,
                semanticLabel:
                    'Imagem do momento $_momentoFundo de '
                    '$momentosFundoDelitosPenas de '
                    '${_itemDelitosAtual?.titulo ?? capitulosDelitosPenas[_capituloFundo - 1]}',
                // Enquanto a imagem do momento baixa, fundo
                // escuro honesto. Nunca a capa generica do
                // livro parada no lugar da cena do capitulo,
                // correcao de Mason em 2026-12-23.
                loadingBuilder: (_, filho, progresso) => progresso == null
                    ? filho
                    : const ColoredBox(color: Color(0xFF181819)),
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: Color(0xFF181819)),
              ),
            ),
          ),
        ),
      );
    }
    final livro = widget.livro;
    if (widget.capaUrl.isNotEmpty) {
      return Positioned.fill(
        key: const Key('audio-imersivo-fundo-capa'),
        child: Image.network(
          widget.capaUrl,
          fit: BoxFit.cover,
          cacheWidth: (MediaQuery.sizeOf(context).width *
                  MediaQuery.devicePixelRatioOf(context))
              .round()
              .clamp(720, 1600),
          opacity: const AlwaysStoppedAnimation(.58),
          errorBuilder: (_, _, _) =>
              const ColoredBox(color: Color(0xFF181819)),
        ),
      );
    }
    if (livro == null) {
      return Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                widget.cor.withValues(alpha: .55),
                const Color(0xFF101014),
              ],
            ),
          ),
        ),
      );
    }
    return Positioned.fill(
      key: const Key('audio-imersivo-fundo-capa'),
      child: Opacity(opacity: .58, child: CapaLivroInternaBiblioteca(livro, raio: 0)),
    );
  }

  /// Menu flutuante fixo no topo, igual ao dos Exploradores:
  /// voltar, selo e titulo da obra, Ver o livro e a alternancia
  /// de capitulos. Sem botao Ver capitulos ao lado, ordem de
  /// Wesley em 2026-12-23: os capitulos ja estao na alternancia
  /// e o botao de lista duplicava a mesma escolha. Segurar um
  /// chip abre a lista completa com duracoes.
  Widget _menuTopo() {
    return Container(
      key: const Key('audio-imersivo-menu-topo'),
      margin: const EdgeInsets.fromLTRB(10, 8, 10, 0),
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .48),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .14)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton.filledTonal(
                key: const Key('audio-imersivo-voltar'),
                tooltip: 'Voltar e continuar ouvindo no miniplayer',
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.selo,
                      style: TextStyle(
                        color: widget.cor == principalAudiobooksInicio
                            ? const Color(0xFFF43F5E)
                            : widget.cor,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.3,
                      ),
                    ),
                    Text(
                      widget.titulo,
                      maxLines: 2,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                key: const Key('audio-imersivo-so-imagem'),
                tooltip: 'Ocultar tudo e ver só a imagem',
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _soImagemFundo = true),
                icon: const Icon(Icons.visibility_off_rounded),
              ),
              if (widget.livro != null && widget.abrirLivro != null)
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const Key('audio-imersivo-ver-livro'),
                      onPressed: () {
                        final livro = widget.livro!;
                        Navigator.of(context).maybePop();
                        widget.abrirLivro!(livro);
                      },
                      icon: const Icon(Icons.menu_book_outlined, size: 15),
                      label: const Text('Ver o livro'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: .12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (widget.capitulosTotal > 0) ...[
            const SizedBox(height: 7),
            // Padrao unico dos Exploradores, ordem de Wesley em
            // 2026-12-23: capitulos em alternancia aqui em cima,
            // rolando para o lado, atual centralizado e aceso.
            // Sem botao de lista ao lado, duplicava os chips.
            SizedBox(
              key: const Key('audio-imersivo-capitulos-topo'),
              height: 36,
              child: Row(
                children: [
                  Expanded(
                    child: ListView.separated(
                      controller: _rolagemCapitulosTopo,
                      scrollDirection: Axis.horizontal,
                      itemCount: _itensCapitulos().length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, indice) {
                        final item = _itensCapitulos()[indice];
                        final atual = indice == _indiceItemAtual;
                        return Material(
                          key: _chavesChips.putIfAbsent(
                            indice,
                            () => GlobalKey(),
                          ),
                          color: atual
                              ? widget.cor
                              : Colors.white.withValues(
                                  alpha: item.disponivel ? .12 : .06,
                                ),
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            key: Key('audio-imersivo-chip-capitulo-$indice'),
                            borderRadius: BorderRadius.circular(999),
                            onLongPress: () => unawaited(_abrirCapitulos()),
                            onTap: () {
                              if (!item.disponivel) {
                                unawaited(_abrirCapitulos());
                              } else if (item.item != null) {
                                unawaited(
                                  _tocarItemDelitosPenas(item.item!, indice),
                                );
                              } else if (item.catalogo != null) {
                                unawaited(_tocarItemCatalogo(item.catalogo!));
                              } else if (!_estaFaixa) {
                                unawaited(_player.tocarFaixa(widget.faixa));
                              } else {
                                unawaited(_player.alternarPlayPause());
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    !item.disponivel
                                        ? Icons.lock_outline_rounded
                                        : atual && _player.tocando
                                        ? Icons.graphic_eq_rounded
                                        : Icons.play_arrow_rounded,
                                    color: Colors.white.withValues(
                                      alpha: item.disponivel ? 1 : .55,
                                    ),
                                    size: 14,
                                  ),
                                  const SizedBox(width: 5),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 165,
                                    ),
                                    child: Text(
                                      item.titulo,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: item.disponivel ? 1 : .55,
                                        ),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      widget.chips.length > 1 ? widget.chips[1] : '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Lista de capitulos da obra. Dos Delitos e das Penas tem
  /// catalogo completo conferido no R2: apresentacao, frentes,
  /// os 42 capitulos e o apendice entram tocaveis, sem sumario
  /// narrado,
  /// com titulo real e duracao de cada item. As 23 obras do
  /// catalogo entram igual, trecho a trecho com titulo real,
  /// sem sumario narrado. Obra sem catalogo mantem o audio
  /// inicial tocavel e os demais marcados honesto.
  /// Itens da obra na ordem, compartilhados pela fileira de
  /// capitulos do topo e pela lista completa: catalogo real
  /// tocavel onde existe, capitulo ainda nao catalogado
  /// marcado honesto onde nao existe.
  List<
    ({
      String titulo,
      bool disponivel,
      int capitulo,
      String? duracao,
      ItemAudiobookDelitosPenas? item,
      ItemAudiobookCatalogo? catalogo,
    })
  >
  _itensCapitulos() {
    final total = widget.capitulosTotal;
    final inicial = widget.capituloInicial.trim();
    final inicialEhCapitulo =
        inicial.toLowerCase().startsWith('capítulo') ||
        inicial.toLowerCase().startsWith('capitulo');
    return <
      ({
        String titulo,
        bool disponivel,
        int capitulo,
        String? duracao,
        ItemAudiobookDelitosPenas? item,
        ItemAudiobookCatalogo? catalogo,
      })
    >[
      if (widget.catalogoDelitosPenas)
        for (final item in itensAudiobookDelitosPenas)
          (
            titulo: item.titulo,
            disponivel: true,
            capitulo: item.capituloFundo,
            duracao: item.duracaoFormatada,
            item: item,
            catalogo: null,
          )
      else if (widget.itensCatalogo.isNotEmpty)
        for (final item in widget.itensCatalogo)
          (
            titulo: item.titulo,
            disponivel: true,
            capitulo: item.indice + 1,
            duracao: item.duracaoFormatada,
            item: null,
            catalogo: item,
          )
      else ...[
        if (!inicialEhCapitulo && inicial.isNotEmpty)
          (
            titulo: inicial,
            disponivel: true,
            capitulo: 1,
            duracao: null,
            item: null,
            catalogo: null,
          ),
        for (var numero = 1; numero <= total; numero++)
          if (numero == 1 && inicialEhCapitulo)
            (
              titulo: inicial,
              disponivel: true,
              capitulo: numero,
              duracao: null,
              item: null,
              catalogo: null,
            )
          else
            (
              titulo: 'Capítulo $numero',
              disponivel: false,
              capitulo: numero,
              duracao: null,
              item: null,
              catalogo: null,
            ),
      ],
    ];
  }

  Future<void> _abrirCapitulos() async {
    final total = widget.capitulosTotal;
    if (total <= 0) return;
    final itens = _itensCapitulos();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .62),
      builder: (ctx) => FractionallySizedBox(
        heightFactor: .86,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: Material(
            color: const Color(0xFF181819),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 8),
                      width: 46,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .38),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 8, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Capítulos',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                widget.itensCatalogo.isNotEmpty
                                    ? '$total trechos · ${widget.titulo}'
                                    : '$total capítulos · ${widget.titulo}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .66),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const Key('audio-imersivo-fechar-capitulos'),
                          tooltip: 'Fechar capítulos',
                          onPressed: () => Navigator.of(ctx).maybePop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                    child: Text(
                      widget.catalogoDelitosPenas
                          ? 'Os 42 capítulos estão catalogados e '
                                'tocam aqui, com apresentação, '
                                'frentes e apêndice na '
                                'mesma lista, na ordem da obra.'
                          : widget.itensCatalogo.isNotEmpty
                          ? 'Todos os trechos estão catalogados e '
                                'tocam aqui, na ordem da obra, '
                                'sem sumário narrado.'
                          : 'Áudio disponível agora: ${widget.capituloInicial}. Os '
                                'demais capítulos estão na ordem '
                                'da obra e entram conforme os '
                                'áudios forem catalogados.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .72),
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      key: const Key('audio-imersivo-lista-capitulos'),
                      physics: fisicaCarrosselEstudos,
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                      itemCount: itens.length,
                      itemBuilder: (context, indice) {
                        final item = itens[indice];
                        final itemCatalogado = item.item;
                        final itemTrecho = item.catalogo;
                        final ehFaixaAtual =
                            (itemCatalogado != null &&
                                _player.faixaAtual?.id ==
                                    idFaixaItemDelitosPenas(itemCatalogado)) ||
                            (itemTrecho != null &&
                                _player.faixaAtual?.id ==
                                    idFaixaItemAudiobookCatalogo(itemTrecho));
                        return ListTile(
                          key: Key('audio-imersivo-capitulo-$indice'),
                          enabled: item.disponivel || widget.fundosDelitosPenas,
                          // Dos Delitos e das Penas: a imagem
                          // propria do capitulo aparece na lista,
                          // nao so escondida atras do texto como
                          // fundo. Miniatura 3 por 4 do momento de
                          // abertura, com selo de play por cima.
                          leading: widget.fundosDelitosPenas ||
                                  itemTrecho != null
                              ? SizedBox(
                                  key: Key(
                                    'audio-imersivo-capitulo-imagem-$indice',
                                  ),
                                  width: 54,
                                  height: 72,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.network(
                                          itemTrecho != null
                                              ? itemTrecho.urlFundoMomento(1)
                                              : itemCatalogado != null &&
                                                    !itemCatalogado.ehCapitulo
                                              ? urlFundoParteDelitosPenas(
                                                  itemCatalogado.id,
                                                  1,
                                                )
                                              : urlFundoDelitosPenas(
                                                  item.capitulo,
                                                  1,
                                                ),
                                          fit: BoxFit.cover,
                                          cacheWidth: 162,
                                          gaplessPlayback: true,
                                          semanticLabel:
                                              'Imagem do capítulo '
                                              '${item.capitulo}, '
                                              '${item.titulo}',
                                          loadingBuilder:
                                              (_, filho, progresso) =>
                                                  progresso == null
                                                  ? filho
                                                  : ColoredBox(
                                                      color: widget.cor
                                                          .withValues(
                                                            alpha: .35,
                                                          ),
                                                    ),
                                          errorBuilder: (_, _, _) => ColoredBox(
                                            color: widget.cor.withValues(
                                              alpha: .35,
                                            ),
                                            child: const Icon(
                                              Icons
                                                  .image_not_supported_outlined,
                                              color: Colors.white70,
                                              size: 20,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: 4,
                                        bottom: 4,
                                        child: CircleAvatar(
                                          radius: 11,
                                          backgroundColor: widget.cor,
                                          child: Icon(
                                            ehFaixaAtual
                                                ? Icons.graphic_eq_rounded
                                                : Icons.play_arrow_rounded,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : CircleAvatar(
                                  backgroundColor: item.disponivel
                                      ? widget.cor
                                      : Colors.white.withValues(alpha: .08),
                                  child: Icon(
                                    item.disponivel
                                        ? Icons.play_arrow_rounded
                                        : Icons.schedule_rounded,
                                    color: item.disponivel
                                        ? Colors.white
                                        : Colors.white54,
                                    size: 19,
                                  ),
                                ),
                          title: Text(
                            item.titulo,
                            style: TextStyle(
                              color: item.disponivel
                                  ? Colors.white
                                  : Colors.white70,
                              fontWeight: item.disponivel
                                  ? FontWeight.w400
                                  : FontWeight.w400,
                            ),
                          ),
                          subtitle: Text(
                            itemTrecho != null && !itemTrecho.tocavel
                                ? 'Áudio em regeração neste mesmo '
                                      'caminho · toque para tentar'
                                : itemCatalogado != null || itemTrecho != null
                                ? (ehFaixaAtual
                                      ? 'Tocando agora · ${item.duracao}'
                                      : 'Áudio disponível · '
                                            '${item.duracao}')
                                : item.disponivel
                                ? (_estaFaixa
                                      ? 'Tocando agora'
                                      : 'Áudio disponível agora')
                                : 'Áudio ainda não catalogado',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .58),
                              fontSize: 12,
                            ),
                          ),
                          trailing:
                              ehFaixaAtual ||
                                  (itemCatalogado == null &&
                                      itemTrecho == null &&
                                      item.disponivel)
                              ? Icon(
                                  Icons.graphic_eq_rounded,
                                  color: widget.cor,
                                )
                              : null,
                          onTap: () {
                            Navigator.of(ctx).maybePop();
                            if (itemCatalogado != null) {
                              unawaited(
                                _tocarItemDelitosPenas(itemCatalogado, indice),
                              );
                              return;
                            }
                            if (itemTrecho != null) {
                              unawaited(_tocarItemCatalogo(itemTrecho));
                              return;
                            }
                            if (item.disponivel && !_estaFaixa) {
                              unawaited(_player.tocarFaixa(widget.faixa));
                            } else if (item.disponivel && !_player.tocando) {
                              unawaited(_player.alternarPlayPause());
                            }
                          },
                        );
                      },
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

  /// Informacoes da obra embaixo, sobre a imagem de fundo, como
  /// o titulo e a legenda dos Exploradores: comeco da obra,
  /// titulo, autor, chips e descricao em caixa de vidro escuro.
  /// A rolagem nasce ancorada embaixo e sobe se o texto for
  /// longo ou a fonte estiver ampliada, sem estourar a tela.
  Widget _informacoes() {
    // Dos Delitos e das Penas: a cena do capitulo e a
    // protagonista, igual aos Exploradores. Titulo grande,
    // chips e caixa de descricao cobriam o meio da imagem e
    // so sobrava um livro generico atras do texto, print de
    // Mason em 2026-12-23. Aqui fica so o rotulo do item que
    // toca, o titulo dele e o indicador de imagem do momento,
    // com a cena livre em cima.
    if (widget.fundosDelitosPenas || widget.itensCatalogo.isNotEmpty) {
      final item = _itemDelitosAtual;
      final trecho = _itemCatalogoMostrado;
      final rotulo = trecho != null
          ? 'TRECHO ${trecho.indice + 1} DE '
                '${widget.itensCatalogo.length}'
          : item == null
          ? 'CAPÍTULO $_capituloFundo DE ${capitulosDelitosPenas.length}'
          : item.ehCapitulo
          ? 'CAPÍTULO ${item.numero} DE ${capitulosDelitosPenas.length}'
          : 'DOS DELITOS E DAS PENAS';
      final tituloItem =
          trecho?.titulo ??
          item?.titulo ??
          'Capítulo $_capituloFundo · '
              '${capitulosDelitosPenas[_capituloFundo - 1]}';
      return Expanded(
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rotulo,
                  style: const TextStyle(
                    color: Color(0xFFFDA4AF),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                // Titulo do trecho inteiro, sem cortar com
                // reticencias, ordem de Wesley em 2026-12-23.
                Text(
                  key: const Key('audio-imersivo-item-titulo'),
                  tituloItem,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  key: const Key('audio-imersivo-imagem-momento'),
                  children: [
                    for (
                      var m = 1;
                      m <=
                          (trecho != null
                              ? 3
                              : momentosFundoDelitosPenas);
                      m++
                    )
                      Container(
                        width: m == _momentoFundo ? 18 : 6,
                        height: 6,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: m == _momentoFundo
                              ? widget.cor
                              : Colors.white.withValues(alpha: .35),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Imagem $_momentoFundo de '
                          '${trecho != null ? 3 : momentosFundoDelitosPenas} '
                          'deste trecho',
                          maxLines: 1,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .78),
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Expanded(
      child: SingleChildScrollView(
        reverse: true,
        physics: fisicaCarrosselEstudos,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.destaqueTitulo.toUpperCase()} · '
                      '${widget.resumo ? widget.titulo : widget.destaque}'
                  .toUpperCase(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFFDA4AF),
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.4,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.titulo,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                height: 1.08,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (widget.autor.trim().isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                widget.autor.trim(),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .78),
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final chip in widget.chips)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .42),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: widget.cor.withValues(alpha: .55),
                      ),
                    ),
                    child: Text(
                      chip,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .44),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: .14)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(widget.icone, color: widget.cor, size: 19),
                      const SizedBox(width: 8),
                      Text(
                        widget.destaqueTitulo,
                        style: TextStyle(
                          color: widget.cor == principalAudiobooksInicio
                              ? const Color(0xFFFF8FA3)
                              : widget.cor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: .6,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.fundosDelitosPenas
                        ? (_itemDelitosAtual?.titulo ??
                              'Capítulo $_capituloFundo · '
                                  '${capitulosDelitosPenas[_capituloFundo - 1]}')
                        : (widget.resumo ? widget.descricao : widget.destaque),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .92),
                      fontSize: 14.5,
                      height: 1.45,
                    ),
                  ),
                  if (!widget.resumo &&
                      widget.descricao != widget.destaque) ...[
                    const SizedBox(height: 12),
                    Text(
                      widget.descricao,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .74),
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Legenda elegante igual a dos Exploradores: trecho que
  /// esta tocando, ponderado pelo tamanho de cada trecho, sem
  /// negrito, surgindo a cada troca. So aparece com
  /// transcricao real gravada em audiobook_legendas.dart.
  Widget _legendaPadrao(Duration posicao, Duration? duracao) {
    // Estado honesto da legenda SRT: carregando ou indisponivel
    // aparece dito, nunca legenda inventada no lugar.
    if (widget.itensCatalogo.isNotEmpty && _legendaSrt.isEmpty) {
      return Container(
        key: const Key('audio-imersivo-legenda-estado'),
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .44),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: .14)),
        ),
        child: Row(
          children: [
            Icon(Icons.subtitles_rounded, color: widget.cor, size: 16),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                _legendaSrtCarregando
                    ? 'Carregando a legenda deste trecho…'
                    : 'Legenda ainda não disponível neste trecho.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .78),
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final trechosTempo = _legendaItemAtual;
    final trechos = trechosTempo.isNotEmpty
        ? trechosTempo.map((t) => t.texto).toList()
        : widget.legendaTrechos;
    final total = duracao?.inMilliseconds ?? 0;
    var indice = 0;
    if (trechosTempo.isNotEmpty) {
      // Tempo real do trecho: vale o ultimo que ja comecou.
      final segundos = posicao.inMilliseconds / 1000;
      for (var i = 0; i < trechosTempo.length; i++) {
        if (segundos >= trechosTempo[i].inicio) indice = i;
      }
    } else if (total > 0 && trechos.isNotEmpty) {
      final fracao = (posicao.inMilliseconds / total).clamp(0.0, 0.999999);
      final pesos = trechos.map((t) => math.max(1, t.length)).toList();
      final soma = pesos.fold<int>(0, (a, b) => a + b);
      var acumulado = 0;
      indice = trechos.length - 1;
      for (var i = 0; i < pesos.length; i++) {
        acumulado += pesos[i];
        if (fracao < acumulado / soma) {
          indice = i;
          break;
        }
      }
    }
    final reduzMovimento = MediaQuery.disableAnimationsOf(context);
    return Container(
      key: const Key('audio-imersivo-legenda'),
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .44),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.subtitles_rounded, color: widget.cor, size: 16),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  'Legenda · trecho ${indice + 1} de ${trechos.length}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .72),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: reduzMovimento
                ? Duration.zero
                : const Duration(milliseconds: 350),
            child: Text(
              trechos[indice],
              key: ValueKey(
                '${_itemCatalogoMostrado?.indice ?? _itemDelitosAtual?.id ?? 'obra'}-$indice',
              ),
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15.5,
                fontWeight: FontWeight.w400,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final duracao = _obraAtual
        ? (_player.duracao ?? (_estaFaixa ? _duracaoSalva : null))
        : _duracaoSalva;
    final posicao = _obraAtual ? _player.posicao : _posicaoSalva;
    final totalMs = duracao?.inMilliseconds ?? 0;
    final fracaoReal = totalMs <= 0
        ? 0.0
        : (posicao.inMilliseconds / totalMs).clamp(0.0, 1.0);
    final fracao = (_arrastando ?? fracaoReal).clamp(0.0, 1.0);
    final posicaoMostrada = totalMs <= 0
        ? posicao
        : Duration(milliseconds: (fracao * totalMs).round());
    final restante = duracao == null
        ? null
        : (duracao - posicaoMostrada).isNegative
        ? Duration.zero
        : duracao - posicaoMostrada;
    final percentualEscutado = (fracao * 100).round();
    final tocando = _obraAtual && _player.tocando;
    final carregando = _obraAtual && _player.carregando;
    final larguraTela = MediaQuery.sizeOf(context).width;
    final conteudo = Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Colors.black),
        _fundo(),
        if (!_soImagemFundo)
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xB3000000),
                  Colors.transparent,
                  Colors.transparent,
                  Color(0xF2000000),
                ],
                    stops: [0, .26, .52, 1],
                  ),
              ),
            ),
          ),
        if (_soImagemFundo) ...[
          Positioned.fill(child: GestureDetector(key: const Key('audio-imersivo-toque-imagem'), behavior: HitTestBehavior.opaque, onTap: () => setState(() => _soImagemFundo = false))),
          SafeArea(child: Align(alignment: Alignment.topLeft, child: Padding(padding: const EdgeInsets.all(14), child: Row(mainAxisSize: MainAxisSize.min, children: [IconButton.filledTonal(key: const Key('audio-imersivo-voltar-discreto'), tooltip: 'Voltar', onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.keyboard_arrow_down_rounded)), const SizedBox(width: 8), IconButton.filledTonal(key: const Key('audio-imersivo-mostrar-tudo'), tooltip: 'Mostrar legenda e controles', onPressed: () => setState(() => _soImagemFundo = false), icon: const Icon(Icons.visibility_rounded))])))),
        ] else
        SafeArea(
          child: Column(
            children: [
              _menuTopo(),
              _informacoes(),
              if (_legendaItemAtual.isNotEmpty ||
                  widget.legendaTrechos.isNotEmpty ||
                  widget.itensCatalogo.isNotEmpty)
                _legendaPadrao(posicao, duracao),
              Container(
                key: const Key('audio-imersivo-player'),
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .52),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .14),
                  ),
                ),
                child: Column(
                  children: [
                    if (_obraAtual && _player.erro != null) ...[
                      Text(
                        _player.erro!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFFF8FA3),
                          fontSize: 12.5,
                        ),
                      ),
                      TextButton(
                        onPressed: () => unawaited(_player.tentarDeNovo()),
                        child: const Text('Tentar de novo'),
                      ),
                    ],
                    // Barra de progresso mostrando melhor quanto
                    // ja foi escutado: trilho grosso, percentual
                    // escutado, tempo escutado e tempo que
                    // falta, seguindo o dedo ao arrastar.
                    Row(
                      children: [
                        Icon(
                          Icons.headphones_rounded,
                          color: widget.cor,
                          size: 17,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            key: const Key('audio-imersivo-escutado'),
                            'Você escutou '
                            '${formatarTempoPlayer(posicaoMostrada)}'
                            ' · $percentualEscutado% '
                            '${widget.resumo ? 'escutado' : 'deste áudio'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        Text(
                          restante == null
                              ? 'faltam --:--'
                              : 'faltam '
                                    '${formatarTempoPlayer(restante)}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .72),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: widget.cor,
                        thumbColor: Colors.white,
                        overlayColor: widget.cor.withValues(alpha: .22),
                        inactiveTrackColor: Colors.white.withValues(alpha: .16),
                        trackHeight: 6,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 9,
                          elevation: 3,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 16,
                        ),
                      ),
                      child: Slider(
                        key: const Key('audio-imersivo-progresso'),
                        value: fracao,
                        onChanged: totalMs <= 0
                            ? null
                            : (v) => setState(() => _arrastando = v),
                        onChangeEnd: totalMs <= 0
                            ? null
                            : (v) async {
                                setState(() => _arrastando = null);
                                await _player.buscarPara(
                                  Duration(milliseconds: (v * totalMs).round()),
                                );
                                await _salvarProgresso(forcado: true);
                              },
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          formatarTempoPlayer(posicaoMostrada),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          duracao == null
                              ? '--:--'
                              : formatarTempoPlayer(duracao),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .7),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          key: const Key('audio-imersivo-voltar-15'),
                          tooltip: 'Voltar 15 segundos',
                          onPressed: () =>
                              unawaited(_player.pularSegundos(-15)),
                          icon: const Icon(
                            Icons.replay_10_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Material(
                          color: widget.cor,
                          shape: const CircleBorder(),
                          child: InkWell(
                            key: const Key('audio-imersivo-play-pause'),
                            customBorder: const CircleBorder(),
                            onTap: () async {
                              if (_obraAtual) {
                                await _player.alternarPlayPause();
                                await _salvarProgresso(forcado: true);
                              } else {
                                await _iniciarComProgresso();
                              }
                            },
                            child: SizedBox(
                              width: 58,
                              height: 58,
                              child: carregando
                                  ? const Padding(
                                      padding: EdgeInsets.all(16),
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 3,
                                      ),
                                    )
                                  : Icon(
                                      tocando
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 32,
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        IconButton(
                          key: const Key('audio-imersivo-avancar-15'),
                          tooltip: 'Avançar 15 segundos',
                          onPressed: () => unawaited(_player.pularSegundos(15)),
                          icon: const Icon(
                            Icons.forward_10_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 4),
                        TextButton(
                          key: const Key('audio-imersivo-velocidade'),
                          onPressed: () =>
                              unawaited(_player.alternarVelocidade()),
                          child: Text(
                            '${_player.velocidade.toString().replaceAll('.0', '')}x',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return OcultarMiniplayerEnquantoRotaAtualEstudos(
      player: _player,
      child: Scaffold(
      key: widget.chave,
      backgroundColor: const Color(0xFF181819),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: larguraTela >= 720 ? 560 : double.infinity,
          ),
          child: conteudo,
        ),
      ),
      ),
    );
  }
}
