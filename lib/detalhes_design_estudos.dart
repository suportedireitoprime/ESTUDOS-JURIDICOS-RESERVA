// Detalhes de design do reel enviado por Wesley em 2026-12-23,
// adaptados ao padrao do Estudos, sem marca nem desenho do autor:
// 1 pulsar para confirmar, 2 expandir o cartao, 3 icone com
// desfoque, 4 efeito elastico, 5 revelar com mascara, 6 escurecer
// o fundo, 7 uso frequente primeiro e 8 Lei de Fitts, alvo grande
// e perto. Os itens 9 e 10 nao apareciam no quadro conferido do
// video, entao nada foi inventado para eles.
import 'package:material_ui/material_ui.dart';

import 'design_vacatio.dart' show movimentoDesignLigado;

/// Fundo escurecido unico de folha e dialogo, detalhe 6 do reel.
/// Escurece o que esta atras para o olho ficar no conteudo aberto,
/// sem desfoque de tela cheia, que e caro no Galaxy.
const corFundoEscurecidoEstudos = Color(0xB8000000);

/// Icone com desfoque atras, detalhe 3 do reel. O brilho e um
/// degrade radial barato atras do icone, nunca desfoque de fundo,
/// para nao gastar o teto de desfoque da regra de arquitetura leve.
class IconeDesfoqueEstudos extends StatelessWidget {
  const IconeDesfoqueEstudos({
    super.key,
    required this.icone,
    required this.cor,
    this.tamanho = 24,
  });

  final IconData icone;
  final Color cor;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final caixa = tamanho * 1.9;
    return SizedBox(
      width: caixa,
      height: caixa,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            key: const Key('icone-desfoque-brilho'),
            width: caixa,
            height: caixa,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  cor.withValues(alpha: .38),
                  cor.withValues(alpha: .12),
                  cor.withValues(alpha: 0),
                ],
                stops: const [0, .55, 1],
              ),
            ),
          ),
          Icon(icone, color: cor, size: tamanho),
        ],
      ),
    );
  }
}

/// Botao de confirmar com pulso, elastico e Lei de Fitts,
/// detalhes 1, 4 e 8 do reel: alvo grande de 56 de altura e
/// largura total perto do polegar, anel pulsando devagar so com a
/// tela ativa e sem reducao de movimento, e encolhe elastico ao
/// apertar para a pessoa sentir que confirmou. Carregando mostra
/// o giro e para o pulso.
class BotaoConfirmarPulsoEstudos extends StatefulWidget {
  const BotaoConfirmarPulsoEstudos({
    super.key,
    required this.texto,
    required this.onPressed,
    this.cor = const Color(0xFFE61942),
    this.icone,
    this.carregando = false,
  });

  final String texto;
  final VoidCallback? onPressed;
  final Color cor;
  final IconData? icone;
  final bool carregando;

  @override
  State<BotaoConfirmarPulsoEstudos> createState() =>
      _BotaoConfirmarPulsoEstudosState();
}

