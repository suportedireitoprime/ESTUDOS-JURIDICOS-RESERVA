// Trilha do Praticar, ordem de Mason em 2026-12-21: igual as Licoes,
// bolinha numerada por etapa, tres estrelas pelo acerto e porcentagem
// da etapa e da trilha inteira. Vale para Questoes e Flashcards, com
// o mesmo desenho e a mesma regra de estrela, sem cada tela inventar
// a sua. Fundo da lista no escuro do Praticar, sem cinza claro.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'praticar_padrao_estudos.dart'
    show
        BotaoVoltarTopoFlutuanteEstudos,
        limiteVoltarTopoTrilhaEstudos;
import 'tema_estudos.dart';

class EtapaTrilhaPraticar {
  const EtapaTrilhaPraticar({
    required this.id,
    required this.titulo,
    required this.total,
    this.subtitulo = '',
    this.capitulo = '',
  });
  final String id;
  final String titulo;
  final String subtitulo;
  // Nulo aceito: objeto antigo do hot reload, criado antes do
  // campo capitulo existir, chega com o campo indefinido no web
  // e o trim quebrava a tela vermelha em 2026-12-24.
  final String? capitulo;
  final int total;

  // Todo uso passa por aqui, nunca direto no campo nulo:
  // busca, faixa e agrupamento recebem sempre texto.
  String get capituloTexto => capitulo?.trim() ?? '';
}

/// Grupo de capitulo da trilha grande, regra 576: capitulo
/// real quando a etapa traz capitulo, senao bloco de 10
/// etapas em ordem, nunca a lista inteira de uma vez.
class GrupoEtapasTrilhaPraticar {
  const GrupoEtapasTrilhaPraticar({required this.nome, required this.indices});
  final String nome;
  final List<int> indices;
}

List<GrupoEtapasTrilhaPraticar> agruparEtapasTrilhaPraticar(
  List<EtapaTrilhaPraticar> etapas,
) {
  final grupos = <GrupoEtapasTrilhaPraticar>[];
  var i = 0;
  while (i < etapas.length) {
    final capitulo = etapas[i].capituloTexto;
    if (capitulo.isNotEmpty) {
      final indices = <int>[];
      while (i < etapas.length && etapas[i].capituloTexto == capitulo) {
        indices.add(i);
        i++;
      }
      grupos.add(GrupoEtapasTrilhaPraticar(nome: capitulo, indices: indices));
    } else {
      final inicio = i;
      final indices = <int>[];
      while (i < etapas.length &&
          etapas[i].capituloTexto.isEmpty &&
          indices.length < 10) {
        indices.add(i);
        i++;
      }
      grupos.add(
        GrupoEtapasTrilhaPraticar(
          nome: 'Etapas ${inicio + 1} a $i',
          indices: indices,
        ),
      );
    }
  }
  return grupos;
}

class ResultadoEtapaTrilha {
  const ResultadoEtapaTrilha({required this.feitos, required this.acertos});
  final int feitos;
  final int acertos;
}

/// Estrelas da etapa: acertou tudo ou quase tudo, 3; foi bem, 2;
/// fez alguma coisa, 1; ainda nao fez, 0.
int estrelasEtapaTrilha(int feitos, int acertos) {
  if (feitos <= 0) return 0;
  final taxa = acertos.clamp(0, feitos) / feitos;
  if (taxa >= .9) return 3;
  if (taxa >= .7) return 2;
  return 1;
}

class TelaTrilhaPraticar extends StatefulWidget {
  const TelaTrilhaPraticar({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.cor,
    required this.chaveProgresso,
    required this.etapas,
    required this.onEtapa,
    this.rotuloItem = 'itens',
  });
  final String titulo;
  final String subtitulo;
  final Color cor;
  final String chaveProgresso;
  final List<EtapaTrilhaPraticar> etapas;
  final String rotuloItem;
  final Future<ResultadoEtapaTrilha?> Function(EtapaTrilhaPraticar etapa)
  onEtapa;

  @override
  State<TelaTrilhaPraticar> createState() => _TelaTrilhaPraticarState();
}

class _TelaTrilhaPraticarState extends State<TelaTrilhaPraticar> {
  Map<String, ResultadoEtapaTrilha> _resultados = const {};
  bool _abrindo = false;
  String _busca = '';
  final _buscaCtrl = TextEditingController();
  final _rolagem = ScrollController();
  bool _mostrarTopo = false;
  // Regra 637: grupo do menu de alternancia dos titulos,
  // igual as Pilulas, sem abrir folha a mais.
  int _grupoSelecionado = 0;

  @override
  void dispose() {
    _rolagem.dispose();
    _buscaCtrl.dispose();
    super.dispose();
  }

