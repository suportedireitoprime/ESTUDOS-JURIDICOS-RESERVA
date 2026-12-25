import 'estudos_dados.dart' show buscarTabela;
export 'estudos_dados.dart' show buscarTabela;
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
import 'explorar.dart';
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
import 'rotas_deferred.dart';

class ItemConteudo {
  const ItemConteudo({
    required this.titulo,
    this.subtitulo = '',
    this.texto = '',
    this.imagem,
    this.meta = '',
    this.id,
    this.tabela,
    this.pdf,
  });
  final String titulo;
  final String subtitulo;
  final String texto;
  final String? imagem;
  final String meta;
  final Object? id;
  final String? tabela;
  final String? pdf;
}

String _txt(Object? v) => v?.toString().trim() ?? '';

String limparMarkdown(String s) => s
    .replaceAll(RegExp(r'!\[[^\]]*\]\s*\([^)]*\)'), '')
    .replaceAllMapped(
        RegExp(r'\[([^\]]*)\]\s*\([^)]*\)'),
        (m) => m.group(1)!.replaceAll(RegExp(r'\s+'), ' ').trim())
    .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
    .replaceAll(RegExp(r'(\*\*|__|\*|_|`)'), '')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();


class CapaConteudo extends StatelessWidget {
  const CapaConteudo({super.key, this.url, this.altura = 150});
  final String? url;
  final double altura;
  @override
  Widget build(BuildContext context) {
    final u = url?.trim() ?? '';
    if (!u.startsWith('http')) {
      return Container(
        height: altura,
        color: corMuted,
        child:
            const Icon(Icons.menu_book_outlined, color: corPrincipal, size: 44),
      );
    }
    return Image.network(
      u,
      height: altura,
      width: double.infinity,
      // Era a única imagem de rede sem teto de decodificação:
      // capa grande decodificava no tamanho do arquivo e
      // disputava memória e quadro com a transição.
      cacheWidth: 1080,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        height: altura,
        color: corMuted,
        child: const Icon(Icons.image_not_supported_outlined,
            color: corMutedTexto, size: 36),
      ),
      loadingBuilder: (context, child, progresso) => progresso == null
          ? child
          : Container(
              height: altura,
              color: corMuted,
              child: const Center(child: CircularProgressIndicator())),
    );
  }
}

class TelaDetalheConteudo extends StatefulWidget {
  const TelaDetalheConteudo({super.key, required this.item});
  final ItemConteudo item;
  @override
  State<TelaDetalheConteudo> createState() => _TelaDetalheConteudoState();
}

class _TelaDetalheConteudoState extends State<TelaDetalheConteudo> {
  String? _textoCompleto;
  bool _carregando = false;

  @override
  void initState() {
    super.initState();
    _carregarTexto();
  }

  Future<void> _carregarTexto() async {
    final item = widget.item;
    if (item.tabela != 'blog_edicao_posts' || item.id == null) return;
    setState(() => _carregando = true);
    try {
      final rows = await buscarTabela(item.tabela!,
          select: 'id, conteudo_md', filtros: {'id': item.id!}, limite: 1);
      if (mounted && rows.isNotEmpty) {
        setState(() =>
            _textoCompleto = limparMarkdown(_txt(rows.first['conteudo_md'])));
      }
    } catch (_) {
      // Mantem o resumo ja carregado, sem fingir texto completo.
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final texto = (_textoCompleto?.isNotEmpty ?? false)
        ? _textoCompleto!
        : limparMarkdown(item.texto);
    return Scaffold(
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,title: Text(item.meta.isEmpty ? 'Estudos Jurídicos' : item.meta)),
      body: ListView(
        padding:
            const EdgeInsets.fromLTRB(margemSeguranca, 8, margemSeguranca, 32),
        children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: CapaConteudo(url: item.imagem, altura: 210)),
          const SizedBox(height: 20),
          Text(item.titulo, style: Theme.of(context).textTheme.headlineMedium),
          if (item.subtitulo.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(item.subtitulo,
                style: const TextStyle(color: corMutedTexto, height: 1.45)),
          ],
          const SizedBox(height: 20),
          if ((item.pdf ?? '').startsWith('http')) ...[
            FilledButton.icon(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          TelaPdf(titulo: item.titulo, url: item.pdf!))),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Ler livro em PDF'),
            ),
            const SizedBox(height: 16),
          ],
          if (_carregando) const LinearProgressIndicator(color: corPrincipal),
          if (texto.isNotEmpty)
            SelectableText(texto,
                style: const TextStyle(fontSize: 17, height: 1.6))
          else
            const Text(
                'Texto completo nao disponivel nesta carga. O item veio da base de Estudos Jurídicos.'),
        ],
      ),
    );
  }
}

typedef CarregadorConteudo = Future<List<ItemConteudo>> Function();

class ListaConteudo extends StatefulWidget {
  const ListaConteudo({
    super.key,
    required this.carregar,
    required this.vazio,
    this.buscaHint = 'Buscar',
    this.embutida = false,
  });
  final CarregadorConteudo carregar;
  final String vazio;
  final String buscaHint;
  final bool embutida;
  @override
  State<ListaConteudo> createState() => _ListaConteudoState();
}

