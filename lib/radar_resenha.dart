// /radar-360 convertido do Vacatio real: pages/Radar360.tsx, a
// resenha diaria do Planalto, com o detalhe de
// components/vademecum/LeiOrdinariaDetail.tsx. Mesma tabela
// resenha_diaria do mesmo Supabase e funcao nossa
// scrape-resenha-diaria. popular-texto-resenha descartada por
// Mason em 2026-12-19, sem reextracao de texto pelo cliente.
import 'package:material_ui/material_ui.dart';

import 'artigo_lista_animacao_vacatio.dart'
    show CascataArtigoVacatio, ReflexoArtigoVacatio;
import 'modelos_lei.dart'
    show
        Artigo,
        Lei,
        rotuloArtigoVacatio,
        seloArtigoVacatio,
        textoArtigoLimpoVacatio;
import 'tema_estudos.dart'
    show
        BotaoVoltarEstudos,
        alturaCabecalhoFixoEstudos,
        corNumeroArtigoBorda,
        corNumeroArtigoFundo1,
        corNumeroArtigoFundo2,
        corNumeroArtigoRotulo,
        corNumeroArtigoTexto;
import 'main.dart'
    show
        abrirArtigoFolhaVacatio,
        corBorda,
        corCard,
        corFundo,
        corMuted,
        corMutedTexto,
        corPrincipal,
        corTexto;
import 'radar_comum.dart';
import 'radar_dados.dart';

/// Artigos do ato do Radar no padrao do Vade Mecum, ordem de
/// Wesley em 2026-12-24: rotulo so "Art. 1o" e corpo inteiro,
/// sem cortar palavra. Erro anterior: o titulo pegava 4
/// caracteres depois do numero, "Art. 1o Fic", e o corpo comecava
/// em "a aberto". Artigo de verdade comeca no inicio da linha
/// com Art. maiusculo, referencia dentro do texto e "art."
/// minusculo e nao vira artigo novo. Anexo fecha o ultimo
/// artigo e continua em linha na tela do ato.
List<Artigo> artigosRadarPadraoVade(String? textoBruto) {
  final texto = limparHtmlRadar(textoBruto) ?? '';
  if (texto.isEmpty) return const [];
  var padrao = RegExp(
    r'(?:^|\n)\s*(Art\.\s*\d+(?:\.\d+)*(?:-[A-Za-z])?[º°o]?\.?)(?=\s|$)',
  );
  var achados = padrao.allMatches(texto).toList();
  if (achados.isEmpty) {
    padrao = RegExp(
      r'(?:^|\s)(Art\.\s*\d+(?:\.\d+)*(?:-[A-Za-z])?[º°o]?\.?)(?=\s|$)',
    );
    achados = padrao.allMatches(texto).toList();
  }
  final artigos = <Artigo>[];
  for (var i = 0; i < achados.length; i++) {
    final achado = achados[i];
    final rotuloBruto = achado.group(1)!;
    final inicioCorpo = achado.end;
    var fimCorpo = i + 1 < achados.length ? achados[i + 1].start : texto.length;
    final trecho = texto.substring(inicioCorpo, fimCorpo);
    final anexo = trecho.indexOf(RegExp(r'(?:^|\n)\s*ANEXO\s+[IVX0-9]'));
    if (anexo >= 0) fimCorpo = inicioCorpo + anexo;
    final corpo = texto
        .substring(inicioCorpo, fimCorpo)
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .trim();
    if (corpo.isEmpty) continue;
    final rotulo = rotuloBruto
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(' º', 'º')
        .replaceAll(' °', 'º')
        .trim();
    artigos.add(Artigo(rotulo, '', corpo));
  }
  return artigos;
}

typedef CarregadorResenhaRadar = Future<List<ResenhaRadar>> Function();
typedef AtualizadorResenhaRadar = Future<int> Function();
typedef GeradorExplicacaoRadar = Future<String> Function(ResenhaRadar item);

const _diasCurtosRadar = ['DOM', 'SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB'];
const _mesesCurtosRadar = [
  'JAN',
  'FEV',
  'MAR',
  'ABR',
  'MAI',
  'JUN',
  'JUL',
  'AGO',
  'SET',
  'OUT',
  'NOV',
  'DEZ',
];

