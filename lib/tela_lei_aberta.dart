import 'tela_busca_leis.dart' show OfflineVacatio;
import 'meu_espaco_modelos.dart';
import 'meu_espaco.dart' hide TelaItensContaVacatio;
import 'indice_lei_desktop.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'fase2_conta_local.dart';
import 'inicializacao.dart';
import 'tema_estudos.dart';
import 'biblioteca_modelo.dart';
import 'modelos_lei.dart';
import 'splash.dart';
import 'transicoes_pagina.dart';
import 'rolagem_fluida.dart';
import 'artigo_texto_vacatio.dart';
import 'formula_artefato.dart';
import 'formula_cp1a5.dart';
import 'offline_downloads.dart'
    show ServicoDownloadsOfflineVacatio;
import 'constituicoes_antigas.dart';
import 'artigo_lista_animacao_vacatio.dart';
import 'artigo_micro_animacao.dart';
import 'catalogo_rotas.dart';
import 'google_servicos.dart';
import 'google_leitura.dart';
import 'google_lugares.dart';
import 'videoaula_artigo.dart';
import 'busca_buraco_negro.dart';
import 'busca_universal.dart';
import 'conteudo_remoto.dart';
import 'deep_links.dart';
import 'compartilhado.dart';
import 'inicio.dart';
import 'pdf_abertura_progressiva.dart';
import 'player_global.dart';
import 'player_notificacao.dart';
import 'numero_artigo_helper.dart';
import 'conta_servicos.dart';
import 'desktop_promo.dart';
import 'desktop_vacatio.dart';
import 'ferramentas_carrossel.dart';
import 'design_vacatio.dart';
import 'login.dart';
import 'onboarding.dart';
import 'player_audio.dart';
import 'notificacoes_central.dart';
import 'r2_compartilhado.dart';
import 'url_estrategia.dart';
import 'rotas_deferred.dart';
import 'filmes_capas.dart';
import 'icones_lei_pilulas.dart';
import 'versao_app.dart';
import 'captura_audio.dart';
import 'voz_vacatio.dart';
import 'main.dart';

import 'capa_lei.dart';
import 'motion_navegacao_estudos.dart';


class TelaLeiAberta extends StatefulWidget {
  const TelaLeiAberta(
      {super.key, required this.lei, this.offline = false, this.artigoInicial});
  final Lei lei;
  final bool offline;

  /// Deep link /ir/lei/:slug/art-:n rola ate o artigo ao carregar.
  final String? artigoInicial;
  @override
  State<TelaLeiAberta> createState() => _TelaLeiAbertaState();
}

class _TelaLeiAbertaState extends State<TelaLeiAberta> {
  // Contagem de leis abertas no desktop: duas instancias na
  // transicao nao zeram a flag uma da outra no dispose.
  static int _abertasDesktop = 0;
  bool _registradaDesktop = false;