class _ListaConteudoState extends State<ListaConteudo> {
  late Future<List<ItemConteudo>> _futuro;
  String _busca = '';

  @override
  void initState() {
    super.initState();
    _futuro = widget.carregar();
  }

  @override
  void didUpdateWidget(ListaConteudo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.carregar != widget.carregar) _futuro = widget.carregar();
  }

  Widget _card(ItemConteudo item) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => TelaDetalheConteudo(item: item))),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if ((item.imagem ?? '').startsWith('http'))
              CapaConteudo(url: item.imagem, altura: 150),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.meta.isNotEmpty)
                      Text(item.meta.toUpperCase(),
                          style: const TextStyle(
                              color: corPrincipalClara,
                              fontSize: 11,
                              fontWeight: FontWeight.w400)),
                    const SizedBox(height: 6),
                    Text(item.titulo,
                        style: Theme.of(context).textTheme.titleMedium),
                    if (item.subtitulo.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(item.subtitulo,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: corMutedTexto, height: 1.4)),
                    ],
                    if ((item.pdf ?? '').startsWith('http')) ...[
                      const SizedBox(height: 10),
                      const Row(children: [
                        Icon(Icons.picture_as_pdf_outlined,
                            color: corPrincipal, size: 20),
                        SizedBox(width: 6),
                        Text('Abrir PDF',
                            style: TextStyle(
                                color: corPrincipalClara,
                                fontWeight: FontWeight.w400)),
                      ]),
                    ],
                  ]),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final busca = TextField(
      decoration: InputDecoration(
          hintText: widget.buscaHint, prefixIcon: const Icon(Icons.search)),
      onChanged: (v) => setState(() => _busca = v),
    );
    final futuro = FutureBuilder<List<ItemConteudo>>(
      future: _futuro,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError) {
          return _AvisoConteudo(
            texto:
                'Nao carregou da base agora. Confira a conexao e tente de novo.',
            detalhe: '${snap.error}',
            onRetry: () => setState(() => _futuro = widget.carregar()),
          );
        }
        final termo = _busca.toLowerCase();
        final itens = (snap.data ?? [])
            .where((i) =>
                termo.isEmpty ||
                '${i.titulo} ${i.subtitulo} ${i.texto}'
                    .toLowerCase()
                    .contains(termo))
            .toList();
        if (itens.isEmpty) return _AvisoConteudo(texto: widget.vazio);
        if (widget.embutida) {
          return Column(children: [
            for (final item in itens) ...[
              _card(item),
              const SizedBox(height: 14),
            ],
          ]);
        }
        return RefreshIndicator(
          color: corPrincipal,
          onRefresh: () async => setState(() => _futuro = widget.carregar()),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: itens.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, i) => _card(itens[i]),
          ),
        );
      },
    );
    return Column(children: [
      busca,
      const SizedBox(height: 14),
      if (widget.embutida) futuro else Expanded(child: futuro),
    ]);
  }
}

class _AvisoConteudo extends StatelessWidget {
  const _AvisoConteudo({required this.texto, this.detalhe, this.onRetry});
  final String texto;
  final String? detalhe;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_outlined,
                  color: corPrincipal, size: 36),
              const SizedBox(height: 12),
              Text(texto, textAlign: TextAlign.center),
              if (detalhe != null) ...[
                const SizedBox(height: 8),
                Text(detalhe!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
              if (onRetry != null) ...[
                const SizedBox(height: 14),
                OutlinedButton(
                    onPressed: onRetry, child: const Text('Tentar de novo')),
              ],
            ]),
          ),
        ),
      );
}

class TelaConteudo extends StatelessWidget {
  const TelaConteudo({
    super.key,
    required this.titulo,
    required this.icone,
    required this.child,
  });
  final String titulo;
  final IconData icone;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: NestedScrollView(
            headerSliverBuilder: (_, __) => [
              SliverToBoxAdapter(
                  child: PainelArea(titulo: titulo, icone: icone)),
            ],
            body: Padding(
              padding: const EdgeInsets.fromLTRB(
                  margemSeguranca, 16, margemSeguranca, 16),
              child: child,
            ),
          ),
        ),
      );
}

Future<List<ItemConteudo>> carregarBlog() async {
  final rows = await buscarTabela('blog_edicao_posts',
      select:
          'id, titulo, resumo, imagem_url, categoria, autor, tempo_leitura_min, data_publicacao, audio_url',
      ordem: 'data_publicacao',
      descendente: true,
      filtros: {'publicado': true},
      limite: 1000);
  return rows
      .map((r) {
        final minutos = _txt(r['tempo_leitura_min']);
        return ItemConteudo(
          titulo: _txt(r['titulo']),
          subtitulo: _txt(r['resumo']),
          texto: _txt(r['resumo']),
          imagem: _txt(r['imagem_url']),
          meta: [
            _txt(r['categoria']),
            if (minutos.isNotEmpty) '$minutos min de leitura'
          ].where((e) => e.isNotEmpty).join(' · '),
          id: r['id'],
          tabela: 'blog_edicao_posts',
        );
      })
      .where((i) => i.titulo.isNotEmpty)
      .toList();
}

/// Admin continua web nesta etapa, sem fingir painel administrativo no app.
