// Parte de questoes_prime_pagina.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar questoes_prime_pagina.dart.

part of 'questoes_prime_pagina.dart';

// Gaveta de filtros igual ao APP.PRIME: direita para esquerda, tela
// completa no celular e painel lateral largo no desktop. Passos:
// Segmento, Disciplinas, Assuntos, Status, Banca, Ano e Quantidade,
// com Ordem, Limpar, fechar e Aplicar filtros com total. Quando a
// pessoa entra pela propria materia, Disciplinas nao aparece: a materia
// ja esta escolhida e fixada por dentro, entao sao 7 passos visiveis,
// renumerados, sem pedir de novo o que ela acabou de tocar. Assuntos
// Todos, Status Nao resolvi, Quantidade 20 e Ordem Embaralhado ja vem
// marcados: correcao de Mason em 2026-12-21, escolher o segmento
// nao preenche os passos de baixo, a pessoa escolhe um de cada vez.
// Conceituais nao pede
// Banca nem Ano: esses passos somem da gaveta e nao vao na consulta.
class _FiltroQuestoesGaveta extends StatefulWidget {
  const _FiltroQuestoesGaveta({
    required this.areas,
    required this.totalBanco,
    required this.carregarContagens,
    this.areaFixa,
    this.inicial,
    this.contagensIniciais = const {},
  });
  final String? areaFixa;
  final FiltroQuestoesPrime? inicial;
  final Map<String, dynamic> contagensIniciais;
  final List<Map<String, dynamic>> areas;
  // Null sem contagem real ainda, numero omitido.
  final int? totalBanco;
  final Future<Map<String, dynamic>> Function(
    List<String>,
    List<String>,
    List<String>,
    List<String>,
    List<int>,
    List<String>,
  )
  carregarContagens;
  @override
  State<_FiltroQuestoesGaveta> createState() => _FiltroQuestoesGavetaState();
}

class _FiltroQuestoesGavetaState extends State<_FiltroQuestoesGaveta> {
  static const _segmentosOpcoes = <(String, String, String)>[
    ('conceituais', 'Conceituais', 'Teoria e fundamentos.'),
    ('concursos', 'Concursos', 'Concursos de todas as bancas.'),
    (
      'policiais',
      'Carreiras policiais',
      'Polícia Civil, Federal, PRF e afins.',
    ),
    ('oab', 'OAB', 'Exame de Ordem (FGV).'),
  ];
  static const _statusOpcoes = <(String, String, String, String)>[
    (
      'nao_resolvidas',
      'Não resolvi',
      'Só questões novas para você.',
      'Começar agora',
    ),
    ('errei', 'Errei', 'Volta nas questões que você errou.', 'Revisar'),
    (
      'favoritas',
      'Favoritas',
      'Só as marcadas com estrela. Pode combinar com outro status.',
      'Revisar',
    ),
    ('resolvidas', 'Resolvi', 'Todas as que você já respondeu.', 'Histórico'),
    ('acertei', 'Acertei', 'Só as que você já acertou.', 'Histórico'),
  ];

  late List<String> _segmentos;
  late List<String> _disciplinas;
  late List<String> _materias;
  late List<String> _assuntos;
  late List<String> _status;
  late List<String> _bancas;
  late List<int> _anos;
  late int _quantidade;
  late bool _quantidadeTodas;
  late bool _quantidadeEscolhida;
  late bool _embaralhado;
  late bool _ordemEscolhida;
  late bool _anoEscolhido;
  String? _passo;
  Map<String, dynamic> _counts = const {};
  bool _countsCarregados = false;
  bool _carregandoCounts = false;
  bool _countsErro = false;
  String _countsChave = '';
  int _countsGeracao = 0;
  // Selecao em andamento por passo: quando a contagem nova chega e a
  // tela de selecao remonta, o que a pessoa ja tocou nao se perde.
  final _selecaoEmAndamento = <String, List<String>>{};

  bool get _conceituais =>
      _segmentos.length == 1 && _segmentos.first == 'conceituais';

  @override
  void initState() {
    super.initState();
    final i = widget.inicial;
    // Segmento comeca desmarcado. So vem marcado se um filtro ja
    // escolhido for reaberto, e mesmo assim so um segmento.
    _segmentos = i == null || i.segmentos.isEmpty ? [] : [i.segmentos.first];
    _disciplinas = widget.areaFixa != null
        ? [widget.areaFixa!]
        : (i?.disciplinas.isNotEmpty ?? false)
        ? [i!.disciplinas.first]
        : [];
    // Filtro antigo guardava a materia dentro de assuntos. Reabrir
    // migra para o passo Materia e pede o assunto detalhado de novo.
    _materias = (i?.materias.isNotEmpty ?? false)
        ? [i!.materias.first]
        : (i != null && i.assuntos.length == 1)
        ? [i.assuntos.first]
        : [];
    _assuntos = (i?.materias.isNotEmpty ?? false) ? [...i!.assuntos] : [];
    _bancas = [...(i?.bancas ?? const <String>[])];
    _anos = [...(i?.anos ?? const <int>[])];
    final statusInicial = i != null && i.status.isNotEmpty
        ? [...i.status]
        : [
            if (i?.modo == 'revisar') 'errei',
            if (i?.modo == 'novas' || i?.novas == true) 'nao_resolvidas',
            if (i?.modo == 'favoritas') 'favoritas',
          ];
    _status = statusInicial;
    _quantidade = i?.quantidade ?? 20;
    _quantidadeTodas = i?.quantidadeTodas ?? false;
    _quantidadeEscolhida = true;
    _embaralhado = i?.embaralhado ?? true;
    _ordemEscolhida = true;
    _anoEscolhido = _anos.isNotEmpty;
    // Quantidade de cada segmento ja no primeiro quadro, vinda do
    // cache aquecido. A busca nova so atualiza por cima.
    _counts = widget.contagensIniciais;
    _countsCarregados = _counts.isNotEmpty;
    _atualizarCounts();
  }