  /// Publica o registro so depois do quadro. A lei monta
  /// dentro do build da rota deferred e o didChangeDependencies
  /// chamava o ValueNotifier na hora: o ValueListenableBuilder
  /// da casca desktop, ancestral ja construido, recebia
  /// setState durante o build, a montagem abortava e a lei
  /// nunca nascia no desktop. A contagem muda na hora, o aviso
  /// a casca sai no fim do quadro e o menu some no quadro
  /// seguinte, sem piscar a lei.
  void _publicarRegistroDesktop() {
    if (VacatioNav.leiAbertaDesktop.value == (_abertasDesktop > 0)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final valor = _abertasDesktop > 0;
      if (VacatioNav.leiAbertaDesktop.value != valor) {
        VacatioNav.leiAbertaDesktop.value = valor;
      }
    });
  }

  void _sincronizarRegistroDesktop() {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    if (desktop && !_registradaDesktop) {
      _registradaDesktop = true;
      _abertasDesktop++;
    } else if (!desktop && _registradaDesktop) {
      _registradaDesktop = false;
      if (_abertasDesktop > 0) _abertasDesktop--;
    }
    _publicarRegistroDesktop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sincronizarRegistroDesktop();
  }

  String _busca = '';
  Set<String> _favoritos = {};
  bool _salvoOffline = false;
  List<Artigo> _artigosOffline = const [];
  late List<Artigo> _artigosBanco = widget.lei.artigos;
  bool _carregandoBanco = true;
  String? _erroBanco;
  double _fonte = 17;
  // Lista preguicosa de verdade: nasce com 30 linhas montadas e
  // cresce rolando. Antes 100 cartoes nasciam de uma vez na
  // abertura da lei, disputando com a transicao.
  int _limiteArtigos = 30;
  List<Artigo>? _baseMemo;
  Map<Artigo, int>? _indiceMemo;
  Map<int, List<int>>? _ancestraisMemo;
  int _totalNumeradosMemo = 0;
  Set<String>? _favoritosMemoSet;
  Set<Artigo>? _favoritosMemo;
  List<String>? _alvosBuscaMemo;
  String _abaLei = 'Artigos';
  String? _capituloExpandido;
  // Regra 705 B: grupos de capitulos memoizados pela
  // identidade da lista fonte e limite visual por capitulo
  // aberto, 60 linhas de cada vez.
  List<Artigo>? _gruposCapitulosFonteMemo;
  String _gruposCapitulosLeiMemo = '';
  List<({String titulo, List<({String capitulo, List<Artigo> artigos})> capitulos})>?
      _gruposCapitulosMemo;
  final Map<String, int> _limiteCapitulosAbertos = {};
  final Set<int> _hierarquiasLeiExpandidas = {};
  bool _rolouArtigoInicial = false;
  List<String> _recentes = const [];
  final Map<int, GlobalKey> _chavesLinhas = {};
  final _rolagemLei = ScrollController();
  bool _mostrarVoltarTopoLei = false;
  bool _mostrarBuscaFlutuanteLei = false;

  @override
  void initState() {
    super.initState();
    // Igual ao real: voltar ao topo depois de 240, busca flutuante
    // depois de 260 de rolagem.
    _rolagemLei.addListener(() {
      if (!_rolagemLei.hasClients) return;
      final y = _rolagemLei.offset;
      final topo = y > 240;
      final busca = y > 260;
      if (mounted &&
          (topo != _mostrarVoltarTopoLei ||
              busca != _mostrarBuscaFlutuanteLei)) {
        setState(() {
          _mostrarVoltarTopoLei = topo;
          _mostrarBuscaFlutuanteLei = busca;
        });
      }
      // Perto do fim, mais 60 linhas entram sem toque em botao.
      if (mounted &&
          _abaLei == 'Artigos' &&
          _rolagemLei.position.maxScrollExtent > 0 &&
          y > _rolagemLei.position.maxScrollExtent - 900 &&
          _limiteArtigos < _baseLeiAtual.length) {
        setState(() => _limiteArtigos += 60);
      }
    });
    _recarregarFavoritos();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _fonte = p.getDouble('fonte_leitura') ?? 17);
    });
    OfflineVacatio.salvo().then((v) {
      if (mounted) setState(() => _salvoOffline = v);
    });
    SharedPreferences.getInstance().then((p) async {
      final chave = 'recentes_${widget.lei.id}';
      final atuais = p.getStringList(chave) ?? const <String>[];
      if (mounted) setState(() => _recentes = atuais);
      final nuvem = await carregarRecentesLeiSupabase(widget.lei);
      if (nuvem != null && nuvem.isNotEmpty) {
        await p.setStringList(chave, nuvem);
        if (mounted) setState(() => _recentes = nuvem);
      }
    });
    if (widget.offline) {
      OfflineVacatio.ler().then((v) {
        if (mounted) setState(() => _artigosOffline = v);
      });
    }
    _carregarBanco();
    unawaited(registrarRecenteVacatio(widget.lei));
  }

  /// Relê os favoritos gravados. Chamado ao abrir a lei, ao abrir
  /// a aba Favoritos e ao voltar da folha do artigo, para o
  /// coracao tocado la dentro aparecer aqui sem reabrir a lei.
  void _recarregarFavoritos() {
    Favoritos.ler().then((v) {
      if (mounted) setState(() => _favoritos = v);
    });
  }

  @override
  void dispose() {
    if (_registradaDesktop) {
      _registradaDesktop = false;
      if (_abertasDesktop > 0) _abertasDesktop--;
      _publicarRegistroDesktop();
    }
    _rolagemLei.dispose();
    super.dispose();
  }

  // Nunca amostra embutida da build. Online vem de
  // vade_mecum_artigos no Supabase, offline vem do que a
  // pessoa baixou de verdade.
  List<Artigo> get _baseLeiAtual =>
      widget.offline && _artigosOffline.isNotEmpty
          ? _artigosOffline
          : _artigosBanco;

  bool _expandirHierarquiaDoIndice(List<Artigo> base, int indice) {
    if (indice < 0 || indice >= base.length) return false;
    var inicio = indice;
    while (inicio > 0 && _nivelEstruturalLei(base[inicio - 1]) != null) {
      inicio--;
    }
    var fim = indice;
    if (_nivelEstruturalLei(base[indice]) != null) {
      while (fim < base.length && _nivelEstruturalLei(base[fim]) != null) {
        fim++;
      }
    }
    if (fim <= inicio) return false;
    final ancestrais = _ancestraisHierarquiaLei([
      for (var i = inicio; i < fim; i++) (indice: i, artigo: base[i])
    ]);
    int? terminal;
    if (_nivelEstruturalLei(base[indice]) != null) {
      if (ancestrais.containsKey(indice)) {
        terminal = indice;
      } else {
        for (final entrada in ancestrais.entries) {
          if (entrada.value.contains(indice)) {
            terminal = entrada.key;
            break;
          }
        }
      }
    } else if (ancestrais.containsKey(fim - 1)) {
      terminal = fim - 1;
    }
    return terminal != null && _hierarquiasLeiExpandidas.add(terminal);
  }

  Future<void> _irParaIndice(ItemIndiceLei item) async {
    setState(() {
      _abaLei = 'Artigos';
      _busca = '';
      _expandirHierarquiaDoIndice(_baseLeiAtual, item.indiceBase);
      if (_limiteArtigos <= item.indiceBase) {
        _limiteArtigos = item.indiceBase + 100;
      }
    });
    await WidgetsBinding.instance.endOfFrame;
    final ctx = _chavesLinhas[item.indiceBase]?.currentContext;
    if (ctx != null && mounted) {
      await Scrollable.ensureVisible(ctx,
          alignment: 0.08,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic);
    }
  }

  void _rolarArtigoInicial(List<Artigo> artigos) {
    final alvo = widget.artigoInicial?.trim().toLowerCase() ?? '';
    if (alvo.isEmpty || _rolouArtigoInicial) return;
    String normalizar(String v) =>
        v.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final indice = artigos.indexWhere(
        (a) => normalizar(a.numero) == 'art${normalizar(alvo)}');
    if (indice < 0) return;
    _rolouArtigoInicial = true;
    final expandiuHierarquia = _expandirHierarquiaDoIndice(artigos, indice);
    if (_limiteArtigos <= indice || expandiuHierarquia) {
      setState(() {
        if (_limiteArtigos <= indice) _limiteArtigos = indice + 100;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await WidgetsBinding.instance.endOfFrame;
      final ctx = _chavesLinhas[indice]?.currentContext;
      if (ctx != null && mounted) {
        await Scrollable.ensureVisible(ctx,
            alignment: 0.08,
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic);
      }
    });
  }

  Future<void> _carregarBanco() async {
    if (widget.offline) {
      if (mounted) setState(() => _carregandoBanco = false);
      return;
    }
    if (mounted) {
      setState(() {
        _carregandoBanco = true;
        _erroBanco = null;
      });
    }
    try {
      final artigos = await LeisEmbutidas.carregar(widget.lei);
      if (!mounted) return;
      setState(() {
        // Lei com artigos ja entregues nao apaga a lista se a
        // carga embutida voltar vazia.
        if (artigos.isNotEmpty) _artigosBanco = artigos;
        _carregandoBanco = false;
        _salvoOffline = artigos.isNotEmpty;
        _erroBanco = _artigosBanco.isEmpty
            ? 'Não consegui carregar os artigos desta lei agora. Toque em tentar de novo.'
            : null;
      });
      _rolarArtigoInicial(artigos);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregandoBanco = false;
        _erroBanco =
            'Não consegui carregar os artigos desta lei agora. Toque em tentar de novo.';
      });
    }
  }

  // Aba Capitulos igual ao real: agrupa pelas linhas estruturais
  // PARTE, LIVRO, TITULO e CAPITULO da propria lei. Sem estrutura,
  // capitulo unico com o nome da lei, sem inventar capitulo.
  // Regex estrutural compilada uma vez, nao a cada build.
  static final _reEstruturalCapitulos = RegExp(
      r'^\s*(PARTE|LIVRO|TÍTULO|TITULO|CAPÍTULO|CAPITULO|SEÇÃO|SECAO|SUBSEÇÃO|SUBSECAO)\b',
      caseSensitive: false);
  static final _reComecaComDigito = RegExp(r'^\d');

  List<({String titulo, List<({String capitulo, List<Artigo> artigos})> capitulos})>
      _gruposCapitulos(List<Artigo> fonte) {
    // Regra 705 B: mesma lista fonte, mesmo agrupamento. Antes
    // cada build da aba varria ate 2.479 artigos com regex.
    final memo = _gruposCapitulosMemo;
    if (memo != null &&
        identical(_gruposCapitulosFonteMemo, fonte) &&
        _gruposCapitulosLeiMemo == widget.lei.nome) {
      return memo;
    }
    final estrutural = _reEstruturalCapitulos;
    String cabecalho(Artigo a) {
      final linhas = a.texto
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      final sub = linhas.length > 1 ? linhas.sublist(1).join(' ') : a.titulo;
      return sub.isEmpty ? a.numero.trim() : '${a.numero.trim()} - $sub';
    }

    var parte = '';
    var titulo = '';
    var capitulo = '';
    var viuEstrutura = false;
    final ordem = <String>[];
    final mapa = <String, Map<String, List<Artigo>>>{};
    for (final a in fonte) {
      final num = a.numero.trim();
      if (estrutural.hasMatch(num)) {
        viuEstrutura = true;
        final alto = num.toUpperCase();
        if (alto.startsWith('PARTE') || alto.startsWith('LIVRO')) {
          parte = cabecalho(a);
          titulo = '';
          capitulo = '';
        } else if (alto.startsWith('TÍTULO') || alto.startsWith('TITULO')) {
          titulo = cabecalho(a);
          capitulo = '';
        } else if (alto.startsWith('CAPÍTULO') ||
            alto.startsWith('CAPITULO')) {
          capitulo = cabecalho(a);
        }
        continue;
      }
      if (!_reComecaComDigito.hasMatch(num) && !num.startsWith('Art')) {
        continue;
      }
      final t = titulo.isNotEmpty
          ? titulo
          : parte.isNotEmpty
              ? parte
              : 'Disposições Preliminares';
      final c = capitulo.isNotEmpty ? capitulo : t;
      if (!mapa.containsKey(t)) {
        mapa[t] = {};
        ordem.add(t);
      }
      mapa[t]!.putIfAbsent(c, () => []).add(a);
    }
    final List<
        ({
          String titulo,
          List<({String capitulo, List<Artigo> artigos})> capitulos
        })> grupos;
    if (!viuEstrutura || mapa.isEmpty) {
      final arts = fonte
          .where((a) => !estrutural.hasMatch(a.numero.trim()))
          .toList();
      grupos = [
        (
          titulo: widget.lei.nome,
          capitulos: [
            (capitulo: 'Capítulo Único - ${widget.lei.nome}', artigos: arts)
          ]
        )
      ];
    } else {
      grupos = [
        for (final t in ordem)
          (
            titulo: t,
            capitulos: [
              for (final e in mapa[t]!.entries)
                (capitulo: e.key, artigos: e.value)
            ]
          )
      ];
    }
    _gruposCapitulosFonteMemo = fonte;
    _gruposCapitulosLeiMemo = widget.lei.nome;
    _gruposCapitulosMemo = grupos;
    return grupos;
  }

  /// Artigos de um capitulo aberto com limite visual da regra
  /// 705 B: 60 linhas de cada vez, mesmo desenho de linha e
  /// mesmo botao de mostrar mais da aba Artigos. Antes o
  /// capitulo aberto montava a Column inteira de uma vez.
  Widget _artigosCapituloLimitados(
    String chave,
    List<Artigo> artigos,
    List<Artigo> base,
  ) {
    final limite = _limiteCapitulosAbertos[chave] ?? 60;
    final visiveis = artigos.take(limite).toList();
    return Column(children: [
      for (final (posicao, a) in visiveis.indexed)
        _linhaArtigoCapitulo(a, base, posicao),
      if (artigos.length > visiveis.length)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: Key('capitulo-mostrar-mais-$chave'),
              onPressed: () => setState(
                () => _limiteCapitulosAbertos[chave] = limite + 60,
              ),
              child: Text(
                'Mostrar mais artigos (${visiveis.length} de ${artigos.length})',
              ),
            ),
          ),
        ),
    ]);
  }

  static final _rePrefixoArtigo = RegExp(r'^Art\.?\s*');
  static final _reUmDigito = RegExp(r'^[1-9]$');

  String? _numeroFaixaArtigo(Artigo a) {
    final n = a.numero.replaceFirst(_rePrefixoArtigo, '').trim();
    return _reComecaComDigito.hasMatch(n) ? n : null;
  }

  String _faixaEntreNumeros(String? primeiro, String? ultimo) {
    if (primeiro == null || ultimo == null) return 'Artigos';
    String fmt(String n) => _reUmDigito.hasMatch(n) ? '$nº' : n;
    return fmt(primeiro) == fmt(ultimo)
        ? 'Art. ${fmt(primeiro)}'
        : 'Art. ${fmt(primeiro)} a ${fmt(ultimo)}';
  }

  // Regra 705 B: faixa so precisa do primeiro e do ultimo
  // numero, sem mapear o capitulo inteiro a cada build.
  String _faixaArtigos(List<Artigo> arts) {
    String? primeiro;
    for (final a in arts) {
      primeiro = _numeroFaixaArtigo(a);
      if (primeiro != null) break;
    }
    String? ultimo;
    for (var i = arts.length - 1; i >= 0; i--) {
      ultimo = _numeroFaixaArtigo(arts[i]);
      if (ultimo != null) break;
    }
    return _faixaEntreNumeros(primeiro, ultimo);
  }

  String _faixaArtigosGrupo(
    List<({String capitulo, List<Artigo> artigos})> capitulos,
  ) {
    String? primeiro;
    for (final cap in capitulos) {
      for (final a in cap.artigos) {
        primeiro = _numeroFaixaArtigo(a);
        if (primeiro != null) break;
      }
      if (primeiro != null) break;
    }
    String? ultimo;
    for (var c = capitulos.length - 1; c >= 0 && ultimo == null; c--) {
      final arts = capitulos[c].artigos;
      for (var i = arts.length - 1; i >= 0; i--) {
        ultimo = _numeroFaixaArtigo(arts[i]);
        if (ultimo != null) break;
      }
    }
    return _faixaEntreNumeros(primeiro, ultimo);
  }

  String _tituloCaseCap(String texto) {
    const pequenos = {
      'a', 'à', 'ao', 'o', 'os', 'as', 'e', 'ou', 'de', 'do', 'da', 'dos',
      'das', 'em', 'no', 'na', 'nos', 'nas', 'por', 'para', 'com', 'sem',
      'sob', 'sobre', 'entre', 'um', 'uma'
    };
    final palavras = texto.toLowerCase().split(RegExp(r'\s+'));
    return [
      for (var i = 0; i < palavras.length; i++)
        if (i > 0 && pequenos.contains(palavras[i]))
          palavras[i]
        else
          palavras[i].isEmpty
              ? palavras[i]
              : palavras[i][0].toUpperCase() + palavras[i].substring(1)
    ].join(' ');
  }

  ({String tag, String titulo}) _rotuloCapitulo(String bruto) {
    final partes = bruto.split(' - ');
    final cabeca = partes.first.trim();
    final resto =
        partes.length > 1 ? partes.sublist(1).join(' - ').trim() : '';
    if (resto.isEmpty) return (tag: '', titulo: _tituloCaseCap(cabeca));
    return (tag: cabeca.toUpperCase(), titulo: _tituloCaseCap(resto));
  }

  // Descricao da linha estrutural igual ao ArtigoCard real: vem na
  // segunda linha do texto da propria lei, ex. LIVRO I e embaixo
  // DO PROCESSO EM GERAL. O campo titulo dessas linhas vem vazio.
  String _descricaoEstrutural(Artigo a) {
    var bruto = a.titulo.trim();
    if (bruto.isEmpty) {
      final linhas = a.texto
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      if (linhas.length > 1) {
        bruto = linhas.sublist(1).join(' ');
      } else if (linhas.isNotEmpty) {
        bruto = linhas.first;
      }
    }
    final cabeca = a.numero.trim();
    if (bruto.toUpperCase().startsWith(cabeca.toUpperCase())) {
      bruto = bruto.substring(cabeca.length).trim();
      bruto = bruto.replaceFirst(RegExp(r'^[\-–—:]\s*'), '').trim();
    }
    if (bruto.isEmpty || bruto.toUpperCase() == cabeca.toUpperCase()) {
      return '';
    }
    return _tituloCaseCap(bruto);
  }

  int? _nivelEstruturalLei(Artigo a) {
    final cabeca = a.numero.trim().toUpperCase();
    if (cabeca.startsWith('PARTE')) return 0;
    if (cabeca.startsWith('LIVRO')) return 1;
    if (cabeca.startsWith('TÍTULO') || cabeca.startsWith('TITULO')) return 2;
    if (cabeca.startsWith('CAPÍTULO') || cabeca.startsWith('CAPITULO')) {
      return 3;
    }
    if (cabeca.startsWith('SUBSEÇÃO') || cabeca.startsWith('SUBSECAO')) {
      return 5;
    }
    if (cabeca.startsWith('SEÇÃO') || cabeca.startsWith('SECAO')) return 4;
    return null;
  }

  // Hierarquia recolhida: Parte, Livro e Título somem atrás do nível
  // mais específico, normalmente o Capítulo. A setinha desse nível
  // expande para cima e revela os ancestrais, sem esconder artigos.
  Map<int, List<int>> _ancestraisHierarquiaLei(
      List<({int indice, Artigo artigo})> entradas) {
    final resultado = <int, List<int>>{};
    var sequencia = <({int indice, int nivel})>[];

    void fecharSequencia() {
      if (sequencia.isEmpty) return;
      final ocultos = <int>{};
      for (var i = 0; i < sequencia.length - 1; i++) {
        if (sequencia[i + 1].nivel > sequencia[i].nivel) {
          ocultos.add(sequencia[i].indice);
        }
      }
      for (var i = 0; i < sequencia.length; i++) {
        if (ocultos.contains(sequencia[i].indice)) continue;
        final ancestrais = <int>[];
        for (var j = i - 1;
            j >= 0 && ocultos.contains(sequencia[j].indice);
            j--) {
          ancestrais.insert(0, sequencia[j].indice);
        }
        if (ancestrais.isNotEmpty) {
          resultado[sequencia[i].indice] = ancestrais;
        }
      }
      sequencia = [];
    }

    for (final entrada in entradas) {
      final nivel = _nivelEstruturalLei(entrada.artigo);
      if (nivel == null) {
        fecharSequencia();
      } else {
        sequencia.add((indice: entrada.indice, nivel: nivel));
      }
    }
    fecharSequencia();
    return resultado;
  }

  // Busca sempre expandida: resultado traz Parte, Livro, Título e
  // Capítulo acima dele, mesmo quando só o artigo casa com o termo.
  List<Artigo> _artigosComHierarquiaBusca(List<Artigo> base, String termo) {
    final correspondentes = <int>{};
    // Alvo normalizado uma vez por lei aberta, nao a cada busca.
    final alvos = _alvosBuscaMemo ??= [
      for (final a in base)
        normalizarBuscaLei('${a.numero} ${a.titulo} ${a.capitulo} ${a.texto}'),
    ];
    for (var i = 0; i < base.length; i++) {
      if (alvos[i].contains(termo)) correspondentes.add(i);
    }
    final incluidos = {...correspondentes};
    final pilha = <({int indice, int nivel})>[];
    for (var i = 0; i < base.length; i++) {
      final nivel = _nivelEstruturalLei(base[i]);
      if (nivel != null) {
        while (pilha.isNotEmpty && pilha.last.nivel >= nivel) {
          pilha.removeLast();
        }
        if (correspondentes.contains(i)) {
          incluidos.addAll(pilha.map((e) => e.indice));
        }
        pilha.add((indice: i, nivel: nivel));
      } else if (correspondentes.contains(i)) {
        incluidos.addAll(pilha.map((e) => e.indice));
      }
    }
    final ordenados = incluidos.toList()..sort();
    return [for (final i in ordenados) base[i]];
  }

  Widget _cabecalhoEstruturalLei(
    Artigo a,
    int indice,
    List<int> ancestrais,
    bool oculto,
    bool expandido,
  ) {
    final descricao = _descricaoEstrutural(a);
    final cabecalho = Padding(
      key: _chavesLinhas.putIfAbsent(indice, () => GlobalKey()),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Column(children: [
        Text(a.numero.toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 15,
                height: 1.25,
                letterSpacing: 3.6,
                fontWeight: FontWeight.w600,
                color: corTituloEstruturalLei)),
        if (descricao.isNotEmpty) ...[
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Text(descricao,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'PlayfairDisplay',
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w400,
                    fontSize: 16,
                    height: 1.375,
                    color: Colors.white.withValues(alpha: .92))),
          ),
        ],
        if (ancestrais.isNotEmpty) ...[
          const SizedBox(height: 8),
          IconButton(
            key: Key('hierarquia-lei-$indice'),
            tooltip:
                expandido ? 'Recolher hierarquia' : 'Mostrar hierarquia acima',
            onPressed: () => setState(() {
              if (expandido) {
                _hierarquiasLeiExpandidas.remove(indice);
              } else {
                _hierarquiasLeiExpandidas.add(indice);
              }
            }),
            style: IconButton.styleFrom(
              backgroundColor: corPrincipal.withValues(alpha: .14),
              side: BorderSide(color: corPrincipal.withValues(alpha: .45)),
              minimumSize: const Size(48, 48),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            icon: AnimatedRotation(
              turns: expandido ? .5 : 0,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: const Icon(Icons.keyboard_arrow_down,
                  size: 22, color: corPrincipalClara),
            ),
          ),
        ],
      ]),
    );
    if (!oculto && ancestrais.isEmpty) return cabecalho;
    return TamanhoMovimentoMotion(
      duracao: const Duration(milliseconds: 260),
      curva: Curves.easeOutCubic,
      alinhamento: Alignment.bottomCenter,
      filho: oculto
          ? SizedBox.shrink(key: ValueKey('hierarquia-oculta-$indice'))
          : KeyedSubtree(
              key: ValueKey('hierarquia-visivel-$indice'), child: cabecalho),
    );
  }

  Widget _linhaArtigoCapitulo(Artigo a, List<Artigo> base,
          [int indice = 99]) =>
      CascataArtigoVacatio(
        indice: indice,
        hover: true,
        child: ReflexoArtigoVacatio(
          ativo: indice < 6,
          child: _linhaArtigoCapituloConteudo(a, base, indice),
        ),
      );

  Widget _linhaArtigoCapituloConteudo(Artigo a, List<Artigo> base, int indice) =>
      Container(
        constraints: const BoxConstraints(minHeight: 84),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF2E3036).withValues(alpha: .7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: .12)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => abrirArtigoFolhaVacatio(context, widget.lei, a, base),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: [
              ReflexoArtigoVacatio(
                ativo: indice < 6,
                raio: 12,
                fracao: .5,
                intensidade: .3,
                child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    corNumeroArtigoFundo1,
                    corNumeroArtigoFundo2,
                  ]),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: corNumeroArtigoBorda),
                ),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(seloArtigoVacatio(a.numero),
                          style: TextStyle(
                              fontSize: 16,
                              height: 1,
                              fontWeight: FontWeight.w600,
                              color: corNumeroArtigoTexto)),
                      const SizedBox(height: 2),
                      Text('ART',
                          style: TextStyle(
                              fontSize: 8,
                              height: 1,
                              letterSpacing: 1.4,
                              fontWeight: FontWeight.w600,
                              color: corNumeroArtigoRotulo)),
                    ]),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: RichText(
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: const TextStyle(
                        fontFamily: 'Barlow',
                        fontSize: 12.5,
                        height: 1.375,
                        fontWeight: FontWeight.w400,
                        color: corMutedTexto),
                    children: [
                      TextSpan(
                          text: rotuloArtigoVacatio(a.numero),
                          style: const TextStyle(
                              fontFamily: 'Barlow',
                              fontWeight: FontWeight.w400,
                              color: corTexto)),
                      const TextSpan(text: '  —  '),
                      TextSpan(text: previaTextoArtigoVacatio(a.texto)),
                    ],
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, size: 14, color: corMutedTexto),
            ]),
          ),
        ),
      );

  Widget _abaCapitulos(List<Artigo> fonte, List<Artigo> base) {
    final grupos = _gruposCapitulos(fonte);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          margemSeguranca, 16, margemSeguranca, 24),
      child: Column(children: [
        for (final grupo in grupos) ...[
          Builder(builder: (context) {
            final rotulo = _rotuloCapitulo(grupo.titulo);
            final temCapitulos = grupo.capitulos
                .any((c) => c.capitulo != grupo.titulo);
            final chaveTitulo = 'titulo__${grupo.titulo}';
            final expandido = _capituloExpandido == chaveTitulo ||
                (_capituloExpandido?.startsWith('${grupo.titulo}__') ??
                    false);
            return Column(children: [
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() =>
                    _capituloExpandido = expandido ? null : chaveTitulo),
                child: Container(
                  height: 124,
                  decoration: BoxDecoration(
                      color: const Color(0xFF2E3036),
                      borderRadius: BorderRadius.circular(16)),
                  clipBehavior: Clip.antiAlias,
                  child: Row(children: [
                    Container(width: 8, color: corPrincipal),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  rotulo.tag.isEmpty
                                      ? rotulo.titulo.toUpperCase()
                                      : rotulo.tag,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 2.2,
                                      color: corTituloEstruturalLei
                                          .withValues(alpha: .95))),
                              if (rotulo.tag.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(rotulo.titulo,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 16,
                                        height: 1.25,
                                        fontWeight: FontWeight.w400,
                                        color: Colors.white)),
                              ],
                              const SizedBox(height: 6),
                              Text(_faixaArtigosGrupo(grupo.capitulos),
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: .4,
                                      color: Color(0xFFF87171))),
                            ]),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: AnimatedRotation(
                        turns: expandido ? .25 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(Icons.chevron_right,
                            size: 24, color: corPrincipal),
                      ),
                    ),
                  ]),
                ),
              ),
              if (expandido)
                Padding(
                  padding: const EdgeInsets.only(left: 16, top: 8),
                  child: Column(children: [
                    if (temCapitulos)
                      for (final cap in grupo.capitulos) ...[
                        Builder(builder: (context) {
                          final r = _rotuloCapitulo(cap.capitulo);
                          final chave = '${grupo.titulo}__${cap.capitulo}';
                          final aberto = _capituloExpandido == chave;
                          return Column(children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => setState(() =>
                                  _capituloExpandido =
                                      aberto ? chaveTitulo : chave),
                              child: Container(
                                height: 104,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                    color: const Color(0xFF2E3036)
                                        .withValues(alpha: .7),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: .1))),
                                child: Row(children: [
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            if (r.tag.isNotEmpty)
                                              Text(r.tag,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                      fontSize: 9,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      letterSpacing: 2,
                                                      color:
                                                          corTituloEstruturalLei
                                                              .withValues(
                                                                  alpha: .9))),
                                            Text(r.titulo,
                                                maxLines: 2,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                    fontSize: 14,
                                                    height: 1.25,
                                                    fontWeight:
                                                        FontWeight.w400,
                                                    color: Colors.white)),
                                            const SizedBox(height: 4),
                                            Text(_faixaArtigos(cap.artigos),
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w400,
                                                    color: Color(0xFFF87171))),
                                          ]),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: AnimatedRotation(
                                      turns: aberto ? .25 : 0,
                                      duration:
                                          const Duration(milliseconds: 200),
                                      child: Icon(Icons.chevron_right,
                                          size: 20, color: corPrincipal),
                                    ),
                                  ),
                                ]),
                              ),
                            ),
                            if (aberto)
                              Padding(
                                padding:
                                    const EdgeInsets.only(left: 12, top: 8),
                                child: _artigosCapituloLimitados(
                                  chave,
                                  cap.artigos,
                                  base,
                                ),
                              ),
                            const SizedBox(height: 8),
                          ]);
                        }),
                      ]
                    else
                      _artigosCapituloLimitados(
                        chaveTitulo,
                        [for (final c in grupo.capitulos) ...c.artigos],
                        base,
                      ),
                  ]),
                ),
              const SizedBox(height: 12),
            ]);
          }),
        ],
      ]),
    );
  }

  void _abrirBuscaLocalLei(List<Artigo> base) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Fechar busca',
      barrierColor: Colors.black.withValues(alpha: .8),
      transitionDuration: const Duration(milliseconds: 260),
      // Sem desfoque de fundo de tela cheia, igual as outras
      // buscas: a barreira preta ja esconde o fundo e o
      // desfoque custava a tela inteira por quadro.
      pageBuilder: (context, _, __) => TelaBuscaLeiAberta(
          lei: widget.lei, artigos: base, recentes: _recentes),
      transitionBuilder: (context, animacao, _, filho) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
            .animate(CurvedAnimation(
                parent: animacao, curve: const Cubic(.32, .72, 0, 1))),
        child: filho,
      ),
    );
  }

  Widget _botaoPainelLei(IconData icone, String dica, VoidCallback aoTocar) =>
      InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: aoTocar,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: .65),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: .25)),
          ),
          child: Icon(icone, color: Colors.white, size: 24),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final base = _baseLeiAtual;
    final termo = normalizarBuscaLei(_busca);
    final artigosBusca =
        termo.isEmpty ? base : _artigosComHierarquiaBusca(base, termo);
    // Favoritos da lei: so os artigos que a pessoa favoritou nesta
    // lei, mesma chave nome-numero do coracao da folha. Sem este
    // filtro a aba mostrava o aviso vazio e, embaixo, a lista
    // inteira, entao o favoritado nunca aparecia como favorito.
    // Derivados da lei memoizados pela identidade da lista: build
    // de rolagem, favorito ou fonte nao recalcula indice,
    // hierarquia, favoritos e contagem da lei inteira.
    if (!identical(_baseMemo, base)) {
      _baseMemo = base;
      _indiceMemo = {};
      _totalNumeradosMemo = 0;
      for (var i = 0; i < base.length; i++) {
        _indiceMemo!.putIfAbsent(base[i], () => i);
        if (base[i].numero.startsWith('Art.')) _totalNumeradosMemo++;
      }
      _ancestraisMemo = _ancestraisHierarquiaLei([
        for (var i = 0; i < base.length; i++) (indice: i, artigo: base[i])
      ]);
      _favoritosMemoSet = null;
      _alvosBuscaMemo = null;
    }
    if (!identical(_favoritosMemoSet, _favoritos)) {
      _favoritosMemoSet = _favoritos;
      _favoritosMemo = {
        for (final a in base)
          if (a.numero.startsWith('Art.') &&
              _favoritos.contains('${widget.lei.nome}-${a.numero}'))
            a,
      };
    }
    final favoritosLei = _favoritosMemo!;
    final artigos = _abaLei == 'Favoritos'
        ? artigosBusca.where(favoritosLei.contains).toList()
        : artigosBusca;
    final artigosFiltrados = artigos;
    final artigosVisiveis = artigosFiltrados.take(_limiteArtigos).toList();
    final indicePorArtigo = _indiceMemo!;
    int indiceDe(Artigo a) => indicePorArtigo[a] ?? 0;
    final ancestraisHierarquiaLei =
        termo.isEmpty ? _ancestraisMemo! : const <int, List<int>>{};
    final indicesAncestraisOcultos = <int>{
      for (final entrada in ancestraisHierarquiaLei.entries)
        if (!_hierarquiasLeiExpandidas.contains(entrada.key)) ...entrada.value
    };
    final larguraTela = MediaQuery.sizeOf(context).width;
    final desktopLei = larguraTela >= 1024;
    final mostrarArtigosLei = _abaLei != 'Ementa' &&
        !(artigos.isEmpty && _abaLei != 'Favoritos') &&
        _abaLei != 'Capítulos';
    // Preguicoso por artigo: antes um ListView com Column de
    // milhares de filhos, crescendo 60 a cada rolagem e
    // remontando tudo. Agora cabecalho em caixa e artigos em
    // SliverList, so o perto da tela existe.
    final conteudoLei = CustomScrollView(
      controller: _rolagemLei,
      physics: const AlwaysScrollableScrollPhysics(),
      cacheExtent: 600,
      slivers: [
        SliverToBoxAdapter(
          child: Column(children: [
        // Painel e busca sobre fundo cinza unico: os cantos
        // arredondados do painel mostram o cinza da busca, sem
        // faixa preta e sem margin negativa.
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1B1B1F), Color(0xFF242429)],
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            const Positioned.fill(child: BrilhoAmbiente(prata: true)),
            Column(children: [
            // Painel hero da lei, convertido elemento por elemento de
            // CategoriaLegislacao: capa com imagem da lei no R2, altura 250,
            // cantos inferiores 32, sigla grande, nome, descricao, Planalto
            // no topo direito e Favoritos, Anotacoes e Novidades na base.
            Container(
              height: alturaPainelImagemEstudos(context),
              decoration: const BoxDecoration(
                color: Color(0xFF050505),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(children: [
                // Capa empacotada igual ao real, instantanea sem rede
                Positioned.fill(
                  child: CapaLeiVacatio(leiId: widget.lei.id, desktop: desktopLei),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        // Regra 288: painel da lei aberta na mesma cor
                        // do icone dela no Dia a Dia. O veu nasce da
                        // cor da lei escurecida, nunca de cor solta,
                        // e a capa segue visivel a direita.
                        colors: [
                          shadeVacatio(widget.lei.cor, -.58)
                              .withValues(alpha: .92),
                          shadeVacatio(widget.lei.cor, -.45)
                              .withValues(alpha: .72),
                          widget.lei.cor.withValues(alpha: .30),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child:
                      BrilhoAmbiente(corDestaque: widget.lei.cor,
                          veuLeitura: true,
                          protegerTituloEsquerda: true),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 120,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          widget.lei.cor.withValues(alpha: 0),
                          widget.lei.cor.withValues(alpha: .88),
                        ],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 16, 24),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            BotaoVoltarEstudos(onPressed: () => Navigator.pop(context)),
                            const Spacer(),
                            if (widget.lei.urlPlanalto.isNotEmpty)
                              _botaoPainelLei(
                                  Icons.open_in_new, 'Texto Oficial no Planalto',
                                  () async {
                                final uri =
                                    Uri.tryParse(widget.lei.urlPlanalto);
                                if (uri == null) return;
                                final abriu = await launchUrl(
                                  uri,
                                  mode: kIsWeb
                                      ? LaunchMode.platformDefault
                                      : LaunchMode.inAppBrowserView,
                                );
                                if (!abriu && context.mounted) {
                                  await Clipboard.setData(ClipboardData(
                                      text: widget.lei.urlPlanalto));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Não foi possível abrir. Endereço copiado.')));
                                }
                              }),
                          ]),
                          const Spacer(),
                          SizedBox(
                            width: 230,
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(widget.lei.sigla.toUpperCase(),
                                      style: const TextStyle(
                                          fontFamily: 'PlusJakartaSans',
                                          fontSize: 36,
                                          height: 1,
                                          letterSpacing: 3,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white)),
                                  const SizedBox(height: 6),
                                  Text(widget.lei.nome.toUpperCase(),
                                      style: TextStyle(
                                          fontSize: 14,
                                          height: 1.25,
                                          letterSpacing: .6,
                                          fontWeight: FontWeight.w600,
                                          color:
                                              Colors.white.withValues(alpha: .9))),
                                  if (widget.lei.descricao.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(descricaoNumeroAnoLei(widget.lei),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontSize: 11,
                                            height: 1.3,
                                            color: Colors.white
                                                .withValues(alpha: .75))),
                                  ],
                                ]),
                          ),
                        ]),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 20,
                  child: Row(children: [
                    _botaoPainelLei(Icons.favorite_border, 'Artigos Favoritos', () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const TelaItensContaVacatio(
                                  tipo: TipoItemMeuEspaco.favorito)));
                    }),
                    const SizedBox(width: 10),
                    _botaoPainelLei(Icons.sticky_note_2_outlined, 'Anotações', () {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Abra um artigo e toque em Anotações.')));
                    }),
                    const SizedBox(width: 10),
                    _botaoPainelLei(Icons.history, 'Novidades e Alterações', () {
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const TelaRadar()));
                    }),
                  ]),
                ),
              ]),
            ),
            // Faixa grafite clara da busca, contorno redondo seguindo
            // o painel, brilho prata subindo por tras do conteudo.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  margemSeguranca, 14, margemSeguranca, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Barra igual ao real: e botao, clicar abre a busca
                // local da lei com buraco negro, nao filtra inline.
                Material(
                  color: Colors.black.withValues(alpha: .75),
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    key: const Key('barra-busca-lei'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _abrirBuscaLocalLei(base),
                    child: Container(
                      height: 56,
                      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: .15))),
                      child: Row(children: [
                        const Icon(Icons.search,
                            color: corPrincipal, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('Digite lei, artigo ou tema...',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white.withValues(alpha: .75))),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE61942), Color(0xFFB81234)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'PESQUISAR',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
                if (_recentes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 30,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(right: 8, top: 7),
                          child: Text('Recentes:',
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: .8,
                                  color: Color(0xFF9E9E9E))),
                        ),
                        for (final numero in _recentes.take(15))
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () {
                                final achado = base.where((a) =>
                                    rotuloArtigoVacatio(a.numero) ==
                                    rotuloArtigoVacatio(numero));
                                if (achado.isNotEmpty) {
                                  abrirArtigoFolhaVacatio(
                                      context, widget.lei, achado.first, base);
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: corPrincipal,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(rotuloArtigoVacatio(numero),
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w400,
                                        color: Colors.white)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                ]),
            ),
              ]),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
              margemSeguranca, 14, margemSeguranca, 0),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFF2E3036),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: .10)),
            ),
            child: Row(children: [
              for (final aba in const ['Artigos', 'Capítulos', 'Favoritos'])
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () {
                      setState(() => _abaLei = aba);
                      // Relê os favoritos ao abrir a aba: favoritar
                      // na folha e voltar nao pode mostrar lista velha.
                      if (aba == 'Favoritos') _recarregarFavoritos();
                    },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 40),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: _abaLei == aba
                            ? corPrincipal
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                                aba == 'Capítulos'
                                    ? Icons.menu_book_outlined
                                    : aba == 'Favoritos'
                                        ? Icons.favorite_border
                                        : Icons.description_outlined,
                                size: 14,
                                color: _abaLei == aba
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: .72)),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                  aba == 'Artigos'
                                      ? 'Artigos (${base.length})'
                                      : aba == 'Favoritos'
                                          ? 'Favoritos (${favoritosLei.length})'
                                          : aba,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                      color: _abaLei == aba
                                          ? Colors.white
                                          : Colors.white
                                              .withValues(alpha: .72))),
                            ),
                          ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        if (_carregandoBanco)
          const Padding(
            padding:
                EdgeInsets.fromLTRB(margemSeguranca, 14, margemSeguranca, 0),
            child: LinearProgressIndicator(color: corPrincipal),
          ),
        if (_abaLei == 'Favoritos' && artigos.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
                margemSeguranca, 24, margemSeguranca, 24),
            child: Column(
              children: [
                Icon(Icons.favorite_border,
                    size: 36, color: Colors.white.withValues(alpha: 0.45)),
                const SizedBox(height: 10),
                Text(
                  'Seus artigos favoritos de ${widget.lei.sigla} aparecem aqui.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Abra um artigo e toque no coração para salvar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ),
          ),
        if (_abaLei == 'Ementa')
          Padding(
            padding: const EdgeInsets.fromLTRB(
                margemSeguranca, 16, margemSeguranca, 24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.lei.nome,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Text(descricaoNumeroAnoLei(widget.lei),
                          style: const TextStyle(height: 1.55)),
                      const SizedBox(height: 12),
                      Text(
                          '$_totalNumeradosMemo artigos numerados carregados do banco, com capítulos e busca nesta lei.',
                          style: const TextStyle(color: corMutedTexto)),
                    ]),
              ),
            ),
          )
        else if (artigos.isEmpty && _abaLei != 'Favoritos')
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              Text(
                  _erroBanco ??
                      (_busca.isNotEmpty
                          ? 'Nenhum artigo nesta lei com esse termo.'
                          : _carregandoBanco
                              ? 'Carregando artigos desta lei...'
                              : 'Nenhum artigo encontrado para esta lei agora.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: corMutedTexto)),
              if (_erroBanco != null) ...[
                const SizedBox(height: 12),
                FilledButton(
                    onPressed: _carregarBanco,
                    child: const Text('Tentar de novo')),
              ],
            ]),
          )
        else if (_abaLei == 'Capítulos')
          _abaCapitulos(termo.isEmpty ? base : artigos, base)
          ]),
        ),
        if (mostrarArtigosLei)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                margemSeguranca, 16, margemSeguranca, 24),
            sliver: SliverList.builder(
              itemCount: artigosVisiveis.length,
              itemBuilder: (context, posicao) {
                final a = artigosVisiveis[posicao];
                return Column(children: [

                if (!a.numero.startsWith('Art.'))
                  CascataArtigoVacatio(
                    indice: posicao,
                    child: _cabecalhoEstruturalLei(
                    a,
                    indiceDe(a),
                    ancestraisHierarquiaLei[indiceDe(a)] ?? const [],
                    indicesAncestraisOcultos.contains(indiceDe(a)),
                      _hierarquiasLeiExpandidas.contains(indiceDe(a)),
                    ),
                  )
                else
                  CascataArtigoVacatio(
                    indice: posicao,
                    hover: true,
                    child: ReflexoArtigoVacatio(
                      ativo: posicao < 6,
                      child: Container(
                    key: _chavesLinhas.putIfAbsent(
                        indiceDe(a), () => GlobalKey()),
                    constraints: const BoxConstraints(minHeight: 84),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E3036).withValues(alpha: .7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: .12)),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () async {
                        final prefs = await SharedPreferences.getInstance();
                        final chave = 'recentes_${widget.lei.id}';
                        final lista = [
                          a.numero,
                          ...(prefs.getStringList(chave) ?? const <String>[])
                              .where((n) => n != a.numero),
                        ].take(10).toList();
                        await prefs.setStringList(chave, lista);
                        unawaited(registrarRecenteVacatio(widget.lei, a));
                        if (mounted) setState(() => _recentes = lista);
                        if (!context.mounted) return;
                        await abrirArtigoFolhaVacatio(
                            context, widget.lei, a, base);
                        _recarregarFavoritos();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Column(children: [
                                ReflexoArtigoVacatio(
                                  ativo: posicao < 6,
                                  raio: 12,
                                  fracao: .5,
                                  intensidade: .3,
                                  child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        corNumeroArtigoFundo1,
                                        corNumeroArtigoFundo2,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: corNumeroArtigoBorda),
                                  ),
                                  child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(seloArtigoVacatio(a.numero),
                                            style: TextStyle(
                                                fontSize: 16,
                                                height: 1,
                                                fontWeight: FontWeight.w400,
                                                color: corNumeroArtigoTexto)),
                                        const SizedBox(height: 2),
                                        Text('ART',
                                            style: TextStyle(
                                                fontSize: 8,
                                                height: 1,
                                                letterSpacing: 1.4,
                                                fontWeight: FontWeight.w600,
                                                color: corNumeroArtigoRotulo)),
                                      ]),
                                  ),
                                ),
                                if (_favoritos.contains(
                                    '${widget.lei.nome}-${a.numero}')) ...[
                                  const SizedBox(height: 4),
                                  const Icon(Icons.favorite,
                                      size: 12, color: Color(0xFFFB7185)),
                                ],
                              ]),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: RichText(
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    text: TextSpan(
                                      style: TextStyle(
                                          fontFamily: 'Barlow',
                                          fontSize: desktopLei ? 14 : 12.5,
                                          height: desktopLei ? 1.625 : 1.375,
                                          fontWeight: FontWeight.w400,
                                          color: corMutedTexto),
                                      children: [
                                        TextSpan(
                                            text: rotuloArtigoVacatio(a.numero),
                                            style: const TextStyle(
                                                fontFamily: 'Barlow',
                                                fontWeight: FontWeight.w400,
                                                color: corTexto)),
                                        const TextSpan(text: '  —  '),
                                        TextSpan(
                                            text: previaTextoArtigoVacatio(
                                                a.texto)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Align(
                                alignment: Alignment.topCenter,
                                child: Icon(Icons.chevron_right,
                                    size: 14, color: corMutedTexto),
                              ),
                            ]),
                      ),
                    ),
                      ),
                    ),
                  ),
                if (!indicesAncestraisOcultos.contains(indiceDe(a)))
                  const SizedBox(height: 12),
                ]);
              },
            ),
          ),
        if (mostrarArtigosLei && artigos.length > artigosVisiveis.length)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  margemSeguranca, 0, margemSeguranca, 24),
              child: FilledButton(
                onPressed: () => setState(() => _limiteArtigos += 100),
                child: Text(
                    'Mostrar mais artigos (${artigosVisiveis.length} de ${artigos.length})'),
              ),
            ),
          ),
      ],
    );
    // Busca flutuante no topo e voltar ao topo embaixo, iguais ao
    // real em posicao, tamanho, cor e animacao.
    final conteudoComFlutuantes = Stack(children: [
      conteudoLei,
      Positioned(
        top: desktopLei ? 62 : 10,
        left: 16,
        right: 16,
        child: IgnorePointer(
          ignoring: !_mostrarBuscaFlutuanteLei,
          child: AnimatedOpacity(
            opacity: _mostrarBuscaFlutuanteLei ? 1 : 0,
            duration: const Duration(milliseconds: 150),
            child: AnimatedSlide(
              offset: _mostrarBuscaFlutuanteLei
                  ? Offset.zero
                  : const Offset(0, -.18),
              duration: const Duration(milliseconds: 150),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 576),
                  child: Material(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(999),
                    elevation: 12,
                    child: InkWell(
                      key: const Key('busca-flutuante-lei'),
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => _abrirBuscaLocalLei(base),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: .3)),
                        ),
                        child: Row(children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                                color: corPrincipal, shape: BoxShape.circle),
                            child: const Icon(Icons.search,
                                color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text('Pesquisar artigo, inciso ou tema...',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    color:
                                        Colors.white.withValues(alpha: .9))),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        right: desktopLei ? 24 : 16,
        bottom: desktopLei ? 80 : 96,
        child: IgnorePointer(
          ignoring: !_mostrarVoltarTopoLei,
          child: AnimatedOpacity(
            opacity: _mostrarVoltarTopoLei ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            child: AnimatedSlide(
              offset:
                  _mostrarVoltarTopoLei ? Offset.zero : const Offset(0, .25),
              duration: const Duration(milliseconds: 300),
              child: Material(
                color: corPrincipal,
                shape: CircleBorder(
                    side: BorderSide(
                        color: Colors.white.withValues(alpha: .25))),
                elevation: 10,
                child: InkWell(
                  key: const Key('voltar-topo-lei'),
                  customBorder: const CircleBorder(),
                  onTap: () => _rolagemLei.animateTo(0,
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeOutCubic),
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.arrow_upward,
                        color: Colors.white, size: 20),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
    if (!desktopLei) return Scaffold(body: conteudoComFlutuantes);
    // Desktop igual ao Vacatio real: titulos e capitulos na esquerda
    // inteira, trilha fina no topo da coluna principal.
    return Scaffold(
      body: Row(children: [
        PainelTitulosLei(
            base: base,
            corLei: corPrincipal,
            largura: larguraTela >= 1280 ? 360 : 340,
            onIr: _irParaIndice),
        Expanded(
          child: Column(children: [
            Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              decoration: const BoxDecoration(
                color: corFundo,
                border: Border(bottom: BorderSide(color: Color(0x12FFFFFF))),
              ),
              child: Row(children: [
                TextButton(
                    onPressed: () =>
                        Navigator.popUntil(context, (r) => r.isFirst),
                    child: const Text('Início')),
                const Icon(Icons.chevron_right, size: 16, color: corMutedTexto),
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Leis')),
                const Icon(Icons.chevron_right, size: 16, color: corMutedTexto),
                Expanded(
                  child: Text(widget.lei.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontFamily: 'Barlow',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ),
                FilledButton.icon(
                  onPressed: () =>
                      Navigator.popUntil(context, (r) => r.isFirst),
                  icon: const Icon(Icons.home_outlined, size: 16),
                  label: const Text('Voltar para o início'),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 16)),
                ),
              ]),
            ),
            Expanded(child: conteudoComFlutuantes),
          ]),
        ),
      ]),
    );
  }
}

/// Menu lateral igual ao SideMenu real do Vacatio
/// (components/vademecum/SideMenu.tsx): cartão de perfil, Perfil,
/// Planos amarelo com selo Pro, Avaliar o app, Conta com Suporte,
/// Admin só para admin, Sistema com Sobre o App e Atualizações,
/// Sair e rodapé. Sem grupo Funções, que não existe no real.
const emailsAdminVacatio = <String>{
  'wn7corporation@gmail.com',
  'wn7juridico@gmail.com',
};

bool emailAdminVacatio(String? email) =>
    email != null && emailsAdminVacatio.contains(email.trim().toLowerCase());
