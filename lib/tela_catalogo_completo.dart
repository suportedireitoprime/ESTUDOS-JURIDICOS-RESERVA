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
import 'meu_espaco_modelos.dart';
import 'modelos_lei.dart';
import 'splash.dart';
import 'transicoes_pagina.dart';
import 'rolagem_fluida.dart';
import 'formula_artefato.dart';
import 'formula_cp1a5.dart';
import 'offline_downloads.dart'
    show ServicoDownloadsOfflineVacatio;
import 'constituicoes_antigas.dart';
import 'artigo_lista_animacao_vacatio.dart';
import 'artigo_micro_animacao.dart';
import 'catalogo_rotas.dart';
import 'conteudo_remoto.dart';
import 'deep_links.dart';
import 'inicio.dart';
import 'pdf_abertura_progressiva.dart';
import 'player_global.dart';
import 'player_notificacao.dart';
import 'numero_artigo_helper.dart';
import 'conta_servicos.dart';
import 'desktop_vacatio.dart';
import 'ferramentas_carrossel.dart';
import 'design_vacatio.dart';
import 'login.dart';
import 'onboarding.dart';
import 'player_audio.dart';
import 'r2_compartilhado.dart';
import 'url_estrategia.dart';
import 'rotas_deferred.dart';
import 'filmes_capas.dart';
import 'icones_lei_pilulas.dart';
import 'versao_app.dart';
import 'main.dart';
import 'motion_navegacao_estudos.dart';

/// Ver todos do Explorar Catalogo: as 138 leis com busca, igual ao
/// catalogo completo do Vacatio real.
class TelaCatalogoCompleto extends StatefulWidget {
  const TelaCatalogoCompleto({super.key});
  @override
  State<TelaCatalogoCompleto> createState() => _TelaCatalogoCompletoState();
}

class _TelaCatalogoCompletoState extends State<TelaCatalogoCompleto> {
  String _busca = '';
  String _buscaDigitada = '';
  String _categoria = 'Todos';
  final _controleBusca = TextEditingController();
  Timer? _esperaBusca;

  // Regra 705: categoria, alvo normalizado e contagens
  // nascem uma vez por abertura da tela. Antes cada build
  // recontava cada categoria varrendo as 138 leis e a busca
  // normalizava nome, sigla, descricao e tags de todas a
  // cada tecla, sem espera.
  late final _entradas = [
    for (final lei in catalogoInicial)
      (
        lei: lei,
        categoria: categoriaCatalogoLei(lei),
        alvo: normalizarBuscaLei(
            '${lei.nome} ${lei.sigla} ${lei.descricao} ${lei.tags.join(' ')}'),
      ),
  ];
  late final _contagens = <String, int>{
    'Todos': catalogoInicial.length,
    for (final categoria in categoriasCatalogoCompleto)
      if (categoria != 'Todos')
        categoria:
            _entradas.where((e) => e.categoria == categoria).length,
  };
  late final _chavesCategoria = <String, String>{
    for (final categoria in categoriasCatalogoCompleto)
      categoria:
          'catalogo-categoria-${normalizarBuscaLei(categoria).replaceAll(' ', '-')}',
  };
  String? _chaveLeisCache;
  List<Lei> _leisCache = const [];

  int _contagem(String categoria) => _contagens[categoria] ?? 0;

  List<Lei> get _leis {
    final chave = '$_categoria|$_busca';
    if (_chaveLeisCache == chave) return _leisCache;
    final termo = normalizarBuscaLei(_busca);
    final palavras =
        termo.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final leis = ordenarLeisCatalogo(_entradas
        .where((e) =>
            (_categoria == 'Todos' || e.categoria == _categoria) &&
            palavras.every(e.alvo.contains))
        .map((e) => e.lei));
    _chaveLeisCache = chave;
    _leisCache = leis;
    return leis;
  }

