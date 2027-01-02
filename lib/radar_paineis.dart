// Paineis e detalhes do Radar convertidos do Vacatio real:
// pages/RadarDeputados.tsx, RadarVotacoes.tsx, RadarRankings.tsx,
// RadarProposicoes.tsx, RadarDeputadoDetalhe.tsx e RadarPLDetalhe.tsx,
// com components/radar/DeputadosPanel.tsx, VotacoesPanel.tsx,
// RankingPanel.tsx e ProposicoesPanel.tsx.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'main.dart'
    show
        corBorda,
        corCard,
        corFundo,
        corMuted,
        corMutedTexto,
        corPrincipal,
        corTexto;
import 'radar_comum.dart';
import 'radar_dados.dart';

// ------------------------------------------------------- /radar/deputados

typedef CarregadorDeputadosRadar = Future<List<DeputadoRadar>> Function(
  String busca,
  String uf,
);
typedef CarregadorDeputadoDetalheRadar = Future<DeputadoDetalheRadar?> Function(
  String id,
);
typedef CarregadorDespesasRadar = Future<List<DespesaRadar>> Function(
  String id,
  int? ano,
);

class TelaRadarDeputados extends StatefulWidget {
  const TelaRadarDeputados({
    super.key,
    this.onVoltar,
    this.carregar,
    this.carregarDetalhe,
    this.carregarDespesas,
  });
  final VoidCallback? onVoltar;
  final CarregadorDeputadosRadar? carregar;
  final CarregadorDeputadoDetalheRadar? carregarDetalhe;
  final CarregadorDespesasRadar? carregarDespesas;

  @override
  State<TelaRadarDeputados> createState() => _TelaRadarDeputadosState();
}

class _TelaRadarDeputadosState extends State<TelaRadarDeputados> {
  List<DeputadoRadar> _deputados = const [];
  // Nome sem acento precomputado na carga, na mesma ordem de
  // _deputados, regra 705 B.
  List<String> _nomesSemAcento = const [];
  bool _carregando = true;
  String _busca = '';
  String _uf = '';
  // Lista preguicosa: 60 cartoes por vez, nao os 513 montados.
  int _limite = 60;
  // Filtro memoizado por lista, busca e uf: calculado uma
  // vez por build, nao quatro.
  List<DeputadoRadar>? _filtradosFonteMemo;
  String _filtradosBuscaMemo = '';
  String _filtradosUfMemo = '';
  List<DeputadoRadar>? _filtradosMemo;

  static final _reAcentoA = RegExp(r'[áàâãä]');
  static final _reAcentoE = RegExp(r'[éèêë]');
  static final _reAcentoI = RegExp(r'[íìîï]');
  static final _reAcentoO = RegExp(r'[óòôõö]');
  static final _reAcentoU = RegExp(r'[úùûü]');

  String _semAcento(String texto) => texto
      .toLowerCase()
      .replaceAll(_reAcentoA, 'a')
      .replaceAll(_reAcentoE, 'e')
      .replaceAll(_reAcentoI, 'i')
      .replaceAll(_reAcentoO, 'o')
      .replaceAll(_reAcentoU, 'u')
      .replaceAll('ç', 'c');

  void _definirDeputados(List<DeputadoRadar> dados) {
    _deputados = dados;
    _nomesSemAcento = [for (final d in dados) _semAcento(d.nome)];
    _filtradosMemo = null;
  }

