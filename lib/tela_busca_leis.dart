import 'dart:math' as math;
import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'motion_navegacao_estudos.dart';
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




// Regra 705 B: dados de busca de cada lei pre-normalizados
// uma vez, alvo, sigla, nome e categoria. Antes cada tecla
// normalizava as 138 leis e a ordenacao normalizava sigla e
// nome de novo a cada comparacao.
final _buscaLeiPreNormalizadaCache =
    <Lei, ({String alvo, String sigla, String nome, String categoria})>{};

({String alvo, String sigla, String nome, String categoria})
    _buscaLeiPreNormalizada(Lei lei) =>
        _buscaLeiPreNormalizadaCache.putIfAbsent(
          lei,
          () => (
            alvo: normalizarBuscaLei(
              '${lei.nome} ${lei.sigla} ${lei.descricao} ${lei.tags.join(' ')}',
            ),
            sigla: normalizarBuscaLei(lei.sigla),
            nome: normalizarBuscaLei(lei.nome),
            categoria: categoriaCatalogoLei(lei),
          ),
        );

final _leiBuscaPorId = <String, Lei>{
  for (final lei in catalogoInicial) lei.id: lei,
};

/// Mesma regra de leiCasaBusca, com termos ja normalizados
/// uma vez por busca e alvo pronto em cache.
bool _leiCasaTermosBusca(Lei lei, List<String> termos) {
  if (termos.isEmpty) return true;
  final alvo = _buscaLeiPreNormalizada(lei).alvo;
  return termos.every(alvo.contains);
}

/// Sigla exata primeiro e nome comecando pelo termo depois,
/// mesma ordem de antes, com posto calculado uma vez por lei
/// e desempate pela posicao original.
List<Lei> _ordenarLeisBusca(List<Lei> leis, String termo) {
  final comPosto = <(int, int, Lei)>[
    for (var i = 0; i < leis.length; i++)
      (
        (_buscaLeiPreNormalizada(leis[i]).sigla == termo ? 0 : 2) +
            (_buscaLeiPreNormalizada(leis[i]).nome.startsWith(termo)
                ? 0
                : 1),
        i,
        leis[i],
      ),
  ]..sort((a, b) {
      final posto = a.$1 - b.$1;
      return posto != 0 ? posto : a.$2 - b.$2;
    });
  return [for (final item in comPosto) item.$3];
}

class TelaBuscaLeis extends StatefulWidget {
  const TelaBuscaLeis({super.key, this.buscaInicial = ''});

  /// Igual ao parametro q da rota /buscar do real, usado pelo
  /// Compartilhado: abre ja buscando a palavra-chave recebida.
  final String buscaInicial;
  @override
  State<TelaBuscaLeis> createState() => _TelaBuscaLeisState();
}

class _TelaBuscaLeisState extends State<TelaBuscaLeis> {
  String _busca = '';
  String _modo = 'numero';
  bool _numeroEnviado = false;
  final _campoBusca = TextEditingController();
  Timer? _debounceBusca;