class _BotaoConfirmarPulsoEstudosState extends State<BotaoConfirmarPulsoEstudos>
    with SingleTickerProviderStateMixin {
  AnimationController? _pulsoControlador;
  bool _apertado = false;

  AnimationController get _pulso => _pulsoControlador ??= AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void dispose() {
    _pulsoControlador?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ativo = widget.onPressed != null && !widget.carregando;
    final movimento = ativo && movimentoDesignLigado(context);
    if (movimento && !_pulso.isAnimating) {
      _pulso.repeat(reverse: true);
    } else if (!movimento && (_pulsoControlador?.isAnimating ?? false)) {
      _pulso.stop();
    }
    final botao = Semantics(
      button: true,
      enabled: ativo,
      label: widget.texto,
      child: GestureDetector(
        onTapDown: ativo ? (_) => setState(() => _apertado = true) : null,
        onTapUp: ativo ? (_) => setState(() => _apertado = false) : null,
        onTapCancel: ativo ? () => setState(() => _apertado = false) : null,
        child: AnimatedScale(
          key: const Key('botao-confirmar-elastico'),
          scale: _apertado ? .96 : 1,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 320),
          curve: Curves.elasticOut,
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton(
              onPressed: ativo ? widget.onPressed : null,
              style: FilledButton.styleFrom(
                backgroundColor: widget.cor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: widget.cor.withValues(alpha: .5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 8,
                shadowColor: widget.cor.withValues(alpha: .25),
              ),
              child: widget.carregando
                  // Regra 660, 0,1 segundo: rodinha mais texto de
                  // estado, Salvando, Entrando, nunca botao mudo.
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                        if (widget.texto.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                widget.texto,
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.texto,
                              maxLines: 1,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                        if (widget.icone != null) ...[
                          const SizedBox(width: 8),
                          Icon(widget.icone, size: 16),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
    if (!movimento) return botao;
    return AnimatedBuilder(
      animation: _pulso,
      builder: (context, filho) {
        final t = Curves.easeInOut.transform(_pulso.value);
        return Container(
          key: const Key('botao-confirmar-pulso'),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: widget.cor.withValues(alpha: .16 + .20 * t),
                blurRadius: 14 + 16 * t,
                spreadRadius: 1 + 3 * t,
              ),
            ],
          ),
          child: filho,
        );
      },
      child: botao,
    );
  }
}

/// Cartao que expande elastico revelando com mascara, detalhes 2,
/// 4 e 5 do reel: tocar no cabecalho abre o conteudo descendo com
/// recorte, sem salto de layout, e o icone ganha o desfoque atras.
/// Alvo do cabecalho com 56 de altura, Lei de Fitts.
class CartaoExpansivelElasticoEstudos extends StatefulWidget {
  const CartaoExpansivelElasticoEstudos({
    super.key,
    required this.titulo,
    required this.icone,
    required this.cor,
    required this.child,
    this.subtitulo,
    this.abertoInicial = false,
  });

  final String titulo;
  final String? subtitulo;
  final IconData icone;
  final Color cor;
  final Widget child;
  final bool abertoInicial;

  @override
  State<CartaoExpansivelElasticoEstudos> createState() =>
      _CartaoExpansivelElasticoEstudosState();
}

class _CartaoExpansivelElasticoEstudosState
    extends State<CartaoExpansivelElasticoEstudos> {
  bool? _aberto;

  @override
  Widget build(BuildContext context) {
    final aberto = _aberto ??= widget.abertoInicial;
    final semMovimento = MediaQuery.disableAnimationsOf(context);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF444852)),
      ),
      child: Column(
        children: [
          Semantics(
            button: true,
            expanded: aberto,
            label: widget.titulo,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => _aberto = !aberto),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Row(
                    children: [
                      IconeDesfoqueEstudos(
                        icone: widget.icone,
                        cor: widget.cor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              widget.titulo,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            if (widget.subtitulo != null)
                              Text(
                                widget.subtitulo!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFB8BCC6),
                                  fontSize: 12.5,
                                ),
                              ),
                          ],
                        ),
                      ),
                      AnimatedRotation(
                        turns: aberto ? .5 : 0,
                        duration: semMovimento
                            ? Duration.zero
                            : const Duration(milliseconds: 320),
                        curve: Curves.elasticOut,
                        child: const Icon(
                          Icons.expand_more,
                          color: Colors.white70,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            key: const Key('cartao-expansivel-elastico'),
            duration: semMovimento
                ? Duration.zero
                : const Duration(milliseconds: 420),
            curve: Curves.elasticOut,
            alignment: Alignment.topCenter,
            child: aberto
                ? ClipRect(
                    key: const Key('cartao-revelar-mascara'),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: widget.child,
                    ),
                  )
                : const SizedBox(width: double.infinity, height: 0),
          ),
        ],
      ),
    );
  }
}

/// Item de atalho com contagem de uso, detalhe 7 do reel.
class ItemUsoFrequenteEstudos {
  const ItemUsoFrequenteEstudos({
    required this.titulo,
    required this.icone,
    required this.cor,
    required this.usos,
    this.onTap,
  });

  final String titulo;
  final IconData icone;
  final Color cor;
  final int usos;
  final VoidCallback? onTap;
}

/// Uso frequente primeiro, detalhe 7 do reel, com Lei de Fitts:
/// quem a pessoa mais usa sobe para o topo e ganha alvo maior de
/// 64, os demais ficam com 56, todos perto e faceis de acertar.
class AtalhosUsoFrequenteEstudos extends StatelessWidget {
  const AtalhosUsoFrequenteEstudos({super.key, required this.itens});