  // Filtro no aparelho sobre a lista ja carregada: antes cada
  // tecla disparava consulta nova no servidor, sem debounce e
  // sem token, com resposta velha podendo vencer a nova.
  // Regra 705 B: nome pre-normalizado e resultado memoizado,
  // sem regex nos 513 nomes a cada leitura do build.
  List<DeputadoRadar> get _filtrados {
    final memo = _filtradosMemo;
    if (memo != null &&
        identical(_filtradosFonteMemo, _deputados) &&
        _filtradosBuscaMemo == _busca &&
        _filtradosUfMemo == _uf) {
      return memo;
    }
    final termo = _semAcento(_busca.trim());
    final filtrados = <DeputadoRadar>[
      for (var i = 0; i < _deputados.length; i++)
        if ((_uf.isEmpty || _deputados[i].uf == _uf) &&
            (termo.isEmpty || _nomesSemAcento[i].contains(termo)))
          _deputados[i],
    ];
    _filtradosFonteMemo = _deputados;
    _filtradosBuscaMemo = _busca;
    _filtradosUfMemo = _uf;
    _filtradosMemo = filtrados;
    return filtrados;
  }
  DeputadoRadar? _selecionado;
  DeputadoDetalheRadar? _detalhe;
  List<DespesaRadar> _despesas = const [];

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _carregando = true);
    try {
      final dados =
          await (widget.carregar ??
              ((b, u) => buscarDeputadosRadar(busca: b, uf: u)))('', '');
      if (mounted) setState(() => _definirDeputados(dados));
    } catch (_) {
      if (mounted) setState(() => _definirDeputados(const []));
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _selecionar(DeputadoRadar deputado) async {
    setState(() {
      _selecionado = deputado;
      _detalhe = null;
      _despesas = const [];
    });
    final resultados = await Future.wait<Object?>([
      (widget.carregarDetalhe ?? buscarDeputadoDetalheRadar)(deputado.id),
      (widget.carregarDespesas ??
          ((id, ano) =>
              buscarDespesasDeputadoRadar(id, ano: ano)))(deputado.id, null),
    ]);
    if (!mounted) return;
    setState(() {
      _detalhe = resultados[0] as DeputadoDetalheRadar?;
      _despesas = resultados[1] as List<DespesaRadar>;
    });
  }

  @override
  Widget build(BuildContext context) {
    final selecionado = _selecionado;
    final filtrados = _filtrados;
    return TelaBaseRadar(
      titulo: 'Deputados Federais',
      subtitulo: '513 deputados em exercício',
      onVoltar: widget.onVoltar,
      corpo: ConteudoRadar(
        children: selecionado != null
            ? _detalheDeputado(selecionado)
            : [
                Row(
                  children: [
                    Expanded(
                      child: CampoBuscaRadar(
                        hint: 'Buscar deputado...',
                        altura: 36,
                        onChanged: (v) => setState(() {
                          _busca = v;
                          _limite = 60;
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 84,
                      height: 36,
                      child: DropdownButtonFormField<String>(
                        initialValue: _uf,
                        dropdownColor: corCard,
                        style: const TextStyle(fontSize: 14, color: corTexto),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: corCard.withValues(alpha: .5),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: corBorda),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: corBorda),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem(value: '', child: Text('UF')),
                          for (final uf in ufsRadar)
                            DropdownMenuItem(value: uf, child: Text(uf)),
                        ],
                        onChanged: (v) => setState(() {
                          _uf = v ?? '';
                          _limite = 60;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_carregando)
                  const CarregandoRadar()
                else if (filtrados.isEmpty)
                  const VazioRadar(texto: 'Nenhum deputado encontrado.')
                else ...[
                  for (final deputado in filtrados.take(_limite)) ...[
                    CartaoRadar(
                      onTap: () => _selecionar(deputado),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          AvatarRadar(
                            nome: deputado.nome,
                            fotoUrl: deputado.fotoUrl,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  deputado.nome,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    color: corTexto,
                                  ),
                                ),
                                Text(
                                  '${deputado.partido} - ${deputado.uf}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: corMutedTexto,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (filtrados.length > _limite)
                    SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: () => setState(() => _limite += 60),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: corTexto,
                          side: BorderSide(color: corBorda),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Mostrar mais (${_limite} de ${filtrados.length})',
                        ),
                      ),
                    ),
                ],
              ],
      ),
    );
  }

  List<Widget> _detalheDeputado(DeputadoRadar deputado) {
    final total = _despesas.fold<double>(
      0,
      (soma, d) => soma + d.valorDocumento,
    );
    final detalhe = _detalhe;
    return [
      VoltarTextoRadar(
        onTap: () => setState(() {
          _selecionado = null;
          _detalhe = null;
        }),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          AvatarRadar(
            nome: deputado.nome,
            fotoUrl: deputado.fotoUrl,
            tamanho: 64,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deputado.nome,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: corTexto,
                  ),
                ),
                Text(
                  '${deputado.partido} - ${deputado.uf}',
                  style: const TextStyle(fontSize: 14, color: corMutedTexto),
                ),
                if (deputado.email.isNotEmpty)
                  Text(
                    deputado.email,
                    style: const TextStyle(fontSize: 12, color: corMutedTexto),
                  ),
              ],
            ),
          ),
        ],
      ),
      if (detalhe != null) ...[
        const SizedBox(height: 16),
        CartaoRadar(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (detalhe.nomeCivil.isNotEmpty)
                _linhaDado('Nome civil:', detalhe.nomeCivil),
              if (detalhe.dataNascimento.isNotEmpty)
                _linhaDado('Nascimento:', detalhe.dataNascimento),
              if (detalhe.escolaridade.isNotEmpty)
                _linhaDado('Escolaridade:', detalhe.escolaridade),
              if (detalhe.municipioNascimento.isNotEmpty)
                _linhaDado(
                  'Naturalidade:',
                  '${detalhe.municipioNascimento}/${detalhe.ufNascimento}',
                ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 20),
      Row(
        children: [
          const Icon(Icons.payments_outlined, size: 16, color: corPrincipal),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Despesas Recentes',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: corTexto,
              ),
            ),
          ),
          Text(
            'Total: ${formatarMoedaRadar(total)}',
            style: const TextStyle(fontSize: 12, color: corMutedTexto),
          ),
        ],
      ),
      const SizedBox(height: 12),
      for (final despesa in _despesas.take(10)) ...[
        CartaoRadar(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                despesa.tipoDespesa,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: corTexto,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    despesa.dataDocumento,
                    style: const TextStyle(fontSize: 12, color: corMutedTexto),
                  ),
                  const Spacer(),
                  Text(
                    formatarMoedaRadar(despesa.valorDocumento),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: corPrincipal,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    ];
  }

  Widget _linhaDado(String rotulo, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$rotulo ',
              style: const TextStyle(fontSize: 14, color: corMutedTexto)),
          Expanded(
            child: Text(valor,
                style: const TextStyle(fontSize: 14, color: corTexto)),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------- /radar/votacoes

typedef CarregadorVotacoesRadar = Future<List<VotacaoRadar>> Function();
typedef CarregadorVotosRadar = Future<List<VotoRadar>> Function(String id);

class TelaRadarVotacoes extends StatefulWidget {
  const TelaRadarVotacoes({
    super.key,
    this.onVoltar,
    this.carregar,
    this.carregarVotos,
  });
  final VoidCallback? onVoltar;
  final CarregadorVotacoesRadar? carregar;
  final CarregadorVotosRadar? carregarVotos;

  @override
  State<TelaRadarVotacoes> createState() => _TelaRadarVotacoesState();
}

class _TelaRadarVotacoesState extends State<TelaRadarVotacoes> {
  List<VotacaoRadar> _votacoes = const [];
  bool _carregando = true;
  VotacaoRadar? _selecionada;
  List<VotoRadar> _votos = const [];
  bool _carregandoVotos = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final dados = await (widget.carregar ?? buscarVotacoesRadar)();
      if (mounted) setState(() => _votacoes = dados);
    } catch (_) {
      if (mounted) setState(() => _votacoes = const []);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _selecionar(VotacaoRadar votacao) async {
    setState(() {
      _selecionada = votacao;
      _votos = const [];
      _carregandoVotos = true;
    });
    if (votacao.idExterno.isNotEmpty) {
      try {
        final votos = await (widget.carregarVotos ?? buscarVotosRadar)(
          votacao.idExterno,
        );
        if (mounted) setState(() => _votos = votos);
      } catch (_) {
        // votos indisponiveis viram o estado vazio do real
      }
    }
    if (mounted) setState(() => _carregandoVotos = false);
  }

  @override
  Widget build(BuildContext context) {
    final selecionada = _selecionada;
    return TelaBaseRadar(
      titulo: 'Votações',
      subtitulo: 'Votações recentes do plenário',
      onVoltar: widget.onVoltar,
      corpo: ConteudoRadar(
        children: selecionada != null
            ? _detalheVotacao(selecionada)
            : [
                if (_carregando)
                  const CarregandoRadar()
                else if (_votacoes.isEmpty)
                  const VazioRadar(texto: 'Nenhuma votação encontrada.')
                else
                  for (final votacao in _votacoes) ...[
                    CartaoRadar(
                      onTap: () => _selecionar(votacao),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              votacao.descricao.isEmpty
                                  ? 'Votação'
                                  : votacao.descricao,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: corMutedTexto,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (votacao.resultado.isNotEmpty)
                                Text(
                                  votacao.resultado,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                    color: votacao.resultado == 'Aprovado'
                                        ? corVerdeRadar
                                        : corPrincipal,
                                  ),
                                ),
                              Text(
                                votacao.data.length >= 10
                                    ? votacao.data.substring(0, 10)
                                    : votacao.data,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: corMutedTexto,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
      ),
    );
  }

  List<Widget> _detalheVotacao(VotacaoRadar votacao) {
    final sim = _votos.where((v) => v.tipoVoto == 'Sim').length;
    final nao = _votos.where((v) => v.tipoVoto == 'Não').length;
    return [
      VoltarTextoRadar(
        onTap: () => setState(() {
          _selecionada = null;
          _votos = const [];
        }),
      ),
      const SizedBox(height: 8),
      Text(
        votacao.descricao.isEmpty ? 'Votação' : votacao.descricao,
        style: const TextStyle(fontSize: 14, color: corMutedTexto),
      ),
      if (_votos.isNotEmpty) ...[
        const SizedBox(height: 16),
        Row(
          children: [
            const Icon(Icons.thumb_up_outlined, size: 16, color: corVerdeRadar),
            const SizedBox(width: 8),
            Text(
              '$sim Sim',
              style: const TextStyle(
                fontWeight: FontWeight.w400,
                color: corVerdeRadar,
              ),
            ),
            const SizedBox(width: 24),
            const Icon(
              Icons.thumb_down_outlined,
              size: 16,
              color: corPrincipal,
            ),
            const SizedBox(width: 8),
            Text(
              '$nao Não',
              style: const TextStyle(
                fontWeight: FontWeight.w400,
                color: corPrincipal,
              ),
            ),
          ],
        ),
      ],
      const SizedBox(height: 16),
      if (_carregandoVotos)
        const CarregandoRadar(barras: 6)
      else if (_votos.isEmpty)
        const VazioRadar(texto: 'Votos não disponíveis para esta votação.')
      else
        for (final voto in _votos.take(50))
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: corBorda.withValues(alpha: .5)),
              ),
            ),
            child: Row(
              children: [
                AvatarRadar(
                  nome: voto.nome,
                  fotoUrl: voto.fotoUrl,
                  tamanho: 28,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    voto.nome.isEmpty ? 'Parlamentar' : voto.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: corTexto),
                  ),
                ),
                Text(
                  voto.tipoVoto,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: voto.tipoVoto == 'Sim'
                        ? corVerdeRadar
                        : (voto.tipoVoto == 'Não'
                            ? corPrincipal
                            : corMutedTexto),
                  ),
                ),
              ],
            ),
          ),
    ];
  }
}

