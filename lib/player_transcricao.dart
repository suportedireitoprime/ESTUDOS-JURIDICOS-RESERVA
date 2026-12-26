// Secao de transcricao do player padrao, pedido de Mason em
// 2026-12-23: todo audio abre na folha de baixo para cima com o
// mesmo player, e dentro dela fica a opcao Transcrição. Ela
// nasce desligada, a pessoa ativa e ai o texto aparece
// acompanhando a narracao. Sem frases sincronizadas, mostra o
// texto corrido da faixa. Sem texto nenhum, estado honesto.
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'motion_estudo_estudos.dart';

import 'artigo_texto_vacatio.dart'
    show linhasArtigoVacatio, spansLinhaArtigoVacatio;
import 'formula_artefato.dart';
import 'player_modelos.dart';
export 'player_modelos.dart';
import 'transcricao_modelos.dart';
import 'tema_estudos.dart'
    show corSuperficieLista, corTexto;
import 'transcricao_sincronizada.dart';
import 'transicoes_pagina.dart'
    show TransicaoConteudoResponsivaEstudos;

class SecaoTranscricaoPlayerEstudos extends StatefulWidget {
  const SecaoTranscricaoPlayerEstudos({
    super.key,
    required this.segundos,
    required this.cor,
    this.frases = const [],
    this.tabelas = const {},
    this.texto,
    this.fonteTitulo,
    this.fonteTexto,
    this.fonteDescricao,
    this.fonteEhArtigo = false,
    this.estudo,
    this.questaoVisual,
    this.aoBuscarSegundos,
    this.transcricaoLigada = false,
    this.aoMudarTranscricao,
  });

  /// Posicao atual do audio, em segundos.
  final ValueListenable<double> segundos;
  final Color cor;

  /// Frases com tempo, quando a transcricao sincronizada existe.
  final List<FraseTranscricaoEstudos> frases;
  final Map<int, TabelaTranscricaoEstudos> tabelas;

  /// Texto corrido, quando so o texto da faixa existe.
  final String? texto;

  /// Texto real da fonte explicada, por exemplo o enunciado
  /// oficial da sumula. Quando existe, abaixo do player fica a
  /// alternancia Fonte e Transcricao, ordem de Mason em
  /// 2026-12-23, com a fonte aberta primeiro.
  final String? fonteTitulo;
  final String? fonteTexto;
  final String? fonteDescricao;

  /// Fonte e artigo de lei: aba Artigo no formato do Vade
  /// Mecum, caput, paragrafos, paragrafo unico, incisos e
  /// alineas cada um em sua linha, marcador em negrito e
  /// corpo sem negrito, sem nota editorial. Ordem de Mason
  /// em 2026-12-23, piloto Lei Seca artigo 1 do CP.
  final bool fonteEhArtigo;

  /// Ideia central, Cornell, formula e termos da audioaula.
  /// Quando existe, a alternancia ganha as quatro abas novas.
  final EstudoAudioPlayerEstudos? estudo;
  final QuestaoVisualTranscricaoEstudos? questaoVisual;

  /// Toque numa frase pede o pulo do audio para o inicio dela.
  final void Function(double segundos)? aoBuscarSegundos;

  /// Chavinha ao lado da velocidade, ordem de Mason em
  /// 2026-12-23: transcricao fora do menu de alternancia,
  /// ligada mostra so a transcricao embaixo.
  final bool transcricaoLigada;
  final ValueChanged<bool>? aoMudarTranscricao;

  @override
  State<SecaoTranscricaoPlayerEstudos> createState() =>
      _SecaoTranscricaoPlayerEstudosState();
}