Color _corTipoAtoRadar(String tipo) => switch (tipo) {
  'Emenda Constitucional' => corVerdeRadar,
  'Lei' => corPrincipal,
  'Lei Complementar' => const Color(0xFFD8A48F),
  'Decreto' => const Color(0xFFC08A5C),
  'Medida Provisória' => const Color(0xFFA9714B),
  _ => corMutedTexto,
};

class TelaRadar360 extends StatefulWidget {
  const TelaRadar360({
    super.key,
    this.onVoltar,
    this.carregar,
    this.atualizar,
    this.gerarExplicacao,
    this.tipoInicial = 'Todos',
  });
  final VoidCallback? onVoltar;
  final CarregadorResenhaRadar? carregar;
  final AtualizadorResenhaRadar? atualizar;
  final GeradorExplicacaoRadar? gerarExplicacao;
  final String tipoInicial;

  @override
  State<TelaRadar360> createState() => _TelaRadar360State();
}

class _TelaRadar360State extends State<TelaRadar360> {
  List<ResenhaRadar> _itens = const [];
  bool _carregando = true;
  bool _erroCarregamento = false;
  bool _atualizando = false;
  DateTime _dia = DateTime.now();
  late String _tipo = tiposFiltroResenhaRadar.contains(widget.tipoInicial)
      ? widget.tipoInicial
      : 'Todos';
  ResenhaRadar? _detalhe;
  String _busca = '';

  @override
  void initState() {
    super.initState();
    _abrirComCache();
  }

  /// Abre com a ultima lista conferida no aparelho e atualiza
  /// atras, sem tela de carregamento segurando quando ha cache.
  Future<void> _abrirComCache() async {
    if (widget.carregar == null) {
      final guardado = await cacheResenhaRadar();
      if (mounted && guardado.isNotEmpty) {
        setState(() {
          _itens = guardado;
          _carregando = false;
          final recente = dataMaisRecenteResenhaRadar(guardado);
          if (recente != null) _dia = recente;
        });
      }
    }
    await _carregar();
  }

  Future<void> _carregar() async {
    try {
      final itens = await (widget.carregar ?? buscarResenhaRadar)();
      if (!mounted) return;
      setState(() {
        _itens = itens;
        _carregando = false;
        _erroCarregamento = false;
        final recente = dataMaisRecenteResenhaRadar(itens);
        if (recente != null) _dia = recente;
      });
    } catch (_) {
      // Falha de servidor nao vira semana vazia. Sem atos em memoria,
      // a tela mostra erro e tentar de novo, nunca 0 atos como fato.
      if (mounted) {
        setState(() {
          _carregando = false;
          _erroCarregamento = _itens.isEmpty;
        });
      }
    }
  }

  Future<void> _tentarDeNovo() async {
    setState(() {
      _carregando = true;
      _erroCarregamento = false;
    });
    await _carregar();
  }

  Future<void> _recarregar() async {
    try {
      final itens = widget.carregar != null
          ? await widget.carregar!()
          : await buscarResenhaRadar(forcar: true);
      if (!mounted) return;
      setState(() {
        _itens = itens;
        _erroCarregamento = false;
        final recente = dataMaisRecenteResenhaRadar(itens);
        if (recente != null &&
            chaveDataRadar(_dia) != chaveDataRadar(recente)) {
          // mantem o dia escolhido se ele ainda tem atos
          if (!_itens.any((i) => i.dataChave == chaveDataRadar(_dia))) {
            _dia = recente;
          }
        }
      });
    } catch (_) {
      if (mounted && _itens.isEmpty) {
        setState(() => _erroCarregamento = true);
      }
      rethrow;
    }
  }

  List<ResenhaRadar> get _filtrados => _busca.trim().isEmpty
      ? filtrarResenhaRadar(_itens, _dia, _tipo)
      : buscarNaResenhaRadar(_itens, _busca, _tipo);

  Set<String> get _datasDisponiveis =>
      _itens.map((i) => i.dataChave).where((d) => d.isNotEmpty).toSet();