  // Memoizado por identidade de _counts: converter o mapa de
  // assuntos e reordenar opcoes a cada quadro pesava na tecla
  // da busca da selecao.
  Map<String, dynamic>? _countsMemoFonte;
  final _mapaCountsMemo = <String, Map<String, int>>{};
  final _opcoesPassoMemo = <String, List<String>>{};

  void _invalidarMemoCounts() {
    if (!identical(_countsMemoFonte, _counts)) {
      _countsMemoFonte = _counts;
      _mapaCountsMemo.clear();
      _opcoesPassoMemo.clear();
    }
  }

  Map<String, int> _mapaCounts(String chave) {
    _invalidarMemoCounts();
    return _mapaCountsMemo.putIfAbsent(chave, () {
      final v = _counts[chave];
      if (v is! Map) return const {};
      return {for (final e in v.entries) _s(e.key): _i(e.value)};
    });
  }

  List<String> _semSentinela(List<String> valores) =>
      valores.where((e) => !e.startsWith('__')).toList();

  String _chaveCountsAtual() => jsonEncode([
    _segmentos,
    _semSentinela(_disciplinas),
    _semSentinela(_materias),
    _semSentinela(_assuntos),
    _conceituais ? const [] : _anos,
    _conceituais ? const [] : _semSentinela(_bancas),
  ]);