  @override
  void initState() {
    super.initState();
    if (widget.buscaInicial.isNotEmpty) {
      _busca = widget.buscaInicial;
      _modo = 'palavra';
      _campoBusca.text = widget.buscaInicial;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _buscarArtigosEmbutidos());
    }
  }

  @override
  void dispose() {
    _debounceBusca?.cancel();
    _campoBusca.dispose();
    super.dispose();
  }

  void _agendarBuscaArtigos() {
    _debounceBusca?.cancel();
    if (_modo == 'lei') {
      if (_resultadosArtigos.isNotEmpty || _buscandoArtigos) {
        setState(() {
          _resultadosArtigos = const [];
          _buscandoArtigos = false;
        });
      }
      return;
    }
    final termo = normalizarBuscaLei(_busca);
    if (termo.length < 2 && _modo != 'numero') {
      if (_resultadosArtigos.isNotEmpty || _buscandoArtigos) {
        setState(() {
          _resultadosArtigos = const [];
          _buscandoArtigos = false;
        });
      }
      return;
    }
    _debounceBusca = Timer(const Duration(milliseconds: 220), () {
      if (mounted) _buscarArtigosEmbutidos();
    });
  }

  int _prioridadeLeiBuscaNumero(Lei lei) {
    const principais = [
      'cf88',
      'cp',
      'cpp',
      'cc',
      'cpc',
      'cdc',
      'clt',
      'ctn',
      'ctb',
      'eca',
      'lep',
    ];
    final idx = principais.indexOf(lei.id);
    if (idx != -1) return idx;
    switch (categoriaCatalogoLei(lei)) {
      case 'Constituições':
        return 20;
      case 'Códigos':
        return 21;
      case 'Estatutos':
        return 22;
      case 'Leis Penais':
        return 23;
      case 'Leis Especiais':
        return 24;
      default:
        return 30;
    }
  }
  String _categoria = 'Todos';
  List<(Lei, Artigo)> _resultadosArtigos = const [];
  bool _buscandoArtigos = false;
  int _tokenBusca = 0;
  static const _categorias = [
    'Todos',
    'Constituições',
    'Códigos',
    'Estatutos',
    'Leis Penais',
    'Leis Especiais',
    'Ordinárias',
    'Complementares',
    'Decretos',
    'Decretos-Leis',
    'OAB',
  ];
  static const _categoriasNumero = [
    'Todos',
    'Códigos',
    'Estatutos',
    'Leis Especiais',
    'Constituições',
  ];

  List<Lei> get _leis {
    final termo = normalizarBuscaLei(_busca);
    final termos =
        termo.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final lista = [
      for (final lei in catalogoInicial)
        if (_leiCasaTermosBusca(lei, termos) &&
            (_categoria == 'Todos' ||
                _buscaLeiPreNormalizada(lei).categoria == _categoria))
          lei,
    ];
    return _ordenarLeisBusca(lista, termo);
  }

  bool _artigoNaCategoria((Lei, Artigo) item, String categoria) {
    if (categoria == 'Todos') return true;
    final categoriaLei = _buscaLeiPreNormalizada(item.$1).categoria;
    if (_modo == 'numero' && categoria == 'Leis Especiais') {
      return categoriaLei != 'Constituições' &&
          categoriaLei != 'Códigos' &&
          categoriaLei != 'Estatutos';
    }
    return categoriaLei == categoria;
  }

  // Regra 705 B: contagens das categorias em uma passagem
  // pelos resultados. Antes cada chip varria os ate 300
  // resultados de novo a cada build.
  Map<String, int> get _contagensCategoriasNumero {
    final contagens = {for (final c in _categoriasNumero) c: 0};
    for (final item in _resultadosArtigos) {
      contagens['Todos'] = contagens['Todos']! + 1;
      final categoriaLei = _buscaLeiPreNormalizada(item.$1).categoria;
      final chave = categoriaLei == 'Constituições' ||
              categoriaLei == 'Códigos' ||
              categoriaLei == 'Estatutos'
          ? categoriaLei
          : 'Leis Especiais';
      contagens[chave] = contagens[chave]! + 1;
    }
    return contagens;
  }

  List<(Lei, Artigo)> get _artigos => _resultadosArtigos
      .where((item) => _artigoNaCategoria(item, _categoria))
      .toList();

  static Map<String, Lei>? _leiPorSlugBanco;

  Lei? _leiDoSlugBanco(String slug) {
    final mapa = _leiPorSlugBanco ??= {
      for (final lei in catalogoInicial)
        slugBancoLeiEstudos(lei.id, tabela: lei.tabela): lei,
    };
    return mapa[slug];
  }

  /// Busca de artigo no servidor pelo indice, sem baixar lei
  /// nenhuma. Antes carregarTodas baixava o texto integral das
  /// 168 leis e varria linha por linha a cada busca, o mesmo
  /// erro das Pilulas da regra 673. Sem rede, a reserva procura
  /// so nas leis ja abertas nesta sessao.
  Future<void> _buscarArtigosEmbutidos() async {
    final termo = normalizarBuscaLei(_busca);
    final token = ++_tokenBusca;
    if (termo.length < 2 && _modo != 'numero') {
      setState(() {
        _resultadosArtigos = const [];
        _buscandoArtigos = false;
      });
      return;
    }
    setState(() => _buscandoArtigos = true);
    final numeroAlvo =
        termo.replaceAll('art', '').replaceAll('.', '').trim();
    bool numeroCasa(String numero) =>
        normalizarBuscaLei(numero.replaceAll('Art.', ''))
            .replaceAll('.', '')
            .trim() ==
        numeroAlvo;
    try {
      final achados = await buscarArtigosBuscaEstudos(
        _modo == 'numero' ? numeroAlvo : _busca.trim(),
        limite: _modo == 'numero' ? 300 : 80,
      );
      if (!mounted || token != _tokenBusca) return;
      final saida = <(Lei, Artigo)>[
        for (final item in achados)
          if (_modo != 'numero' || numeroCasa(item.numero))
            if (_leiDoSlugBanco(item.leiSlug) case final lei?)
              (
                lei,
                Artigo('Art. ${item.numero}', item.titulo, item.trecho),
              ),
      ];
      if (_modo == 'numero') {
        // Ordena pelas principais leis primeiro, mantendo a ordem
        // do servidor como desempate estavel.
        final ordem = <(Lei, Artigo), int>{
          for (var i = 0; i < saida.length; i++) saida[i]: i,
        };
        saida.sort((a, b) {
          final peso = _prioridadeLeiBuscaNumero(a.$1) -
              _prioridadeLeiBuscaNumero(b.$1);
          return peso != 0 ? peso : ordem[a]! - ordem[b]!;
        });
      }
      if (mounted && token == _tokenBusca) {
        setState(() {
          _resultadosArtigos = saida;
          _buscandoArtigos = false;
        });
      }
    } catch (_) {
      // Sem rede ou sem indice: reserva so no ja aberto, sem
      // baixar o catalogo inteiro para procurar.
      try {
        final abertas = await LeisEmbutidas.carregadasEmMemoria();
        if (!mounted || token != _tokenBusca) return;
        final saida = <(Lei, Artigo)>[];
        for (final lei in catalogoInicial) {
          for (final a in abertas[lei.id] ?? const <Artigo>[]) {
            if (!a.numero.startsWith('Art.')) continue;
            final casa = _modo == 'numero'
                ? numeroCasa(a.numero)
                : normalizarBuscaLei('${a.numero} ${a.titulo} ${a.texto}')
                    .contains(termo);
            if (casa) saida.add((lei, a));
            if (saida.length >= 80 && _modo != 'numero') break;
          }
          if (saida.length >= 80 && _modo != 'numero') break;
        }
        if (mounted && token == _tokenBusca) {
          setState(() {
            _resultadosArtigos = saida;
            _buscandoArtigos = false;
          });
        }
      } catch (_) {
        if (mounted && token == _tokenBusca) {
          setState(() => _buscandoArtigos = false);
        }
      }
    }
  }

  String get _numeroFormatado {
    final d = _busca.trim();
    if (d.isEmpty) return '';
    final n = int.tryParse(d);
    return n != null && n >= 1 && n <= 9 ? '$dº' : d;
  }

  bool get _mostrarBuracoNegro =>
      !(_modo == 'numero' && _numeroEnviado) &&
      !(_modo != 'numero' && _busca.isNotEmpty);

  void _trocarModo(String id) {
    if (id == _modo) return;
    _debounceBusca?.cancel();
    FocusScope.of(context).unfocus();
    setState(() {
      _modo = id;
      _busca = '';
      _campoBusca.clear();
      _numeroEnviado = false;
      _categoria = 'Todos';
      _resultadosArtigos = const [];
      _buscandoArtigos = false;
    });
  }

  void _abrirLei(Lei lei) {
    final navegador = Navigator.of(context);
    navegador.pop();
    navegador.push(
        MaterialPageRoute(builder: (_) => TelaLeiAberta(lei: lei)));
  }

  @override
  Widget build(BuildContext context) {
    final leis = _modo == 'numero' ? const <Lei>[] : _leis;
    final artigos = _artigos;
    final tamanho = MediaQuery.sizeOf(context);
    final desktop = tamanho.width >= 1024;
    final compacto = tamanho.width < 600;
    final teclado = MediaQuery.viewInsetsOf(context).bottom;
    final topoSeguro = MediaQuery.paddingOf(context).top;
    final titulo = _modo == 'numero'
        ? 'Digite um número'
        : _modo == 'lei'
            ? 'Pesquisar lei'
            : 'Palavra-chave';
    final subtitulo = _modo == 'numero'
        ? 'Artigo em qualquer lei'
        : _modo == 'lei'
            ? 'A lei em si, por nome, sigla ou número'
            : 'Artigos sobre o termo, por peso';
    final categoriasVisiveis =
        _modo == 'numero' ? _categoriasNumero : _categorias;
    final mostrarCategorias = (_modo == 'numero' && _numeroEnviado) ||
        (_modo != 'numero' && _busca.isNotEmpty);
    // Contagens em uma passagem, uma vez por build.
    final contagensCategorias =
        _modo == 'numero' ? _contagensCategoriasNumero : const <String, int>{};

    final cabecalho = Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1F0207), Color(0xFF4A0512), Color(0xFF7A071C)],
        ),
        boxShadow: [
          BoxShadow(
              color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 6))
        ],
      ),
      child: Column(children: [
        Container(
          width: 40,
          height: 6,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .3),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(height: 10),
        Builder(builder: (context) {
          final botaoFechar = InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () {
              FocusScope.of(context).unfocus();
              Navigator.of(context).maybePop();
            },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .25),
                shape: BoxShape.circle,
                border:
                    Border.all(color: Colors.white.withValues(alpha: .2)),
              ),
              child: const Icon(Icons.keyboard_arrow_down,
                  size: 24, color: Colors.white),
            ),
          );
          final blocoTitulo = Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: Colors.white)),
                Text(subtitulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: .65))),
              ],
            ),
          );
          final seletorModos = Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .35),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: .15)),
            ),
            child: Row(
                mainAxisSize: compacto ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  for (final (id, rotulo, icone) in const [
                    ('numero', 'Número', Icons.tag),
                    ('lei', 'Lei', Icons.bookmark_border),
                    ('palavra', 'Palavra-chave', Icons.text_fields),
                  ])
                    if (compacto)
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _trocarModo(id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 8),
                            decoration: BoxDecoration(
                              color: _modo == id
                                  ? Colors.white
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(icone,
                                      size: 14,
                                      color: _modo == id
                                          ? Colors.black
                                          : Colors.white
                                              .withValues(alpha: .75)),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(rotulo,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w400,
                                            color: _modo == id
                                                ? Colors.black
                                                : Colors.white
                                                    .withValues(alpha: .75))),
                                  ),
                                ]),
                          ),
                        ),
                      )
                    else
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => _trocarModo(id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color:
                                _modo == id ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(icone,
                                size: 14,
                                color: _modo == id
                                    ? Colors.black
                                    : Colors.white.withValues(alpha: .75)),
                            const SizedBox(width: 4),
                            Text(rotulo,
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w400,
                                    color: _modo == id
                                        ? Colors.black
                                        : Colors.white.withValues(alpha: .75))),
                          ]),
                        ),
                      ),
                ]),
          );
          if (compacto) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  botaoFechar,
                  const SizedBox(width: 10),
                  blocoTitulo,
                ]),
                const SizedBox(height: 10),
                seletorModos,
              ],
            );
          }
          return Row(children: [
            botaoFechar,
            const SizedBox(width: 10),
            blocoTitulo,
            const SizedBox(width: 10),
            seletorModos,
          ]);
        }),
        if (mostrarCategorias) ...[
          const SizedBox(height: 10),
          Container(
            height: 38,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .25),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: .15)),
            ),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categoriasVisiveis.length,
              separatorBuilder: (_, __) => const SizedBox(width: 4),
              itemBuilder: (context, i) {
                final c = categoriasVisiveis[i];
                final ativa = _categoria == c;
                final rotulo = _modo == 'numero'
                    ? '${c.toUpperCase()} (${contagensCategorias[c] ?? 0})'
                    : c.toUpperCase();
                return Semantics(
                  button: true,
                  selected: ativa,
                  label: 'Mostrar $c',
                  child: InkWell(
                    key: ValueKey(
                        'busca-categoria-${normalizarBuscaLei(c).replaceAll(' ', '-')}'),
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => setState(() => _categoria = c),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: ativa ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(rotulo,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: ativa
                                  ? Colors.black
                                  : Colors.white.withValues(alpha: .8))),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ]),
    );

    Widget iconeLei(Lei lei) => Semantics(
          label: 'Ícone de ${lei.nome}',
          child: Container(
            key: ValueKey('busca-lei-icone-${lei.id}'),
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: lei.cor.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: lei.cor.withValues(alpha: .38)),
            ),
            child: Icon(iconeLeiBusca(lei), size: 27, color: lei.cor),
          ),
        );

    Widget cartaoArtigo(Lei lei, Artigo artigo) => InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            // So a lei do resultado tocado abre, nunca todas. O
            // resultado da busca traz trecho, a folha recebe o
            // artigo integral da lei carregada.
            final artigos = await LeisEmbutidas.carregar(lei);
            if (!context.mounted) return;
            final alvoNumero = normalizarBuscaLei(artigo.numero);
            final exato = artigos
                    .where((a) => normalizarBuscaLei(a.numero) == alvoNumero)
                    .firstOrNull ??
                artigo;
            await abrirArtigoFolhaVacatio(
                context, lei, exato, artigos.isEmpty ? [exato] : artigos);
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF2E3036).withValues(alpha: .92),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: .1)),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              iconeLei(lei),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: corPrincipal.withValues(alpha: .15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: corPrincipal.withValues(alpha: .3)),
                          ),
                          child: Text(artigo.numero,
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: corPrincipal)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('${lei.sigla}, ${artigo.titulo}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white)),
                        ),
                      ]),
                      const SizedBox(height: 3),
                      Text('${lei.nome} · ${categoriaCatalogoLei(lei)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: lei.cor.withValues(alpha: .92))),
                      const SizedBox(height: 4),
                      Text(artigo.texto,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: .55))),
                    ]),
              ),
              Icon(Icons.chevron_right,
                  size: 16, color: Colors.white.withValues(alpha: .4)),
            ]),
          ),
        );

    Widget cartaoLei(Lei lei) => InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _abrirLei(lei),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF2E3036).withValues(alpha: .92),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: .1)),
            ),
            child: Row(children: [
              iconeLei(lei),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lei.nome,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              color: Colors.white)),
                      Text('${categoriaCatalogoLei(lei)} · ${descricaoNumeroAnoLei(lei)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: .55))),
                    ]),
              ),
              Icon(Icons.chevron_right,
                  size: 16, color: Colors.white.withValues(alpha: .4)),
            ]),
          ),
        );

    // Regra 705 B: resultados em ListView.builder, so o
    // cartao perto da tela existe. Antes ate 300 cartoes
    // nasciam de uma vez num ListView comum. Cabecalhos sao
    // poucos e entram como primeiros itens da lista.
    final topoNumero = <Widget>[
      Row(children: [
        Expanded(
          child: Text(
            'ART. $_numeroFormatado, ${artigos.length} RESULTADOS',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: .8,
                color: Colors.white.withValues(alpha: .6)),
          ),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => setState(() {
            _busca = '';
            _numeroEnviado = false;
            _categoria = 'Todos';
            _resultadosArtigos = const [];
          }),
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                  color: Colors.white.withValues(alpha: .15)),
            ),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.tag, size: 14, color: corPrincipal),
              SizedBox(width: 6),
              Text('Outro número',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Colors.white)),
            ]),
          ),
        ),
      ]),
      const SizedBox(height: 10),
      if (_buscandoArtigos)
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: LinearProgressIndicator(color: corPrincipal),
        ),
      if (artigos.isEmpty && !_buscandoArtigos)
        Padding(
          padding: const EdgeInsets.only(top: 40),
          child: Text(
              _categoria == 'Todos'
                  ? 'Nenhum artigo com esse número'
                  : 'Nenhum artigo desse número em $_categoria',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: .55))),
        ),
    ];
    final listaNumero = ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
      itemCount: topoNumero.length + artigos.length,
      itemBuilder: (context, i) {
        if (i < topoNumero.length) return topoNumero[i];
        final (lei, artigo) = artigos[i - topoNumero.length];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: cartaoArtigo(lei, artigo),
        );
      },
    );
    final topoPalavra = <Widget>[
      if (_buscandoArtigos)
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: LinearProgressIndicator(color: corPrincipal),
        ),
      if (artigos.isNotEmpty)
        const Padding(
          padding: EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Text('ARTIGOS SOBRE O TERMO',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .8,
                  color: Color(0xFF9A9AA3))),
        ),
    ];
    final meioPalavra = <Widget>[
      if (leis.isNotEmpty)
        const Padding(
          padding: EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Text('LEIS ENCONTRADAS',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .8,
                  color: Color(0xFF9A9AA3))),
        ),
    ];
    final fimPalavra = <Widget>[
      if (artigos.isEmpty && leis.isEmpty && !_buscandoArtigos)
        Padding(
          padding: const EdgeInsets.only(top: 40),
          child: Text('Nenhum resultado para “$_busca”',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: .55))),
        ),
    ];
    final listaPalavra = ListView.builder(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 16),
      itemCount: topoPalavra.length +
          artigos.length +
          meioPalavra.length +
          leis.length +
          fimPalavra.length,
      itemBuilder: (context, i) {
        var indice = i;
        if (indice < topoPalavra.length) return topoPalavra[indice];
        indice -= topoPalavra.length;
        if (indice < artigos.length) {
          final (lei, artigo) = artigos[indice];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: cartaoArtigo(lei, artigo),
          );
        }
        indice -= artigos.length;
        if (indice < meioPalavra.length) return meioPalavra[indice];
        indice -= meioPalavra.length;
        if (indice < leis.length) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: cartaoLei(leis[indice]),
          );
        }
        indice -= leis.length;
        return fimPalavra[indice];
      },
    );

    final palco = Expanded(
      child: Container(
        color: const Color(0xFF050507),
        child: Stack(fit: StackFit.expand, children: [
          if (_mostrarBuracoNegro)
            BuracoNegroBuscaVacatio(
              valor: _modo == 'numero' ? _numeroFormatado : '',
              mostrarVisor: _modo == 'numero',
              compacto: _modo == 'numero' && _busca.isNotEmpty,
            ),
          if (_modo != 'numero' && _busca.isEmpty) _orbitaLeis(),
          if (_modo == 'numero' && _numeroEnviado) listaNumero,
          if (_modo != 'numero' && _busca.isNotEmpty) listaPalavra,
        ]),
      ),
    );

    final rodape = (_modo == 'numero' && _numeroEnviado)
        ? const SizedBox.shrink()
        : Container(
            padding: EdgeInsets.fromLTRB(
                12, 12, 12, 12 + MediaQuery.paddingOf(context).bottom),
            decoration: BoxDecoration(
              color: const Color(0xFF0D0D0F),
              border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: .1))),
            ),
            child: _modo == 'numero'
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    if (_busca.isEmpty) ...[
                      const Text('Qual artigo você procura?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: Colors.white)),
                      const SizedBox(height: 2),
                      Text(
                        'Digite o número abaixo (ex.: 5, 121, 927) para buscar em todas as leis',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.white.withValues(alpha: .55)),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (_busca.isNotEmpty) ...[
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: () {
                            setState(() => _numeroEnviado = true);
                            _buscarArtigosEmbutidos();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: corPrincipal,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999)),
                          ),
                          child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.search,
                                    size: 16, color: Colors.white),
                                const SizedBox(width: 8),
                                Text('PESQUISAR ART. $_numeroFormatado',
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: .8,
                                        color: Colors.white)),
                              ]),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    _tecladoNumerico(),
                  ])
                : Row(children: [
                    Expanded(
                      child: TextField(
                        autofocus: false,
                        textInputAction: TextInputAction.search,
                        controller: _campoBusca,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: _modo == 'lei'
                              ? 'Digite o nome, a sigla ou o número da lei…'
                              : 'Digite um termo, por exemplo furto ou briga…',
                          hintStyle: TextStyle(
                              color: Colors.white.withValues(alpha: .45)),
                          filled: true,
                          fillColor: const Color(0xFF2E3036),
                          prefixIcon: Icon(Icons.search,
                              size: 20,
                              color: Colors.white.withValues(alpha: .6)),
                          suffixIcon: _busca.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.close, size: 18),
                                  color: Colors.white.withValues(alpha: .6),
                                  tooltip: 'Limpar texto',
                                  onPressed: () => setState(() {
                                    _busca = '';
                                    _campoBusca.clear();
                                    _resultadosArtigos = const [];
                                  }),
                                ),
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: .15)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: .15)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                                color: corPrincipal.withValues(alpha: .6)),
                          ),
                        ),
                        onChanged: (v) {
                          setState(() => _busca = v);
                          _agendarBuscaArtigos();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: corPrincipal,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: Color(0x4DE61942),
                              blurRadius: 16,
                              offset: Offset(0, 6))
                        ],
                      ),
                      child: const Icon(Icons.mic,
                          size: 20, color: Colors.white),
                    ),
                  ]),
          );

    final cartao = Container(
      decoration: BoxDecoration(
        color: const Color(0xFF050507),
        borderRadius: desktop
            ? const BorderRadius.vertical(top: Radius.circular(24))
            : BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
              color: Color(0x99000000),
              blurRadius: 40,
              offset: Offset(0, 16))
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [cabecalho, palco, rodape]),
    );

    final alturaDisponivel =
        math.max(240.0, tamanho.height - teclado - topoSeguro - 16);
    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: desktop
            ? EdgeInsets.only(top: tamanho.height * .03, bottom: teclado)
            : EdgeInsets.fromLTRB(
                10, math.max(topoSeguro + 8, 24), 10, teclado + 10),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxWidth: desktop ? 1040 : 576,
                maxHeight: desktop
                    ? math.min(tamanho.height * .97, alturaDisponivel)
                    : alturaDisponivel),
            child: cartao,
          ),
        ),
      ),
    );
  }

  /// Leis mais procuradas orbitando o buraco negro, SearchTopLeisOrbit
  /// real: elipse de raios 136 por 112, centro a 54 por cento.
  Widget _orbitaLeis() {
    const ordem = ['cf88', 'cp', 'cc', 'cpc', 'cpp', 'ctn', 'cdc', 'clt'];
    final leis = <Lei>[
      for (final id in ordem)
        if (_leiBuscaPorId[id] case final lei?) lei,
    ];
    if (leis.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, caixa) {
      final centro = Offset(caixa.maxWidth / 2, caixa.maxHeight * .54);
      return Stack(children: [
        Positioned(
          top: 12,
          left: 0,
          right: 0,
          child: Text('LEIS MAIS PROCURADAS',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                  color: Colors.white.withValues(alpha: .55))),
        ),
        for (var i = 0; i < leis.length; i++)
          Positioned(
            left: centro.dx +
                136 *
                    math.cos((-90 + 360 / leis.length * i) * math.pi / 180),
            top: centro.dy +
                112 *
                    math.sin((-90 + 360 / leis.length * i) * math.pi / 180),
            child: FractionalTranslation(
              translation: const Offset(-.5, -.5),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => _abrirLei(leis[i]),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E3036).withValues(alpha: .92),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: const Color(0xFFFF4D6D).withValues(alpha: .35)),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x99000000),
                          blurRadius: 8,
                          offset: Offset(0, 4))
                    ],
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration:
                          BoxDecoration(color: leis[i].cor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(leis[i].sigla,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: Colors.white)),
                  ]),
                ),
              ),
            ),
          ),
      ]);
    });
  }

  Widget _tecladoNumerico() {
    void tecla(String t) {
      setState(() {
        _numeroEnviado = false;
        if (t == 'apagar') {
          if (_busca.isNotEmpty)
            _busca = _busca.substring(0, _busca.length - 1);
        } else if (t == 'limpar') {
          _busca = '';
        } else if (_busca.length < 5) {
          _busca = '$_busca$t';
        }
      });
    }

    Widget chave(String rotulo,
        {IconData? icone, bool secundaria = false, bool ativa = true}) {
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: ativa ? () => tecla(rotulo) : null,
          child: Opacity(
            opacity: ativa ? 1 : .35,
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: secundaria
                    ? const Color(0xFF121215)
                    : const Color(0xFF18181B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: Colors.white.withValues(alpha: secundaria ? .07 : .08)),
              ),
              child: icone != null
                  ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(icone,
                          size: secundaria && rotulo == 'limpar' ? 16 : 20,
                          color: Colors.white.withValues(alpha: .85)),
                      if (rotulo == 'limpar') ...[
                        const SizedBox(width: 6),
                        Text('LIMPAR',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: .8,
                                color: Colors.white.withValues(alpha: .7))),
                      ],
                    ])
                  : Text(rotulo,
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
            ),
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 448),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final linha in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ]) ...[
            Row(children: [
              chave(linha[0]),
              const SizedBox(width: 8),
              chave(linha[1]),
              const SizedBox(width: 8),
              chave(linha[2]),
            ]),
            const SizedBox(height: 8),
          ],
          Row(children: [
            chave('limpar',
                icone: Icons.replay,
                secundaria: true,
                ativa: _busca.isNotEmpty),
            const SizedBox(width: 8),
            chave('0'),
            const SizedBox(width: 8),
            chave('apagar',
                icone: Icons.backspace_outlined,
                secundaria: true,
                ativa: _busca.isNotEmpty),
          ]),
        ]),
      ),
    );
  }
}