// -------------------------------------------------------- /radar/rankings

typedef CarregadorRankingRadar = Future<List<RankingRadar>> Function(
  CriterioRankingRadar criterio,
);

class TelaRadarRankings extends StatefulWidget {
  const TelaRadarRankings({super.key, this.onVoltar, this.carregar});
  final VoidCallback? onVoltar;
  final CarregadorRankingRadar? carregar;

  @override
  State<TelaRadarRankings> createState() => _TelaRadarRankingsState();
}

class _TelaRadarRankingsState extends State<TelaRadarRankings> {
  CriterioRankingRadar _criterio = CriterioRankingRadar.proposicoes;
  List<RankingRadar> _itens = const [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _carregando = true);
    try {
      final dados = await (widget.carregar ?? buscarRankingRadar)(_criterio);
      if (mounted) setState(() => _itens = dados);
    } catch (_) {
      if (mounted) setState(() => _itens = const []);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  IconData _icone(CriterioRankingRadar c) => switch (c) {
        CriterioRankingRadar.proposicoes => Icons.description_outlined,
        CriterioRankingRadar.presenca => Icons.event_available_outlined,
        CriterioRankingRadar.despesas => Icons.wallet_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return TelaBaseRadar(
      titulo: 'Rankings',
      subtitulo: 'Desempenho dos deputados federais',
      onVoltar: widget.onVoltar,
      corpo: ConteudoRadar(
        children: [
          Row(
            children: [
              for (final criterio in CriterioRankingRadar.values) ...[
                if (criterio != CriterioRankingRadar.values.first)
                  const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: Material(
                      color: _criterio == criterio ? corPrincipal : corMuted,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: () {
                          setState(() => _criterio = criterio);
                          _carregar();
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _icone(criterio),
                              size: 14,
                              color: _criterio == criterio
                                  ? Colors.white
                                  : corMutedTexto,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                criterio.rotulo,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w400,
                                  color: _criterio == criterio
                                      ? Colors.white
                                      : corMutedTexto,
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
          ),
          const SizedBox(height: 12),
          if (_carregando)
            const CarregandoRadar()
          else if (_itens.isEmpty)
            const VazioRadar(
              texto: 'O ranking ainda não foi processado. Volte mais tarde.',
            )
          else
            for (var i = 0; i < _itens.length; i++) ...[
              CartaoRadar(
                onTap: _itens[i].deputadoId.isEmpty
                    ? null
                    : () => empurrarRadar(
                          context,
                          TelaRadarDeputadoDetalhe(id: _itens[i].deputadoId),
                        ),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: i < 3
                          ? const Icon(
                              Icons.emoji_events_outlined,
                              size: 16,
                              color: corPrincipal,
                            )
                          : Text(
                              '${i + 1}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: corMutedTexto,
                              ),
                            ),
                    ),
                    const SizedBox(width: 12),
                    AvatarRadar(
                      nome: _itens[i].nome,
                      fotoUrl: _itens[i].fotoUrl,
                      tamanho: 36,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _itens[i].nome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                              color: corTexto,
                            ),
                          ),
                          Text(
                            '${_itens[i].partido} · ${_itens[i].uf}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: corMutedTexto,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      _criterio.formatar(_itens[i].valor(_criterio)),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: corPrincipal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

// ----------------------------------------------------- /radar/proposicoes

typedef CarregadorProposicoesRadar = Future<List<ProposicaoRadar>> Function(
  int pagina,
);

class TelaRadarProposicoes extends StatefulWidget {
  const TelaRadarProposicoes({
    super.key,
    this.onVoltar,
    this.carregar,
    this.dataInicial,
  });
  final VoidCallback? onVoltar;
  final CarregadorProposicoesRadar? carregar;

  /// Query ?data= do real, que so dispara a recarga da primeira pagina.
  final String? dataInicial;

  @override
  State<TelaRadarProposicoes> createState() => _TelaRadarProposicoesState();
}

class _TelaRadarProposicoesState extends State<TelaRadarProposicoes> {
  List<ProposicaoRadar> _itens = const [];
  bool _carregando = true;
  int _pagina = 1;
  String _busca = '';

  @override
  void initState() {
    super.initState();
    _carregar(1, false);
  }

  Future<void> _carregar(int pagina, bool anexar) async {
    setState(() => _carregando = true);
    try {
      final dados =
          await (widget.carregar ?? ((p) => buscarProposicoesRadar(pagina: p)))(
        pagina,
      );
      if (!mounted) return;
      setState(() => _itens = anexar ? [..._itens, ...dados] : dados);
    } catch (_) {
      if (mounted && !anexar) setState(() => _itens = const []);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final termo = _busca.trim().toLowerCase();
    final filtrados = termo.isEmpty
        ? _itens
        : _itens
            .where(
              (p) =>
                  p.ementa.toLowerCase().contains(termo) ||
                  p.rotulo.toLowerCase().contains(termo),
            )
            .toList();
    return TelaBaseRadar(
      titulo: 'Projetos de Lei',
      subtitulo: 'Proposições legislativas da Câmara',
      onVoltar: widget.onVoltar,
      corpo: ConteudoRadar(
        children: [
          CampoBuscaRadar(
            hint: 'Buscar por número ou ementa',
            onChanged: (v) => setState(() => _busca = v),
          ),
          const SizedBox(height: 12),
          if (_carregando && _itens.isEmpty)
            const CarregandoRadar()
          else ...[
            if (filtrados.isEmpty)
              const VazioRadar(texto: 'Nenhuma proposição encontrada.')
            else
              for (final proposicao in filtrados) ...[
                CartaoRadar(
                  onTap: proposicao.idExterno.isEmpty
                      ? null
                      : () => empurrarRadar(
                            context,
                            TelaRadarPLDetalhe(id: proposicao.idExterno),
                          ),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              proposicao.rotulo,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: corPrincipal,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              proposicao.ementa.isEmpty
                                  ? 'Sem ementa disponível.'
                                  : proposicao.ementa,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: corMutedTexto,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        size: 16,
                        color: corMutedTexto,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            if (termo.isEmpty && _itens.isNotEmpty) ...[
              const SizedBox(height: 4),
              SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: _carregando
                      ? null
                      : () {
                          final proxima = _pagina + 1;
                          setState(() => _pagina = proxima);
                          _carregar(proxima, true);
                        },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: corTexto,
                    side: BorderSide(color: corBorda),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(_carregando ? 'Carregando…' : 'Carregar mais'),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

// --------------------------------------------------- /radar/deputado/:id

const _coresCategoriasRadar = <Color>[
  Color(0xFFF43F5E),
  Color(0xFFF97316),
  Color(0xFFEAB308),
  Color(0xFF22C55E),
  Color(0xFF06B6D4),
  Color(0xFF8B5CF6),
  Color(0xFFEC4899),
  Color(0xFF14B8A6),
  Color(0xFF6366F1),
  Color(0xFFA855F7),
];

class TelaRadarDeputadoDetalhe extends StatefulWidget {
  const TelaRadarDeputadoDetalhe({
    super.key,
    required this.id,
    this.onVoltar,
    this.carregarDetalhe,
    this.carregarDespesas,
  });
  final String id;
  final VoidCallback? onVoltar;
  final CarregadorDeputadoDetalheRadar? carregarDetalhe;
  final CarregadorDespesasRadar? carregarDespesas;

  @override
  State<TelaRadarDeputadoDetalhe> createState() =>
      _TelaRadarDeputadoDetalheState();
}

class _TelaRadarDeputadoDetalheState extends State<TelaRadarDeputadoDetalhe> {
  DeputadoDetalheRadar? _deputado;
  List<DespesaRadar> _despesas = const [];
  bool _carregando = true;
  int _ano = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _carregando = true);
    final carregarDespesas = widget.carregarDespesas ??
        ((id, ano) => buscarDespesasDeputadoRadar(id, ano: ano));
    final resultados = await Future.wait<Object?>([
      (widget.carregarDetalhe ?? buscarDeputadoDetalheRadar)(widget.id),
      carregarDespesas(widget.id, _ano),
    ]);
    var despesas = resultados[1] as List<DespesaRadar>;
    var ano = _ano;
    if (despesas.isEmpty && ano == DateTime.now().year) {
      final anterior = await carregarDespesas(widget.id, ano - 1);
      if (anterior.isNotEmpty) {
        despesas = anterior;
        ano = ano - 1;
      }
    }
    if (!mounted) return;
    setState(() {
      _deputado = resultados[0] as DeputadoDetalheRadar?;
      _despesas = despesas;
      _ano = ano;
      _carregando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final deputado = _deputado;
    final total = _despesas.fold<double>(0, (soma, d) => soma + d.valorLiquido);
    final porMes = gastosPorMesRadar(_despesas);
    final porCategoria = gastosPorCategoriaRadar(_despesas);
    return TelaBaseRadar(
      titulo:
          deputado?.nome.isNotEmpty == true ? deputado!.nome : 'Carregando...',
      subtitulo: deputado == null ? '' : '${deputado.partido}-${deputado.uf}',
      onVoltar: widget.onVoltar,
      corpo: _carregando
          ? const ConteudoRadar(children: [CarregandoRadar(barras: 5)])
          : ConteudoRadar(
              children: [
                CartaoRadar(
                  padding: const EdgeInsets.all(16),
                  corFundoCartao: corCard,
                  child: Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: corPrincipal.withValues(alpha: .3),
                            width: 2,
                          ),
                        ),
                        child: AvatarRadar(
                          nome: deputado?.nome ?? '',
                          fotoUrl: deputado?.fotoUrl ?? '',
                          tamanho: 64,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              deputado?.nome ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w400,
                                color: corTexto,
                              ),
                            ),
                            Text(
                              '${deputado?.partido ?? ''}-${deputado?.uf ?? ''}',
                              style: const TextStyle(
                                fontSize: 14,
                                color: corMutedTexto,
                              ),
                            ),
                            if ((deputado?.email ?? '').isNotEmpty)
                              Text(
                                deputado!.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: corMutedTexto,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final ano in [
                      DateTime.now().year,
                      DateTime.now().year - 1,
                    ]) ...[
                      ChipFiltroRadar(
                        texto: '$ano',
                        ativo: _ano == ano,
                        raio: 8,
                        onTap: () {
                          setState(() => _ano = ano);
                          _carregar();
                        },
                      ),
                    ],
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'TOTAL GASTO',
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: .6,
                            color: corMutedTexto,
                          ),
                        ),
                        Text(
                          formatarMoedaRadar(total),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFFB7185),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (porMes.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  CartaoRadar(
                    padding: const EdgeInsets.all(16),
                    corFundoCartao: corCard,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: 16,
                              color: corPrincipal,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Gastos por Mês',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: corTexto,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _GraficoBarrasRadar(dados: porMes),
                      ],
                    ),
                  ),
                ],
                if (porCategoria.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  CartaoRadar(
                    padding: const EdgeInsets.all(16),
                    corFundoCartao: corCard,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.trending_up,
                              size: 16,
                              color: corPrincipal,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Por Categoria',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: corTexto,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: SizedBox(
                            width: 200,
                            height: 200,
                            child: CustomPaint(
                              painter: _GraficoRoscaRadar(
                                valores: [
                                  for (final c in porCategoria.take(8)) c.$2,
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (var i = 0; i < porCategoria.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: _coresCategoriasRadar[
                                        i % _coresCategoriasRadar.length],
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    porCategoria[i].$1,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: corMutedTexto,
                                    ),
                                  ),
                                ),
                                Text(
                                  formatarMoedaRadar(
                                    porCategoria[i].$2,
                                    casas: 0,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w400,
                                    color: corTexto,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                CartaoRadar(
                  padding: const EdgeInsets.all(16),
                  corFundoCartao: corCard,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.receipt_long_outlined,
                            size: 16,
                            color: corPrincipal,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Despesas Detalhadas',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: corTexto,
                              ),
                            ),
                          ),
                          Text(
                            '${_despesas.length} registros',
                            style: const TextStyle(
                              fontSize: 10,
                              color: corMutedTexto,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_despesas.isEmpty)
                        VazioRadar(
                          texto: 'Nenhuma despesa encontrada para $_ano',
                        )
                      else
                        for (final despesa in _despesas) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: corFundo,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: corBorda.withValues(alpha: .6),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        despesa.tipoDespesa,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w400,
                                          color: corTexto,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      formatarMoedaRadar(despesa.valorLiquido),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                        color: Color(0xFFFB7185),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  despesa.nomeFornecedor.isEmpty
                                      ? 'Fornecedor não informado'
                                      : despesa.nomeFornecedor,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: corMutedTexto,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      despesa.dataDocumento.isNotEmpty
                                          ? dataBrRadar(despesa.dataDocumento)
                                          : '${despesa.mes}/${despesa.ano}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: corMutedTexto.withValues(
                                          alpha: .7,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    if (despesa.urlDocumento.isNotEmpty)
                                      GestureDetector(
                                        onTap: () =>
                                            abrirUrlRadar(despesa.urlDocumento),
                                        child: const Text(
                                          'Ver documento',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w400,
                                            color: corPrincipal,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _GraficoBarrasRadar extends StatelessWidget {
  const _GraficoBarrasRadar({required this.dados});
  final List<(String, double)> dados;

  @override
  Widget build(BuildContext context) {
    final maximo = dados.map((d) => d.$2).reduce(math.max);
    return SizedBox(
      height: 180,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final dado in dados)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${(dado.$2 / 1000).toStringAsFixed(0)}k',
                    style: const TextStyle(fontSize: 9, color: corMutedTexto),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: maximo == 0 ? 4 : 120 * (dado.$2 / maximo),
                    decoration: const BoxDecoration(
                      color: corPrincipal,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    dado.$1,
                    style: const TextStyle(fontSize: 10, color: corMutedTexto),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GraficoRoscaRadar extends CustomPainter {
  const _GraficoRoscaRadar({required this.valores});
  final List<double> valores;

  @override
  void paint(Canvas canvas, Size size) {
    final total = valores.fold<double>(0, (s, v) => s + v);
    if (total <= 0) return;
    final centro = Offset(size.width / 2, size.height / 2);
    final raio = size.width / 2;
    var inicio = -math.pi / 2;
    for (var i = 0; i < valores.length; i++) {
      final varredura = (valores[i] / total) * math.pi * 2;
      final pincel = Paint()
        ..color = _coresCategoriasRadar[i % _coresCategoriasRadar.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 30;
      canvas.drawArc(
        Rect.fromCircle(center: centro, radius: raio - 15),
        inicio + .02,
        math.max(varredura - .04, 0),
        false,
        pincel,
      );
      inicio += varredura;
    }
  }

  @override
  bool shouldRepaint(_GraficoRoscaRadar old) => old.valores != valores;
}

// -------------------------------------------------------- /radar/pl/:id

typedef CarregadorPLDetalheRadar = Future<PLDetalheRadar?> Function(String id);
typedef CarregadorTramitacoesRadar = Future<List<PassoTramitacaoRadar>>
    Function(String id);

class TelaRadarPLDetalhe extends StatefulWidget {
  const TelaRadarPLDetalhe({
    super.key,
    required this.id,
    this.onVoltar,
    this.carregarDetalhe,
    this.carregarTramitacoes,
    this.offline = false,
  });
  final String id;
  final VoidCallback? onVoltar;
  final CarregadorPLDetalheRadar? carregarDetalhe;
  final CarregadorTramitacoesRadar? carregarTramitacoes;
  final bool offline;

  @override
  State<TelaRadarPLDetalhe> createState() => _TelaRadarPLDetalheState();
}

class _TelaRadarPLDetalheState extends State<TelaRadarPLDetalhe> {
  PLDetalheRadar? _detalhe;
  List<PassoTramitacaoRadar> _tramitacoes = const [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    if (widget.offline) {
      setState(() => _carregando = false);
      return;
    }
    final resultados = await Future.wait<Object?>([
      (widget.carregarDetalhe ?? buscarPLDetalheRadar)(widget.id),
      (widget.carregarTramitacoes ?? buscarTramitacoesPLRadar)(widget.id),
    ]);
    if (!mounted) return;
    setState(() {
      _detalhe = resultados[0] as PLDetalheRadar?;
      _tramitacoes =
          (resultados[1] as List<PassoTramitacaoRadar>).reversed.toList();
      _carregando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final detalhe = _detalhe;
    return TelaBaseRadar(
      titulo: detalhe?.titulo ?? 'Projeto de Lei',
      subtitulo: 'Radar Legislativo',
      onVoltar: widget.onVoltar,
      corpo: ConteudoRadar(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          if (_carregando)
            const CarregandoRadar(barras: 4)
          else if (widget.offline)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 64),
              child: Column(
                children: [
                  Icon(Icons.wifi_off, size: 32, color: corMutedTexto),
                  SizedBox(height: 12),
                  Text(
                    'O Radar Legislativo só funciona com internet. Reconecte para ver este projeto.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: corMutedTexto),
                  ),
                ],
              ),
            )
          else if (detalhe == null)
            const VazioRadar(texto: 'Projeto não encontrado.')
          else ...[
            CartaoRadar(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'EMENTA',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .8,
                      color: corPrincipal,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    detalhe.ementa.isEmpty
                        ? 'Sem ementa disponível.'
                        : detalhe.ementa,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: corMutedTexto,
                    ),
                  ),
                  if (detalhe.ementaDetalhada.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      detalhe.ementaDetalhada,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: corMutedTexto.withValues(alpha: .8),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            CartaoRadar(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SITUAÇÃO',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .8,
                      color: corPrincipal,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final linha in [
                    ('Status', detalhe.status),
                    ('Tramitação', detalhe.tramitacao),
                    ('Órgão', detalhe.orgao),
                    (
                      'Apresentação',
                      detalhe.dataApresentacao.length >= 10
                          ? detalhe.dataApresentacao.substring(0, 10)
                          : detalhe.dataApresentacao,
                    ),
                    (
                      'Última atualização',
                      detalhe.ultimaAtualizacao.length >= 10
                          ? detalhe.ultimaAtualizacao.substring(0, 10)
                          : detalhe.ultimaAtualizacao,
                    ),
                  ].where((l) => l.$2.isNotEmpty))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 144,
                            child: Text(
                              linha.$1,
                              style: const TextStyle(
                                fontSize: 13,
                                color: corMutedTexto,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              linha.$2,
                              style: const TextStyle(
                                fontSize: 13,
                                color: corTexto,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (_tramitacoes.isNotEmpty) ...[
              const SizedBox(height: 16),
              CartaoRadar(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HISTÓRICO DE TRAMITAÇÃO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .8,
                        color: corPrincipal,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final passo in _tramitacoes.take(40))
                      Padding(
                        padding: const EdgeInsets.only(left: 20, bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: corPrincipal,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: corPrincipal.withValues(
                                        alpha: .15,
                                      ),
                                      width: 3,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${passo.dataHora.length >= 10 ? passo.dataHora.substring(0, 10) : passo.dataHora} · ${passo.siglaOrgao}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w400,
                                    color: corPrincipal,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              passo.descricao,
                              style: const TextStyle(
                                fontSize: 13,
                                color: corTexto,
                              ),
                            ),
                            if (passo.despacho.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                passo.despacho,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  color: corMutedTexto,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (detalhe.urlInteiroTeor.isNotEmpty) ...[
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: FilledButton.icon(
                  onPressed: () => abrirUrlRadar(detalhe.urlInteiroTeor),
                  style: FilledButton.styleFrom(
                    backgroundColor: corPrincipal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text(
                    'Ver inteiro teor',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w400),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