class _SecaoTranscricaoPlayerEstudosState
    extends State<SecaoTranscricaoPlayerEstudos> {
  var _aba = 0; // 0 fonte, 1 ideia, 2 cornell, 3 formula, 4 termos, 5 exemplo
  // Preguicoso de proposito, correcao de Mason em 2026-12-23
  // pelo print do erro TypeError null nao e subtipo de
  // List<GlobalKey>: campo novo em tela ja aberta nao nasce no
  // hot reload, o objeto antigo continua e o campo fica nulo.
  // Com getter que cria na primeira leitura, funciona com a
  // tela aberta, no hot reload e na abertura nova.
  List<GlobalKey>? _chavesAbasCache;
  List<GlobalKey> get _chavesAbas =>
      _chavesAbasCache ??= List.generate(6, (_) => GlobalKey());

  bool get _temFrases => widget.frases.isNotEmpty;
  bool get _temTexto => (widget.texto ?? '').trim().isNotEmpty;
  bool get _temFonte => (widget.fonteTexto ?? '').trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    if (_temFonte) return _buildComFonte(context);
    // Sem fonte, a chavinha ao lado da velocidade manda:
    // desligada nao mostra nada, ligada mostra so a
    // transcricao embaixo, ordem de Mason em 2026-12-23.
    if (!widget.transcricaoLigada) return const SizedBox.shrink();
    return _conteudoTranscricao(context);
  }

  Widget _buildComFonte(BuildContext context) {
    final tituloFonte = (widget.fonteTitulo ?? 'Fonte').trim();
    final estudo = widget.estudo;
    final temEstudo = estudo != null && !estudo.vazio;
    // Alternancia sem Transcricao, ordem de Mason em
    // 2026-12-23: Lei Seca com seis abas, Artigo, Ideia
    // central, Resumo Cornell, Formula, Termos e Exemplo
    // pratico, sumulas com cinco, sem Exemplo. Transcricao
    // so pela chavinha ao lado da velocidade. Sem estudo
    // gravado, fica so a fonte, reserva honesta.
    final abas = <(Key, IconData, String)>[
      (const Key('player-aba-fonte'), Icons.gavel_rounded, tituloFonte),
      if (temEstudo) ...[
        (
          const Key('player-aba-ideia-central'),
          Icons.lightbulb_outline_rounded,
          'Ideia central',
        ),
        (
          const Key('player-aba-cornell'),
          Icons.view_column_outlined,
          'Resumo Cornell',
        ),
        (
          const Key('player-aba-formula'),
          Icons.functions_rounded,
          'Fórmula',
        ),
        (const Key('player-aba-termos'), Icons.menu_book_outlined, 'Termos'),
        if (estudo.exemploTexto.trim().isNotEmpty)
          (
            const Key('player-aba-exemplo-pratico'),
            Icons.lightbulb_circle_outlined,
            'Exemplo prático',
          ),
      ],
    ];
    final abaAtual = _aba.clamp(0, abas.length - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, limites) {
            // Correcao de Mason em 2026-12-23 pelo print da Lei
            // Seca: menu de alternancia menor, uma linha so,
            // nunca uma aba acima da outra e nunca rotulo
            // cortado. No celular a linha rola de lado suave,
            // no tablet e no desktop centraliza quando cabe.
            // Vale para as cinco abas das sumulas e as seis da
            // Lei Seca, mesmo componente.
            final compacta = limites.maxWidth < 600;
            return Container(
              key: const Key('player-fonte-transcricao-alternancia'),
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .06),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white.withValues(alpha: .10)),
              ),
              child: SingleChildScrollView(
                key: const Key('player-alternancia-rolagem'),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: limites.maxWidth - 6,
                  ),
                  child: Row(
                    key: const Key('player-alternancia-linha-unica'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < abas.length; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        KeyedSubtree(
                          key: _chavesAbas[i],
                          child: _abaAlternancia(
                            chave: abas[i].$1,
                            icone: abas[i].$2,
                            rotulo: abas[i].$3,
                            ativa: abaAtual == i,
                            compacta: compacta,
                            aoTocar: () {
                              widget.aoMudarTranscricao?.call(false);
                              setState(() => _aba = i);
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                final contextoAba =
                                    _chavesAbas[i].currentContext;
                                if (contextoAba == null) return;
                                Scrollable.ensureVisible(
                                  contextoAba,
                                  alignment: .5,
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                );
                              });
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        TransicaoConteudoResponsivaEstudos(
          deslocamento: const Offset(.08, .04),
          child: KeyedSubtree(
            key: ValueKey(
                'player-aba-${widget.transcricaoLigada}-$abaAtual'),
            child: widget.transcricaoLigada
              ? _conteudoTranscricao(context)
              : switch (abaAtual) {
                  0 => _cartaoFonte(tituloFonte),
                  1 => _cartaoIdeiaCentral(estudo!),
                  2 => _cartaoCornell(estudo!),
                  3 => _cartaoFormula(estudo!),
                  4 => _cartaoTermos(estudo!),
                  _ => _cartaoExemploPratico(estudo!),
                },
          ),
        ),
      ],
    );
  }

  Widget _cartaoEstudo({
    required Key chave,
    required IconData icone,
    required String titulo,
    required List<Widget> filhos,
  }) {
    return Container(
      key: chave,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        // Resumo na superficie padrao escura, regra 604.
        color: corSuperficieLista,
        borderRadius: BorderRadius.circular(20),
        border: Border(left: BorderSide(color: widget.cor, width: 5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icone, color: widget.cor, size: 22),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  titulo,
                  style: TextStyle(
                    color: widget.cor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...filhos,
        ],
      ),
    );
  }

  Widget _textoEstudo(String texto,
          {double tamanho = 17, Color cor = Colors.white}) =>
      Text(
        texto.trim(),
        style: TextStyle(
          color: cor,
      fontSize: tamanho,
      height: 1.55,
      fontWeight: FontWeight.w400,
    ),
  );

  Widget _vazioEstudo(String oQue) => _textoEstudo(
    '$oQue em produção. Aparece aqui assim que ficar pronto.',
    tamanho: 14,
  );

  Widget _cartaoIdeiaCentral(EstudoAudioPlayerEstudos estudo) {
    // Mesmo desenho da aba Ideia do Vade Mecum, correcao de
    // Mason em 2026-12-23: painel na cor da funcao, selo
    // IDEIA CENTRAL, titulo, frase central grande e
    // complemento explicando, conteudo reaproveitado da
    // mesma fonte do Vade, sem texto novo do player.
    final titulo = estudo.ideiaTitulo.trim();
    final complemento = estudo.ideiaComplemento.trim();
    // Tipografia menor e legivel, correcao de Wesley em
    // 2026-12-23: frase 18 no celular e 20 em tela larga,
    // titulo e complemento acompanhando, respiro sem cortar.
    final telaLarga = MediaQuery.sizeOf(context).width >= 600;
    return Container(
      key: const Key('player-ideia-central'),
      width: double.infinity,
      padding: telaLarga
          ? const EdgeInsets.fromLTRB(22, 20, 22, 22)
          : const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.cor.withValues(alpha: .24),
            const Color(0xFF202127),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: widget.cor.withValues(alpha: .42)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: telaLarga ? 42 : 38,
                height: telaLarga ? 42 : 38,
                decoration: BoxDecoration(
                  color: widget.cor.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.lightbulb_outline_rounded,
                  color: widget.cor,
                  size: telaLarga ? 23 : 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'IDEIA CENTRAL',
                  style: TextStyle(
                    color: widget.cor,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    letterSpacing: .8,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: telaLarga ? 16 : 14),
          if (estudo.ideiaCentral.trim().isEmpty)
            _vazioEstudo('A ideia central')
          else ...[
            if (titulo.isNotEmpty) ...[
              Text(
                titulo,
                key: const Key('player-ideia-titulo'),
                style: TextStyle(
                  color: widget.cor,
                  fontSize: telaLarga ? 16 : 15,
                  height: 1.4,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 8),
            ],
            SelectableText(
              estudo.ideiaCentral.trim(),
              key: const Key('player-ideia-frase'),
              style: TextStyle(
                color: Colors.white,
                fontSize: telaLarga ? 20 : 18,
                height: 1.42,
                fontWeight: FontWeight.w400,
              ),
            ),
            if (complemento.isNotEmpty) ...[
              const SizedBox(height: 12),
              SelectableText(
                complemento,
                key: const Key('player-ideia-complemento'),
                style: TextStyle(
                  color: const Color(0xFFD7DAE0),
                  fontSize: telaLarga ? 15.5 : 15,
                  height: 1.55,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _cartaoCornell(EstudoAudioPlayerEstudos estudo) {
    final pares = estudo.cornellPerguntas.length;
    return _cartaoEstudo(
      chave: const Key('player-resumo-cornell'),
      icone: Icons.view_column_outlined,
      titulo: 'Resumo Cornell, pergunta e anotação',
      filhos: [
        if (pares == 0)
          _vazioEstudo('O resumo Cornell')
        else ...[
          for (var i = 0; i < pares; i++) ...[
            Text(
              estudo.cornellPerguntas[i],
              style: TextStyle(
                color: widget.cor,
                fontSize: 15.5,
                height: 1.4,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 6),
            _textoEstudo(
              i < estudo.cornellAnotacoes.length
                  ? estudo.cornellAnotacoes[i]
                  : '',
              tamanho: 15.5,
              cor: corTexto,
            ),
            const SizedBox(height: 16),
          ],
          if (estudo.cornellSintese.trim().isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF22242A),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Síntese para guardar',
                    style: TextStyle(
                      color: widget.cor,
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _textoEstudo(estudo.cornellSintese,
                      tamanho: 15.5, cor: corTexto),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _cartaoFormula(EstudoAudioPlayerEstudos estudo) {
    if (estudo.formulaFrase.trim().isEmpty) {
      return _cartaoEstudo(
        chave: const Key('player-formula'),
        icone: Icons.functions_rounded,
        titulo: 'Fórmula para guardar, bem explicada',
        filhos: [_vazioEstudo('A fórmula')],
      );
    }
    final fonte = (widget.fonteTitulo ?? '').trim();
    return FormulaArtefatoEstudos(
      key: const Key('player-formula'),
      frase: estudo.formulaFrase,
      explicacao: estudo.formulaExplicacao,
      passos: estudo.formulaPassos,
      selo: fonte,
      titulo: fonte.toLowerCase().contains('súmula') ||
              fonte.toLowerCase().contains('sumula')
          ? 'Equação da Súmula'
          : widget.fonteEhArtigo
              ? 'Equação do Artigo'
              : 'Equação da Fórmula',
    );
  }

  Widget _cartaoExemploPratico(EstudoAudioPlayerEstudos estudo) {
    return _cartaoEstudo(
      chave: const Key('player-exemplo-pratico'),
      icone: Icons.lightbulb_circle_outlined,
      titulo: 'Exemplo prático',
      filhos: [
        if (estudo.exemploTitulo.trim().isNotEmpty) ...[
          Text(
            estudo.exemploTitulo.trim(),
            style: TextStyle(
              color: widget.cor,
              fontSize: 17,
              height: 1.35,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
        ],
        _textoEstudo(estudo.exemploTexto, tamanho: 16.5),
      ],
    );
  }

  Widget _cartaoTermos(EstudoAudioPlayerEstudos estudo) {
    return _cartaoEstudo(
      chave: const Key('player-termos'),
      icone: Icons.menu_book_outlined,
      titulo: 'Termos explicados',
      filhos: [
        if (estudo.termos.isEmpty)
          _vazioEstudo('Os termos')
        else
          for (final termo in estudo.termos) ...[
            Text(
              termo.termo,
              style: TextStyle(
                color: widget.cor,
                fontSize: 16,
                height: 1.35,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 5),
            _textoEstudo(termo.explicacao, tamanho: 15.5),
            const SizedBox(height: 16),
          ],
      ],
    );
  }

  Widget _abaAlternancia({
    required Key chave,
    required IconData icone,
    required String rotulo,
    required bool ativa,
    required VoidCallback aoTocar,
    bool compacta = false,
  }) {
    return Material(
      color: ativa ? widget.cor : Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        key: chave,
        borderRadius: BorderRadius.circular(999),
        onTap: aoTocar,
        child: Container(
          // Menor que o desenho antigo de 48, mas ainda alvo
          // confortavel de 44 de altura. A largura nasce do
          // rotulo inteiro, sem reticencias.
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(
            horizontal: compacta ? 10 : 12,
            vertical: 8,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icone,
                color: ativa ? Colors.white : widget.cor,
                size: compacta ? 15 : 17,
              ),
              const SizedBox(width: 5),
              Text(
                rotulo,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: ativa ? Colors.white : const Color(0xFFC7CBD4),
                  fontSize: compacta ? 12.5 : 13.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cartaoFonte(String tituloFonte) {
    final descricao = (widget.fonteDescricao ?? '').trim();
    return Container(
      key: const Key('player-texto-fonte'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: const Color(0xFF181819),
        borderRadius: BorderRadius.circular(20),
        border: Border(left: BorderSide(color: widget.cor, width: 5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.gavel_rounded, color: widget.cor, size: 22),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  tituloFonte == 'Súmula'
                      ? 'Texto real da súmula'
                      : tituloFonte == 'Artigo'
                          ? 'Artigo completo'
                          : 'Texto real de $tituloFonte',
                  style: TextStyle(
                    color: widget.cor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .2,
                  ),
                ),
              ),
            ],
          ),
          if (descricao.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              descricao,
              style: const TextStyle(
                color: Color(0xFF9E9E9E),
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (widget.fonteEhArtigo)
            for (final linha in linhasArtigoVacatio(widget.fonteTexto!)) ...[
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    height: 1.5,
                    fontWeight: FontWeight.w400,
                  ),
                  children: spansLinhaArtigoVacatio(linha.texto, widget.cor),
                ),
              ),
              const SizedBox(height: 10),
            ]
          else
            Text(
              widget.fonteTexto!.trim(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                height: 1.55,
                fontWeight: FontWeight.w400,
              ),
            ),
        ],
      ),
    );
  }

  Widget _conteudoTranscricao(BuildContext context) {
    return Column(
      key: const Key('player-conteudo-transcricao'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_temFrases && widget.questaoVisual != null) ...[
          _QuestaoVisualSincronizada(
            questao: widget.questaoVisual!,
            frases: widget.frases,
            segundos: widget.segundos,
            cor: widget.cor,
          ),
          const SizedBox(height: 14),
        ],
        if (_temFrases) ...[
          // Motion studio: legenda palavra a palavra da frase
          // atual e onda com a duracao real de cada frase,
          // arrastar busca o mesmo segundo do toque na frase.
          ValueListenableBuilder<double>(
            valueListenable: widget.segundos,
            builder: (contexto, posicao, _) {
              final total = widget.frases.last.fim;
              final atual = widget.frases.lastWhere(
                (f) => posicao >= f.inicio,
                orElse: () => widget.frases.first,
              );
              final palavras = atual.texto.split(RegExp(r'\s+'));
              final fatia = palavras.isEmpty
                  ? Duration.zero
                  : Duration(
                      milliseconds: (((atual.fim - atual.inicio) /
                                  palavras.length) *
                              1000)
                          .round());
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinhaLegendaMotion(
                      palavras: [
                        for (var i = 0; i < palavras.length; i++)
                          PalavraLegendaEstudos(
                            palavras[i],
                            Duration(
                                milliseconds:
                                    (atual.inicio * 1000).round()) +
                                fatia * i,
                            Duration(
                                    milliseconds:
                                        (atual.inicio * 1000).round()) +
                                fatia * (i + 1),
                          ),
                      ],
                      posicao:
                          Duration(milliseconds: (posicao * 1000).round()),
                      cor: Colors.white70,
                      corAtiva: widget.cor,
                      estilo: const TextStyle(
                          fontSize: 17, height: 1.45, color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    OndaAudioMotion(
                      amostras: [
                        for (final f in widget.frases)
                          total <= 0
                              ? 0.0
                              : ((f.fim - f.inicio) / total)
                                  .clamp(0.05, 1.0)
                                  .toDouble(),
                      ],
                      posicao: total <= 0 ? 0 : posicao / total,
                      onBuscar: (v) =>
                          widget.aoBuscarSegundos?.call(v * total),
                      altura: 56,
                      cor: Colors.white24,
                      corTocada: widget.cor,
                      rotuloSemantico: 'Posição da transcrição',
                    ),
                    const SizedBox(height: 14),
                  ]);
            },
          ),
          Container(
            height: (MediaQuery.sizeOf(context).height * 0.7).clamp(
              500.0,
              700.0,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF181819),
              borderRadius: BorderRadius.circular(20),
            ),
            clipBehavior: Clip.antiAlias,
            child: TranscricaoSincronizadaEstudos(
              frases: widget.frases,
              tabelas: widget.tabelas,
              segundos: widget.segundos,
              corDestaque: widget.cor,
              aoTocarFrase: (frase) =>
                  widget.aoBuscarSegundos?.call(frase.inicio),
            ),
          ),
        ] else if (_temTexto)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF181819),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              widget.texto!.trim(),
              style: const TextStyle(
                color: Color(0xFFE4E4E7),
                fontSize: 18,
                height: 1.55,
                fontWeight: FontWeight.w400,
              ),
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: widget.cor.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'Transcrição deste áudio em produção. '
              'Ela aparece aqui assim que ficar pronta.',
              style: TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
            ),
          ),
      ],
    );
  }
}

/// Questao na tela enquanto narra: segmento do enunciado
/// acende na cena dele, alternativa errada risca ao ser
/// descartada e a certa so acende por ultimo.
class _QuestaoVisualSincronizada extends StatelessWidget {
  const _QuestaoVisualSincronizada({
    required this.questao,
    required this.frases,
    required this.segundos,
    required this.cor,
  });
  final QuestaoVisualTranscricaoEstudos questao;
  final List<FraseTranscricaoEstudos> frases;
  final ValueListenable<double> segundos;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: segundos,
      builder: (context, posicao, _) {
        final atual = fraseAtualTranscricao(frases, posicao);
        final foco = atual >= 0 ? frases[atual].foco ?? '' : '';
        bool descartada(String letra) {
          final alvo = 'alt-${letra.toLowerCase()}-descarta';
          return frases.take(atual + 1).any((f) => f.foco == alvo);
        }

        final certaRevelada =
            foco == 'alt-d' || foco == 'alt-d-certa' || foco == 'fecho';
        // Card flutuante da alternativa, ordem de Mason em
        // 2026-12-23: enquanto narra a alternativa, um card
        // flutua sobre a questao explicando o porque, descartada
        // em vermelho, certa em verde, analisando em ambar.
        final altFoco = RegExp(r'^alt-([a-d])(-descarta|-certa)?$')
            .firstMatch(foco);
        final letraFlutuante = altFoco?.group(1)?.toUpperCase();
        final estadoFlutuante = altFoco?.group(2);
        final corFlutuante = estadoFlutuante == '-descarta'
            ? const Color(0xFFFF5252)
            : estadoFlutuante == '-certa'
            ? const Color(0xFF22C55E)
            : const Color(0xFFF59E0B);
        final rotuloFlutuante = estadoFlutuante == '-descarta'
            ? 'Descartada, e o porquê'
            : estadoFlutuante == '-certa'
            ? 'A certa, e o porquê'
            : 'Analisando esta alternativa';
        return Stack(
          children: [
            Container(
              key: const Key('questao-visual-sincronizada'),
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                letraFlutuante == null ? 16 : 118,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF181819),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cor.withValues(alpha: .45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    questao.titulo,
                    style: TextStyle(
                      color: cor,
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  if (questao.area != null || questao.tema != null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (questao.area != null)
                          Container(
                            key: const Key('questao-area-destaque'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: cor,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              questao.area!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        if (questao.tema != null)
                          Container(
                            key: const Key('questao-tema-destaque'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B)
                                  .withValues(alpha: .18),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(0xFFF59E0B),
                                width: 1.4,
                              ),
                            ),
                            child: Text(
                              questao.tema!,
                              style: const TextStyle(
                                color: Color(0xFFFBBF24),
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  RichText(
                    text: TextSpan(
                      children: [
                        for (final seg in questao.segmentos)
                          TextSpan(
                            text: seg.texto,
                            style: seg.temGrifo
                                ? TextStyle(
                                    // Grifo pronto, regra 389: cada
                                    // palavra chave ja grifada na cor
                                    // propria dela, negrito padrao
                                    // sempre, acendendo mais forte na
                                    // cena dela.
                                    color: Colors.white,
                                    backgroundColor: Color(seg.grifoCorArgb!)
                                        .withValues(
                                          alpha: foco == seg.chaveId
                                              ? .72
                                              : .38,
                                        ),
                                    decoration: TextDecoration.underline,
                                    decorationColor: Color(seg.grifoCorArgb!),
                                    decorationThickness: 2.4,
                                    fontSize: 16,
                                    height: 1.45,
                                    fontWeight: FontWeight.w400,
                                  )
                                : TextStyle(
                                    color: foco == seg.id
                                        ? Colors.white
                                        : const Color(0xFFB9BDC7),
                                    backgroundColor: foco == seg.id
                                        ? cor.withValues(alpha: .55)
                                        : null,
                                    fontSize: 16,
                                    height: 1.45,
                                    fontWeight: foco == seg.id
                                        ? FontWeight.w400
                                        : FontWeight.w400,
                                  ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final seg in questao.segmentos.where(
                        (s) => s.temGrifo,
                      ))
                        Container(
                          key: Key('grifo-chip-${seg.chaveId}'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Color(seg.grifoCorArgb!).withValues(
                              alpha: foco == seg.chaveId ? .42 : .16,
                            ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Color(seg.grifoCorArgb!),
                              width: foco == seg.chaveId ? 2 : 1.2,
                            ),
                          ),
                          child: Text(
                            seg.rotuloGrifo ?? seg.texto,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  for (final alt in questao.alternativas) ...[
                    Builder(
                      builder: (context) {
                        final ehCerta = alt.letra == questao.gabarito;
                        final caiu = !ehCerta && descartada(alt.letra);
                        final acesa =
                            foco == 'alt-${alt.letra.toLowerCase()}' ||
                            foco == 'alt-${alt.letra.toLowerCase()}-descarta' ||
                            (ehCerta && certaRevelada);
                        return Opacity(
                          opacity: caiu
                              ? .45
                              : (ehCerta && !certaRevelada ? .55 : 1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: acesa
                                  ? cor.withValues(alpha: .18)
                                  : Colors.white.withValues(alpha: .04),
                              borderRadius: BorderRadius.circular(12),
                              border: acesa
                                  ? Border.all(color: cor.withValues(alpha: .7))
                                  : null,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${alt.letra})',
                                  style: TextStyle(
                                    color: cor,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    alt.texto,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.5,
                                      height: 1.35,
                                      decoration: caiu
                                          ? TextDecoration.lineThrough
                                          : null,
                                      fontWeight: acesa
                                          ? FontWeight.w400
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                                if (caiu)
                                  const Icon(
                                    Icons.close_rounded,
                                    color: Color(0xFFFF5252),
                                    size: 20,
                                  ),
                                if (ehCerta && certaRevelada)
                                  const Icon(
                                    Icons.check_circle,
                                    color: Color(0xFF22C55E),
                                    size: 20,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            if (letraFlutuante != null && atual >= 0)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  child: Container(
                    key: Key('card-flutuante-alt-$foco'),
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
                    decoration: BoxDecoration(
                      color: const Color(0xFF101114),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: corFlutuante, width: 1.6),
                      boxShadow: [
                        BoxShadow(
                          color: corFlutuante.withValues(alpha: .35),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: corFlutuante,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                letraFlutuante,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w400,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Alternativa $letraFlutuante · '
                                '$rotuloFlutuante',
                                style: TextStyle(
                                  color: corFlutuante,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                            Icon(
                              estadoFlutuante == '-descarta'
                                  ? Icons.close_rounded
                                  : estadoFlutuante == '-certa'
                                  ? Icons.check_circle
                                  : Icons.hearing_rounded,
                              color: corFlutuante,
                              size: 20,
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        if (questao.alternativas
                                .where((a) => a.letra == letraFlutuante)
                                .firstOrNull
                                ?.baseLegal !=
                            null) ...[
                          Text(
                            'Base legal: '
                            '${questao.alternativas.where((a) => a.letra == letraFlutuante).first.baseLegal}',
                            style: TextStyle(
                              color: corFlutuante,
                              fontSize: 13,
                              height: 1.3,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 5),
                        ],
                        Text(
                          frases[atual].texto,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            height: 1.35,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Chavinha da transcricao na mesma linha da velocidade,
/// lado direito, ordem de Mason em 2026-12-23: transcricao
/// nao aparece no menu de alternancia, ligar mostra so a
/// transcricao embaixo, desligar volta para as abas.
/// Estado claro, ligado na cor da funcao, desligado apagado.
class ChavinhaTranscricaoPlayerEstudos extends StatelessWidget {
  const ChavinhaTranscricaoPlayerEstudos({
    super.key,
    required this.ligada,
    required this.cor,
    required this.aoMudar,
  });
  final bool ligada;
  final Color cor;
  final ValueChanged<bool> aoMudar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ligada
          ? cor.withValues(alpha: .92)
          : Colors.black.withValues(alpha: .28),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        key: const Key('player-chavinha-transcricao'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => aoMudar(!ligada),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: ligada
                  ? Colors.white.withValues(alpha: .55)
                  : Colors.white.withValues(alpha: .3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.subtitles_outlined,
                size: 18,
                color: ligada ? Colors.white : Colors.white70,
              ),
              const SizedBox(width: 7),
              Text(
                'Transcrição',
                style: TextStyle(
                  color: ligada ? Colors.white : Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(width: 4),
              Switch(
                key: const Key('player-chavinha-transcricao-switch'),
                value: ligada,
                activeThumbColor: Colors.white,
                activeTrackColor: Colors.black.withValues(alpha: .35),
                inactiveThumbColor: Colors.white70,
                inactiveTrackColor: Colors.white.withValues(alpha: .18),
                onChanged: aoMudar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