  Future<void> _atualizarCounts() async {
    final geracao = ++_countsGeracao;
    final chave = _chaveCountsAtual();
    if (mounted) {
      setState(() {
        _carregandoCounts = true;
        _countsErro = false;
      });
    }
    Map<String, dynamic> data = const {};
    var falhou = false;
    try {
      data = await widget
          .carregarContagens(
            _segmentos,
            _semSentinela(_disciplinas),
            _semSentinela(_materias),
            _semSentinela(_assuntos),
            _conceituais ? const [] : _anos,
            _conceituais ? const [] : _semSentinela(_bancas),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      falhou = true;
    }
    if (!mounted || geracao != _countsGeracao) return;
    setState(() {
      // Contagem real vem da RPC. Busca vazia ou falhada nunca apaga
      // a contagem pronta, mas Assuntos nao usa lista velha de outra
      // combinacao: a chave abaixo separa pronto, carregando e erro.
      if (data.isNotEmpty) {
        _counts = data;
        _countsCarregados = true;
        _countsChave = chave;
      }
      _countsErro = falhou || data.isEmpty;
      _carregandoCounts = false;
    });
  }

  int? get _total => _countsCarregados ? _i(_counts['total']) : null;

  Map<String, bool> get _feitosPorPasso {
    final segmento = _segmentos.isNotEmpty;
    final disciplinas = segmento && _disciplinas.isNotEmpty;
    final materias = disciplinas && _materias.isNotEmpty;
    final assuntos = materias && _assuntos.isNotEmpty;
    final status = assuntos && _status.isNotEmpty;
    final banca = assuntos && (_conceituais || _bancas.isNotEmpty);
    final ano = assuntos && (_conceituais || _anoEscolhido);
    final quantidade = assuntos && _quantidadeEscolhida;
    final ordem = assuntos && _ordemEscolhida;
    return {
      'segmento': segmento,
      'disciplinas': disciplinas,
      'materias': materias,
      'assuntos': assuntos,
      'status': status,
      'banca': banca,
      'ano': ano,
      'quantidade': quantidade,
      'ordem': ordem,
    };
  }

  bool get _areaFixa => widget.areaFixa != null;

  // Passos que a pessoa ve e preenche. Com materia fixada, o passo
  // Disciplinas sai da lista e da contagem: ele continua existindo por
  // dentro em _disciplinas para a consulta, mas nao e passo da pessoa.
  // Conceituais tambem tira Banca e Ano da lista e da contagem.
  List<String> get _passosVisiveis => [
    'segmento',
    if (!_areaFixa) 'disciplinas',
    'materias',
    'assuntos',
    'status',
    if (!_conceituais) 'banca',
    if (!_conceituais) 'ano',
    'quantidade',
    'ordem',
  ];

  int get _totalPassos => _passosVisiveis.length;

  int _numeroPasso(String passo) => _passosVisiveis.indexOf(passo) + 1;

  String get _tituloCompletoFiltro => widget.areaFixa == null
      ? 'Filtrar questões'
      : 'Filtrar ${widget.areaFixa}';

  // Cabecalho responsivo sem reticencias no meio da materia: o nome
  // completo fica quando cabe, depois cai a palavra generica Direito,
  // depois cai o Filtrar e, no aperto com fonte ampliada, fica a forma
  // curta conhecida. A largura considerada desconta voltar, icone,
  // Limpar e respiros, e a escala da fonte entra na conta. O nome
  // completo continua no rotulo de acessibilidade do cabecalho.
  String _tituloCabecalhoFiltro(BuildContext context, double largura) {
    final area = widget.areaFixa;
    if (area == null) return _tituloCompletoFiltro;
    const intermediarias = <String, String>{
      'Direitos Humanos': 'Dir. Humanos',
      'Estatuto da Advocacia e da OAB, Regulamento e Ética': 'Estatuto OAB',
      'Criança e Adolescente, ECA': 'ECA',
      'Legislação Federal': 'Leg. Federal',
    };
    const curtas = <String, String>{
      'Direitos Humanos': 'Humanos',
      'Ética Profissional': 'Ética',
      'Estatuto da Pessoa com Deficiência': 'Deficiência',
      'Estatuto da Pessoa Idosa': 'Pessoa Idosa',
      'Direito Notarial e Registral': 'Notarial',
    };
    const muitoCurtas = <String, String>{
      'Administrativo': 'Adm.',
      'Constitucional': 'Const.',
      'Previdenciário': 'Previd.',
      'Internacional': 'Internac.',
    };
    var intermediaria = intermediarias[area] ?? area.trim();
    if (!intermediarias.containsKey(area)) {
      intermediaria = intermediaria
          .replaceFirst(RegExp(r'^Direito Processual\s+'), 'Proc. ')
          .replaceFirst(RegExp(r'^Direito\s+(do|da|de)\s+'), '')
          .replaceFirst(RegExp(r'^Direitos?\s+'), '')
          .replaceFirst(RegExp(r'^Processo\s+'), 'Proc. ')
          .replaceFirst(RegExp(r',\s*CPC\s+\d+$'), '');
    }
    var curta = curtas[area] ?? intermediaria;
    if (!curtas.containsKey(area) &&
        curta.length > 16 &&
        !curta.startsWith('Proc. ')) {
      curta = curta.split(' ').first;
    }
    final muitoCurta = muitoCurtas[curta] ?? curta.split(' ').first;
    final candidatos = <String>{
      _tituloCompletoFiltro,
      'Filtrar $intermediaria',
      'Filtrar $curta',
      curta,
      muitoCurta,
    }.toList();
    final escala = MediaQuery.textScalerOf(context).scale(1);
    final larguraUtil = largura / (escala <= 0 ? 1 : escala);
    final capacidade = ((larguraUtil - 185) / 10.2).floor();
    for (final candidato in candidatos) {
      if (candidato.length <= capacidade) return candidato;
    }
    return candidatos.last;
  }

  List<String> get _passosObrigatorios => [
    'segmento',
    if (!_areaFixa) 'disciplinas',
    'materias',
    'assuntos',
  ];

  int get _totalObrigatorios => _passosObrigatorios.length;
  int get _feitos => _passosObrigatorios
      .where((passo) => _feitosPorPasso[passo] ?? false)
      .length;
  bool get _completo => _feitos == _totalObrigatorios;

  String? get _proximo {
    final feitos = _feitosPorPasso;
    for (final passo in _passosObrigatorios) {
      if (!(feitos[passo] ?? false)) return passo;
    }
    return null;
  }

  String get _rotuloProximo => switch (_proximo) {
    'segmento' => 'o segmento',
    'disciplinas' => 'a área',
    'materias' => 'a matéria',
    'assuntos' => 'os assuntos',
    'status' => 'o status',
    'banca' => 'a banca',
    'ano' => 'o ano',
    'quantidade' => 'a quantidade',
    'ordem' => 'a ordem',
    _ => '',
  };

  void _limpar() {
    setState(() {
      _segmentos = [];
      _disciplinas = widget.areaFixa == null ? [] : [widget.areaFixa!];
      _materias = [];
      _assuntos = [];
      _status = [];
      _bancas = [];
      _anos = [];
      _anoEscolhido = false;
      _quantidade = 20;
      _quantidadeTodas = false;
      _quantidadeEscolhida = true;
      _embaralhado = true;
      _ordemEscolhida = true;
      _passo = null;
    });
    _atualizarCounts();
  }

  void _aviso(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  void _aplicar() {
    if (!_completo) {
      final proximo = _proximo;
      if (proximo != null && proximo != 'ordem') {
        setState(() => _passo = proximo);
      }
      _aviso('Falta $_rotuloProximo para aplicar.');
      return;
    }
    if (_total == 0) {
      _aviso('Nenhuma questão com essa combinação. Ajuste um passo.');
      return;
    }
    final status = _semSentinela(_status);
    final modo = status.contains('errei') && status.length == 1
        ? 'revisar'
        : status.contains('favoritas') && status.length == 1
        ? 'favoritas'
        : status.contains('nao_resolvidas') && status.length == 1
        ? 'novas'
        : 'sortear';
    Navigator.pop(
      context,
      FiltroQuestoesPrime(
        modo: modo,
        area: widget.areaFixa,
        disciplinas: _semSentinela(_disciplinas),
        materias: _semSentinela(_materias),
        assuntos: _semSentinela(_assuntos),
        anos: _conceituais ? const [] : _anos,
        bancas: _conceituais ? const [] : _semSentinela(_bancas),
        segmentos: _segmentos,
        status: status,
        quantidade: _quantidade,
        quantidadeTodas: _quantidadeTodas,
        embaralhado: _embaralhado,
        novas: modo == 'novas',
      ),
    );
  }

  Widget _passoLinha({
    required String passo,
    required int numero,
    required String rotulo,
    required String dica,
    required bool feito,
    required VoidCallback onTap,
    bool ativo = false,
    bool travado = false,
    int? badge,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: respiroItemPraticarEstudos),
      child: Material(
        color: corFundoPraticar,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: Key('filtro-questoes-passo-$numero'),
          borderRadius: BorderRadius.circular(18),
          onTap: travado
              ? () => _aviso(switch (passo) {
                  'disciplinas' => 'Escolha o segmento primeiro.',
                  'materias' =>
                    _areaFixa
                        ? 'Escolha o segmento primeiro.'
                        : 'Escolha a área primeiro.',
                  'assuntos' => 'Escolha a matéria primeiro.',
                  'status' => 'Escolha os assuntos primeiro.',
                  'banca' => 'Escolha os assuntos primeiro.',
                  'ano' => 'Escolha os assuntos primeiro.',
                  'quantidade' => 'Escolha os assuntos primeiro.',
                  _ => 'Preencha o passo anterior primeiro.',
                })
              : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: ativo ? const Color(0xFFE11D48) : corBordaPraticar,
                width: ativo ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: feito ? const Color(0xFFE11D48) : corMuted,
                  ),
                  child: feito
                      ? const Icon(Icons.check, size: 18, color: Colors.white)
                      : Text(
                          '$numero',
                          style: const TextStyle(
                            fontWeight: FontWeight.w400,
                            color: corTexto,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rotulo,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dica,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: corMutedTexto,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge != null && badge > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE11D48).withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        color: Color(0xFFFB7185),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                Icon(
                  travado ? Icons.lock_outline : Icons.chevron_right,
                  color: corMutedTexto,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<String> _opcoesPasso(String passo) {
    _invalidarMemoCounts();
    final pronta = _opcoesPassoMemo[passo];
    if (pronta != null) return pronta;
    final opcoes = _opcoesPassoSemMemo(passo);
    _opcoesPassoMemo[passo] = opcoes;
    return opcoes;
  }

  List<String> _opcoesPassoSemMemo(String passo) {
    switch (passo) {
      case 'segmento':
        return _segmentosOpcoes.map((e) => e.$2).toList();
      case 'disciplinas':
        final counts = _mapaCounts('disciplinas');
        final opcoes = counts.isNotEmpty
            ? counts.keys.toList()
            : widget.areas
                  .map((a) => _s(a['area'] ?? a['disciplina']))
                  .where((e) => e.isNotEmpty)
                  .toSet()
                  .toList();
        opcoes.sort((a, b) => (counts[b] ?? 0).compareTo(counts[a] ?? 0));
        return opcoes;
      case 'materias':
        final counts = _mapaCounts('materias');
        final opcoes = counts.keys.toList()
          ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
        return opcoes;
      case 'assuntos':
        final counts = _mapaCounts('assuntos');
        final opcoes = counts.keys.toList()
          ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
        return opcoes;
      case 'status':
        return _statusOpcoes.map((e) => e.$2).toList();
      case 'banca':
        final counts = _mapaCounts('bancas');
        final opcoes = counts.keys.toList()
          ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
        return opcoes;
      case 'ano':
        final counts = _mapaCounts('anos');
        final opcoes = counts.keys.toList()
          ..sort(
            (a, b) => (int.tryParse(b) ?? 0).compareTo(int.tryParse(a) ?? 0),
          );
        return opcoes;
      case 'quantidade':
        return const [
          '10 questões',
          '20 questões, padrão',
          '50 questões',
          '100 questões',
        ];
      default:
        return const [];
    }
  }

  List<String> _selecionadasPasso(String passo) {
    switch (passo) {
      case 'segmento':
        return _segmentos
            .map(
              (id) => _segmentosOpcoes
                  .firstWhere((e) => e.$1 == id, orElse: () => (id, id, ''))
                  .$2,
            )
            .toList();
      case 'disciplinas':
        return _semSentinela(_disciplinas);
      case 'materias':
        return _semSentinela(_materias);
      case 'assuntos':
        return _semSentinela(_assuntos);
      case 'status':
        return _semSentinela(_status)
            .map(
              (id) => _statusOpcoes
                  .firstWhere((e) => e.$1 == id, orElse: () => (id, id, '', ''))
                  .$2,
            )
            .toList();
      case 'banca':
        return _semSentinela(_bancas);
      case 'ano':
        return _anos.map((e) => '$e').toList();
      case 'quantidade':
        if (!_quantidadeEscolhida) return const [];
        return ['$_quantidade questões${_quantidade == 20 ? ', padrão' : ''}'];
      default:
        return const [];
    }
  }

  bool _mesmaSelecao(List<String> a, List<String> b) =>
      a.length == b.length && a.toSet().containsAll(b);

  void _confirmarPasso(String passo, List<String> valores) {
    const opcionais = {'status', 'banca', 'ano'};
    if (valores.isEmpty && !opcionais.contains(passo)) return;
    _selecaoEmAndamento.remove(passo);
    if (passo == 'segmento' && _countsCarregados) {
      final id = _segmentosOpcoes
          .firstWhere(
            (e) => e.$2 == valores.first,
            orElse: () => (valores.first, valores.first, ''),
          )
          .$1;
      if ((_mapaCounts('segmentos')[id] ?? 0) == 0) {
        _aviso(
          _areaFixa
              ? 'Sem questões de ${widget.areaFixa} neste segmento. '
                    'Escolha um segmento com questões.'
              : 'Sem questões neste segmento com os filtros atuais.',
        );
        return;
      }
    }
    setState(() {
      switch (passo) {
        case 'segmento':
          final novos = valores
              .map(
                (label) => _segmentosOpcoes
                    .firstWhere(
                      (e) => e.$2 == label,
                      orElse: () => (label, label, ''),
                    )
                    .$1,
              )
              .take(1)
              .toList();
          if (!_mesmaSelecao(_segmentos, novos)) {
            _segmentos = novos;
            _disciplinas = widget.areaFixa == null ? [] : [widget.areaFixa!];
            _materias = [];
            _assuntos = [];
            _status = [];
            _bancas = [];
            _anos = [];
            _anoEscolhido = false;
            _quantidade = 20;
            _quantidadeTodas = false;
            _quantidadeEscolhida = true;
            _embaralhado = true;
            _ordemEscolhida = true;
          }
          break;
        case 'disciplinas':
          final novos = valores.take(1).toList();
          if (!_mesmaSelecao(_disciplinas, novos)) {
            _disciplinas = novos;
            _materias = [];
            _assuntos = [];
            _status = [];
            _bancas = [];
            _anos = [];
            _anoEscolhido = false;
            _quantidade = 20;
            _quantidadeTodas = false;
            _quantidadeEscolhida = true;
            _embaralhado = true;
            _ordemEscolhida = true;
          }
          break;
        case 'materias':
          final novos = valores.take(1).toList();
          if (!_mesmaSelecao(_materias, novos)) {
            _materias = novos;
            _assuntos = [];
            _status = [];
            _bancas = [];
            _anos = [];
            _anoEscolhido = false;
            _quantidade = 20;
            _quantidadeTodas = false;
            _quantidadeEscolhida = true;
            _embaralhado = true;
            _ordemEscolhida = true;
          }
          break;
        case 'assuntos':
          if (!_mesmaSelecao(_assuntos, valores)) {
            _assuntos = [...valores];
            _status = [];
            _bancas = [];
            _anos = [];
            _anoEscolhido = false;
            _quantidade = 20;
            _quantidadeTodas = false;
            _quantidadeEscolhida = true;
            _embaralhado = true;
            _ordemEscolhida = true;
          }
          break;
        case 'status':
          final novos = valores
              .map(
                (label) => _statusOpcoes
                    .firstWhere(
                      (e) => e.$2 == label,
                      orElse: () => (label, label, '', ''),
                    )
                    .$1,
              )
              .toList();
          if (!_mesmaSelecao(_status, novos)) {
            _status = novos;
          }
          break;
        case 'banca':
          final novos = [...valores];
          if (!_mesmaSelecao(_bancas, novos)) {
            _bancas = novos;
            _anos = [];
            _anoEscolhido = false;
          }
          break;
        case 'ano':
          final novos = valores.map(int.tryParse).whereType<int>().toList();
          final jaEstava =
              _anoEscolhido &&
              _mesmaSelecao(
                _anos.map((e) => '$e').toList(),
                novos.map((e) => '$e').toList(),
              );
          if (!jaEstava) {
            _anos = novos;
            _anoEscolhido = novos.isNotEmpty;
          }
          break;
        case 'quantidade':
          final novaQuantidade =
              int.tryParse(valores.first.replaceAll(RegExp(r'\D'), '')) ?? 20;
          _quantidade = novaQuantidade;
          _quantidadeTodas = false;
          _quantidadeEscolhida = true;
          break;
      }
      _passo = null;
    });
    _atualizarCounts();
  }

  Widget _selecao(String passo) {
    final titulos = {
      'segmento': 'Segmento',
      'disciplinas': 'Área',
      'materias': 'Matéria',
      'assuntos': 'Assunto',
      'status': 'Status',
      'banca': 'Banca',
      'ano': 'Ano',
      'quantidade': 'Quantidade',
    };
    var selecionadas = _selecaoEmAndamento[passo] ?? _selecionadasPasso(passo);
    var buscaSelecao = '';
    final opcoesTodas = _opcoesPasso(passo);
    final counts = switch (passo) {
      'segmento' => {
        for (final e in _segmentosOpcoes)
          e.$2: _mapaCounts('segmentos')[e.$1] ?? 0,
      },
      'disciplinas' => _mapaCounts('disciplinas'),
      'materias' => _mapaCounts('materias'),
      'assuntos' => _mapaCounts('assuntos'),
      'banca' => _mapaCounts('bancas'),
      'ano' => _mapaCounts('anos'),
      _ => const <String, int>{},
    };
    final unica =
        passo == 'segmento' ||
        passo == 'disciplinas' ||
        passo == 'materias' ||
        passo == 'quantidade';
    return StatefulBuilder(
      builder: (context, setSelecao) {
        final busca = buscaSelecao.trim().toLowerCase();
        final opcoesBuscadas = busca.isEmpty
            ? opcoesTodas
            : opcoesTodas
                  .where((e) => e.toLowerCase().contains(busca))
                  .toList();
        // Pagina visual de 200 opcoes. A busca continua olhando a
        // lista limitada que veio do banco, no maximo 1.000 assuntos.
        final opcoes = opcoesBuscadas.take(200).toList();
        final assuntosAguardando =
            (passo == 'materias' || passo == 'assuntos') &&
            _countsChave != _chaveCountsAtual() &&
            (_carregandoCounts || _countsErro);
        int? totalOpcao(String opcao) {
          if (passo == 'status' || passo == 'quantidade') return null;
          if (!_countsCarregados) return null;
          return counts[opcao] ?? 0;
        }

        bool indisponivel(String opcao) => totalOpcao(opcao) == 0;

        void alternar(String opcao) {
          if (indisponivel(opcao)) return;
          setSelecao(() {
            if (passo == 'status') {
              // Status principal e escolha unica para nao montar
              // combinacao impossivel, como Nao resolvi junto com
              // Acertei. Favoritas e o unico que combina com outro.
              if (opcao == 'Favoritas') {
                selecionadas = selecionadas.contains(opcao)
                    ? selecionadas.where((e) => e != opcao).toList()
                    : [...selecionadas, opcao];
              } else {
                selecionadas = [
                  opcao,
                  if (selecionadas.contains('Favoritas')) 'Favoritas',
                ];
              }
            } else if (unica) {
              selecionadas = [opcao];
            } else if (selecionadas.contains(opcao)) {
              selecionadas = selecionadas.where((e) => e != opcao).toList();
            } else {
              selecionadas = [...selecionadas, opcao];
            }
            _selecaoEmAndamento[passo] = selecionadas;
          });
        }

        String descricaoOpcao(String opcao) {
          if (passo == 'segmento') {
            return _segmentosOpcoes
                .firstWhere((e) => e.$2 == opcao, orElse: () => ('', opcao, ''))
                .$3;
          }
          if (passo == 'status') {
            return _statusOpcoes
                .firstWhere(
                  (e) => e.$2 == opcao,
                  orElse: () => ('', opcao, '', ''),
                )
                .$3;
          }
          if (passo == 'disciplinas' &&
              _conceituais &&
              opcoesTodas.length == 1) {
            return 'Única área com conceituais no banco hoje.';
          }
          return '';
        }

        Widget tileOpcao(String opcao) {
          final ativa = selecionadas.contains(opcao);
          final descricao = descricaoOpcao(opcao);
          final total = totalOpcao(opcao);
          final semQuestoes = indisponivel(opcao);
          final recomendado = passo == 'status' && opcao == 'Não resolvi';
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AnimatedScale(
              scale: ativa ? 1.01 : 1,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              child: ListTile(
                key: Key('filtro-questoes-opcao-$opcao'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: ativa ? const Color(0xFFE11D48) : corBordaPraticar,
                    width: ativa ? 1.4 : 1,
                  ),
                ),
                tileColor: ativa
                    ? const Color(0xFFE11D48).withValues(alpha: .13)
                    : corFundoPraticar,
                leading: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: anim,
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Icon(
                    ativa ? Icons.check_circle : Icons.circle_outlined,
                    key: ValueKey(ativa),
                    color: ativa ? const Color(0xFFE11D48) : corMutedTexto,
                  ),
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        opcao,
                        style: const TextStyle(fontWeight: FontWeight.w400),
                      ),
                    ),
                    if (recomendado) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE11D48).withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'Recomendado',
                          style: TextStyle(
                            color: Color(0xFFFB7185),
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: semQuestoes
                    ? Text(
                        passo == 'segmento' && _areaFixa
                            ? 'Sem questões de ${widget.areaFixa} neste segmento.'
                            : 'Sem questões nesta combinação.',
                        style: const TextStyle(color: corMutedTexto),
                      )
                    : descricao.isEmpty
                    ? null
                    : Text(
                        descricao,
                        style: const TextStyle(color: corMutedTexto),
                      ),
                trailing: total != null
                    ? Text(
                        _fmt(total),
                        style: const TextStyle(
                          color: corMutedTexto,
                          fontWeight: FontWeight.w400,
                        ),
                      )
                    : passo == 'status' || passo == 'quantidade'
                    ? null
                    : const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: corMutedTexto,
                        ),
                      ),
                enabled: !semQuestoes,
                onTap: semQuestoes ? null : () => alternar(opcao),
              ),
            ),
          );
        }

        Widget avisoSelecao(IconData icone, String texto) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Container(
            key: Key('filtro-questoes-aviso-$passo'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE11D48).withValues(alpha: .10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFE11D48).withValues(alpha: .30),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icone, color: const Color(0xFFFB7185), size: 19),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    texto,
                    style: const TextStyle(fontSize: 13, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
        );

        Widget listaStatus() {
          const secoes = <(String, List<String>)>[
            ('Começar agora', ['Não resolvi']),
            ('Revisar', ['Errei', 'Favoritas']),
            ('Histórico', ['Resolvi', 'Acertei']),
          ];
          return ListView(
            key: const Key('filtro-questoes-status-organizado'),
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
            cacheExtent: 180,
            addAutomaticKeepAlives: false,
            children: [
              for (final secao in secoes) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
                  child: Text(
                    secao.$1,
                    style: const TextStyle(
                      color: corMutedTexto,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .7,
                    ),
                  ),
                ),
                for (final opcao in secao.$2) tileOpcao(opcao),
              ],
            ],
          );
        }

