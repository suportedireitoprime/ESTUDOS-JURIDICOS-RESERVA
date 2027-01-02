// Parte de resumos.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar resumos.dart.

part of 'resumos.dart';

/// Tela dedicada de cada atalho abaixo da busca dos Resumos,
/// ordem de Wesley em 2026-12-23 as 22:15: Favoritos,
/// Concluidos, Recentes, Estatisticas e Em Alta abrem tela nova
/// com titulo proprio e voltar padrao, nunca vista na mesma tela
/// nem folha. Conteudo so da funcao e do metodo aberto, busca
/// propria onde faz sentido e vazio honesto no conteudo.
class _TelaAtalhoResumos extends StatefulWidget {
  const _TelaAtalhoResumos({
    required this.atalho,
    required this.titulo,
    required this.descricao,
    required this.icone,
    required this.cor,
    required this.conteudo,
    this.comBusca = true,
  });
  final String atalho;
  final String titulo;
  final String descricao;
  final IconData icone;
  final Color cor;
  final bool comBusca;
  final Widget Function(
      BuildContext contexto, String busca, VoidCallback atualizar) conteudo;
  @override
  State<_TelaAtalhoResumos> createState() => _TelaAtalhoResumosState();
}

class _TelaAtalhoResumosState extends State<_TelaAtalhoResumos> {
  final _buscaCtrl = TextEditingController();
  String _busca = '';
  Timer? _timerBusca;

  @override
  void dispose() {
    _timerBusca?.cancel();
    _buscaCtrl.dispose();
    super.dispose();
  }

  // Regra 705: busca do atalho com espera curta, o conteudo
  // filtra uma vez na pausa da digitacao, nao a cada tecla.
  // Limpar volta na hora.
  void _aoBuscar(String valor) {
    _timerBusca?.cancel();
    if (valor.isEmpty) {
      setState(() => _busca = valor);
      return;
    }
    _timerBusca = Timer(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _busca = valor);
    });
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 32.0 : 16.0;
    return Scaffold(
      key: Key('tela-atalho-resumos-${widget.atalho}'),
      backgroundColor: _fundo,
      appBar: AppBar(
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(
            key: Key('resumos-atalho-voltar-${widget.atalho}'),
            onPressed: () => Navigator.maybePop(context)),
        backgroundColor: _fundo,
        title: Row(children: [
          Icon(widget.icone, color: widget.cor, size: 24),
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
      body: ListView(
        padding: EdgeInsets.fromLTRB(margem, 12, margem, 110),
        children: [
          Text(widget.descricao,
              style: const TextStyle(
                  color: Color(0xFFB8BCC6), fontSize: 13.5, height: 1.45)),
          const SizedBox(height: 16),
          if (widget.comBusca) ...[
            BuscaListaAudioEstudos(
              controller: _buscaCtrl,
              dica: 'Buscar em ${widget.titulo}',
              cor: widget.cor,
              chaveCampo: Key('resumos-atalho-busca-${widget.atalho}'),
              onChanged: _aoBuscar,
            ),
            const SizedBox(height: 16),
          ],
          widget.conteudo(context, _busca, () {
            if (mounted) setState(() {});
          }),
        ],
      ),
    );
  }
}

/// Fundo de capa da materia desenhado em codigo: degradê proprio,
/// colunas discretas, circulo de luz, icone grande e sigla. Sem
/// foto, sem pessoa e sem depender de asset por materia.
class _CapaMateriaResumo extends StatelessWidget {
  const _CapaMateriaResumo({required this.area});
  final String area;

  @override
  Widget build(BuildContext context) {
    final visual = _visualMateriaResumo(area);
    return Semantics(
      label: 'Capa de $area',
      image: true,
      child: ExcludeSemantics(
        child: LayoutBuilder(builder: (contexto, restricoes) {
          final largura = restricoes.maxWidth.isFinite
              ? restricoes.maxWidth
              : 64.0;
          final altura = restricoes.maxHeight.isFinite
              ? restricoes.maxHeight
              : 92.0;
          final pequena = largura < 52 || altura < 66;
          return DecoratedBox(
            key: const Key('resumos-capa-materia-codigo'),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(visual.$1, Colors.white, .18)!,
                  visual.$1,
                  Color.lerp(visual.$1, Colors.black, .62)!,
                ],
                stops: const [0, .48, 1],
              ),
            ),
            child: Stack(fit: StackFit.expand, children: [
              CustomPaint(painter: _FundoCapaMateriaResumo(visual.$1)),
              Positioned(
                right: pequena ? -8 : -12,
                bottom: pequena ? 8 : 16,
                child: Icon(visual.$2,
                    size: pequena ? 34 : 52,
                    color: Colors.white.withValues(alpha: .16)),
              ),
              Center(
                child: Padding(
                  padding: EdgeInsets.only(bottom: pequena ? 8 : 14),
                  child: Icon(visual.$2,
                      size: pequena ? 24 : 34, color: Colors.white),
                ),
              ),
              Positioned(
                left: 6,
                right: 6,
                bottom: 6,
                child: Text(visual.$3,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: .92),
                        fontSize: pequena ? 7.5 : 9,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.1)),
              ),
            ]),
          );
        }),
      ),
    );
  }
}

