import 'tela_busca_leis.dart';
// Compartilhado convertido do Vacatio real: pages/Compartilhado.tsx,
// rota /compartilhado. Recebe texto e url compartilhados de outros
// apps e oferece as mesmas acoes rapidas do real: buscar nas leis
// (300 caracteres), perguntar a IA (500 caracteres), copiar e abrir
// o link. Mesmos textos, cores e medidas.
import 'registro_erros.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'cabecalho_pagina_vacatio.dart';
import 'rotas_deferred.dart' show abrirChatJuridicoDeferred;
import 'main.dart'
    show
        TelaBuscaLeis,
        corBorda,
        corCard,
        corFundo,
        corMuted,
        corMutedTexto,
        corPrincipal,
        corTexto;

class TelaCompartilhadoVacatio extends StatefulWidget {
  const TelaCompartilhadoVacatio({
    super.key,
    this.texto = '',
    this.url = '',
    this.onVoltar,
    this.onBuscar,
    this.onPerguntar,
  });

  /// Parametros texto e url da rota real.
  final String texto;
  final String url;
  final VoidCallback? onVoltar;

  /// Injetaveis para teste. Sem eles, abre a busca e o chat do app,
  /// igual as rotas /buscar e /chat-juridico do real.
  final void Function(String conteudo)? onBuscar;
  final void Function(String conteudo)? onPerguntar;

  @override
  State<TelaCompartilhadoVacatio> createState() =>
      _TelaCompartilhadoVacatioState();
}

class _TelaCompartilhadoVacatioState extends State<TelaCompartilhadoVacatio> {
  bool _copiado = false;
  Timer? _timerCopiado;

  String get _conteudo => widget.texto.isNotEmpty ? widget.texto : widget.url;

  @override
  void dispose() {
    _timerCopiado?.cancel();
    super.dispose();
  }

  void _buscar() {
    final conteudo = _conteudo;
    if (conteudo.isEmpty) return;
    final termo = conteudo.length > 300 ? conteudo.substring(0, 300) : conteudo;
    if (widget.onBuscar != null) {
      widget.onBuscar!(termo);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TelaBuscaLeis(buscaInicial: termo)),
      );
    }
  }

  void _perguntar() {
    final conteudo = _conteudo;
    if (conteudo.isEmpty) return;
    final pergunta = conteudo.length > 500
        ? conteudo.substring(0, 500)
        : conteudo;
    if (widget.onPerguntar != null) {
      widget.onPerguntar!(pergunta);
    } else {
      abrirChatJuridicoDeferred(context, perguntaInicial: pergunta);
    }
  }

  Future<void> _copiar() async {
    try {
      await Clipboard.setData(ClipboardData(text: _conteudo));
      if (!mounted) return;
      setState(() => _copiado = true);
      _timerCopiado?.cancel();
      _timerCopiado = Timer(const Duration(milliseconds: 1500), () {
        if (mounted) setState(() => _copiado = false);
      });
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'compartilhado'); }
  }

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    return Scaffold(
      backgroundColor: corFundo,
      body: Column(
        children: [
          CabecalhoPaginaVacatio(
            titulo: 'Compartilhado',
            onVoltar: widget.onVoltar ?? () => Navigator.maybePop(context),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                24,
                16,
                largura >= 1024 ? 24 : 112,
              ),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: largura >= 1024 ? 768 : 672,
                    ),
                    child: _conteudo.isEmpty ? _vazio() : _recebido(largura),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _vazio() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 64),
      child: Column(
        children: [
          Text(
            'Nenhum conteúdo recebido.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: corMutedTexto),
          ),
          SizedBox(height: 8),
          Text(
            'Selecione um texto em outro app e escolha "Estudos Jurídicos" no menu de compartilhar.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: corMutedTexto),
          ),
        ],
      ),
    );
  }

  Widget _recebido(double largura) {
    // Entrada igual ao motion do real: sobe 8 e aparece.
    final cartao = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      builder: (context, valor, filho) => FadeTransition(
        opacity: AlwaysStoppedAnimation<double>(valor),
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - valor)),
          child: filho,
        ),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: corCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: corBorda),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'CONTEÚDO RECEBIDO',
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: .6,
                    color: corMutedTexto,
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Copiar',
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      hoverColor: corMuted,
                      onTap: _copiar,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          switchInCurve: Curves.easeOut,
                          switchOutCurve: Curves.easeIn,
                          transitionBuilder: (filho, animacao) =>
                              FadeTransition(
                            opacity: animacao,
                            child: ScaleTransition(
                              scale: animacao,
                              child: filho,
                            ),
                          ),
                          child: _copiado
                              ? const Icon(
                                  Icons.check,
                                  key: ValueKey('copiado'),
                                  size: 16,
                                  color: corPrincipal,
                                )
                              : const Icon(
                                  Icons.content_copy_outlined,
                                  key: ValueKey('copiar'),
                                  size: 16,
                                  color: corTexto,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SelectableText(
              widget.texto.isNotEmpty ? widget.texto : widget.url,
              style: const TextStyle(fontSize: 14, color: corTexto),
            ),
            if (widget.url.isNotEmpty && widget.texto.isNotEmpty) ...[
              const SizedBox(height: 12),
              InkWell(
                onTap: () {
                  final uri = Uri.tryParse(widget.url);
                  if (uri != null) {
                    launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.open_in_new,
                      size: 12,
                      color: corPrincipal,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        widget.url,
                        style: const TextStyle(
                          fontSize: 12,
                          color: corPrincipal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final acoes = <Widget>[
      _acao(
        icone: Icons.search,
        titulo: 'Buscar nas leis',
        desc: 'Encontre artigos relacionados',
        primaria: true,
        aoTocar: _buscar,
      ),
      _acao(
        icone: Icons.auto_awesome_outlined,
        titulo: 'Perguntar à IA',
        desc: 'Análise jurídica com IA',
        primaria: false,
        aoTocar: _perguntar,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        cartao,
        const SizedBox(height: 24),
        if (largura >= 640)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: acoes[0]),
              const SizedBox(width: 12),
              Expanded(child: acoes[1]),
            ],
          )
        else ...[
          acoes[0],
          const SizedBox(height: 12),
          acoes[1],
        ],
      ],
    );
  }

  Widget _acao({
    required IconData icone,
    required String titulo,
    required String desc,
    required bool primaria,
    required VoidCallback aoTocar,
  }) {
    return Material(
      color: primaria ? corPrincipal : corCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: primaria ? BorderSide.none : const BorderSide(color: corBorda),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                icone,
                size: 20,
                color: primaria ? Colors.white : corPrincipal,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: primaria ? Colors.white : corTexto,
                      ),
                    ),
                    Text(
                      desc,
                      style: TextStyle(
                        fontSize: 12,
                        color: primaria
                            ? Colors.white.withValues(alpha: .8)
                            : corMutedTexto,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