  void _aoDigitarBusca(String valor) {
    setState(() => _buscaDigitada = valor);
    _esperaBusca?.cancel();
    _esperaBusca = Timer(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _busca = valor);
    });
  }

  void _limparBusca() {
    _esperaBusca?.cancel();
    _controleBusca.clear();
    setState(() {
      _busca = '';
      _buscaDigitada = '';
    });
  }

  @override
  void dispose() {
    _esperaBusca?.cancel();
    _controleBusca.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final leis = _leis;
    return Scaffold(
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,title: ValoresAnimadosMotion(
              valores: [leis.length.toDouble()],
              construir: (context, valores) => Text(
                  'Catálogo completo (${valores.first.round()})'))),
      body: Column(children: [
        Padding(
          padding:
              const EdgeInsets.fromLTRB(margemSeguranca, 8, margemSeguranca, 8),
          child: TextField(
            controller: _controleBusca,
            decoration: InputDecoration(
              hintText: 'Pesquisar nas ${catalogoInicial.length} leis',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _buscaDigitada.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: 'Limpar pesquisa',
                      onPressed: _limparBusca,
                    ),
            ),
            onChanged: _aoDigitarBusca,
          ),
        ),
        // Menu de alternancia do catalogo, ordem de Mason em
        // 2026-12-19: Todos, Constituicoes, Codigos e as demais
        // categorias, encostando na direita sem margem final e com
        // o proximo item cortado, igual aos outros carrosseis.
        SizedBox(
          height: 44,
          child: ListView.separated(
            key: const Key('catalogo-completo-alternancia'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(margemSeguranca, 2, 0, 6),
            itemCount: categoriasCatalogoCompleto.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final categoria = categoriasCatalogoCompleto[i];
              final ativa = _categoria == categoria;
              return Semantics(
                button: true,
                selected: ativa,
                label: 'Mostrar $categoria',
                child: InkWell(
                  key: Key(_chavesCategoria[categoria]!),
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() => _categoria = categoria),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: ativa
                          ? corVadeMecum
                          : Colors.white.withValues(alpha: .07),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                          color: ativa
                              ? corVadeMecum
                              : Colors.white.withValues(alpha: .14)),
                    ),
                    child: Text('$categoria (${_contagem(categoria)})',
                        maxLines: 1,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                            color: ativa
                                ? Colors.white
                                : Colors.white.withValues(alpha: .78))),
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: leis.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Nenhuma lei nesta categoria com esse termo.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: corMutedTexto)),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                      margemSeguranca, 8, margemSeguranca, 24),
                  itemCount: leis.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => CardLeiVacatio(lei: leis[i]),
                ),
        ),
      ]),
    );
  }
}

/// Favoritos do painel: artigos favoritados neste aparelho, abrindo
/// o artigo de verdade.
class TelaFavoritosArtigos extends StatefulWidget {
  const TelaFavoritosArtigos({super.key});
  @override
  State<TelaFavoritosArtigos> createState() => _TelaFavoritosArtigosState();
}

class _TelaFavoritosArtigosState extends State<TelaFavoritosArtigos> {
  Set<String> _favoritos = {};
  @override
  void initState() {
    super.initState();
    Favoritos.ler().then((v) {
      if (mounted) setState(() => _favoritos = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final itens = <(Lei, Artigo)>[];
    for (final lei in catalogoInicial) {
      for (final a in lei.artigos) {
        if (_favoritos.contains('${lei.nome}-${a.numero}')) {
          itens.add((lei, a));
        }
      }
    }
    return Scaffold(
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,title: const Text('Favoritos')),
      body: itens.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  FormaMorfanteMotion(
                    forma: FormaGeometricaMotion.estrela,
                    tamanho: 56,
                    cores: [Color(0xFF92400E), Color(0xFFF59E0B)],
                  ),
                  SizedBox(height: 12),
                  Text(
                      'Nenhum artigo favoritado ainda. Toque na estrela de um artigo para guardar aqui.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: corMutedTexto)),
                ]),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                  margemSeguranca, 16, margemSeguranca, 24),
              itemCount: itens.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final (lei, artigo) = itens[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.star, color: corPrincipalClara),
                    title: Text('${lei.sigla} · ${artigo.numero}'),
                    subtitle: Text(artigo.titulo),
                    trailing: IconButton(
                      icon: const Icon(Icons.star_border),
                      tooltip: 'Remover favorito',
                      onPressed: () async {
                        // Regra 660, otimista: some da lista no
                        // toque, salvar vem depois, erro volta.
                        final antes = _favoritos;
                        final id = '${lei.nome}-${artigo.numero}';
                        setState(
                            () => _favoritos = {...antes}..remove(id));
                        try {
                          final v = await Favoritos.alternar(id);
                          if (mounted) setState(() => _favoritos = v);
                        } catch (_) {
                          if (mounted) {
                            setState(() => _favoritos = antes);
                          }
                        }
                      },
                    ),
                    onTap: () => abrirArtigoFolhaVacatio(
                        context, lei, artigo, lei.artigos),
                  ),
                );
              },
            ),
    );
  }
}

/// Busca das Leis convertida do SearchOverlay real: tres modos,
/// Numero, Lei e Palavra-chave, com abas de categoria e sigla exata
/// primeiro. Busca sem acento sobre as 138 leis e suas tags.

/// Abre a busca como card flutuante sobre fundo escuro desfocado,
/// subindo em 260ms com a curva do SearchOverlay real.
Future<void> abrirBuscaLeisVacatio(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar busca',
    barrierColor: Colors.black.withValues(alpha: .8),
    transitionDuration: const Duration(milliseconds: 260),
    // Sem desfoque de fundo de tela cheia, igual a busca geral:
    // desfoque viajando com a folha reborrava a tela inteira
    // a cada quadro. Barreira preta de 0,8 ja esconde o fundo.
    pageBuilder: (context, _, __) => const TelaBuscaLeis(),
    transitionBuilder: (context, animacao, _, filho) => SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          .animate(CurvedAnimation(
              parent: animacao, curve: const Cubic(.32, .72, 0, 1))),
      child: filho,
    ),
  );
}
/// Direito e Offline, para o padrao nao divergir de tela em tela.