class _FundoCapaMateriaResumo extends CustomPainter {
  const _FundoCapaMateriaResumo(this.cor);
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final linha = Paint()
      ..color = Colors.white.withValues(alpha: .13)
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      final x = size.width * i / 4;
      canvas.drawLine(Offset(x, size.height * .12),
          Offset(x, size.height * .88), linha);
    }
    canvas.drawCircle(
      Offset(size.width * .82, size.height * .16),
      size.width * .34,
      Paint()..color = Colors.white.withValues(alpha: .10),
    );
    final brilho = Path()
      ..moveTo(-size.width * .2, size.height)
      ..lineTo(size.width * .55, 0)
      ..lineTo(size.width * .82, 0)
      ..lineTo(size.width * .08, size.height)
      ..close();
    canvas.drawPath(
        brilho, Paint()..color = Colors.white.withValues(alpha: .07));
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 3, size.width, 3),
      Paint()..color = Color.lerp(cor, Colors.white, .35)!,
    );
  }

  @override
  bool shouldRepaint(covariant _FundoCapaMateriaResumo oldDelegate) =>
      oldDelegate.cor != cor;
}

/// Folha de subtemas do tema, maximo de 88% da tela, igual ao real.
class _DialogoCarregandoResumo extends StatelessWidget {
  const _DialogoCarregandoResumo({required this.resumo});
  final ResumoJuridico resumo;

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    return AlertDialog(
      key: const Key('resumos-carregando-topico'),
      backgroundColor: _card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      content: SizedBox(
        width: largura < 420 ? largura - 96 : 340,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(color: corPainelResumos),
          const SizedBox(height: 16),
          Text(
            resumo.titulo,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: 6),
          const Text('Abrindo o resumo...',
              style: TextStyle(color: _muted, fontSize: 13)),
        ]),
      ),
    );
  }
}

class _DialogoErroResumo extends StatelessWidget {
  const _DialogoErroResumo({required this.resumo});
  final ResumoJuridico resumo;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('resumos-erro-topico'),
      backgroundColor: _card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Não foi possível abrir',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w400)),
      content: Text(
        'O texto de "${resumo.titulo}" não chegou agora. Confira a conexão e tente de novo.',
        style: const TextStyle(color: _muted, height: 1.45),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Fechar'),
        ),
        FilledButton(
          key: const Key('resumos-tentar-de-novo'),
          style: FilledButton.styleFrom(backgroundColor: corPainelResumos),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Tentar de novo'),
        ),
      ],
    );
  }
}

/// Folha de subtemas do tema na estrutura generica, ordem de
/// Wesley em 2026-12-23: busca propria, Todos, Concluidos e
/// Favoritos, barra de progresso geral e de cada subtema e
/// marca de concluido e favorito, tudo so do metodo aberto.
/// Tocar registra a abertura no metodo e devolve o resumo.
class _FolhaSubtemas extends StatefulWidget {
  const _FolhaSubtemas(
      {required this.area,
      required this.tema,
      required this.carregar,
      this.metodo});
  final String area;
  final String tema;
  final String? metodo;
  final Future<List<ResumoJuridico>> Function() carregar;
  @override
  State<_FolhaSubtemas> createState() => _FolhaSubtemasState();
}

class _FolhaSubtemasState extends State<_FolhaSubtemas> {
  List<ResumoJuridico> _lista = const [];
  bool _carregando = true;
  bool _erro = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = false;
    });
    try {
      final lista = await widget.carregar();
      if (!mounted) return;
      setState(() {
        _lista = lista;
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

  @override
  Widget build(BuildContext context) {
    if (_carregando || _erro || _lista.isEmpty) {
      final altura = MediaQuery.sizeOf(context).height;
      return Container(
        constraints: BoxConstraints(maxHeight: altura * 0.88),
        decoration: const BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          border: Border(top: BorderSide(color: _borda)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
          child: _carregando
              ? const EsqueletoListaAudioEstudos(linhas: 5)
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(
                      _erro
                          ? 'Não foi possível carregar os subtemas agora.'
                          : 'Nenhum subtema.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _muted, fontSize: 14)),
                  if (_erro) ...[
                    const SizedBox(height: 14),
                    OutlinedButton(
                        onPressed: _carregar,
                        child: const Text('Tentar de novo')),
                  ],
                ]),
        ),
      );
    }
    final funcao = funcaoEstruturaResumo(widget.metodo);
    return FolhaEstruturaEstudos(
      titulo: widget.tema,
      funcao: funcao,
      itens: [
        for (final resumo in _lista)
          ItemEstruturaEstudos(
            funcao: funcao,
            chave: chaveEstruturaResumo(resumo),
            titulo: resumo.titulo,
            subtitulo:
                '${widget.area} · ${rotuloMetodoResumo(widget.metodo)}',
            pronto: true,
          ),
      ],
      onAbrir: (item) {
        final escolhido = _lista
            .where((r) => chaveEstruturaResumo(r) == item.chave)
            .firstOrNull;
        if (escolhido != null) Navigator.pop(context, escolhido);
      },
    );
  }
}

enum _MetodoResumo {
  conceitos,
  cornell,
  feynman,
  sq3r,
  comparativas,
  fluxograma,
}