/// Card de lei do catalogo, ordem de Mason em 2026-12-19: todos
/// com a mesma altura e nome da lei. Descricao com numero e ano
/// da lei, correcao de Mason em 2026-12-21, nunca so o ano. Somente os codigos mostram a abreviacao de letras
/// a esquerda, o restante mostra icone do tema da lei. O mesmo
/// card serve Catalogo completo, lista da categoria, area do

/// sigla exata primeiro, igual ao HomeExplorarCatalogo.
class TelaCategoriaLeis extends StatefulWidget {
  const TelaCategoriaLeis({super.key, required this.categoria});
  final String categoria;
  @override
  State<TelaCategoriaLeis> createState() => _TelaCategoriaLeisState();
}

class _TelaCategoriaLeisState extends State<TelaCategoriaLeis> {
  String _busca = '';
  @override
  Widget build(BuildContext context) {
    var leis = ordenarLeisCatalogo(catalogoInicial.where(
        (l) => _buscaLeiPreNormalizada(l).categoria == widget.categoria));
    final total = leis.length;
    final mostrarBusca = total > 8;
    if (mostrarBusca && _busca.trim().isNotEmpty) {
      // Regra 705 B: termo uma vez e alvo pre-normalizado.
      final termo = normalizarBuscaLei(_busca);
      final termos =
          termo.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
      leis = leis.where((l) => _leiCasaTermosBusca(l, termos)).toList();
      leis.sort((a, b) =>
          (_buscaLeiPreNormalizada(b).sigla == termo ? 1 : 0) -
          (_buscaLeiPreNormalizada(a).sigla == termo ? 1 : 0));
    }
    return Scaffold(
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,title: Text(widget.categoria)),
      body: Column(children: [
        Padding(
          padding:
              const EdgeInsets.fromLTRB(margemSeguranca, 8, margemSeguranca, 4),
          child: Row(children: [
            Text('$total ${total == 1 ? 'lei' : 'leis'}',
                style: const TextStyle(
                    color: corMutedTexto, fontWeight: FontWeight.w400)),
          ]),
        ),
        if (mostrarBusca)
          Padding(
            padding: const EdgeInsets.fromLTRB(
                margemSeguranca, 8, margemSeguranca, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Pesquisar lei em ${widget.categoria}',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _busca.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Limpar pesquisa',
                        onPressed: () => setState(() => _busca = ''),
                      ),
              ),
              onChanged: (v) => setState(() => _busca = v),
            ),
          ),
        Expanded(
          child: leis.isEmpty
              ? const Center(
                  child: Text('Nenhuma lei nesta categoria com esse termo.',
                      style: TextStyle(color: corMutedTexto)))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                      margemSeguranca, 12, margemSeguranca, 24),
                  itemCount: leis.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => CardLeiVacatio(lei: leis[i]),
                ),
        ),
      ]),
    );
  }
}