        final disciplinasComQuestoes = _mapaCounts('disciplinas').entries
            .where((e) => e.value > 0)
            .toList();
        final rotuloConfirmar = selecionadas.isEmpty
            ? const {'status', 'banca', 'ano'}.contains(passo)
                  ? 'Confirmar sem filtro'
                  : 'Escolha uma opção'
            : selecionadas.any(indisponivel)
            ? 'Opção sem questões nesta combinação'
            : 'Confirmar (${selecionadas.length})';

        return Material(
          color: const Color(0xFF181819),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    children: [
                      BotaoVoltarEstudos(
                        onPressed: () => setState(() => _passo = null),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          titulos[passo] ?? 'Filtro',
                          key: const Key('filtro-questoes-titulo-passo'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setSelecao(() {
                          selecionadas = passo == 'status'
                              ? ['Não resolvi']
                              : [];
                          _selecaoEmAndamento[passo] = selecionadas;
                        }),
                        child: const Text(
                          'Limpar',
                          style: TextStyle(
                            color: Color(0xFFE11D48),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (passo == 'disciplinas' && _conceituais)
                  avisoSelecao(
                    Icons.info_outline,
                    disciplinasComQuestoes.length == 1
                        ? 'Hoje só ${disciplinasComQuestoes.first.key} tem '
                              'questões conceituais no banco: '
                              '${_fmt(disciplinasComQuestoes.first.value)}. '
                              'As outras áreas ainda não têm conceituais '
                              'gravadas, por isso não aparecem aqui.'
                        : 'Mostrando somente as áreas que têm questões '
                              'conceituais gravadas no banco.',
                  ),
                if (passo == 'status')
                  avisoSelecao(
                    Icons.bolt_outlined,
                    'Escolha o status que quiser. '
                    'Toque em outro status para trocar. Favoritas pode '
                    'combinar com o status escolhido.',
                  ),
                if (passo == 'disciplinas' ||
                    passo == 'materias' ||
                    passo == 'assuntos' ||
                    passo == 'banca')
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: TextField(
                      onChanged: (v) => setSelecao(() => buscaSelecao = v),
                      decoration: InputDecoration(
                        hintText: 'Buscar ${titulos[passo]!.toLowerCase()}',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: corFundoPraticar,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: corBordaPraticar),
                        ),
                      ),
                    ),
                  ),
                if (passo == 'assuntos' && opcoesBuscadas.length > 200)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(
                      'Mostrando 200 de ${opcoesBuscadas.length} assuntos. Busque para achar os outros.',
                      style: const TextStyle(color: corMutedTexto),
                    ),
                  ),
                Expanded(
                  child: assuntosAguardando
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_carregandoCounts)
                                  const CircularProgressIndicator(
                                    color: Color(0xFFE11D48),
                                  )
                                else
                                  const Icon(
                                    Icons.cloud_off_outlined,
                                    size: 42,
                                    color: corMutedTexto,
                                  ),
                                const SizedBox(height: 14),
                                Text(
                                  _carregandoCounts
                                      ? passo == 'materias'
                                            ? 'Carregando matérias desta área...'
                                            : 'Carregando assuntos desta matéria...'
                                      : 'Não consegui carregar os assuntos agora.',
                                  key: const Key(
                                    'filtro-questoes-assuntos-estado',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: corMutedTexto),
                                ),
                                if (!_carregandoCounts) ...[
                                  const SizedBox(height: 14),
                                  OutlinedButton(
                                    key: const Key(
                                      'filtro-questoes-assuntos-retry',
                                    ),
                                    onPressed: _atualizarCounts,
                                    child: const Text('Tentar de novo'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                      : passo == 'status'
                      ? listaStatus()
                      : opcoes.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.filter_alt_off_outlined,
                                size: 42,
                                color: corMutedTexto,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Opções aguardando ligação com o banco. Digite o nome exato e confirme.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: corMutedTexto),
                              ),
                              if (buscaSelecao.trim().isNotEmpty) ...[
                                const SizedBox(height: 16),
                                OutlinedButton(
                                  onPressed: () =>
                                      alternar(buscaSelecao.trim()),
                                  child: Text('Usar “${buscaSelecao.trim()}”'),
                                ),
                              ],
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                          // Lista leve durante a subida de baixo para
                          // cima: cache curto e item fora da tela nao
                          // fica vivo disputando quadro com o deslize.
                          cacheExtent: 180,
                          addAutomaticKeepAlives: false,
                          itemCount: opcoes.length,
                          itemBuilder: (_, index) => tileOpcao(opcoes[index]),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      key: const Key('filtro-questoes-confirmar'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFE11D48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed:
                          selecionadas.any(indisponivel) ||
                              (selecionadas.isEmpty &&
                                  !const {
                                    'status',
                                    'banca',
                                    'ano',
                                  }.contains(passo))
                          ? null
                          : () => _confirmarPasso(passo, selecionadas),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, .25),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: Text(
                          rotuloConfirmar,
                          key: ValueKey(rotuloConfirmar),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final feitos = _feitosPorPasso;
    final largura = MediaQuery.sizeOf(context).width;
    final larguraGaveta = largura < 560 ? largura : 448.0;
    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        key: const Key('filtro-questoes-gaveta-direita'),
        width: larguraGaveta,
        height: double.infinity,
        child: Stack(
          children: [
            Material(
              color: const Color(0xFF181819),
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      child: Row(
                        children: [
                          BotaoVoltarEstudos(
                            onPressed: () => Navigator.pop(context),
                            tooltip: 'Fechar',
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.filter_alt,
                                      color: Color(0xFFE11D48),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Semantics(
                                        label: _tituloCompletoFiltro,
                                        child: ExcludeSemantics(
                                          child: Text(
                                            _tituloCabecalhoFiltro(
                                              context,
                                              larguraGaveta,
                                            ),
                                            key: const Key(
                                              'filtro-questoes-titulo',
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _conceituais
                                      ? 'Conceituais sem Banca e Ano. Escolha um passo de cada vez.'
                                      : 'Segmento, área, matéria e assunto. O resto é opcional.',
                                  maxLines: 2,
                                  style: const TextStyle(
                                    color: corMutedTexto,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _limpar,
                            child: const Text(
                              'Limpar',
                              style: TextStyle(
                                color: Color(0xFFE11D48),
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: corBordaPraticar),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                        children: [
                          _passoLinha(
                            passo: 'segmento',
                            numero: _numeroPasso('segmento'),
                            rotulo: 'Segmento',
                            dica: _segmentos.isEmpty
                                ? 'Escolha um segmento para começar'
                                : _selecionadasPasso('segmento').join(', '),
                            feito: feitos['segmento']!,
                            ativo: _proximo == 'segmento',
                            onTap: () => setState(() => _passo = 'segmento'),
                          ),
                          if (!_areaFixa)
                            _passoLinha(
                              passo: 'disciplinas',
                              numero: _numeroPasso('disciplinas'),
                              rotulo: 'Área',
                              dica: !(feitos['segmento']!)
                                  ? 'Escolha o segmento primeiro'
                                  : _disciplinas.isEmpty
                                  ? 'Escolha uma área'
                                  : _conceituais && _disciplinas.length == 1
                                  ? '${_disciplinas.first} · única com conceituais hoje'
                                  : _selecionadasPasso('disciplinas')
                                        .join(', '),
                              feito: feitos['disciplinas']!,
                              ativo: _proximo == 'disciplinas',
                              travado: !(feitos['segmento']!),
                              badge: _semSentinela(_disciplinas).length,
                              onTap: () =>
                                  setState(() => _passo = 'disciplinas'),
                            ),
                          _passoLinha(
                            passo: 'materias',
                            numero: _numeroPasso('materias'),
                            rotulo: 'Matéria',
                            dica: !(feitos['disciplinas']!)
                                ? _areaFixa
                                      ? 'Escolha o segmento primeiro'
                                      : 'Escolha a área primeiro'
                                : _materias.isEmpty
                                ? 'Escolha uma matéria'
                                : _selecionadasPasso('materias').join(', '),
                            feito: feitos['materias']!,
                            ativo: _proximo == 'materias',
                            travado: !(feitos['disciplinas']!),
                            onTap: () => setState(() => _passo = 'materias'),
                          ),
                          _passoLinha(
                            passo: 'assuntos',
                            numero: _numeroPasso('assuntos'),
                            rotulo: 'Assunto',
                            dica: !(feitos['materias']!)
                                ? 'Escolha a matéria primeiro'
                                : _assuntos.isEmpty
                                ? 'Escolha um ou mais assuntos desta matéria'
                                : _selecionadasPasso('assuntos').join(', '),
                            feito: feitos['assuntos']!,
                            ativo: _proximo == 'assuntos',
                            travado: !(feitos['materias']!),
                            badge: _semSentinela(_assuntos).isEmpty
                                ? null
                                : _selecionadasPasso('assuntos').length,
                            onTap: () => setState(() => _passo = 'assuntos'),
                          ),
                          _passoLinha(
                            passo: 'status',
                            numero: _numeroPasso('status'),
                            rotulo: 'Status',
                            dica: !(feitos['assuntos']!)
                                ? 'Escolha os assuntos primeiro'
                                : _status.length == 1 &&
                                      _status.first == 'nao_resolvidas'
                                ? 'Não resolvi'
                                : _status.isEmpty
                                ? 'Opcional, sem filtro de status'
                                : _selecionadasPasso('status').join(', '),
                            feito: feitos['status']!,
                            ativo: _proximo == 'status',
                            travado: !(feitos['assuntos']!),
                            badge: _semSentinela(_status).length,
                            onTap: () => setState(() => _passo = 'status'),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: _conceituais
                                ? const SizedBox.shrink()
                                : _passoLinha(
                                    passo: 'banca',
                                    numero: _numeroPasso('banca'),
                                    rotulo: 'Banca',
                                    dica: !(feitos['assuntos']!)
                                        ? 'Escolha os assuntos primeiro'
                                        : _bancas.isEmpty
                                        ? 'Opcional, sem filtro de banca'
                                        : _selecionadasPasso('banca')
                                              .join(', '),
                                    feito: feitos['banca']!,
                                    ativo: false,
                                    travado: !(feitos['assuntos']!),
                                    badge: _semSentinela(_bancas).length,
                                    onTap: () =>
                                        setState(() => _passo = 'banca'),
                                  ),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: _conceituais
                                ? const SizedBox.shrink()
                                : _passoLinha(
                                    passo: 'ano',
                                    numero: _numeroPasso('ano'),
                                    rotulo: 'Ano',
                                    dica: !(feitos['assuntos']!)
                                        ? 'Escolha os assuntos primeiro'
                                        : _anos.isEmpty
                                        ? 'Opcional, sem filtro de ano'
                                        : _selecionadasPasso('ano').join(', '),
                                    feito: feitos['ano']!,
                                    ativo: false,
                                    travado: !(feitos['assuntos']!),
                                    badge: _anos.length,
                                    onTap: () => setState(() => _passo = 'ano'),
                                  ),
                          ),
                          _passoLinha(
                            passo: 'quantidade',
                            numero: _numeroPasso('quantidade'),
                            rotulo: 'Quantidade',
                            dica: !(feitos['assuntos']!)
                                ? 'Escolha os assuntos primeiro'
                                : '$_quantidade questões${_quantidade == 20 ? ', padrão' : ''}',
                            feito: feitos['quantidade']!,
                            ativo: false,
                            travado: !(feitos['assuntos']!),
                            onTap: () => setState(() => _passo = 'quantidade'),
                          ),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            key: Key('filtro-questoes-passo-$_totalPassos'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: corFundoPraticar,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: false
                                    ? const Color(0xFFE11D48)
                                    : corBordaPraticar,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: feitos['ordem']!
                                        ? const Color(0xFFE11D48)
                                        : corMuted,
                                  ),
                                  child: feitos['ordem']!
                                      ? const Icon(
                                          Icons.check,
                                          size: 18,
                                          color: Colors.white,
                                        )
                                      : Text(
                                          '$_totalPassos',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w400,
                                            color: corTexto,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Ordem',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                      Text(
                                        !(feitos['assuntos']!)
                                            ? 'Escolha os assuntos primeiro'
                                            : _embaralhado
                                            ? 'Embaralhado, padrão'
                                            : 'Original',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: corMutedTexto,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: SegmentedButton<bool>(
                                        showSelectedIcon: false,
                                        segments: const [
                                          ButtonSegment(
                                            value: true,
                                            label: Text('Embaralhado'),
                                          ),
                                          ButtonSegment(
                                            value: false,
                                            label: Text('Original'),
                                          ),
                                        ],
                                        selected: {_embaralhado},
                                        emptySelectionAllowed: false,
                                        style: SegmentedButton.styleFrom(
                                          selectedBackgroundColor: const Color(
                                            0xFFE11D48,
                                          ),
                                          selectedForegroundColor: Colors.white,
                                        ),
                                        onSelectionChanged:
                                            !(feitos['assuntos']!)
                                            ? null
                                            : (v) {
                                                if (v.isEmpty) return;
                                                setState(() {
                                                  _embaralhado = v.first;
                                                  _ordemEscolhida = true;
                                                });
                                              },
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: corBordaPraticar),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: Column(
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              _completo
                                  ? _total == null
                                        ? 'Tudo preenchido. Contagem aguardando o banco.'
                                        : _total == 0
                                        ? 'Nenhuma questão com essa combinação.'
                                        : '${_fmt(_total!)} questões com esse filtro.'
                                  : 'Falta $_rotuloProximo. Escolha um passo de cada vez.',
                              style: const TextStyle(
                                color: corMutedTexto,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 56,
                                  child: FilledButton.icon(
                                    key: const Key('filtro-questoes-aplicar'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFFE11D48),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    onPressed: _completo && _total != 0
                                        ? _aplicar
                                        : null,
                                    icon: _carregandoCounts
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.filter_alt),
                                    label: Text(
                                      !_completo
                                          ? 'Preencha $_feitos de $_totalObrigatorios'
                                          : _total != null
                                          ? 'Aplicar filtros  ${_fmt(_total!)}'
                                          : 'Aplicar filtros',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 56,
                                height: 56,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE11D48)
                                      .withValues(alpha: .15),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFE11D48)
                                        .withValues(alpha: .35),
                                  ),
                                ),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  transitionBuilder: (child, anim) =>
                                      ScaleTransition(
                                        scale: anim,
                                        child: FadeTransition(
                                          opacity: anim,
                                          child: child,
                                        ),
                                      ),
                                  child: Text(
                                    '$_feitos/$_totalObrigatorios',
                                    key: ValueKey(
                                      '$_feitos/$_totalObrigatorios',
                                    ),
                                    style: const TextStyle(
                                      color: Color(0xFFFB7185),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Selecao abre de baixo para cima e fecha descendo, fluido:
            // fronteira de pintura propria para a lista que sobe nao
            // repintar a gaveta atras, pilha sempre em tela cheia para
            // nao mudar de tamanho no meio do deslize e curva unica
            // sem salto. Antes vinha da direita disputando quadro com
            // a gaveta inteira e a lista montando durante a animacao.
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              reverseDuration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (currentChild, previousChildren) => Stack(
                fit: StackFit.expand,
                children: [
                  ...previousChildren,
                  if (currentChild != null) currentChild,
                ],
              ),
              transitionBuilder: (child, anim) => SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).animate(anim),
                child: RepaintBoundary(child: child),
              ),
              child: _passo == null
                  ? const SizedBox.shrink(key: ValueKey('sem-passo'))
                  : SizedBox.expand(
                      key: ValueKey('passo-$_passo'),
                      child: _selecao(_passo!),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