  bool _aoRolar(ScrollNotification notificacao) {
    final mostrar = notificacao.metrics.pixels > limiteVoltarTopoTrilhaEstudos;
    if (mostrar != _mostrarTopo) {
      setState(() => _mostrarTopo = mostrar);
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(widget.chaveProgresso);
    if (bruto == null || bruto.isEmpty) return;
    try {
      final mapa = jsonDecode(bruto);
      if (mapa is! Map) return;
      final lidos = <String, ResultadoEtapaTrilha>{};
      for (final e in mapa.entries) {
        final v = e.value;
        if (v is Map) {
          lidos[e.key.toString()] = ResultadoEtapaTrilha(
            feitos: (v['feitos'] as num?)?.toInt() ?? 0,
            acertos: (v['acertos'] as num?)?.toInt() ?? 0,
          );
        }
      }
      if (mounted) setState(() => _resultados = lidos);
    } catch (_) {
      // Progresso local ilegivel nao trava a trilha, comeca do zero.
    }
  }

  Future<void> _salvar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      widget.chaveProgresso,
      jsonEncode({
        for (final e in _resultados.entries)
          e.key: {'feitos': e.value.feitos, 'acertos': e.value.acertos},
      }),
    );
  }

  Future<void> _abrir(EtapaTrilhaPraticar etapa) async {
    if (_abrindo) return;
    _abrindo = true;
    try {
      final novo = await widget.onEtapa(etapa);
      if (novo == null || novo.feitos <= 0 || !mounted) return;
      final atual = _resultados[etapa.id];
      final feitos = ((atual?.feitos ?? 0) + novo.feitos).clamp(
        0,
        etapa.total > 0 ? etapa.total : 1 << 30,
      );
      final acertos = ((atual?.acertos ?? 0) + novo.acertos).clamp(0, feitos);
      setState(() {
        _resultados = {
          ..._resultados,
          etapa.id: ResultadoEtapaTrilha(feitos: feitos, acertos: acertos),
        };
      });
      await _salvar();
    } finally {
      _abrindo = false;
    }
  }

  Widget _estrelas(int quantas) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++)
        Icon(
          i < quantas ? Icons.star : Icons.star_border,
          size: 17,
          color: i < quantas ? const Color(0xFFFACC15) : corMutedTexto,
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final totalGeral = widget.etapas.fold<int>(0, (s, e) => s + e.total);
    var feitosGeral = 0;
    var estrelasGeral = 0;
    for (final etapa in widget.etapas) {
      final r = _resultados[etapa.id];
      if (r == null) continue;
      feitosGeral += r.feitos.clamp(0, etapa.total);
      estrelasGeral += estrelasEtapaTrilha(r.feitos, r.acertos);
    }
    final pctGeral = totalGeral == 0
        ? 0
        : (feitosGeral * 100 / totalGeral).round();
    return Scaffold(
      backgroundColor: corFundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context)
            ? larguraLeadingBotaoVoltarEstudos
            : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context),
              )
            : null,
        backgroundColor: corFundo,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w400),
        ),
      ),
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _aoRolar,
            child: ListView(
              controller: _rolagem,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                Padding(
                  padding: EdgeInsets.zero,
                  child: Text(
                    widget.subtitulo,
                    style: const TextStyle(
                      color: corMutedTexto,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  key: const Key('trilha-praticar-resumo'),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: corFundoPraticar,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: corBordaPraticar),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$feitosGeral de $totalGeral ${widget.rotuloItem} · $pctGeral%',
                              style: const TextStyle(
                                fontWeight: FontWeight.w400,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          _estrelas(
                            widget.etapas.isEmpty
                                ? 0
                                : (estrelasGeral / widget.etapas.length)
                                      .round(),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$estrelasGeral de ${widget.etapas.length * 3} estrelas',
                            style: const TextStyle(
                              color: corMutedTexto,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: totalGeral == 0 ? 0 : feitosGeral / totalGeral,
                        color: widget.cor,
                        backgroundColor: corBordaPraticar,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Acertou tudo na etapa, 3 estrelas. Foi bem, 2. Fez a etapa, 1.',
                        style: TextStyle(color: corMutedTexto, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (widget.etapas.isNotEmpty) ...[
                  Builder(
                    builder: (context) {
                      final proxima = widget.etapas.where((e) {
                        final r = _resultados[e.id];
                        return r == null || r.feitos < e.total;
                      }).firstOrNull;
                      if (proxima == null) return const SizedBox.shrink();
                      final comecou =
                          (_resultados[proxima.id]?.feitos ?? 0) > 0;
                      return SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('trilha-praticar-continuar'),
                          onPressed: () => _abrir(proxima),
                          icon: const Icon(Icons.play_arrow),
                          label: Text(
                            comecou
                                ? 'Continuar onde parou · ${proxima.titulo}'
                                : 'Começar · ${proxima.titulo}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('trilha-praticar-busca'),
                    controller: _buscaCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Buscar artigo, capítulo ou assunto',
                      hintStyle: const TextStyle(color: corMutedTexto),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: corMutedTexto,
                      ),
                      filled: true,
                      fillColor: corFundoPraticar,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (v) =>
                        setState(() => _busca = v.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 16),
                ],
                if (widget.etapas.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      'Trilha aguardando os assuntos do banco.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: corMutedTexto),
                    ),
                  ),
                // Regra 637, ordem de Wesley em 2026-12-25 as
                // 18:50: menu de alternancia igual ao das
                // Pilulas com os titulos, Titulo I com todas as
                // questoes daquele titulo na mesma tela, sem
                // abrir folha a mais, alternando elegante.
                // Busca atravessa todos os titulos.
                Builder(
                  builder: (context) {
                    final grupos = agruparEtapasTrilhaPraticar(
                      widget.etapas,
                    );
                    if (grupos.isEmpty) return const SizedBox.shrink();
                    final selecionado = _grupoSelecionado.clamp(
                      0,
                      grupos.length - 1,
                    );
                    bool combina(int i) =>
                        _busca.isEmpty ||
                        widget.etapas[i].titulo.toLowerCase().contains(
                          _busca,
                        ) ||
                        widget.etapas[i].capituloTexto
                            .toLowerCase()
                            .contains(_busca) ||
                        widget.etapas[i].subtitulo.toLowerCase().contains(
                          _busca,
                        );
                    final indices = _busca.isNotEmpty
                        ? [
                            for (var i = 0; i < widget.etapas.length; i++)
                              if (combina(i)) i,
                          ]
                        : grupos[selecionado].indices;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (grupos.length > 1) ...[
                          _menuTitulosTrilha(grupos, selecionado),
                          const SizedBox(height: 16),
                        ],
                        if (_busca.isEmpty && grupos.length > 1) ...[
                          Text(
                            grupos[selecionado].nome,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        for (final i in indices) ...[
                          if (_busca.isNotEmpty &&
                              widget.etapas[i].capituloTexto.isNotEmpty &&
                              (i == indices.first ||
                                  widget.etapas[i - 1].capituloTexto !=
                                      widget.etapas[i].capituloTexto))
                            _faixaCapitulo(
                              i,
                              widget.etapas[i].capituloTexto,
                            ),
                          _etapa(i, widget.etapas[i]),
                        ],
                        if (indices.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Text(
                              'Nada encontrado nesta busca.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: corMutedTexto),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          // Regra 637: sem botao fechar X a direita, so o
          // voltar a esquerda, ordem de Wesley em 2026-12-25.
          Positioned(
            right: 16,
            bottom: 20,
            child: BotaoVoltarTopoFlutuanteEstudos(
              key: const Key('trilha-praticar-voltar-topo'),
              visivel: _mostrarTopo,
              onPressed: () => _rolagem.animateTo(
                0,
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Menu de alternancia dos titulos, regra 637: mesmo
  /// desenho das Pilulas, card de 140 com Titulo I, Titulo
  /// II dentro e a faixa de questoes pequena, nome completo
  /// fora do card, carrossel sangrando ate as bordas.
  Widget _menuTitulosTrilha(
    List<GrupoEtapasTrilhaPraticar> grupos,
    int selecionado,
  ) {
    String rotuloCurto(String nome) =>
        RegExp(
          r'^(t[ií]tulo|cap[ií]tulo)\s+[ivxlcdm0-9]+',
          caseSensitive: false,
        ).firstMatch(nome)?.group(0) ??
        nome;
    return SizedBox(
      height: 76,
      child: OverflowBox(
        alignment: Alignment.centerLeft,
        minWidth: 0,
        maxWidth: MediaQuery.sizeOf(context).width,
        child: Transform.translate(
          offset: const Offset(-16, 0),
          child: SizedBox(
            width: MediaQuery.sizeOf(context).width,
            child: ListView.separated(
              key: const Key('trilha-praticar-titulos'),
              scrollDirection: Axis.horizontal,
              cacheExtent: 180,
              padding: const EdgeInsets.only(left: 16, right: 16),
              itemCount: grupos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, g) {
                final grupo = grupos[g];
                final ativo = g == selecionado && _busca.isEmpty;
                final total = grupo.indices.fold<int>(
                  0,
                  (t, i) => t + widget.etapas[i].total,
                );
                return SizedBox(
                  width: 140,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: Key('trilha-praticar-titulo-$g'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => setState(() {
                        _grupoSelecionado = g;
                        _busca = '';
                        _buscaCtrl.clear();
                      }),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: ativo
                              ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    widget.cor,
                                    Color.lerp(widget.cor, Colors.black, .28)!,
                                  ],
                                )
                              : null,
                          color: ativo
                              ? null
                              : Colors.white.withValues(
                                  alpha: g.isEven ? .055 : .02,
                                ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                rotuloCurto(grupo.nome),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            Text(
                              '$total ${widget.rotuloItem}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .7),
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Faixa do capitulo, regra 568: cita o capitulo de forma
  /// animada entrando deslizando, igual nas Licoes.
  Widget _faixaCapitulo(int indice, String capitulo) {
    final reduzir = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: Key('trilha-praticar-capitulo-$indice'),
      tween: Tween(begin: reduzir ? 1 : 0, end: 1),
      duration: Duration(milliseconds: reduzir ? 0 : 450),
      curve: Curves.easeOutCubic,
      builder: (_, t, filho) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.translate(
          offset: Offset((1 - t) * -24, 0),
          child: filho,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(top: 10, bottom: 12),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [widget.cor, Color.lerp(widget.cor, Colors.black, .35)!],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            const Icon(Icons.menu_book_outlined, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                capitulo,
                softWrap: true,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _etapa(
    int indice,
    EtapaTrilhaPraticar etapa, {
    VoidCallback? onDepois,
  }) {
    final r = _resultados[etapa.id];
    final feitos = (r?.feitos ?? 0).clamp(0, etapa.total);
    final acertos = r?.acertos ?? 0;
    final pct = etapa.total == 0 ? 0 : (feitos * 100 / etapa.total).round();
    final estrelas = estrelasEtapaTrilha(feitos, acertos);
    final concluida = etapa.total > 0 && feitos >= etapa.total;
    final ultima = indice == widget.etapas.length - 1;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Faixa esquerda inteira azul, linha do tempo continua,
          // ordem de Mason em 2026-12-21: fundo do lado esquerdo
          // azul todo, nao so o circulo. Segmentos encostam sem
          // emenda, ponta arredondada so no comeco e no fim.
          Container(
            key: Key('trilha-praticar-faixa-${indice + 1}'),
            width: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  widget.cor,
                  Color.lerp(widget.cor, Colors.black, .28)!,
                ],
              ),
              borderRadius: BorderRadius.vertical(
                top: indice == 0 ? const Radius.circular(26) : Radius.zero,
                bottom: ultima ? const Radius.circular(26) : Radius.zero,
              ),
            ),
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned(
                  top: indice == 0 ? 33 : 0,
                  bottom: ultima ? null : 0,
                  height: ultima ? 33 : null,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                Container(
                  key: Key('trilha-praticar-bolinha-${indice + 1}'),
                  width: 42,
                  height: 42,
                  margin: const EdgeInsets.only(top: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: concluida
                          ? const Color(0xFF22C55E)
                          : const Color(0xFF93C5FD),
                      width: 3,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x66000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: concluida
                      ? const Icon(
                          Icons.check,
                          color: Color(0xFF16A34A),
                          size: 22,
                        )
                      : Text(
                          '${indice + 1}º',
                          style: const TextStyle(
                            color: Color(0xFF1D4ED8),
                            fontWeight: FontWeight.w400,
                            fontSize: 14,
                          ),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12, top: 6),
              child: InkWell(
                key: Key('trilha-praticar-etapa-${indice + 1}'),
                onTap: () async {
                  await _abrir(etapa);
                  onDepois?.call();
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  // Regra 574: altura unica responsiva, cresce
                  // com fonte ampliada e tela estreita para o
                  // titulo quebrar completo sem cortar.
                  height:
                      (MediaQuery.sizeOf(context).width < 380 ? 154.0 : 138.0) *
                      MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: corFundoPraticar,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: feitos > 0 ? widget.cor : corBordaPraticar,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        etapa.titulo,
                        maxLines: 2,
                        softWrap: true,
                        style: const TextStyle(
                          fontWeight: FontWeight.w400,
                          fontSize: 15,
                        ),
                      ),
                      if (etapa.subtitulo.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          etapa.subtitulo,
                          maxLines: MediaQuery.sizeOf(context).width < 380
                              ? 3
                              : 2,
                          softWrap: true,
                          style: const TextStyle(
                            color: corMutedTexto,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _estrelas(estrelas),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '$feitos de ${etapa.total} ${widget.rotuloItem} · $pct%',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: corMutedTexto,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            color: corMutedTexto,
                            size: 18,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: etapa.total == 0 ? 0 : feitos / etapa.total,
                        color: widget.cor,
                        backgroundColor: corBordaPraticar,
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