/// Pacote offline etapa 6, igual Lei Seca: JSON local, hash, fonte e data.
/// Prova com 3 artigos do Código Penal salvos no aparelho.
const pacoteOfflinePenal = <String, Object>{
  'lei': 'Código Penal',
  'tabela': 'CP_CODIGO_PENAL',
  'fonte': 'Planalto',
  'coletadoEm': '2026-12-16',
  'artigos': 3,
};
const hashPacotePenal =
    '5871abe0e4449d0e8954ed6e8d9d87c40594a5837c3e101922a726a9d8971523';
const artigosOfflinePenal = <Artigo>[
  Artigo('Art. 1', 'Anterioridade da lei',
      'Não há crime sem lei anterior que o defina. Não há pena sem prévia cominação legal.'),
  Artigo('Art. 121', 'Homicídio',
      'Matar alguém. Pena, reclusão, de seis a vinte anos.'),
  Artigo('Art. 155', 'Furto',
      'Subtrair, para si ou para outrem, coisa alheia móvel. Pena, reclusão, de um a quatro anos, e multa.'),
];

/// teclado numerico proprio, recentes e resultados so desta lei.
class TelaBuscaLeiAberta extends StatefulWidget {
  const TelaBuscaLeiAberta(
      {super.key,
      required this.lei,
      required this.artigos,
      required this.recentes});
  final Lei lei;
  final List<Artigo> artigos;
  final List<String> recentes;
  @override
  State<TelaBuscaLeiAberta> createState() => _TelaBuscaLeiAbertaState();
}