  Future<void> _atualizar() async {
    if (_atualizando) return;
    setState(() => _atualizando = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Buscando novas leis no Planalto...')),
    );
    try {
      final novos = await (widget.atualizar ?? atualizarResenhaRadar)();
      await _recarregar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            novos > 0
                ? '$novos nova(s) publicação(ões) encontrada(s)'
                : 'Nenhuma novidade agora',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is StateError
                ? 'Você está offline. Conecte-se para buscar novas publicações.'
                : 'Falha ao atualizar',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _atualizando = false);
    }
  }

  Future<void> _abrirDetalhe(ResenhaRadar item) async {
    var detalhe = item.copyWith(
      textoCompleto: limparHtmlRadar(item.textoCompleto),
    );
    setState(() => _detalhe = detalhe);
    // Sem popular-texto-resenha: so le o texto ja gravado na linha.
    // Faltando, o detalhe mostra ementa e link oficial.
    if ((detalhe.textoCompleto ?? '').isEmpty) {
      try {
        var atualizado = await buscarTextoResenhaRadar(item);
        if ((atualizado?.textoCompleto ?? '').isEmpty) {
          // Ato novo ainda sem texto: a coleta abre a pagina
          // oficial, grava artigos e anexos, e a tela rele.
          await atualizarResenhaRadar();
          atualizado = await buscarTextoResenhaRadar(item);
        }
        if (!mounted || atualizado == null) return;
        detalhe = atualizado;
        if (_detalhe?.id == item.id) setState(() => _detalhe = detalhe);
      } catch (_) {
        // silencioso, a tela mostra o que ja tem
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final detalhe = _detalhe;
    if (detalhe != null) {
      return _DetalheResenhaRadar(
        item: detalhe,
        onVoltar: () => setState(() => _detalhe = null),
        gerarExplicacao: widget.gerarExplicacao ?? gerarExplicacaoResenhaRadar,
      );
    }
    final centro = dataMaisRecenteResenhaRadar(_itens) ?? DateTime.now();
    final dias = diasResenhaRadar(centro);
    final disponiveis = _datasDisponiveis;
    final filtrados = _filtrados;
    final hoje = DateTime.now();
    final porDia = contagemPorDiaResenhaRadar(_itens);
    // Contagem do filtro sobre tudo que esta carregado, igual a
    // trava da regra 532: Lei (2) conta as duas leis da lista,
    // nao so a do dia selecionado. Na busca, conta o resultado
    // da busca em todos os tipos.
    final porTipo = contagemPorTipoResenhaRadar(
      _busca.trim().isEmpty
          ? _itens
          : buscarNaResenhaRadar(_itens, _busca, 'Todos'),
    );
    final atrasado =
        _itens.isNotEmpty && chaveDataRadar(centro) != chaveDataRadar(hoje);
    return TelaBaseRadar(
      titulo: 'Radar Jurídico',
      subtitulo: 'Leis novas do Diário Oficial',
      onVoltar: widget.onVoltar,
      acaoDireita: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BotaoIconeRadar(
            icone: Icons.refresh,
            rotulo: 'Buscar novas leis',
            habilitado: !_atualizando && !_carregando,
            onTap: _atualizar,
          ),
        ],
      ),
      corpo: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  corPrincipal.withValues(alpha: .30),
                  corPrincipal.withValues(alpha: .15),
                  corFundo,
                ],
              ),
            ),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1024),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        for (var idx = 0; idx < dias.length; idx++) ...[
                          if (idx > 0) const SizedBox(width: 6),
                          Expanded(child: _botaoDia(dias, idx, disponiveis)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today,
                          size: 16,
                          color: corPrincipal,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            dataLongaRadar(_dia),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: corPrincipal,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        TagRadar(
                          texto:
                              '${filtrados.length} ${filtrados.length == 1 ? 'ato' : 'atos'}',
                          cor: corPrincipal,
                        ),
                        TagRadar(
                          texto: '${porDia[chaveDataRadar(hoje)] ?? 0} hoje',
                          cor: const Color(0xFFFF9100),
                        ),
                        TagRadar(
                          texto: '${_itens.length} nos últimos dias',
                          cor: corMutedTexto,
                        ),
                      ],
                    ),
                    if (atrasado) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Último dia conferido: ${dataBrRadar(chaveDataRadar(centro))}. '
                        'A coleta oficial roda sozinha e esta lista atualiza quando sair ato novo.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: corMutedTexto,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) => setState(() => _busca = v),
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(color: corTexto, fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Buscar por número, tipo ou assunto',
                        hintStyle: const TextStyle(color: corMutedTexto),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: corMutedTexto,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: corCard,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: corBorda),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: corBorda),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFFFF9100),
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: corFundo.withValues(alpha: .95),
              border: Border(bottom: BorderSide(color: corBorda)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1024),
                child: SizedBox(
                  width: double.infinity,
                  // Linha rolavel: com fonte ampliada o Wrap
                  // empilhava linhas e estourava a altura da
                  // tela estreita, chip longo cortava na largura.
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final tipo in tiposFiltroResenhaRadar) ...[
                          ChipFiltroRadar(
                            texto: '$tipo (${porTipo[tipo] ?? 0})',
                            ativo: _tipo == tipo,
                            raio: 999,
                            fonte: 14,
                            onTap: () => setState(() => _tipo = tipo),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1024),
                child: _carregando && filtrados.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, 112),
                        child: CarregandoRadar(barras: 5),
                      )
                    : _erroCarregamento && filtrados.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
                        child: Column(
                          children: [
                            const VazioRadar(
                              texto: 'Não foi possível carregar o Radar Jurídico agora.',
                              icone: Icons.cloud_off_outlined,
                            ),
                            TextButton.icon(
                              onPressed: _tentarDeNovo,
                              icon: const Icon(Icons.refresh, size: 18),
                              label: const Text('Tentar de novo'),
                            ),
                          ],
                        ),
                      )
                    : filtrados.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
                        child: VazioRadar(
                          texto: _busca.trim().isEmpty
                              ? 'Nenhuma publicação nesta data.'
                              : 'Nada encontrado para "${_busca.trim()}". '
                                    'Confira o número ou tente outro termo.',
                          icone: Icons.info_outline,
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
                        itemCount: filtrados.length,
                        itemBuilder: (context, i) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _cartaoAto(filtrados[i]),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _botaoDia(List<DateTime> dias, int idx, Set<String> disponiveis) {
    final dia = dias[idx];
    final chave = chaveDataRadar(dia);
    final selecionado = chave == chaveDataRadar(_dia);
    final temDados = disponiveis.contains(chave);
    final anterior = idx > 0 ? dias[idx - 1] : null;
    final mudouMes = anterior == null || anterior.month != dia.month;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: selecionado ? corPrincipal : corCard.withValues(alpha: .4),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => setState(() => _dia = dia),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _diasCurtosRadar[dia.weekday % 7],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .5,
                      color: selecionado
                          ? Colors.black
                          : corTexto.withValues(alpha: .85),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${dia.day}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      color: selecionado ? Colors.black : corTexto,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    temDados
                        ? '${contagemPorDiaResenhaRadar(_itens)[chave] ?? 0}'
                        : '0',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: selecionado ? Colors.black : corMutedTexto,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (mudouMes)
          Positioned(
            top: -8,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selecionado
                      ? corPrincipal
                      : corPrincipal.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _mesesCurtosRadar[dia.month - 1],
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .8,
                    color: selecionado ? Colors.black : corPrincipal,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _cartaoAto(ResenhaRadar item) {
    return CartaoRadar(
      onTap: () => _abrirDetalhe(item),
      padding: const EdgeInsets.all(16),
      corFundoCartao: corCard,
      child: ConstrainedBox(
        // Altura minima, nunca fixa: etiqueta quebrando de linha
        // e fonte ampliada crescem o card sem estourar por baixo.
        constraints: const BoxConstraints(minHeight: 124),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              'assets/images/brasao-republica.webp',
              width: 40,
              height: 40,
              // Regra 705 B: decodifica perto do tamanho
              // exibido, 3 vezes para tela densa.
              cacheWidth: 120,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.account_balance,
                size: 40,
                color: corMutedTexto,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      TagRadar(
                        texto: item.tipoAto,
                        cor: _corTipoAtoRadar(item.tipoAto),
                      ),
                      if (seloNovoResenhaRadar(item, DateTime.now())
                          case final selo?)
                        TagRadar(texto: selo, cor: const Color(0xFFFF9100)),
                      TagRadar(
                        texto: 'DOU ${dataBrRadar(item.dataChave)}',
                        cor: corMutedTexto,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.numeroAto,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      height: 1.3,
                      color: corTexto,
                    ),
                  ),
                  if (item.ementa.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.ementa,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: corMutedTexto,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 20, color: corMutedTexto),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------- detalhe da resenha

class _DetalheResenhaRadar extends StatefulWidget {
  const _DetalheResenhaRadar({
    required this.item,
    required this.onVoltar,
    required this.gerarExplicacao,
  });
  final ResenhaRadar item;
  final VoidCallback onVoltar;
  final GeradorExplicacaoRadar gerarExplicacao;

  @override
  State<_DetalheResenhaRadar> createState() => _DetalheResenhaRadarState();
}

class _DetalheResenhaRadarState extends State<_DetalheResenhaRadar> {
  int _aba = 0;
  bool _foco = false;
  int _artigoFoco = 0;
  String? _explicacao;
  bool _gerando = false;

  @override
  void initState() {
    super.initState();
    _explicacao = widget.item.explicacao;
  }

  @override
  void didUpdateWidget(_DetalheResenhaRadar old) {
    super.didUpdateWidget(old);
    if (old.item.id != widget.item.id ||
        (old.item.explicacao == null && widget.item.explicacao != null)) {
      _explicacao = widget.item.explicacao;
    }
  }

  String get _urlOficial {
    final url = widget.item.url;
    if (url.startsWith('http')) return url;
    if (url.startsWith('/')) return 'https://www.planalto.gov.br$url';
    if (url.isNotEmpty) return 'https://www.planalto.gov.br/$url';
    return '';
  }

  /// Artigos do texto integral no padrao do Vade Mecum.
  List<Artigo> get _artigos =>
      artigosRadarPadraoVade(widget.item.textoCompleto);

  Lei get _leiDoAto => Lei(
    id: 'radar-${widget.item.id}',
    nome: widget.item.numeroAto,
    sigla: widget.item.tipoAto,
    descricao: widget.item.ementa,
    tipo: 'radar',
    tabela: 'resenha_diaria',
    urlPlanalto: _urlOficial,
    artigos: _artigos,
  );

  Future<void> _gerar() async {
    if (_gerando) return;
    setState(() => _gerando = true);
    try {
      final texto = await widget.gerarExplicacao(widget.item);
      if (!mounted) return;
      setState(() => _explicacao = texto);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Explicação gerada com sucesso via OmniRoute!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is StateError
                ? e.message
                : 'Não foi possível gerar a explicação agora.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  /// Folha igualzinha a do Vade Mecum, subindo de baixo para
  /// cima, mesma tela TelaArtigoAberto, so os dados mudam.
  void _abrirArtigo(Artigo artigo) {
    abrirArtigoFolhaVacatio(context, _leiDoAto, artigo, _artigos);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Scaffold(
      backgroundColor: corFundo,
      floatingActionButton: _aba == 0
          ? FloatingActionButton(
              tooltip: 'Modo Foco',
              backgroundColor: _foco ? corPrincipal : corMuted,
              foregroundColor: Colors.white,
              onPressed: () => setState(() => _foco = !_foco),
              child: const Icon(Icons.center_focus_strong),
            )
          : null,
      body: Column(
        children: [
          TelaBaseRadarCabecalhoDetalhe(
            titulo: item.numeroAto,
            subtitulo: item.dataPublicacao,
            onVoltar: widget.onVoltar,
          ),
          Expanded(
            child: ConteudoRadar(
              larguraMaxima: 1024,
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 112),
              children: [
                Center(
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/images/brasao-republica.webp',
                        width: 64,
                        height: 64,
                        cacheWidth: 192,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.account_balance,
                          size: 64,
                          color: corMutedTexto,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Presidência da República',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFFD8A48F),
                        ),
                      ),
                      const Text(
                        'Casa Civil',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFFD8A48F),
                        ),
                      ),
                      const Text(
                        'Subchefia para Assuntos Jurídicos',
                        style: TextStyle(fontSize: 11, color: corMutedTexto),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  height: 44,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: corMuted.withValues(alpha: .6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      for (final (indice, rotulo) in const [
                        (0, 'Lei'),
                        (1, 'Explicação'),
                      ])
                        Expanded(
                          child: Material(
                            color: _aba == indice
                                ? corPrincipal
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              onTap: () => setState(() => _aba = indice),
                              borderRadius: BorderRadius.circular(8),
                              child: Center(
                                child: Text(
                                  rotulo,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    color: _aba == indice
                                        ? Colors.white
                                        : corMutedTexto,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                if (_aba == 0) ..._abaLei() else ..._abaExplicacao(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Preambulo antes do Art. 1 e anexos depois dos artigos, em
  /// linha na mesma tela, para nao esconder parte do ato oficial.
  List<String> get _trechosForaDosArtigos {
    final texto = limparHtmlRadar(widget.item.textoCompleto) ?? '';
    if (texto.isEmpty) return const [];
    final trechos = <String>[];
    final primeiroArtigo = texto.indexOf(RegExp(r'\bArt\.\s*\d'));
    if (primeiroArtigo > 0) {
      var preambulo = texto.substring(0, primeiroArtigo).trim();
      final abertura = preambulo.indexOf(
        RegExp(r'O\s+PRESIDENTE|Faço saber|O Congresso|DECRETA|PROMULGA'),
      );
      if (abertura > 0) preambulo = preambulo.substring(abertura).trim();
      if (preambulo.length > 80) trechos.add(preambulo);
    }
    final anexo = texto.indexOf(RegExp(r'ANEXO\s+[IVX0-9]'));
    if (anexo > 0) trechos.add(texto.substring(anexo).trim());
    return trechos;
  }

  List<Widget> _abaLei() {
    final item = widget.item;
    final texto = limparHtmlRadar(item.textoCompleto) ?? '';
    final artigos = _artigos;
    return [
      Text(
        item.numeroAto,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Color(0xFFEB4768),
        ),
      ),
      if (item.ementa.isNotEmpty) ...[
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: corCard.withValues(alpha: .5),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: corPrincipal.withValues(alpha: .2)),
          ),
          child: Text(
            item.ementa,
            style: const TextStyle(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              height: 1.55,
              color: Color(0xFFF87171),
            ),
          ),
        ),
      ],
      const SizedBox(height: 20),
      if (artigos.isNotEmpty)
        for (var i = 0; i < artigos.length; i++)
          // Card igualzinho ao da lista de artigos do Vade Mecum,
          // tela_lei_aberta _linhaArtigoCapitulo: selo com numero
          // e ART, rotulo e texto em 2 linhas, cascata e reflexo.
          Opacity(
            opacity: _foco && _artigoFoco != i ? .4 : 1,
            child: CascataArtigoVacatio(
              indice: i,
              hover: true,
              child: ReflexoArtigoVacatio(
                ativo: i < 6,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 84),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E3036).withValues(alpha: .7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .12),
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      setState(() => _artigoFoco = i);
                      _abrirArtigo(artigos[i]);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          ReflexoArtigoVacatio(
                            ativo: i < 6,
                            raio: 12,
                            fracao: .5,
                            intensidade: .3,
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    corNumeroArtigoFundo1,
                                    corNumeroArtigoFundo2,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: corNumeroArtigoBorda),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    seloArtigoVacatio(artigos[i].numero),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      height: 1,
                                      fontWeight: FontWeight.w600,
                                      color: corNumeroArtigoTexto,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'ART',
                                    style: TextStyle(
                                      fontSize: 8,
                                      height: 1,
                                      letterSpacing: 1.4,
                                      fontWeight: FontWeight.w600,
                                      color: corNumeroArtigoRotulo,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: RichText(
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                style: const TextStyle(
                                  fontFamily: 'Barlow',
                                  fontSize: 12.5,
                                  height: 1.375,
                                  fontWeight: FontWeight.w400,
                                  color: corMutedTexto,
                                ),
                                children: [
                                  TextSpan(
                                    text: rotuloArtigoVacatio(
                                      artigos[i].numero,
                                    ),
                                    style: const TextStyle(
                                      fontFamily: 'Barlow',
                                      fontWeight: FontWeight.w400,
                                      color: corTexto,
                                    ),
                                  ),
                                  const TextSpan(text: '  —  '),
                                  TextSpan(
                                    text: textoArtigoLimpoVacatio(
                                      artigos[i].texto,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            size: 14,
                            color: corMutedTexto,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      if (artigos.isNotEmpty)
        for (final trecho in _trechosForaDosArtigos) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: corCard.withValues(alpha: .4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: .05)),
            ),
            child: Text(
              trecho,
              style: TextStyle(
                fontSize: 14,
                height: 1.65,
                color: corTexto.withValues(alpha: .9),
              ),
            ),
          ),
        ]
      else if (texto.isNotEmpty)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: corCard.withValues(alpha: .4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: .05)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final paragrafo
                  in texto.split('\n\n').where((p) => p.trim().isNotEmpty)) ...[
                Text(
                  paragrafo.trim(),
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.65,
                    color: corTexto.withValues(alpha: .9),
                  ),
                ),
                const SizedBox(height: 14),
              ],
            ],
          ),
        )
      else
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: corCard.withValues(alpha: .4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: .05)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.ementa,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: corTexto,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Texto integral ainda não disponível localmente. Toque no botão abaixo para abrir a publicação no portal oficial do Planalto.',
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: corMutedTexto,
                ),
              ),
            ],
          ),
        ),
      if (_urlOficial.isNotEmpty) ...[
        const SizedBox(height: 24),
        CartaoRadar(
          onTap: () => abrirUrlRadar(_urlOficial),
          padding: const EdgeInsets.all(16),
          corFundoCartao: corCard,
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: corPrincipal.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.open_in_new,
                  size: 20,
                  color: corPrincipal,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ver texto oficial',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: corTexto,
                      ),
                    ),
                    Text(
                      'Planalto.gov.br',
                      style: TextStyle(fontSize: 12, color: corMutedTexto),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: corMutedTexto),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _abaExplicacao() {
    final explicacao = _explicacao?.trim() ?? '';
    if (explicacao.isNotEmpty) {
      return [
        Text(
          explicacao
              .replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1')
              .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), ''),
          style: const TextStyle(fontSize: 14, height: 1.65, color: corTexto),
        ),
      ];
    }
    if (_gerando) {
      return const [
        SizedBox(height: 48),
        Center(
          child: Column(
            children: [
              Icon(Icons.auto_awesome, size: 40, color: corPrincipal),
              SizedBox(height: 16),
              Text(
                'Gerando explicação com IA…',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: corPrincipal,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Estamos analisando o texto oficial e escrevendo uma explicação didática. Isso pode levar alguns segundos.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: corMutedTexto),
              ),
            ],
          ),
        ),
      ];
    }
    return [
      const SizedBox(height: 32),
      Center(
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: corPrincipal.withValues(alpha: .15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.auto_awesome,
                size: 28,
                color: corPrincipal,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Explicação didática com IA',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: corTexto,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Gere uma explicação clara e acessível deste ato, escrita por IA a partir do texto oficial.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: corMutedTexto),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _gerar,
              style: FilledButton.styleFrom(
                backgroundColor: corPrincipal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.auto_awesome, size: 16),
              label: const Text('Gerar explicação'),
            ),
          ],
        ),
      ),
    ];
  }
}

/// PageHeader do detalhe, com o icone de documento a esquerda igual
/// ao leading do LeiOrdinariaDetail real.
class TelaBaseRadarCabecalhoDetalhe extends StatelessWidget {
  const TelaBaseRadarCabecalhoDetalhe({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.onVoltar,
  });
  final String titulo;
  final String subtitulo;
  final VoidCallback onVoltar;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: corFundo,
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top,
        left: 16,
        right: 16,
      ),
      child: Column(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: alturaCabecalhoFixoEstudos,
            ),
            child: Row(
              children: [
                BotaoVoltarEstudos(onPressed: onVoltar),
                const SizedBox(width: 8),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: corPrincipal.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.description_outlined,
                    size: 20,
                    color: corPrincipal,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Titulo completo do ato, quebra em 2 linhas
                      // sem reticencias, print de Wesley 2026-12-24.
                      Text(
                        titulo,
                        maxLines: 2,
                        softWrap: true,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          color: corTexto,
                        ),
                      ),
                      if (subtitulo.isNotEmpty)
                        Text(
                          subtitulo,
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
          Container(height: 1, color: corBorda),
        ],
      ),
    );
  }
}