  final List<ItemUsoFrequenteEstudos> itens;

  @override
  Widget build(BuildContext context) {
    final ordenados = [...itens]..sort((a, b) => b.usos.compareTo(a.usos));
    return Column(
      children: [
        for (var i = 0; i < ordenados.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Material(
            color: const Color(0xFF2E3036),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              key: Key('atalho-frequente-${ordenados[i].titulo}'),
              borderRadius: BorderRadius.circular(16),
              onTap: ordenados[i].onTap,
              child: SizedBox(
                height: i == 0 ? 64 : 56,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      IconeDesfoqueEstudos(
                        icone: ordenados[i].icone,
                        cor: ordenados[i].cor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          ordenados[i].titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: i == 0 ? 16.5 : 15,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      if (i == 0 && ordenados[i].usos > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: ordenados[i].cor.withValues(alpha: .18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Mais usado',
                            style: TextStyle(
                              color: ordenados[i].cor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Reel 20 animacoes, ordem de Wesley em 2026-12-23 ──────────
// Capa conferida do reel DhLbCn5A3WK, grade de 20 microinteracoes
// visiveis: cartao inclinado, +1 ao adicionar, check com confetes,
// erro no campo, card que expande, menu de acoes, alternancia
// mensal e anual com preco, paisagem em camadas, grafico por
// periodo, icone que desenha, progresso em capsula, card de foto,
// avisos empilhados, tema por horario, segurar para confirmar,
// cards em profundidade, saudacao, sino com selo, mapa com pino e
// marca que monta. Sem midia do video no conector, movimento exato
// nao foi inventado: vale o que a capa mostra, adaptado ao Estudos
// e as regras que ja mandam, Resumos parado, so central anima,
// fundo fixo e nada de loop decorativo fora da tela.

/// Erro ou aviso colado no formulario, tile Entrar do reel: entra
/// deslizando curto com icone e borda da cor, sem empurrar a tela
/// de surpresa alem do proprio aviso. Reduzir movimento entra seco.
class ErroInlineEstudos extends StatelessWidget {
  const ErroInlineEstudos({
    super.key,
    required this.texto,
    required this.erro,
  });

  final String texto;
  final bool erro;

  @override
  Widget build(BuildContext context) {
    final cor = erro ? const Color(0xFFF87171) : const Color(0xFF22C55E);
    final semMovimento = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: const Key('erro-inline-estudos'),
      tween: Tween(begin: semMovimento ? 1 : 0, end: 1),
      duration: semMovimento
          ? Duration.zero
          : const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, t, filho) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 6 * (1 - t)),
          child: filho,
        ),
      ),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: cor.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cor.withValues(alpha: .45)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(
            erro ? Icons.error_outline : Icons.check_circle_outline,
            size: 18,
            color: cor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Colors.white,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Confirmacao com check e confetes, tile Pedido confirmado do
/// reel: circulo com certo entrando elastico uma vez e confetes
/// deterministicos caindo uma vez, sem loop e sem pacote novo.
/// Reduzir movimento mostra so o check parado.
class ConfirmacaoCheckConfetesEstudos extends StatefulWidget {
  const ConfirmacaoCheckConfetesEstudos({
    super.key,
    this.tamanho = 84,
    this.cor = const Color(0xFF10B981),
  });

  final double tamanho;
  final Color cor;

  @override
  State<ConfirmacaoCheckConfetesEstudos> createState() =>
      _ConfirmacaoCheckConfetesEstudosState();
}

class _ConfirmacaoCheckConfetesEstudosState
    extends State<ConfirmacaoCheckConfetesEstudos>
    with SingleTickerProviderStateMixin {
  AnimationController? _controlador;

  @override
  void dispose() {
    _controlador?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semMovimento = !movimentoDesignLigado(context);
    final controlador = _controlador ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (semMovimento) {
      controlador.value = 1;
    } else if (!controlador.isAnimating && controlador.value == 0) {
      controlador.forward();
    }
    return SizedBox(
      key: const Key('confirmacao-check-confetes'),
      width: widget.tamanho * 1.9,
      height: widget.tamanho * 1.35,
      child: AnimatedBuilder(
        animation: controlador,
        builder: (context, _) {
          final t = controlador.value;
          final escala = semMovimento
              ? 1.0
              : Curves.elasticOut.transform(t.clamp(0.0, 1.0));
          return Stack(alignment: Alignment.center, children: [
            if (!semMovimento)
              Positioned.fill(
                child: CustomPaint(
                  key: const Key('confirmacao-confetes'),
                  painter: _ConfetesPainter(t),
                ),
              ),
            Transform.scale(
              scale: escala,
              child: Container(
                width: widget.tamanho,
                height: widget.tamanho,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.cor,
                ),
                child: Icon(
                  Icons.check,
                  color: Colors.white,
                  size: widget.tamanho * .55,
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _ConfetesPainter extends CustomPainter {
  const _ConfetesPainter(this.t);

  final double t;

  static const _cores = [
    Color(0xFFF59E0B),
    Color(0xFFE61942),
    Color(0xFF22C55E),
    Color(0xFF38BDF8),
    Color(0xFFFDE68A),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final pintura = Paint();
    for (var i = 0; i < 26; i++) {
      final semente = (i * 37 % 100) / 100;
      final x = size.width * (0.06 + 0.88 * semente);
      final atraso = (i % 7) / 14;
      final progresso = ((t - atraso) / (1 - atraso)).clamp(0.0, 1.0);
      final y = size.height * (0.05 + 0.85 * progresso);
      pintura.color = _cores[i % _cores.length]
          .withValues(alpha: (1 - progresso) * .95);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progresso * 4 + i);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 7, height: 4),
        pintura,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfetesPainter antigo) => antigo.t != t;
}

/// Aviso empilhado, tile Backup feito e Foto salva do reel: cartao
/// escuro arredondado flutuando com sombra em camadas, entra de
/// baixo pelo SnackBar flutuante e sai sozinho. Um por vez, o novo
/// substitui o anterior para nao empilhar fila na tela.
void mostrarAvisoEmpilhadoEstudos(BuildContext context, String mensagem) {
  final mensageiro = ScaffoldMessenger.of(context);
  mensageiro.hideCurrentSnackBar();
  mensageiro.showSnackBar(
    SnackBar(
      key: const Key('aviso-empilhado-estudos'),
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF23242A),
      elevation: 10,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFF444852)),
      ),
      content: Row(children: [
        const Icon(Icons.check_circle_outline, size: 19, color: Color(0xFF22C55E)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            mensagem,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
      ]),
    ),
  );
}

/// Segurar para confirmar, tile Toque pra confirmar do reel: anel
/// enche enquanto a pessoa segura e so confirma no fim, soltar
/// antes cancela. Para acao destrutiva ou irreversivel, nunca para
/// toque comum. Reduzir movimento confirma no toque simples.
class SegurarParaConfirmarEstudos extends StatefulWidget {
  const SegurarParaConfirmarEstudos({
    super.key,
    required this.texto,
    required this.onConfirmado,
    this.cor = const Color(0xFFE61942),
  });

  final String texto;
  final VoidCallback onConfirmado;
  final Color cor;

  @override
  State<SegurarParaConfirmarEstudos> createState() =>
      _SegurarParaConfirmarEstudosState();
}

class _SegurarParaConfirmarEstudosState
    extends State<SegurarParaConfirmarEstudos>
    with SingleTickerProviderStateMixin {
  AnimationController? _controlador;

  @override
  void dispose() {
    _controlador?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semMovimento = MediaQuery.disableAnimationsOf(context);
    final controlador = _controlador ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addStatusListener((estado) {
        if (estado == AnimationStatus.completed) widget.onConfirmado();
      });
    return Semantics(
      button: true,
      label: '${widget.texto}, segure para confirmar',
      child: GestureDetector(
        key: const Key('segurar-para-confirmar'),
        onTapDown: (_) {
          if (semMovimento) {
            widget.onConfirmado();
          } else {
            controlador.forward(from: 0);
          }
        },
        onTapUp: (_) {
          if (!semMovimento && !controlador.isCompleted) {
            controlador.reverse();
          }
        },
        onTapCancel: () {
          if (!semMovimento && !controlador.isCompleted) {
            controlador.reverse();
          }
        },
        child: AnimatedBuilder(
          animation: controlador,
          builder: (context, _) => Container(
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF2E3036),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: widget.cor.withValues(alpha: .6)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  value: semMovimento ? 0 : controlador.value,
                  strokeWidth: 3,
                  color: widget.cor,
                  backgroundColor: widget.cor.withValues(alpha: .18),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  widget.texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Contador que sobe, tile +1 Adicionar do reel: tocar no filho
/// mostra um selo com o texto subindo e sumindo uma vez, para
/// favoritar, adicionar e concluir sem abrir outra tela.
class ContadorMaisUmEstudos extends StatefulWidget {
  const ContadorMaisUmEstudos({
    super.key,
    required this.child,
    required this.onTap,
    this.texto = '+1',
    this.cor = const Color(0xFF22C55E),
  });

  final Widget child;
  final VoidCallback onTap;
  final String texto;
  final Color cor;

  @override
  State<ContadorMaisUmEstudos> createState() =>
      _ContadorMaisUmEstudosState();
}

class _ContadorMaisUmEstudosState extends State<ContadorMaisUmEstudos>
    with SingleTickerProviderStateMixin {
  AnimationController? _controlador;

  @override
  void dispose() {
    _controlador?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semMovimento = MediaQuery.disableAnimationsOf(context);
    final controlador = _controlador ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    return Stack(clipBehavior: Clip.none, children: [
      GestureDetector(
        key: const Key('contador-mais-um-toque'),
        onTap: () {
          widget.onTap();
          if (!semMovimento) controlador.forward(from: 0);
        },
        child: widget.child,
      ),
      Positioned(
        top: -14,
        right: 6,
        child: AnimatedBuilder(
          animation: controlador,
          builder: (context, _) {
            final t = controlador.value;
            if (t == 0 || t == 1) return const SizedBox.shrink();
            return Opacity(
              key: const Key('contador-mais-um-selo'),
              opacity: 1 - t,
              child: Transform.translate(
                offset: Offset(0, -22 * t),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: widget.cor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    widget.texto,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

/// Progresso em capsula, tile 85 por cento enviando do reel:
/// capsula vertical enchendo de baixo com o numero ao lado, para
/// download, envio e progresso fechado. Valor fora de 0 a 1 trava.
class ProgressoCapsulaEstudos extends StatelessWidget {
  const ProgressoCapsulaEstudos({
    super.key,
    required this.valor,
    this.rotulo,
    this.cor = const Color(0xFFE61942),
  });

  final double valor;
  final String? rotulo;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final v = valor.clamp(0.0, 1.0);
    final semMovimento = MediaQuery.disableAnimationsOf(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        key: const Key('progresso-capsula'),
        width: 34,
        height: 92,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFF2E3036),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFF444852)),
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedContainer(
            duration: semMovimento
                ? Duration.zero
                : const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            height: 92 * v,
            color: cor,
          ),
        ),
      ),
      const SizedBox(width: 12),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${(v * 100).round()}%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (rotulo != null)
            Text(
              rotulo!,
              style: const TextStyle(color: Color(0xFFB8BCC6), fontSize: 12.5),
            ),
        ],
      ),
    ]);
  }
}

/// Preco que troca animado, tile Mensal e Anual do reel: ao trocar
/// o periodo o preco desliza e desvanece para o novo, sem salto.
/// Reduzir movimento troca seco.
class PrecoTrocaAnimadaEstudos extends StatelessWidget {
  const PrecoTrocaAnimadaEstudos({
    super.key,
    required this.preco,
    this.estilo,
  });

  final String preco;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) {
    final semMovimento = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      key: const Key('preco-troca-animada'),
      duration: semMovimento
          ? Duration.zero
          : const Duration(milliseconds: 320),
      transitionBuilder: (filho, animacao) => FadeTransition(
        opacity: animacao,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .35),
            end: Offset.zero,
          ).animate(animacao),
          child: filho,
        ),
      ),
      child: Text(
        preco,
        key: ValueKey(preco),
        maxLines: 1,
        style: estilo ??
            const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
      ),
    );
  }
}