class _TelaBuscaLeiAbertaState extends State<TelaBuscaLeiAberta> {
  String _modo = 'numero';
  String _busca = '';
  bool _numeroPesquisado = false;
  final _campo = TextEditingController();

  // Indice da lei aberta montado uma vez: numero base e texto
  // normalizado de cada artigo. Antes cada tecla e cada build
  // normalizava o texto integral da lei inteira de novo.
  late final List<(Artigo, String, String)> _indice = [
    for (final a in widget.artigos)
      if (a.numero.startsWith('Art.'))
        (
          a,
          _baseNumero(a),
          normalizarBuscaLei('${a.numero} ${a.titulo} ${a.texto}'),
        ),
  ];

  String _baseNumero(Artigo a) => a.numero
      .replaceAll('Art.', '')
      .replaceAll(RegExp(r'[^0-9]'), '')
      .replaceFirst(RegExp(r'^0+'), '');

  Artigo? get _artigoExato {
    final digitos = _busca.replaceAll(RegExp(r'\D'), '');
    if (_modo != 'numero' || digitos.isEmpty) return null;
    for (final (artigo, base, _) in _indice) {
      if (base == digitos) return artigo;
    }
    return null;
  }

  void _pesquisarNumero() {
    if (_busca.isEmpty) return;
    final exato = _artigoExato;
    if (exato != null) {
      _abrir(exato);
      return;
    }
    setState(() => _numeroPesquisado = true);
  }

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  List<Artigo> get _resultados {
    if (_modo == 'numero') {
      final digitos = _busca.replaceAll(RegExp(r'\D'), '');
      if (digitos.isEmpty) return const [];
      final exatos = <Artigo>[];
      final prefixo = <Artigo>[];
      for (final (artigo, base, _) in _indice) {
        if (base == digitos) {
          exatos.add(artigo);
        } else if (base.startsWith(digitos)) {
          prefixo.add(artigo);
        }
      }
      return [...exatos, ...prefixo].take(24).toList();
    }
    final termo = normalizarBuscaLei(_busca);
    if (termo.length < 2) return const [];
    final saida = <Artigo>[];
    for (final (artigo, _, alvo) in _indice) {
      if (alvo.contains(termo)) {
        saida.add(artigo);
        if (saida.length >= 40) break;
      }
    }
    return saida;
  }

  String get _numeroFormatado {
    final d = _busca.trim();
    final n = int.tryParse(d);
    return n != null && n >= 1 && n <= 9 ? '$dº' : d;
  }

  void _abrir(Artigo a) {
    final navegador = Navigator.of(context);
    navegador.pop();
    // Contexto da busca morre com o pop: a folha abre pelo
    // contexto do navegador, que continua vivo.
    abrirArtigoFolhaVacatio(
        navegador.context, widget.lei, a, widget.artigos);
  }

  @override
  Widget build(BuildContext context) {
    final tamanho = MediaQuery.sizeOf(context);
    final resultados = _resultados;
    final teclado = MediaQuery.viewInsetsOf(context).bottom;
    // showGeneralDialog nao coloca Material em volta: InkWell,
    // TextField e ListTile precisam dele, senao tela vermelha.
    // Card com altura limitada e conteudo rolavel, sem overflow.
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          margin: EdgeInsets.fromLTRB(12, 24, 12, 12 + teclado),
          constraints: BoxConstraints(
              maxWidth: 640,
              maxHeight: (tamanho.height - teclado) * .92),
          decoration: BoxDecoration(
            color: const Color(0xFF181819),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: .12)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF1F0207),
                    Color(0xFF4A0512),
                    Color(0xFF7A071C)
                  ],
                ),
              ),
              child: Column(children: [
                Container(
                  width: 40,
                  height: 6,
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .3),
                      borderRadius: BorderRadius.circular(999)),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .25),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white.withValues(alpha: .2))),
                      child: const Icon(Icons.keyboard_arrow_down,
                          size: 24, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              _modo == 'numero'
                                  ? 'Digite um número'
                                  : 'Palavra-chave',
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white)),
                          Text('Pesquisar nesta lei, ${widget.lei.sigla}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white.withValues(alpha: .65))),
                        ]),
                  ),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .35),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: .15))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      for (final aba in const [
                        ('numero', 'Número'),
                        ('palavra', 'Palavra-chave')
                      ])
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => setState(() {
                            _modo = aba.$1;
                            _busca = '';
                            _numeroPesquisado = false;
                            _campo.clear();
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                                color: _modo == aba.$1
                                    ? corPrincipal
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(999)),
                            child: Text(aba.$2,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.white)),
                          ),
                        ),
                    ]),
                      ),
                    ),
                  ),
                ]),
              ]),
            ),
            Flexible(
              fit: FlexFit.loose,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(children: [
                  if (_busca.isEmpty) ...[
                    SizedBox(
                      height: 220,
                      child: BuracoNegroBuscaVacatio(
                          valor: _numeroFormatado,
                          mostrarVisor: _modo == 'numero',
                          compacto: true),
                    ),
                    if (widget.recentes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      // Recentes em carrossel de uma linha so,
                      // encostando na direita da folha com o
                      // proximo artigo cortado, nunca Wrap
                      // quebrando um embaixo do outro.
                      LayoutBuilder(builder: (context, constraints) {
                        final recentes = <String>[];
                        for (final numero in widget.recentes) {
                          final rotulo = rotuloArtigoVacatio(numero);
                          if (!recentes.contains(rotulo)) {
                            recentes.add(rotulo);
                          }
                          if (recentes.length == 15) break;
                        }
                        // Altura fechada em volta do OverflowBox,
                        // igual ao carrossel de audiobooks e ao
                        // automatico do Inicio: OverflowBox se
                        // mede pelo maior tamanho que o pai
                        // permite, e aqui o pai e a coluna dentro
                        // da rolagem da folha, altura sem limite.
                        // Align com heightFactor nao limita a
                        // altura que desce para o filho, entao o
                        // OverflowBox nascia com altura infinita,
                        // a coluna inteira quebrava no layout e
                        // o carrossel ficava com tamanho NaN
                        // (build 165.4, 12 excecoes em cascata).
                        return SizedBox(
                          height: 40,
                          child: OverflowBox(
                            alignment: Alignment.centerLeft,
                            maxWidth: constraints.maxWidth + 16,
                            maxHeight: 40,
                            child: SizedBox(
                              width: constraints.maxWidth + 16,
                              height: 40,
                              child: Row(children: [
                                const Text('Recentes:',
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: .8,
                                        color: Color(0xFF9E9E9E))),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ListView(
                                    key: const Key(
                                        'recentes-busca-lei-carrossel'),
                                    scrollDirection: Axis.horizontal,
                                    physics: fisicaCarrosselEstudos,
                                    padding: EdgeInsets.zero,
                                    children: [
                                      for (final rotulo in recentes)
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                              0, 5, 8, 5),
                                          child: Semantics(
                                            button: true,
                                            label: 'Abrir $rotulo',
                                            child: InkWell(
                                              key: Key(
                                                  'recente-busca-lei-$rotulo'),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              onTap: () {
                                                final achado = widget.artigos
                                                    .where((a) =>
                                                        rotuloArtigoVacatio(
                                                            a.numero) ==
                                                        rotulo);
                                                if (achado.isNotEmpty) {
                                                  _abrir(achado.first);
                                                }
                                              },
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 6),
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                    color: corPrincipal,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999)),
                                                child: Text(rotulo,
                                                    style: const TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w400,
                                                        color: Colors.white)),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                  if (_modo == 'numero' && !_numeroPesquisado) ...[
                    if (_busca.isNotEmpty)
                      SizedBox(
                        height: 150,
                        child: BuracoNegroBuscaVacatio(
                            valor: _numeroFormatado,
                            mostrarVisor: true,
                            compacto: true),
                      ),
                    // A pessoa digita primeiro. So depois de
                    // haver numero o botao Pesquisar aparece,
                    // igual a busca geral de leis. Artigo exato
                    // abre direto, sem exato traz os artigos
                    // que comecam com os digitos.
                    TamanhoMovimentoMotion(
                      duracao: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      curva: Curves.easeOutCubic,
                      alinhamento: Alignment.topCenter,
                      filho: _busca.isEmpty
                          ? const SizedBox(width: double.infinity, height: 0)
                          : Padding(
                              padding:
                                  const EdgeInsets.only(top: 12, bottom: 2),
                              child: SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: FilledButton(
                                  key: const Key('pesquisar-numero-lei'),
                                  onPressed: _pesquisarNumero,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: corPrincipal,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(999)),
                                  ),
                                  child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.search,
                                            size: 16, color: Colors.white),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                              'PESQUISAR ART. $_numeroFormatado',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  letterSpacing: .8,
                                                  color: Colors.white)),
                                        ),
                                      ]),
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),
                    for (final linha in const [
                      ['1', '2', '3'],
                      ['4', '5', '6'],
                      ['7', '8', '9'],
                      ['Limpar', '0', '⌫'],
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(children: [
                          for (final tecla in linha)
                            Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () => setState(() {
                                    _numeroPesquisado = false;
                                    if (tecla == 'Limpar') {
                                      _busca = '';
                                    } else if (tecla == '⌫') {
                                      if (_busca.isNotEmpty) {
                                        _busca = _busca.substring(
                                            0, _busca.length - 1);
                                      }
                                    } else if (_busca.length < 5) {
                                      _busca += tecla;
                                    }
                                  }),
                                  child: Container(
                                    height: 52,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                        color: const Color(0xFF2E3036),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: .10))),
                                    child: Text(tecla,
                                        style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white)),
                                  ),
                                ),
                              ),
                            ),
                        ]),
                      ),
                  ] else if (_modo == 'palavra')
                    TextField(
                      controller: _campo,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'Palavra-chave nesta lei...',
                        hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: .6)),
                        prefixIcon: const Icon(Icons.search,
                            color: Colors.white, size: 20),
                        filled: true,
                        fillColor: const Color(0xFF09090B),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: .15))),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: .15))),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: .3))),
                      ),
                      style: const TextStyle(color: Colors.white),
                      onChanged: (v) => setState(() => _busca = v),
                    ),
                  if ((_modo == 'palavra' && _busca.isNotEmpty) ||
                      (_modo == 'numero' && _numeroPesquisado)) ...[
                    const SizedBox(height: 14),
                    if (_modo == 'numero') ...[
                      Row(children: [
                        Expanded(
                          child: Text(
                              resultados.isEmpty
                                  ? 'Nenhum artigo com esse número'
                                  : 'Artigos encontrados',
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white)),
                        ),
                        TextButton.icon(
                          key: const Key('editar-numero-lei'),
                          onPressed: () =>
                              setState(() => _numeroPesquisado = false),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Editar número'),
                          style: TextButton.styleFrom(
                              foregroundColor: corPrincipalClara),
                        ),
                      ]),
                      const SizedBox(height: 4),
                    ],
                    if (resultados.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Text(
                            _modo == 'numero'
                                ? 'Confira o número e pesquise de novo nesta lei.'
                                : 'Nenhum artigo encontrado nesta lei.',
                            style: const TextStyle(color: Color(0xFF9E9E9E))),
                      )
                    else
                      for (final a in resultados)
                        Material(
                          type: MaterialType.transparency,
                          child: ListTile(
                          key: Key('resultado-busca-lei-${a.numero}'),
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 4),
                          title: Text(rotuloArtigoVacatio(a.numero),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white)),
                          subtitle: Text(
                              a.titulo.isNotEmpty
                                  ? a.titulo
                                  : previaTextoArtigoVacatio(a.texto),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Color(0xFF9E9E9E), fontSize: 12.5)),
                          trailing: const Icon(Icons.chevron_right,
                              color: Color(0xFF9E9E9E)),
                          onTap: () => _abrir(a),
                          ),
                        ),
                  ],
                ]),
              ),
            ),
          ]),
        ),
      ),
      ),
    );
  }
}

class OfflineVacatio {
  static const _chave = 'offline_codigo_penal_v1';
  static Future<bool> salvo() async =>
      (await SharedPreferences.getInstance()).containsKey(_chave);
  static Future<void> salvar() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _chave,
        jsonEncode({
          ...pacoteOfflinePenal,
          'hash': hashPacotePenal,
          'textos': [
            for (final a in artigosOfflinePenal)
              {'numero': a.numero, 'titulo': a.titulo, 'texto': a.texto}
          ],
        }));
  }

  static Future<List<Artigo>> ler() async {
    final bruto = (await SharedPreferences.getInstance()).getString(_chave);
    if (bruto == null) return const [];
    final dados = jsonDecode(bruto) as Map<String, dynamic>;
    return [
      for (final t in dados['textos'] as List)
        Artigo(t['numero'], t['titulo'], t['texto'])
    ];
  }
}

class TelaOffline extends StatelessWidget {
  const TelaOffline({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
          leading: Navigator.canPop(context)
              ? leadingBotaoVoltarEstudos(
                  onPressed: () => Navigator.maybePop(context))
              : null,title: const Text('Offline')),
        // Regra 705 B: builder preguicoso para as leis do
        // catalogo, cabecalho como primeiro item. Antes o
        // ListView comum montava todos os cartoes de uma vez.
        body: ListView.builder(
          padding: const EdgeInsets.fromLTRB(
              margemSeguranca, 16, margemSeguranca, 24),
          itemCount: catalogoInicial.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Leis salvas no aparelho',
                      style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 20,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(
                      '${catalogoInicial.length} leis dentro da build, leitura sem internet, sem login e sem amostra.',
                      style: const TextStyle(color: corMutedTexto, height: 1.45)),
                  const SizedBox(height: 16),
                ],
              );
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CardLeiVacatio(lei: catalogoInicial[i - 1]),
            );
          },
        ),
      );
}
